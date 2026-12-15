defmodule PipetteWeb.GuideLiveTest do
  use ExUnit.Case, async: true

  alias Phoenix.LiveView.Socket
  alias PipetteWeb.AppLive
  alias PipetteWeb.GuideLive
  alias PipetteWeb.GuideLive.ComparisonComponent
  alias PipetteWeb.GuideLive.Examples
  alias PipetteWeb.GuideLive.FlowerComponent
  alias PipetteWeb.GuideLive.InputComponent
  alias PipetteWeb.Router

  test "a direct guide link loads only the guide and navigation preserves visited views" do
    {:ok, socket} = AppLive.mount(%{}, %{}, %Socket{})
    path = Router.guide_path("motion")
    params = URI.decode_query(URI.parse(path).query)
    {:noreply, guide} = AppLive.handle_params(params, path, socket)
    assert guide.assigns.page == :guide
    assert guide.assigns.topic == "motion"
    assert guide.assigns.visited == MapSet.new([:guide])

    {:noreply, editor} = AppLive.handle_params(%{"page" => "playground"}, Router.playground_path(), guide)
    assert editor.assigns.page == :playground
    assert editor.assigns.visited == MapSet.new([:playground, :guide])
  end

  test "chapters have stable links and unknown topics open the first chapter" do
    {:ok, socket} = GuideLive.mount(%{}, %{}, %Socket{})
    chapters = socket.assigns.chapters

    for {{slug, title}, i} <- Enum.with_index(chapters) do
      {:ok, chapter} = GuideLive.update(%{topic: slug}, socket)
      assert chapter.assigns.title == title
      assert chapter.assigns.previous == if(i > 0, do: Enum.at(chapters, i - 1))
      assert chapter.assigns.next == Enum.at(chapters, i + 1)
      assert String.starts_with?(Router.guide_path(slug), "?page=guide")
    end

    {:ok, fallback} = GuideLive.update(%{topic: "missing"}, socket)
    assert fallback.assigns.topic == "start"
  end

  test "each example can run as a standalone sketch and reproduces the preview" do
    for key <- Examples.keys() do
      {source, preview} = Examples.get(key)
      assert String.starts_with?(source, "import Pipette\n\n")
      {result, _} = Code.eval_string(source, [], file: "#{key}.exs")
      assert rendered(result) == rendered(preview), "Preview differs from code for #{key}"
    end
  end

  # Comparing the sampled frames avoids comparing function identities for animate/3.
  defp rendered(%Pipette.Export{} = file), do: file
  defp rendered(picture), do: Pipette.Asobi.to_reel(picture)

  test "shape calls start pipelines and lists of points pipe into path" do
    {wheel, _} = Examples.get(:wheel)
    {bolt, _} = Examples.get(:bolt)
    assert wheel =~ "circle(4)\n    |> scale(0.3 + t)"
    assert bolt =~ "corners\n|> path(closed: true)"
  end

  test "comparisons accept only their own choices and each changes the drawing" do
    for kind <- [:values, :layout, :path, :seed] do
      options = Examples.options(kind)
      {:ok, socket} = ComparisonComponent.update(%{options: options}, %Socket{})
      assert socket.assigns.selected == hd(Keyword.keys(options))

      images =
        for {key, _} <- options do
          {:noreply, chosen} = ComparisonComponent.handle_event("choose", %{"example" => Atom.to_string(key)}, socket)
          assert chosen.assigns.selected == key
          {_, picture} = Examples.get(key)
          Pipette.to_svg(picture)
        end

      assert length(Enum.uniq(images)) == length(options)
      assert {:noreply, ^socket} = ComparisonComponent.handle_event("choose", %{"example" => "bolt"}, socket)
    end
  end

  test "layout choices keep all 24 dots" do
    for {key, _} <- Examples.options(:layout) do
      {_, dots} = Examples.get(key)
      assert Enum.count(dots) == 24
    end
  end

  test "live inputs stay local and shared sliders rebuild only their own sketch" do
    {:ok, pinwheel} = InputComponent.update(%{name: :pinwheel}, %Socket{})
    assert [%{name: "twist", value: initial}] = pinwheel.assigns.live
    assert initial == 0
    assert pinwheel.assigns.controls == []

    {:ok, points} = InputComponent.update(%{name: :points}, %Socket{})
    assert points.assigns.live == []
    assert [%{name: "points", value: 7}] = points.assigns.controls

    values = %{"points" => 9, "twist" => 0.2}
    {:noreply, changed} = InputComponent.handle_event("adjust", %{"values" => values}, points)
    assert [%{name: "points", value: 9}] = changed.assigns.controls
    assert changed.assigns.source == points.assigns.source
    refute changed.assigns.reel["shapes"] == points.assigns.reel["shapes"]
    assert changed.assigns.reel["values"] == %{"sliders" => ["points"]}

    {{picture, _}, _} = Pipette.Slider.collect(values, fn -> Code.eval_string(points.assigns.source) end)
    assert Pipette.Asobi.to_reel(picture) == changed.assigns.reel
  end

  test "the flower controls keep the petal count within the example's range" do
    {:ok, socket} = FlowerComponent.mount(%Socket{})
    assert socket.assigns.count == 8

    for {event, bound} <- [{"less", 3}, {"more", 24}] do
      updated =
        Enum.reduce(1..30, socket, fn _, current ->
          {:noreply, next} = FlowerComponent.handle_event(event, %{}, current)
          next
        end)

      assert updated.assigns.count == bound
    end
  end
end
