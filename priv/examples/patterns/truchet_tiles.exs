import Floret

# Two quarter circles meet their neighbors at the edges.
# Change the seed to lay a new floor.
seed = value(slider(:seed, 1..50, default: 8))

corner =
  arc(10, from: 90, to: 180)
  |> stroke("#fbe2a2", width: 3)
  |> move(-10, -10)

tile = group([corner, rotate(corner, 180)])

for i <- 1..96 do
  if noise(i, seed: seed) < 0.5, do: tile, else: rotate(tile, 90)
end
|> in_grid(columns: 12, gap: -3)
|> show(size: {240, 160}, background: "#125450")
|> save("tiles.svg")
