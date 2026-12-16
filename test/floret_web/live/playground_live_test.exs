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
end
