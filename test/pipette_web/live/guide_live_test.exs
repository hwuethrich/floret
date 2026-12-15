defmodule PipetteWeb.GuideLiveTest do
  use ExUnit.Case, async: true

  alias Phoenix.LiveView.Socket
  alias PipetteWeb.AppLive
  alias PipetteWeb.GuideLive
  alias PipetteWeb.GuideLive.Examples
  alias PipetteWeb.GuideLive.FlowerComponent
  alias PipetteWeb.Router

  test "a direct guide link loads only the guide and navigation preserves visited views" do
    {:ok, socket} = AppLive.mount(%{}, %{}, %Socket{})
    path = Router.guide_path("motion")
    params = URI.decode_query(URI.parse(path).query)
    {:noreply, guide} = AppLive.handle_params(params, path, socket)
    assert guide.assigns.page == :guide
    assert guide.assigns.topic == "motion"
    assert guide.assigns.visited == MapSet.new([:guide])

    {:noreply, editor} = AppLive.handle_params(%{}, "/", guide)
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
      assert {^preview, _} = Code.eval_string(source, [], file: "#{key}.exs")
    end
  end

  test "layout choices keep all 24 dots and only accept known keys" do
    {:ok, socket} = GuideLive.mount(%{}, %{}, %Socket{})
    assert socket.assigns.arrangement == :grid

    for {key, _} <- Examples.layouts() do
      {:noreply, chosen} = GuideLive.handle_event("arrange", %{"layout" => Atom.to_string(key)}, socket)
      assert chosen.assigns.arrangement == key
      {_, dots} = Examples.get(key)
      assert length(Pipette.parts(dots)) == 24
    end

    assert {:noreply, ^socket} = GuideLive.handle_event("arrange", %{"layout" => "missing"}, socket)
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
