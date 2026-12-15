import Pipette

dots =
  0.04
  |> circle()
  |> repeat(6)
  |> in_ring(radius: 2.5)
  |> colored(:white)

# Exponential growth gives a sense of depth.
tunnel =
  6
  |> polygon(2.5)
  |> outlined(width: 0.012)
  |> repeat(24)
  |> colored([:cyan, :magenta, :gold])
  |> change_each(&group([&1, dots]))
  |> animate(2, fn hex, t ->
    hex
    |> scale(130 ** t)
    |> rotate(60 * t)
    |> opacity(min(1, 0.01 + 3 * t))
  end)
  |> one_by_one()

rays =
  600
  |> line()
  |> outlined(:violet, width: 0.4)
  |> repeat(72)
  |> in_fan()
  |> animate(2, fn ray, t ->
    opacity(ray, 0.08 + 0.9 * t ** 6)
  end)
  |> one_by_one()

[rays, tunnel]
|> glowing(2)
|> show(background: "#04030b", size: {480, 270})
