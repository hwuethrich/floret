import Pipette

# Offset each fold by a twelfth of a cycle.
fold = fn ellipse, count, angle ->
  ellipse
  |> repeat(count)
  |> in_fan()
  |> sway(by: angle, every: 4)
  |> one_by_one(gap: 4 / 12)
end

veil =
  ellipse(235, 75)
  |> outlined(width: 0.55)
  |> fold.(72, 12)
  |> colored([:cyan, :blueviolet], around: true)

bloom =
  ellipse(65, 17)
  |> move(right: 62)
  |> outlined(width: 0.6)
  |> fold.(60, -20)
  |> colored([:white, :deeppink], around: true)

[veil, bloom]
|> show(background: "#05060c", size: {480, 270})
