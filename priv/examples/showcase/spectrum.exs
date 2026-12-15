import Pipette

# Two rolling waves over a faster local beat.
# Each delay also shifts the pulses inside it.
bars =
  for i <- 0..239 do
    t = i / 240
    hue = 250 + 75 * :math.cos(2 * :math.pi() * t)
    beat = 4 / (1 + rem(i, 4))

    0.9
    |> rect(4)
    |> colored(hsl(hue, 95, 66))
    |> move(up: 2)
    |> pulse(height: 3, every: beat)
    |> delay(beat * i * 0.37)
    |> pulse(height: 3, every: 4)
    |> delay(4 * 7 * t)
    |> pulse(height: 3, every: 4)
    |> delay(4 * 5 * (1 - t))
    |> move(up: 56)
  end

fan = in_fan(bars)

[
  fan |> scale(2.4) |> opacity(0.25),
  fan |> scale(-0.7) |> opacity(0.3),
  fan,
  53 |> ring(0.3) |> colored(:cyan)
]
|> glowing(1.5)
|> show(background: "#05060c", size: {480, 270})
