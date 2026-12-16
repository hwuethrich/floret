import Floret

# Try replacing heart(72) with droplet(72).
petals =
  heart(72)
  |> move(up: 48)
  |> repeat(8)
  |> in_fan()
  |> colored([:coral, :mediumvioletred], angle: 22)

center = colored(circle(25), :gold)

[petals, center]
|> spin(every: 12)
|> show(background: "#fff8eb", size: {216, 216})
