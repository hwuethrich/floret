defmodule Floret.Sim do
  @moduledoc """
  PROTOTYPE. Runs one `Floret.Live` simulation for its owner, a LiveView.

  Each tick steps the state, draws it and sends the reel to the owner as
  `{:sim_frame, pid, frame, reel, stats}`. The next tick waits until the
  player acknowledges that frame with `ack/3`, which also carries the input
  gathered since the previous acknowledgement. One frame is in flight at a
  time, so a slow step or a slow player lowers the frame rate instead of
  queueing reels. An exception ends the simulation with
  `{:sim_error, pid, message}`.

  The owner enforces the time limit, because a process cannot interrupt its
  own busy loop.
  """
  use GenServer

  alias Floret.Live

  @max_dt 0.1
  @direct "({frame, json, stats}) => window.floretSimFrame ? window.floretSimFrame(frame, json, stats) : null"

  def start(%Live{} = live, owner), do: GenServer.start(__MODULE__, {live, owner})

  @doc "Acknowledges `frame` and merges the input the player gathered meanwhile."
  def ack(pid, frame, input), do: send(pid, {:ack, frame, input})

  def stop(pid), do: Process.exit(pid, :kill)

  @impl true
  def init({live, owner}) do
    # The evaluator already drew the first state with the same view.
    view = Live.scene(live, live.initial).view
    now = now()

    state = %{
      live: live,
      owner: owner,
      view: view,
      sim: live.initial,
      input: Live.input(),
      frame: 0,
      tick_at: now,
      due: now + interval_us(live),
      sent_at: nil,
      send_us: nil,
      rtt_us: nil
    }

    Process.send_after(self(), :tick, div(interval_us(live), 1000))
    {:ok, state}
  end

  @impl true
  def handle_info(:tick, s) do
    now = now()
    dt = min((now - s.tick_at) / 1_000_000, @max_dt)
    frame = s.frame + 1
    input = %{s.input | t: s.input.t + dt, dt: dt, frame: frame}

    try do
      {sim, reel, timings} = compute(s.live.memory, s, input)

      stats = %{
        step_us: timings.step_us,
        view_us: timings.view_us,
        compile_us: timings.compile_us,
        rtt_us: s.rtt_us,
        send_us: s.send_us,
        # PROTOTYPE diagnostics: where memory goes while the simulation runs.
        vm_mb: div(:erlang.memory(:total), 1_048_576),
        sim_kb: div(elem(Process.info(self(), :memory), 1), 1024),
        owner_kb: div(elem(Process.info(s.owner, :memory), 1), 1024),
        owner_queue: elem(Process.info(s.owner, :message_queue_len), 1)
      }

      s = %{s | sim: sim, frame: frame, tick_at: now, input: %{input | pressed: [], clicks: []}}
      reply(deliver(s.live.transport, s, reel, stats))
    catch
      kind, reason ->
        send(s.owner, {:sim_error, self(), Floret.Evaluator.describe_error(kind, reason, __STACKTRACE__)})
        {:stop, :normal, s}
    end
  end

  def handle_info({:ack, frame, events}, %{frame: frame} = s) do
    s |> Map.put(:rtt_us, now() - s.sent_at) |> Map.update!(:input, &merge(&1, events)) |> schedule() |> reply()
  end

  def handle_info({:ack, _stale, events}, s), do: {:noreply, %{s | input: merge(s.input, events)}}

  defp frame(live, sim, input, view) do
    {step_us, sim} = :timer.tc(fn -> live.step.(sim, input) end)
    {view_us, scene} = :timer.tc(fn -> Live.scene(live, sim, view) end)
    {compile_us, reel} = :timer.tc(fn -> Floret.Asobi.to_reel(scene) end)
    {sim, reel, %{step_us: step_us, view_us: view_us, compile_us: compile_us}}
  end

  # PROTOTYPE: memory: :task builds each frame in a fresh process, whose heap
  # is freed in one piece when it exits. Only the state and reel come back.
  defp compute(:task, s, input) do
    %{live: live, sim: sim, view: view} = s

    {pid, ref} =
      spawn_monitor(fn ->
        result =
          try do
            {:ok, frame(live, sim, input, view)}
          catch
            kind, reason -> {:error, kind, reason, __STACKTRACE__}
          end

        exit({:frame, result})
      end)

    receive do
      {:DOWN, ^ref, :process, ^pid, {:frame, {:ok, result}}} -> result
      {:DOWN, ^ref, :process, ^pid, {:frame, {:error, kind, reason, stack}}} -> :erlang.raise(kind, reason, stack)
      {:DOWN, ^ref, :process, ^pid, reason} -> exit(reason)
    end
  end

  defp compute(_, s, input), do: frame(s.live, s.sim, input, s.view)

  # PROTOTYPE: memory: :hibernate shrinks the heap to its live data after each frame.
  defp reply(%{live: %{memory: :hibernate}} = s), do: {:noreply, s, :hibernate}
  defp reply(s), do: {:noreply, s}

  # The player sends what it saw since the last acknowledgement. Positions
  # arrive in drawing units. Keys are the browser's KeyboardEvent.key values.
  defp merge(input, events) do
    mouse =
      case events["mouse"] do
        [x, y] when is_number(x) and is_number(y) -> {x, y}
        _ -> input.mouse
      end

    pressed = for k <- List.wrap(events["pressed"]), is_binary(k), do: k
    keys = for k <- List.wrap(events["keys"]), is_binary(k), into: MapSet.new(), do: k
    clicks = for [x, y] <- List.wrap(events["clicks"]), is_number(x) and is_number(y), do: {x, y}

    %{input | mouse: mouse, keys: keys, pressed: input.pressed ++ pressed, clicks: input.clicks ++ clicks}
  end

  # Through LiveView: the owner pushes the reel and forwards the player's
  # acknowledgement, which schedules the next tick.
  defp deliver(:live_view, s, reel, stats) do
    {send_us, _} = :timer.tc(fn -> send(s.owner, {:sim_frame, self(), s.frame, reel, stats}) end)
    %{s | sent_at: now(), send_us: send_us}
  end

  # Straight to the page: one Popcorn.JS call draws the frame and answers the
  # input, so frames never pass through the LiveView process. The owner only
  # hears that the simulation is alive, for its time limit.
  defp deliver(:direct, s, reel, stats) do
    send(s.owner, {:sim_alive, self(), s.frame})
    {encode_us, json} = :timer.tc(fn -> JSON.encode!(reel) end)
    stats = Map.merge(stats, %{encode_us: encode_us, send_us: s.send_us})
    start = now()

    case Popcorn.JS.run(@direct, %{frame: s.frame, json: json, stats: stats}, timeout: 2_000) do
      {:ok, events} when is_map(events) ->
        schedule(%{s | rtt_us: now() - start, send_us: nil, input: merge(s.input, events)})

      {:ok, _not_shown} ->
        schedule(%{s | rtt_us: now() - start})

      {:error, reason} ->
        raise "The player did not take the frame: #{inspect(reason)}"
    end
  end

  # PROTOTYPE diagnostics: compute and encode frames without showing them.
  defp deliver(:none, s, reel, _stats) do
    send(s.owner, {:sim_alive, self(), s.frame})
    _json = JSON.encode!(reel)
    schedule(s)
  end

  # Ticks follow an absolute schedule so timer overshoot does not add up.
  # A frame that ran late moves the schedule rather than bunching frames.
  defp schedule(s) do
    now = now()
    due = max(s.due + interval_us(s.live), now)
    Process.send_after(self(), :tick, div(due - now + 500, 1000))
    %{s | due: due}
  end

  defp interval_us(live), do: div(1_000_000, live.fps)
  defp now, do: System.monotonic_time(:microsecond)
end
