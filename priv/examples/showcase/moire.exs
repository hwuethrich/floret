import Pipette

# The two sets of rings are identical.
circles =
  for i <- 1..56 do
    (6 * i) |> circle() |> outlined(width: 2.4)
  end

rings = group(circles)

drift =
  rings
  |> pulse(every: 2, to: 1.08)
  |> orbit(radius: 36, every: 2)

[rings, drift]
|> colored(from: :cyan, to: :deeppink, angle: 30)
|> show(background: "#05040c", size: {480, 270})
