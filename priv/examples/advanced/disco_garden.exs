import Floret

# Tap the preview to start the loop. Each flower listens to one band,
# from bass on the left to treble on the right.
palette = [:hotpink, :gold, :coral, :turquoise, :orchid]
heights = [71, 103, 80, 111, 65]

flowers =
  [bands(:music, 5), palette, heights]
  |> Enum.zip()
  |> Enum.with_index(fn {band, ink, height}, i ->
    stem = rect(3, height) |> colored("#54cb9f") |> move(up: height / 2)
    leaf = petal(30, 13) |> colored("#78efa8") |> rotate(55) |> move(up: 16)

    petals =
      petal(19, 12)
      |> move(up: 7)
      |> repeat(6 + i)
      |> in_fan()
      |> colored(ink)
      |> spin(every: beats(16 + 4 * i))

    center = [colored(circle(8), "#36184d"), colored(circle(4), :lemonchiffon)]

    head =
      [petals, center]
      |> pulse(to: 1.38)
      |> by(band)
      |> move(up: height)

    [stem, leaf, mirror(leaf), head]
    |> sway(by: 5, every: beats(8))
    |> delay(i / 5)
    |> move(64 * (i - 2), 94)
  end)

# High notes light the sky. Each beat sends a ripple through the ground.
stars =
  star(4, 2)
  |> pulse(to: 1.9)
  |> by(music(:high))
  |> repeat(42)
  |> scattered(over: {330, 110}, seed: 12)
  |> move(up: 35)

ripple =
  wave(352, 5, 5)
  |> stroke(:turquoise, width: 2)
  |> bounce(height: 12, every: beats(1))
  |> on_beat(:music)
  |> move(down: 92)

sky =
  rect(352, 198)
  |> colored(["#371258", "#10092f", "#6d2064"], angle: 0)

[sky, stars, flowers, ripple]
|> show(size: {352, 198}, background: "#21103d")
|> play("assets/groove.mp3", volume: 0.5)
