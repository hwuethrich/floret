import Pipette

paper = "#f3ecdc"
indigo = "#1f3a68"

circles =
  for radius <- [20, 15, 10, 5] do
    radius |> circle() |> stroke(indigo, width: 1.6)
  end

crest = group(circles)

# Each row covers the base of the one above it.
waves =
  for row <- 0..16, col <- -4..4 do
    x = col * 40 + rem(row, 2) * 20
    move(crest, x, (row - 8) * 11)
  end

waves
|> shift_color([paper, "#8fb5d6"], every: 4)
|> one_by_one()
|> show(background: paper, size: {200, 112})
