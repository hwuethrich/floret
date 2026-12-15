defmodule PipetteWeb.HomeLiveTest do
  use ExUnit.Case, async: true

  alias Phoenix.LiveView.Socket
  alias Pipette.Asobi
  alias PipetteWeb.AppLive
  alias PipetteWeb.Gallery
  alias PipetteWeb.HomeLive
  alias PipetteWeb.Logo
  alias PipetteWeb.PlaygroundLive
  alias PipetteWeb.Router

  test "the root opens the walkthrough without starting an editor" do
    {:ok, socket} = AppLive.mount(%{}, %{}, %Socket{})
    {:noreply, home} = AppLive.handle_params(%{}, "/", socket)
    assert home.assigns.page == :home
    assert home.assigns.visited == MapSet.new([:home])
  end

  test "each gallery link opens the corresponding bundled sketch" do
    {:ok, app} = AppLive.mount(%{}, %{}, %Socket{})
    {:ok, editor} = PlaygroundLive.mount(%{}, %{}, %Socket{})

    for sketch <- Gallery.sketches() do
      path = Router.example_path(sketch.id)
      params = URI.decode_query(URI.parse(path).query)
      {:noreply, page} = AppLive.handle_params(params, path, app)
      assert page.assigns.page == :playground
      {:ok, opened} = PlaygroundLive.update(page.assigns.playground, editor)
      assert opened.assigns.initial_source == String.trim_trailing(File.read!("priv/examples/showcase/#{sketch.id}.exs"))
    end
  end

  test "unknown or unfeatured sketches cannot run through a gallery link" do
    {:ok, editor} = PlaygroundLive.mount(%{}, %{}, %Socket{})

    for id <- ["circle(42)", "led_wall", "../logo", nil] do
      assert is_nil(Gallery.source(id))
      {:ok, opened} = PlaygroundLive.update(%{"example" => id}, editor)
      assert opened.assigns.initial_source == editor.assigns.initial_source
    end
  end

  test "the walkthrough loops after one full rotation" do
    {ids, _} = Enum.unzip(Logo.steps())
    steps = Enum.map(ids, &Logo.step/1)
    assert Enum.map(steps, & &1.next) == tl(ids) ++ [hd(ids)]
    assert ids == ~w(drop shade fan spin interactive)
    assert Enum.map(steps, & &1.seconds) == [4, 4, 4, 4, 8]
    {interactive, sliders} = Logo.preview("interactive")
    {spin, []} = Logo.preview("spin")
    assert [%{name: "petals", value: 6}, %{name: "speed", value: 5}] = sliders
    assert Asobi.to_reel(interactive) == Asobi.to_reel(spin)
  end

  test "the interactive example uses the declared sliders and ignores events for earlier steps" do
    {:ok, home} = HomeLive.mount(%{}, %{}, %Socket{})
    {:noreply, home} = HomeLive.handle_event("step", %{"id" => "interactive"}, home)
    params = %{"revision" => home.assigns.revision, "values" => %{"petals" => 9, "speed" => 15}}
    {:noreply, changed} = HomeLive.handle_event("adjust", params, home)
    assert ["word", %{"every" => 4.0}, ["group", petals], _] = Asobi.to_reel(changed.assigns.scene)["scene"]
    assert length(petals) == 9
    {:noreply, drop} = HomeLive.handle_event("step", %{"id" => "drop"}, changed)
    assert {:noreply, ^drop} = HomeLive.handle_event("adjust", params, drop)
  end

  test "the visible code reproduces the drawing and round-trips through the editor link" do
    {:ok, socket} = HomeLive.mount(%{}, %{}, %Socket{})
    assert socket.assigns.step.id == "drop"

    for {id, _} <- Logo.steps() do
      {:noreply, updated} = HomeLive.handle_event("step", %{"id" => id}, socket)
      step = updated.assigns.step
      assert step.id == id
      params = id |> Router.logo_path() |> URI.parse() |> Map.fetch!(:query) |> URI.decode_query()
      assert Router.page(params) == :playground
      assert step.source == Logo.source(params["logo"])
      assert String.starts_with?(step.source, "import Pipette\n\n")
      assert step.source =~ "drop(86)\n|> colored("
      {result, _} = Code.eval_string(step.source)
      assert result == Logo.draw(id)
      assert updated.assigns.scene.picture == result
      assert step.offset + step.added <= length(String.split(step.source, "\n"))
    end

    assert {:noreply, ^socket} = HomeLive.handle_event("step", %{"id" => "unknown"}, socket)
    assert Logo.source("circle(5)") == nil
  end

  test "the logo uses six copies of one shaded drop" do
    reel = "fan" |> Logo.draw() |> Asobi.to_reel()
    assert length(reel["shapes"]) == 1
    assert [["radial", -9.6, 5, 44, _]] = reel["gradients"]
    assert ["group", parts] = reel["scene"]
    assert length(parts) == 6
  end
end
