defmodule Floret.Simulation.Runner do
  @moduledoc false
  # Runs one simulation for its owner, the playground LiveView.
  #
  # The runner sends each frame as `{:sim_frame, pid, frame, reel, stats}` and
  # then computes the next one while the browser draws, so stepping and painting
  # overlap. The next frame goes out on the next tick once the player
  # acknowledges the previous one with `ack/3`. The acknowledgement carries
  # the input gathered meanwhile, which the following step receives. One
  # frame is in flight at a time, so a slow step or a slow player lowers the
  # frame rate instead of queueing reels.
  #
  # An exception ends the runner with `{:sim_error, pid, message}`. A step
  # that returns `{:halt, state}` ends it normally after its last frame. The
  # owner enforces the time limit, since a process cannot interrupt its own
  # busy loop. A separate process keeps a stuck sketch from blocking the
  # playground and frees the simulation's memory in one piece when it exits.
  # The runner monitors its owner rather than linking to it, because the
  # owner kills it with stop/1, and it stops when the owner goes away.
  #
  # Steps and views read sliders with the values of the evaluation that
  # made the simulation, as the sketch itself did.
  use GenServer

  alias Floret.Simulation

  def start(%Simulation{} = sim, owner), do: GenServer.start(__MODULE__, {sim, owner})

  @doc "Acknowledges `frame` and merges the input the player gathered meanwhile."
  def ack(pid, frame, events), do: send(pid, {:ack, frame, events})

  @doc "Continues the current state with the step, view and settings of `sim`."
  def swap(pid, %Simulation{} = sim), do: send(pid, {:swap, sim})

  def stop(pid), do: Process.exit(pid, :kill)

  @impl true
  def init({sim, owner}) do
    runner = %{
      sim: sim,
      owner: owner,
      watch: Process.monitor(owner),
      view: nil,
      state: sim.initial,
      frame: 0,
      input: Simulation.input(0, sim.fps),
      next: nil,
      sent: 0,
      in_flight?: false,
      ticked?: false,
      due: now()
    }

    {:ok, runner, {:continue, :start}}
  end

  @impl true
  def handle_continue(:start, runner) do
    guard(runner, fn runner ->
      # The evaluator already showed the first state with the same view.
      # Seed afterwards, as pre-rendering does, so both draw the same frames.
      runner = %{runner | view: with_sliders(runner.sim, fn -> Simulation.view(runner.sim) end)}
      :rand.seed(:exsss, runner.sim.seed)

      runner
      |> schedule()
      |> prepare()
    end)
  end

  @impl true
  def handle_info(:tick, runner), do: flush(%{runner | ticked?: true})

  def handle_info({:ack, frame, events}, runner) do
    in_flight? = runner.in_flight? and frame != runner.sent
    flush(%{runner | in_flight?: in_flight?, input: merge(runner.input, events)})
  end

  # The frame computed before the swap still uses the old view. The next
  # one already uses the new code.
  def handle_info({:swap, sim}, runner) do
    guard(runner, fn runner ->
      %{runner | sim: sim, view: with_sliders(sim, fn -> Simulation.view(sim) end)}
    end)
  end

  def handle_info({:DOWN, ref, :process, _, _}, %{watch: ref} = runner), do: {:stop, :normal, runner}

  # A sketch's own messages, for example from send(self(), ...) in a step.
  def handle_info(_message, runner), do: {:noreply, runner}

  defp flush(%{ticked?: true, in_flight?: false, next: {frame, reel, status, ms}} = runner) do
    send(runner.owner, {:sim_frame, self(), frame, reel, %{ms: ms, fps: runner.sim.fps}})
    runner = %{runner | next: nil, sent: frame, in_flight?: true, ticked?: false}

    case status do
      :halt -> {:stop, :normal, runner}
      :cont -> guard(runner, &(&1 |> schedule() |> prepare()))
    end
  end

  defp flush(runner), do: {:noreply, runner}

  # `ms` is the time spent on the step, the view and the reel, which the
  # playground shows next to the frame rate.
  defp prepare(%{sim: sim} = runner) do
    started = now()
    frame = runner.frame + 1
    input = %{runner.input | t: frame / sim.fps, dt: 1 / sim.fps, frame: frame}

    {status, state, reel} =
      with_sliders(sim, fn ->
        {status, state} = Simulation.advance(sim, runner.state, input)
        {status, state, sim |> Simulation.scene(state, runner.view) |> Floret.Asobi.to_reel()}
      end)

    input = %{input | pressed: [], clicks: [], music: %{input.music | beat: false}}
    ms = (now() - started) / 1000
    %{runner | state: state, frame: frame, input: input, next: {frame, reel, status, ms}}
  end

  defp with_sliders(sim, fun), do: sim.sliders |> Floret.Slider.collect(fun) |> elem(0)

  defp guard(runner, fun) do
    {:noreply, fun.(runner)}
  catch
    kind, reason ->
      message = Floret.Evaluator.describe_error(kind, reason, __STACKTRACE__)
      send(runner.owner, {:sim_error, self(), message})
      {:stop, :normal, runner}
  end

  # The player sends what happened since its last acknowledgement.
  # Positions arrive in drawing units, keys as KeyboardEvent.key values.
  defp merge(input, events) do
    pointer =
      case Map.get(events, "pointer", :keep) do
        [x, y] when is_number(x) and is_number(y) -> {x, y}
        nil -> nil
        _ -> input.pointer
      end

    keys = for k <- List.wrap(events["keys"]), is_binary(k), into: MapSet.new(), do: k
    pressed = for k <- List.wrap(events["pressed"]), is_binary(k), do: k
    clicks = for [x, y] <- List.wrap(events["clicks"]), is_number(x) and is_number(y), do: {x, y}

    %{
      input
      | pointer: pointer,
        down: events["down"] == true,
        keys: keys,
        pressed: input.pressed ++ pressed,
        clicks: input.clicks ++ clicks,
        music: music(input.music, events["music"])
    }
  end

  # Levels from 0 to 1, and whether a beat came that no step has seen yet.
  defp music(music, %{} = heard) do
    levels =
      for key <- [:volume, :low, :mid, :high, :pitch], into: %{} do
        case heard[Atom.to_string(key)] do
          n when is_number(n) -> {key, n |> max(0) |> min(1)}
          _ -> {key, 0}
        end
      end

    Map.put(levels, :beat, music.beat or heard["beat"] == true)
  end

  defp music(_music, _heard), do: Simulation.silence()

  # Ticks follow an absolute schedule so timer overshoot does not add up.
  # A frame that ran late moves the schedule rather than bunching frames.
  defp schedule(runner) do
    now = now()
    due = max(runner.due + div(1_000_000, runner.sim.fps), now)
    Process.send_after(self(), :tick, div(due - now + 500, 1000))
    %{runner | due: due}
  end

  defp now, do: System.monotonic_time(:microsecond)
end
