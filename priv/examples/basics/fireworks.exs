import Pipette

spark = 15 |> petal(1.8) |> move(up: 28)

burst =
  group([
    spark |> repeat(26) |> in_fan(),
    spark |> repeat(13) |> in_fan() |> scale(0.5)
  ])

burst
|> repeat(6)
|> scattered(over: {290, 130}, seed: 5)
|> colored([:gold, :deeppink, :cyan, :orange, :violet])
|> animate(3, fn shape, t ->
  shape
  |> scale(0.05 + t ** 0.35)
  |> opacity(1 - t ** 4)
end)
|> one_by_one()
|> trail(4)
|> glowing(3)
|> show(background: "#070812", size: {360, 200})
