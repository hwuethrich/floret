defmodule FloretWeb.ExamplesLiveTest do
  use ExUnit.Case, async: true

  alias FloretWeb.AppLive
  alias FloretWeb.ExamplesLive
  alias FloretWeb.Playground.Examples
  alias FloretWeb.PlaygroundLive
  alias FloretWeb.Router
  alias Phoenix.LiveView.Socket
  alias Phoenix.LiveView.Utils

  test "the examples page has its own route" do
    {:ok, socket} = AppLive.mount(%{}, %{}, %Socket{})
    {:noreply, page} = AppLive.handle_params(%{}, "/floret/examples", socket)
    assert page.assigns.route.page == :examples
    assert page.assigns.visited == MapSet.new([:examples])
  end

  test "filters keep only known features and levels, and clear shows everything" do
    {:ok, socket} = ExamplesLive.mount(%{}, %{}, %Socket{})
    all = MapSet.new(Examples.all(), & &1.id)
    labels = Enum.map(socket.assigns.examples, & &1.label)
    assert Enum.take(labels, 4) == ["Afterglow", "Alpine dusk", "Aurora", "Boing!"]
    assert labels == Enum.sort_by(labels, &String.downcase/1)
    assert List.last(labels) == "Who’s there?"
    assert socket.assigns.visible == all

    params = %{"q" => "", "features" => ["sound", "flying"], "levels" => ["3", "9"]}
    {:noreply, filtered} = ExamplesLive.handle_event("filter", params, socket)
    assert filtered.assigns.features == [:sound]
    assert filtered.assigns.levels == [3]
    assert filtered.assigns.visible == MapSet.new([:afterglow, :event_horizon])

    # Unchecking every box leaves the list out of the form data.
    {:noreply, searched} = ExamplesLive.handle_event("filter", %{"q" => "orbit"}, filtered)
    assert {searched.assigns.features, searched.assigns.levels} == {[], []}
    assert searched.assigns.visible == MapSet.new([:comet_tails, :orrery])

    {:noreply, cleared} = ExamplesLive.handle_event("clear", %{}, searched)
    assert cleared.assigns.query == ""
    assert cleared.assigns.visible == all
  end

  test "running an example expands the preview once and drops the parameter" do
    {:ok, app} = AppLive.mount(%{}, %{}, %Socket{})
    {:ok, editor} = PlaygroundLive.mount(%{}, %{}, %Socket{transport_pid: self()})
    path = Router.run_path("flock")
    assert path == "playground?load=example:flock&expand=1"

    {:noreply, examples} = AppLive.handle_params(%{}, "/examples", app)
    {:noreply, page} = AppLive.handle_params(URI.decode_query(URI.parse(path).query), path, examples)
    assert page.assigns.route.from == :examples
    {:ok, running} = PlaygroundLive.update(page.assigns.route, editor)
    assert running.assigns.document.load == "example:flock"
    assert running.assigns.route.params == %{"load" => "example:flock"}
    # Opened from the examples page, closing the preview goes back there.
    assert [["player:expand", %{overlay: true}]] = Utils.get_push_events(running)
    # LocalLiveView sends patches to the view process.
    assert_received {:llv, :patch, "playground?load=example:flock", true}

    # Opening the same sketch in the playground leaves the preview alone.
    {:ok, opened} = PlaygroundLive.update(%{page: :playground, params: %{"load" => "example:flock"}}, editor)
    assert Utils.get_push_events(opened) == []
    refute_received {:llv, :patch, _, _}

    # A direct visit expands the preview without making it an overlay.
    {:noreply, direct} = AppLive.handle_params(URI.decode_query(URI.parse(path).query), path, app)
    assert is_nil(direct.assigns.route.from)
    {:ok, visited} = PlaygroundLive.update(direct.assigns.route, editor)
    assert [["player:expand", %{overlay: false}]] = Utils.get_push_events(visited)
    assert_received {:llv, :patch, "playground?load=example:flock", true}

    # Leaving the playground restores the preview once.
    {:ok, left} = PlaygroundLive.update(%{page: :examples, params: %{}}, running)
    assert [_, ["player:collapse", %{}]] = Utils.get_push_events(left)
    {:ok, away} = PlaygroundLive.update(%{page: :home, params: %{}}, left)
    assert Utils.get_push_events(away) == Utils.get_push_events(left)
  end
end
