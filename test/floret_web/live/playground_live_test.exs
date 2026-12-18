defmodule FloretWeb.PlaygroundLiveTest do
  use ExUnit.Case

  alias FloretWeb.Gallery
  alias FloretWeb.PlaygroundLive
  alias Phoenix.LiveView.Socket
  alias Phoenix.LiveView.Utils

  @home %{page: :home, params: %{}}
  @example %{page: :playground, params: %{"load" => "example:paper_butterfly"}}

  setup do
    {:ok, socket} = PlaygroundLive.mount(%{}, %{}, %Socket{transport_pid: self()})
    %{socket: socket}
  end

  test "startup evaluates the resolved document exactly once, never editor text", %{socket: socket} do
    {:ok, opened} = PlaygroundLive.update(@example, socket)
    assert opened.assigns.document.source == Gallery.source("paper_butterfly")
    params = %{"restored" => false, "source" => "raise \"not trusted\""}
    {:noreply, running} = PlaygroundLive.handle_event("editor:ready", params, opened)
    assert running.assigns.session.status == :busy
    assert {:noreply, ^running} = PlaygroundLive.handle_event("editor:ready", params, running)
    assert_receive {:evaluated, 1, %{"ok" => true}}, 1_000
    refute_receive {:evaluated, _, _}
  end

  test "recovery and returning from home keep the draft, reopening a link loads and runs it", %{socket: socket} do
    {:ok, opened} = PlaygroundLive.update(@example, socket)
    {:noreply, recovered} = PlaygroundLive.handle_event("editor:ready", %{"restored" => true}, opened)
    {:ok, hidden} = PlaygroundLive.update(@home, recovered)
    {:ok, returned} = PlaygroundLive.update(put_in(@example.params["ref"], "share"), hidden)
    assert Utils.get_push_events(returned) == []
    assert returned.assigns.session.status == :ready
    refute_receive {:evaluated, _, _}

    {:noreply, draft} = PlaygroundLive.handle_event("edited", %{}, returned)
    {:ok, hidden} = PlaygroundLive.update(@home, draft)
    {:ok, reopened} = PlaygroundLive.update(@example, hidden)

    assert [["editor:load", %{source: source, example: :paper_butterfly, origin: :link}]] =
             Utils.get_push_events(reopened)

    assert source == opened.assigns.document.source
    assert_receive {:evaluated, 1, %{"ok" => true}}, 1_000
  end

  test "picking and editing replace the URL without running the selection", %{socket: socket} do
    route = %{page: :playground, params: %{"ref" => "share"}, fragment: "preview"}
    {:ok, ready} = PlaygroundLive.update(route, socket)
    {:noreply, selected} = PlaygroundLive.handle_event("select_example", %{"example" => "boing"}, ready)
    assert_receive {:llv, :patch, "playground?ref=share&load=example:boing#preview", true}
    assert [["editor:load", %{source: source, example: :boing, origin: :picker}]] = Utils.get_push_events(selected)
    assert source == Gallery.source("boing")
    {:noreply, edited} = PlaygroundLive.handle_event("edited", %{}, selected)
    assert_receive {:llv, :patch, "playground?ref=share#preview", true}
    {:ok, late} = PlaygroundLive.update(put_in(route.params["load"], "example:boing"), edited)
    assert Utils.get_push_events(late) == Utils.get_push_events(edited)
    assert is_nil(late.assigns.document.load)
    assert {:noreply, ^late} = PlaygroundLive.handle_event("edited", %{}, late)
    assert {:noreply, ^late} = PlaygroundLive.handle_event("select_example", %{"example" => "unknown"}, late)
    refute_received {:llv, :patch, _, _}
    refute_receive {:evaluated, _, _}
  end

  test "a run waits for the player, ignores duplicates and keeps the reel out of assigns", %{socket: socket} do
    params = %{"source" => socket.assigns.document.source}
    {:noreply, running} = PlaygroundLive.handle_event("run", params, socket)
    assert {:noreply, ^running} = PlaygroundLive.handle_event("run", params, running)
    assert_receive {:evaluated, 1, %{"ok" => true, "reel" => reel}} = result, 1_000
    {:noreply, rendering} = PlaygroundLive.handle_info(result, running)
    assert [["player:render", %{request_id: 1, reel: ^reel}]] = Utils.get_push_events(rendering)
    assert rendering.assigns.session.status == :busy
    assert rendering.assigns.session.preview.source == nil
    {:noreply, ready} = PlaygroundLive.handle_event("player:rendered", %{"request_id" => 1}, rendering)
    assert ready.assigns.session.status == :ready
    assert ready.assigns.session.preview.source == params["source"]
    refute Map.has_key?(ready.assigns.session.preview, :reel)
    refute_receive {:evaluated, _, _}
  end

  test "a crashed sketch leaves the dispatcher and the next run usable", %{socket: socket} do
    bad = %{"source" => "Process.exit(self(), :kill)"}
    {:noreply, running} = PlaygroundLive.handle_event("run", bad, socket)
    assert_receive {:evaluated, 1, %{"ok" => false}} = failure, 1_000
    {:noreply, failed} = PlaygroundLive.handle_info(failure, running)
    assert failed.assigns.session.status == :error
    assert failed.assigns.session.error =~ "Sketch exited"
    next = %{"source" => "Floret.draw([1, 2, 3])"}
    {:noreply, running} = PlaygroundLive.handle_event("run", next, failed)
    assert is_nil(running.assigns.session.error)
    assert_receive {:evaluated, 2, %{"ok" => true}}, 1_000
  end

  @simulation """
  import Floret
  speed = slider(:speed, 1..3)
  start = slider(:start, 0..1)
  simulate(start, fn n, _ -> n + speed end, &circle(1 + &1), fps: 60)
  """

  defp evaluated(socket, id) do
    assert_receive {:evaluated, ^id, %{"ok" => true}} = result, 2_000
    {:noreply, socket} = PlaygroundLive.handle_info(result, socket)
    socket
  end

  defp rendered(socket, id) do
    {:noreply, socket} = PlaygroundLive.handle_event("player:rendered", %{"request_id" => id}, socket)
    socket
  end

  defp next_frame(socket) do
    %{pid: pid} = socket.private.sim
    assert_receive {:sim_frame, ^pid, frame, _reel, _} = message, 1_000
    {:noreply, socket} = PlaygroundLive.handle_info(message, socket)
    {:noreply, socket} = PlaygroundLive.handle_event("sim:ack", %{"frame" => frame}, socket)
    {frame, socket}
  end

  test "a simulation runs after its first frame, keeps its state across sliders and restarts on Run", %{
    socket: socket
  } do
    {:noreply, running} = PlaygroundLive.handle_event("run", %{"source" => @simulation}, socket)
    rendering = evaluated(running, 1)
    assert [["player:render", %{live: true, continue: false}]] = Utils.get_push_events(rendering)
    assert rendering.assigns.session.candidate.details == "Live"
    assert is_nil(rendering.private.sim)

    live = rendered(rendering, 1)
    assert %{pid: pid, frame: 0} = live.private.sim
    {1, live} = next_frame(live)
    {2, live} = next_frame(live)
    assert ["player:frame", %{frame: 2, stats: %{ms: ms, fps: 60}}] = live |> Utils.get_push_events() |> List.last()
    assert ms >= 0

    # A slider that leaves the starting state alone continues the same process.
    revision = live.assigns.session.preview.revision

    {:noreply, adjusting} =
      PlaygroundLive.handle_event("adjust", %{"revision" => revision, "values" => %{"speed" => 2}}, live)

    adjusted = evaluated(adjusting, 2)
    assert ["player:render", %{continue: true, live: true}] = List.last(Utils.get_push_events(adjusted))
    adjusted = rendered(adjusted, 2)
    assert %{pid: ^pid} = adjusted.private.sim
    {_, adjusted} = next_frame(adjusted)

    # A new starting state starts over.
    revision = adjusted.assigns.session.preview.revision
    values = %{"speed" => 2, "start" => 1}

    {:noreply, restarting} =
      PlaygroundLive.handle_event("adjust", %{"revision" => revision, "values" => values}, adjusted)

    restarted = evaluated(restarting, 3)
    assert ["player:render", %{continue: false}] = List.last(Utils.get_push_events(restarted))
    refute Process.alive?(pid)
    restarted = rendered(restarted, 3)
    assert %{pid: second} = restarted.private.sim
    assert second != pid

    # Run stops the simulation before evaluating.
    {:noreply, rerun} = PlaygroundLive.handle_event("run", %{"source" => @simulation <> " "}, restarted)
    refute Process.alive?(second)
    assert is_nil(rerun.private.sim)
    assert ["player:frame", %{stop: true}] = List.last(Utils.get_push_events(rerun))
  end

  test "a slow frame, an exception and a halt end the simulation", %{socket: socket} do
    run = fn socket, id, step ->
      source = "import Floret\nsimulate(0, #{step}, &circle(1 + &1))"
      {:noreply, running} = PlaygroundLive.handle_event("run", %{"source" => source}, socket)
      running |> evaluated(id) |> rendered(id)
    end

    slow = run.(socket, 1, "fn n, _ -> Process.sleep(5_000) && n end")
    %{pid: pid} = slow.private.sim
    {:noreply, stopped} = PlaygroundLive.handle_info({:sim_watchdog, pid, 0}, slow)
    refute Process.alive?(pid)
    assert stopped.assigns.session.error =~ "took longer than 1000 ms"

    failing = run.(stopped, 2, "fn _, _ -> raise \"boom\" end")
    %{pid: pid} = failing.private.sim
    assert_receive {:sim_error, ^pid, _} = error, 1_000
    {:noreply, failed} = PlaygroundLive.handle_info(error, failing)
    assert failed.assigns.session.error =~ "sketch.exs:2"
    assert failed.assigns.session.error =~ "boom"

    halting = run.(failed, 3, "fn n, _ -> {:halt, n + 1} end")
    {1, halting} = next_frame(halting)
    %{pid: pid} = halting.private.sim
    assert_receive {:DOWN, _, :process, ^pid, :normal} = down, 1_000
    {:noreply, done} = PlaygroundLive.handle_info(down, halting)
    assert is_nil(done.private.sim)
    assert done.assigns.session.status == :ready
  end
end
