defmodule FloretWeb.PlaygroundLiveTest do
  use ExUnit.Case

  alias FloretWeb.PlaygroundLive

  setup do
    {:ok, socket} = PlaygroundLive.mount(%{}, %{}, %Phoenix.LiveView.Socket{})
    %{socket: socket}
  end

  test "each example has a unique menu entry and matches its Elixir source", %{socket: socket} do
    examples = for section <- socket.assigns.groups, entry <- section.examples, do: entry
    ids = Enum.map(examples, & &1.id)
    assert Enum.map(socket.assigns.groups, &length(&1.examples)) == [6, 6, 6, 6]
    assert Enum.uniq(ids) == ids
    assert socket.assigns.initial_source == hd(examples).source

    sources =
      for section <- socket.assigns.groups, entry <- section.examples do
        assert FloretWeb.Gallery.source(Atom.to_string(entry.id)) == entry.source
        path = "priv/examples/#{section.id}/#{entry.id}.exs"
        assert entry.source == String.trim_trailing(File.read!(path))
        path
      end

    assert Enum.sort(["priv/examples/home/garden.exs" | sources]) == Path.wildcard("priv/examples/**/*.exs")
  end

  test "a run returns immediately, ignores duplicates and keeps the reel out of assigns", %{
    socket: socket
  } do
    params = %{"source" => socket.assigns.initial_source}
    assert {:noreply, running} = PlaygroundLive.handle_event("run", params, socket)
    assert running.assigns.state == :busy
    assert {:noreply, ^running} = PlaygroundLive.handle_event("run", params, running)

    assert_receive {:evaluated, %{"ok" => true, "reel" => _}} = result, 1_000
    assert {:noreply, ready} = PlaygroundLive.handle_info(result, running)
    assert ready.assigns.state == :ready
    refute Map.has_key?(ready.assigns, :reel)
    refute_receive {:evaluated, _}
  end

  test "a crashed sketch leaves the dispatcher and the next run usable", %{socket: socket} do
    bad = %{"source" => "Process.exit(self(), :kill)"}
    {:noreply, running} = PlaygroundLive.handle_event("run", bad, socket)
    assert_receive {:evaluated, %{"ok" => false}} = failure, 1_000
    assert {:noreply, failed} = PlaygroundLive.handle_info(failure, running)
    assert failed.assigns.state == :error
    assert failed.assigns.error =~ "Sketch exited"

    next = %{"source" => "Floret.draw([1, 2, 3])"}
    assert {:noreply, running} = PlaygroundLive.handle_event("run", next, failed)
    assert is_nil(running.assigns.error)
    assert_receive {:evaluated, %{"ok" => true}}, 1_000
  end

  test "during a drag only the latest pending values are evaluated", %{socket: socket} do
    source = "import Floret\ncircle(value(slider(:radius, 1..20)))"
    {:noreply, running} = PlaygroundLive.handle_event("run", %{"source" => source}, socket)
    assert_receive {:evaluated, _} = initial, 1_000
    {:noreply, ready} = PlaygroundLive.handle_info(initial, running)

    change = fn socket, n ->
      params = %{"revision" => ready.assigns.revision, "values" => %{"radius" => n}}
      {:noreply, changed} = PlaygroundLive.handle_event("adjust", params, socket)
      changed
    end

    moving = ready |> change.(2) |> change.(5) |> change.(9)
    assert_receive {:evaluated, %{"sliders" => [%{value: 2}]}} = first, 1_000
    {:noreply, moving} = PlaygroundLive.handle_info(first, moving)
    assert_receive {:evaluated, %{"sliders" => [%{value: 9}]}} = last, 1_000
    {:noreply, ready} = PlaygroundLive.handle_info(last, moving)
    assert [%{value: 9}] = ready.assigns.sliders

    {:noreply, next} = PlaygroundLive.handle_event("run", %{"source" => source}, ready)
    assert_receive {:evaluated, _} = fresh, 1_000
    {:noreply, next} = PlaygroundLive.handle_info(fresh, next)
    assert [%{value: 1}] = next.assigns.sliders
    assert change.(next, 7) == next
    refute_receive {:evaluated, _}
  end
end
