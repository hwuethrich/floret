defmodule Floret.CompositionTest do
  use ExUnit.Case, async: true

  import Floret

  alias Floret.Asobi
  alias Floret.Geometry

  defmodule Sample do
    @moduledoc false
    defstruct [:height]
  end

  defimpl Floret.Drawable, for: Sample do
    def draw(%{height: height}), do: Floret.rect(2, height)
  end

  defp reel(pic), do: Asobi.to_reel(pic)
  defp centers(pic), do: Enum.map(pic, &Geometry.center(bounds(&1)))

  test "droplets scale from their center and support a radial highlight with explicit stops" do
    assert bounds(droplet(86)) == {-28, -43, 56, 86}
    assert height(droplet()) == 20
    assert_raise ArgumentError, fn -> droplet(-1) end

    pic = colored(droplet(43), [:white, :red, :blue], around: {-5, 3, 22})
    assert width(pic) == 28
    assert [["radial", -5, 3, 22, stops]] = reel(pic)["gradients"]
    assert length(stops) == 3
    svg = to_svg(pic)
    assert svg =~ ~s(cx="-5" cy="3" r="22")
    assert svg =~ ~s|offset="0.5" stop-color="rgba(255,0,0,1)"|
    assert_raise ArgumentError, fn -> colored(pic, [:red, :blue], around: {0, 0, 0}) end
    assert_raise ArgumentError, fn -> colored(pic, List.duplicate(:red, 17), around: true) end
  end

  test "a list of numbers is a centered visual row with four units of space" do
    pic = draw([1, 2, 3])
    assert width(pic) == 20
    assert centers(pic) == [{-9.0, 0.0}, {-2.0, 0.0}, {7.0, 0.0}]
    assert reel(pic)["shapes"] == [["circle", 1], ["circle", 2], ["circle", 3]]
    assert pic == draw(1..3)
    assert pic == draw(Stream.map(1..3, & &1))
    assert draw(pic) == pic
  end

  test "layout bounds also apply to streams and nested lists" do
    assert_raise ArgumentError, ~r/10,000/, fn -> draw(Stream.cycle([1])) end
    assert_raise ArgumentError, ~r/10,000/, fn -> draw([List.duplicate(1, 10_001)]) end
  end

  test "layouts accept data and empty collections" do
    assert in_row([1, 2]) == in_row([circle(1), circle(2)])
    assert in_column(1..2) == in_column([circle(1), circle(2)])
    assert in_ring([]) == nothing()
    assert in_fan([]) == nothing()
  end

  test "draw uses the protocol for scalars and items inside a collection" do
    assert reel(draw([0, nil, []]))["scene"] == ["group", []]
    assert_raise ArgumentError, fn -> draw(-5) end
    assert draw(:hello) == draw("hello")
    assert draw(2.5) == circle(2.5)
    assert draw(%Sample{height: 7}) == rect(2, 7)
    assert draw([%Sample{height: 7}, 2]) == in_row([rect(2, 7), circle(2)], gap: 4)
    assert Enum.map(1..2, &draw/1) == [circle(1), circle(2)]
    assert_raise Protocol.UndefinedError, fn -> draw({1, 2}) end
  end

  test "a struct with its own drawing works anywhere a picture does, but plain data needs draw" do
    sample = %Sample{height: 7}
    assert move(sample, 3, 0) == move(rect(2, 7), 3, 0)
    assert colored([sample, circle(1)], :red) == colored(group([rect(2, 7), circle(1)]), :red)
    assert repeat(sample, 2) == [rect(2, 7), rect(2, 7)]
    assert reel(spin(sample, every: 2)) == reel(spin(rect(2, 7), every: 2))

    assert_raise ArgumentError, ~r/Use draw\(value\)/, fn -> move(5, 1, 1) end
    assert_raise ArgumentError, ~r/Use draw\(value\)/, fn -> colored(:red, :blue) end
    assert_raise ArgumentError, ~r/Implement Floret.Drawable for URI/, fn -> move(URI.parse("x"), 1, 1) end
  end

  test "nested lists compose rows and map keys are ordered" do
    assert draw([[1, 2], [4, 2]]) == in_row([draw([1, 2]), draw([4, 2])], gap: 4)

    assert [
             ["text", "a", _, _, _, _, _],
             ["circle", 2],
             ["text", "b", _, _, _, _, _],
             ["circle", 1]
           ] =
             reel(draw(%{b: 1, a: 2}))["shapes"]
  end

  test "comprehensions, rows, columns, grids and anchored transforms" do
    bars = for i <- 1..3, do: rect(3, i * 4)
    row = in_row(bars, align: :bottom, gap: 1)
    assert width(row) == 11

    for pic <- row do
      {_, y, _, h} = bounds(pic)
      assert y + h == 6
    end

    assert height(in_column(bars, gap: 2)) == 28
    assert centers(in_grid(bars, columns: 2, gap: 1)) == [{-2.0, -6.5}, {2.0, -6.5}, {-2.0, 6.5}]
    assert bounds(scale(square(10), height: 2, from: :bottom)) == {-5.0, -15.0, 10, 20}
    assert move(circle(), up: 8, left: 2) == move(circle(), -2, -8)
    assert [1, 2, 3, 4] |> in_ring(radius: 20) |> centers() |> hd() == {0.0, -20.0}
    assert_raise ArgumentError, ~r/alignment/, fn -> in_row(bars, align: :left) end
  end

  test "layout and noise use explicit seeds, and noise can close a loop" do
    pics = repeat(petal(), 12)
    assert scattered(pics, seed: 3) == scattered(pics, seed: 3)
    refute scattered(pics, seed: 4) == scattered(pics, seed: 3)
    assert noise(0.1, loop: 0) == noise(0.1, loop: 1)
    assert_in_delta noise(0.1, seed: 3), noise(0.10001, seed: 3), 0.001
    assert Enum.count(in_spiral(pics)) == 12
  end

  test "palettes preserve explicit fills and intern geometry without sharing state" do
    data = group([colored(circle(), :red), circle(), circle()])
    assert reel(colored(data, :gold))["colors"] == [[255, 0, 0, 1], [255, 215, 0, 1]]
    assert reel(colored(data, :blue, all: true))["colors"] == [[0, 0, 255, 1]]
    assert reel(data)["shapes"] == [["circle", 10]]
    assert hsl(120, 100, 50) == rgb(0, 255, 0)
    assert circle() |> colored("#0000ff80") |> reel() |> Access.get("colors") == [[0, 0, 255, 128 / 255]]
  end

  test "the layout can be picked apart and reassembled without reflow" do
    pic = circle() |> repeat(8) |> in_grid(columns: 4)
    subset = pic |> Enum.take_every(2) |> group()
    assert centers(subset) == Enum.take_every(centers(pic), 2)
    assert pic |> spin() |> Enum.take(3) |> group() |> Enum.count() == 3
    assert Enum.map(draw([1, 2, 3]), &width/1) == [2, 4, 6]
  end

  test "layers, delays and scenes treat lists and streams of pictures the same" do
    pictures = [circle(4), square(3)]
    stream = Stream.map(pictures, & &1)
    assert group(stream) == group(pictures)
    assert show(stream) == show(group(pictures))
    assert at(stream, 0) == at(pictures, 0)
    assert stream |> animate(fn pic, _ -> pic end) |> at(0) == group(pictures)
    assert delay(stream, 1) == delay(group(pictures), 1)
    assert delay(pictures, 0) == group(pictures)
    assert show([]) == show(nothing())
    assert_raise ArgumentError, ~r/10,000/, fn -> show(Stream.cycle(pictures)) end

    for data <- [1, [1, 2], [circle(), 1], [1, circle()]] do
      assert_raise ArgumentError, ~r/draw/, fn -> show(data) end
    end
  end

  test "repeat accepts computed counts of zero and one" do
    assert repeat(circle(), 0) == []
    assert repeat(circle(), 1) == [circle()]
    assert circle() |> repeat(0) |> in_grid() == nothing()
    assert circle() |> repeat(1) |> in_fan() |> Enum.count() == 1
  end

  test "composite layers keep their overlaps and bounds when enumerated" do
    pair = group([circle(4), move(circle(3), right: 2)])
    assert Enum.count(pair) == 2

    for layer <- [
          opacity(pair),
          outlined(pair, width: 4),
          glowing(pair),
          blurred(pair),
          colored(pair, from: :red, to: :blue),
          blended(pair)
        ] do
      assert Enum.to_list(layer) == [layer]
      assert bounds(group(Enum.to_list(layer))) == bounds(layer)
    end
  end

  test "keyword options compose without being silently dropped" do
    assert shift_color(circle(), [from: :red, to: :blue], every: 7) ==
             shift_color(circle(), [:red, :blue], every: 7)

    assert stroke(circle(), [width: 1], width: 3) == stroke(circle(), width: 3)
    assert_raise ArgumentError, fn -> shift_color(circle(), []) end
    assert_raise ArgumentError, fn -> show(circle(), on: :red) end
    assert_raise ArgumentError, fn -> show(circle(), paper: {10, 20}) end
    assert_raise ArgumentError, ~r/size:/, fn -> show(circle(), size: [10, 20]) end
  end

  test "Enum.with_index transforms placed parts in layout order" do
    row = in_row([1, 2, 3])

    stairs =
      row
      |> Enum.with_index(fn disc, i -> move(disc, up: i * 2) end)
      |> group()

    assert centers(stairs) == [{-5, 0}, {-2, -2}, {3, -4}]
    assert centers(row) == [{-5, 0}, {-2, 0}, {3, 0}]
  end

  test "sampled transforms share a frame table and keep their payload outside the frames" do
    motion =
      [2, 3, 4]
      |> draw()
      |> animate([every: 2, fps: 4], fn pic, t -> rotate(pic, t * 360) end)
      |> one_by_one()

    assert [frames] = reel(motion)["frames"]
    assert length(frames) == 8
    assert [["place", _, ["hole"]]] = hd(frames)
    assert Enum.count(motion) == 3
    refute Map.has_key?(reel(at(motion, 0.2)), "frames")
    assert beats(4, bpm: 90) == 8 / 3
  end

  test "repeated lights share direct draws and multiply the opacity of their ink" do
    light = animate(circle(3), [every: 1, fps: 4], fn dot, t -> opacity(dot, 1 - t) end)
    wall = light |> repeat(5) |> in_grid(columns: 5) |> colored(rgb(10, 20, 30, 0.5)) |> reel()
    assert [frames] = wall["frames"]

    alphas =
      Enum.map(frames, fn [["draw", 0, look]] ->
        fill = Enum.at(wall["looks"], look)["fill"]
        [10, 20, 30, alpha] = Enum.at(wall["colors"], fill)
        alpha
      end)

    assert alphas == [0.5, 0.375, 0.25, 0.125]
  end

  test "shared samples respect different colors and fully hidden frames" do
    light = animate(circle(), [every: 1, fps: 2], fn dot, t -> opacity(dot, t) end)
    wall = light |> repeat(2) |> colored([:red, :blue]) |> reel()
    assert [[[], [["draw", 0, 0]]], [[], [["draw", 0, 1]]]] = wall["frames"]
    assert wall["colors"] == [[255, 0, 0, 0.5], [0, 0, 255, 0.5]]
  end

  test "groups and shapes with strokes keep a single compositing layer" do
    for picture <- [group([circle(), circle()]), stroke(circle(), :red)] do
      motion = animate(picture, [every: 1, fps: 2], fn p, t -> opacity(p, 1 - t) end)
      assert [[[["hole"]], [["look", %{"alpha" => 0.5}, ["hole"]]]]] = reel(motion)["frames"]
    end
  end

  test "a moving glyph fades its ink with the original timing and input range" do
    data =
      "あ"
      |> text()
      |> colored(rgb(5, 6, 7, 0.5))
      |> rotate(40)
      |> fade(every: 3, from: 0.5, to: 0.25, ease: :linear)
      |> by(mouse(:x))
      |> reel()

    assert ["react", _, ["word", word, ["place", _, ["draw", 0, 0]], _]] = data["scene"]
    assert %{"is" => "shift_color", "every" => 3, "ease" => "linear", "peak" => 1.5} = word
    assert data["looks"] == [%{"fill_shift" => true}]
    assert data["colors"] == [[5, 6, 7, 0.25], [5, 6, 7, 0.125]]

    locked = "A" |> text() |> colored(:red) |> fade() |> colored(:blue, all: true) |> reel()
    assert locked["colors"] == [[0, 0, 255, 1], [0, 0, 255, 0.2]]
  end

  test "fades keep layers for text runs, emoji, strokes and animated ink" do
    for pic <- [text("AV"), text("🪁"), stroke(text("A")), group([text("A"), text("B")])] do
      assert ["word", %{"is" => "fade"}, _, _] = reel(fade(pic))["scene"]
    end

    animated = "A" |> text() |> fade() |> shift_color([:red, :blue]) |> reel()
    assert ["word", _, ["word", %{"is" => "fade"}, _, _], _] = animated["scene"]
  end

  test "many colors can still share one opacity track within the renderer's frame limit" do
    light = animate(circle(), [every: 100, fps: 25], fn dot, t -> opacity(dot, 1 - t) end)
    wall = light |> repeat(3) |> colored([:red, :green, :blue]) |> reel()
    assert [frames] = wall["frames"]
    assert length(frames) == 2500
    assert [["hole"]] = hd(frames)
  end

  test "snapshots sample functions and motions, including nested effects" do
    pic = animate(1, fn t -> circle(1 + t) end)
    assert reel(at(pic, 0.5))["shapes"] == [["circle", 1.5]]
    assert reel(at(pic, 1)) == reel(at(pic, 0))
    assert 10 |> square() |> pulse(to: 3) |> at(0.5) |> width() == 30
    assert 5 |> rect(10) |> pulse(height: 3, from: :bottom) |> at(0.5) |> height() == 30
    assert [_, _, ["draw", 0, 0]] = star() |> spin() |> at(1) |> reel() |> Map.fetch!("scene")
    assert circle() |> shift_color([:red, :blue]) |> at(2) |> reel() |> Access.get("colors") == [[0, 0, 255, 1.0]]
  end

  test "a signal can drive motion and screen effects at once" do
    power = mouse(:y)

    pic =
      circle()
      |> pulse(to: 2)
      |> by(power)
      |> show(crt: power, glitch: slider(:glitch, 0..1, step: 0.1, default: 0.3), size: {360, 200}, background: :black)

    data = reel(pic)
    assert data["view"] == [-180, -100, 360, 200]
    assert data["background"] == [0, 0, 0, 1]
    refute Map.has_key?(data, "values")
    assert ["react", %{"turn" => "value"}, ["word", %{"peak" => 0.5}, _, _]] = data["scene"]
    assert data["screen"] == %{"crt" => %{"turn" => "value", "from" => "mouse_y"}, "glitch" => 0.3}
  end

  test "input constructors work for both motion and screen effects" do
    for {signal, expected} <- [
          {mouse(:x), %{"from" => "mouse_x"}},
          {mouse(:y), %{"from" => "mouse_y"}},
          {key("x"), %{"key" => "x"}},
          {toggle(:space), %{"key" => "space", "toggle" => true}},
          {mic(), %{"from" => "mic"}},
          {mic(:low), %{"from" => "mic", "what" => "low"}},
          {music(), %{"from" => "music"}},
          {music(:pitch), %{"from" => "music", "what" => "pitch"}},
          {beat(), %{"beat" => "mic"}},
          {beat(:music), %{"beat" => "music"}}
        ] do
      data = circle() |> pulse() |> by(signal) |> show(crt: signal) |> reel()
      expected = Map.put(expected, "turn", "value")
      assert ["react", ^expected, _] = data["scene"]
      assert data["screen"]["crt"] == expected
    end

    assert_raise ArgumentError, fn -> mouse(:z) end
    assert_raise ArgumentError, fn -> key("") end
    assert_raise ArgumentError, fn -> mic(:noise) end
    assert_raise ArgumentError, fn -> bands(:music, 65) end
    assert_raise ArgumentError, fn -> by(spin(circle()), :mouse_x) end
    assert_raise ArgumentError, fn -> show(circle(), crt: :mouse_y) end
  end

  test "music bands, beat triggers and keyboard switches produce declarative signals" do
    bars = for signal <- bands(:music, 8), do: by(pulse(rect()), signal)
    song = bars |> in_row() |> play("assets/song.wav", volume: 0.4) |> reel()
    assert song["values"] == %{"bands" => 8}
    assert song["song"]["volume"] == 0.4
    key = heart() |> bounce() |> when_pressed("a", toggle: true) |> sounding(64) |> reel()
    assert key["values"] == %{"toggles" => ["a"]}
    assert ["react", %{"note" => 64}, _] = key["scene"]

    assert ["react", %{"turn" => "beat", "from" => "mic"}, _] =
             reel(on_beat(spin(star())))["scene"]
  end

  test "SVG escapes text and HTML escapes closing script tags" do
    pic = "</script><script>alert(0)</script>" |> text() |> colored(from: :red, to: :gold)
    assert to_svg(pic) =~ "&lt;/script&gt;"
    refute to_html(pic) =~ "</script><script>alert(0)"
    assert %Floret.Export{name: "art.svg", mime: "image/svg+xml"} = save(pic, "art.svg")
    assert_raise ArgumentError, fn -> save(pic, "x.txt") end
  end
end
