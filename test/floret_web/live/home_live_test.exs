defmodule FloretWeb.HomeLiveTest do
  use ExUnit.Case, async: true

  alias Floret.Asobi
  alias FloretWeb.AppLive
  alias FloretWeb.Gallery
  alias FloretWeb.HomeLive
  alias FloretWeb.HomeLive.Sketch
  alias FloretWeb.Playground.Examples
  alias FloretWeb.PlaygroundLive
  alias FloretWeb.Router
  alias Phoenix.LiveView.Socket

  test "the root opens the interactive sketches without starting an editor" do
    {:ok, socket} = AppLive.mount(%{}, %{}, %Socket{})
    {:noreply, home} = AppLive.handle_params(%{}, "/", socket)
    assert home.assigns.route.page == :home
    assert home.assigns.visited == MapSet.new([:home])
  end

  test "each gallery link opens the corresponding bundled sketch" do
    {:ok, app} = AppLive.mount(%{}, %{}, %Socket{})
    {:ok, editor} = PlaygroundLive.mount(%{}, %{}, %Socket{})

    assert Enum.map(Gallery.sketches(), & &1.id) == ~w(alpine_dusk paper_butterfly disco_garden)

    for sketch <- Gallery.sketches() do
      path = Router.example_path(sketch.id)
      assert path == "playground?load=example:#{sketch.id}"
      params = URI.decode_query(URI.parse(path).query)
      {:noreply, page} = AppLive.handle_params(params, path, app)
      assert page.assigns.route.page == :playground
      {:ok, opened} = PlaygroundLive.update(page.assigns.route, editor)
      scene = Floret.Script.eval(opened.assigns.document.source)
      assert JSON.decode!(sketch.reel) == Asobi.to_reel(%{scene | song: nil})
      if sketch.id == "disco_garden", do: assert(scene.song["src"] == "assets/groove.mp3")
    end
  end

  test "the garden uses the playground flowers on a transparent sheet" do
    %{reel: reel, count: count} = Gallery.garden()
    scene = Floret.Script.eval(Gallery.source("garden"))
    assert count == 5
    assert count == Enum.count(scene.picture)
    assert JSON.decode!(reel) == Asobi.to_reel(%{scene | background: Floret.Color.parse(:transparent)})
  end

  test "the example download contains standalone sources and attribution" do
    "data:application/zip;base64," <> archive = Gallery.archive()
    {:ok, files} = :zip.unzip(Base.decode64!(archive), [:memory])
    contents = Map.new(files)
    assert contents[~c"ASOBI-LICENSE"] =~ "Hayato1031"
    assert String.trim_trailing(contents[~c"home/flower.exs"]) == Sketch.flower().source
    assert String.trim_trailing(contents[~c"home/garden.exs"]) == Gallery.source("garden")
    assert String.trim_trailing(contents[~c"home/list.exs"]) == Sketch.numbers().source

    for group <- Examples.groups(), example <- group.examples do
      assert contents[~c"#{group.id}/#{example.id}.exs"] == example.source <> "\n"
    end
  end

  test "unknown sketches cannot run through a gallery link" do
    {:ok, editor} = PlaygroundLive.mount(%{}, %{}, %Socket{})

    for id <- ["circle(42)", "unknown", "../gallery", nil] do
      assert is_nil(Gallery.source(id))
      {:ok, opened} = PlaygroundLive.update(%{page: :playground, params: %{"load" => "example:#{id}"}}, editor)
      assert opened.assigns.document.source == editor.assigns.document.source
    end
  end

  test "the logo is the opening sketch and the code tracks each control" do
    {:ok, home} = HomeLive.mount(%{}, %{}, %Socket{})
    flower = home.assigns.flower
    reel = Asobi.to_reel(flower.scene)
    assert File.read!("assets/images/mark.svg") == Floret.to_svg(flower.scene)
    assert [["linear" | _]] = reel["gradients"]
    assert ["word", %{"every" => 12}, ["group", [["group", petals], _center]], _] = reel["scene"]
    assert length(petals) == 8
    assert flower.source =~ "heart(72)"
    assert flower.source =~ "colored(circle(25), :gold)"
    assert flower.source =~ "[:coral, :mediumvioletred]"
    assert_round_trip(flower)

    for {index, value} <- [{0, 0}, {0, 2}, {0, 3}, {1, 20}, {2, 75}, {3, 24}, {4, 1}, {5, 3}] do
      event = %{"demo" => "flower", "index" => index, "value" => value}
      {:noreply, changed} = HomeLive.handle_event("change", event, home)
      assert Enum.at(changed.assigns.flower.values, index) == value
      assert changed.assigns.numbers == home.assigns.numbers
      assert_round_trip(changed.assigns.flower)
    end
  end

  test "the same list can be drawn in three ways and resized between two and eight items" do
    numbers = Sketch.numbers()
    assert numbers.source =~ "|> draw()"
    shuffled = Sketch.rearrange(numbers, "shuffle")
    assert Enum.sort(shuffled.values) == Enum.sort(numbers.values)
    short = Enum.reduce(1..8, shuffled, fn _, sketch -> Sketch.rearrange(sketch, "remove") end)
    assert length(tl(short.values)) == 2
    long = Enum.reduce(1..8, short, fn _, sketch -> Sketch.rearrange(sketch, "add") end)
    assert length(tl(long.values)) == 8

    for list <- [numbers, short, long], mode <- 0..2 do
      sketch = list |> Sketch.change(0, mode) |> Sketch.change(1, 16)
      assert [^mode, 16 | _] = sketch.values
      assert_round_trip(sketch)
    end
  end

  test "links and controls accept only bounded choices" do
    for {demo, values} <- [
          {"flower", "0,86,51,6,12,0;exit()"},
          {"flower", "0,86,51,9999,12,0"},
          {"flower", "0,86,51,6,12,-1"},
          {"numbers", "0,14,nil"},
          {"numbers", "1,4,3,2,1,1,1,1,1,1"},
          {"numbers", "0,1,10000"},
          {"unknown", "0,4,3"}
        ] do
      assert is_nil(Sketch.source(demo, values))
    end

    flower = Sketch.flower()
    assert Sketch.change(flower, 1, 0) == flower
    assert Sketch.change(flower, -1, 2) == flower
    assert Sketch.change(flower, 0, "File.read!") == flower
  end

  defp assert_round_trip(sketch) do
    path = Router.demo_path(sketch)
    assert path == "playground?load=#{sketch.name}:#{Enum.join(sketch.values, ",")}"
    params = URI.decode_query(URI.parse(path).query)
    {:ok, app} = AppLive.mount(%{}, %{}, %Socket{})
    {:noreply, page} = AppLive.handle_params(params, path, app)
    {:ok, editor} = PlaygroundLive.mount(%{}, %{}, %Socket{})
    {:ok, opened} = PlaygroundLive.update(page.assigns.route, editor)
    assert opened.assigns.document.source == sketch.source
    assert Floret.Script.eval(sketch.source) == sketch.scene.picture
  end
end
