import Pipette

# The inner stars twist farther than the rim.
inner_stars =
  for i <- 1..1100 do
    lightness = 80 - i * 0.02

    (1.9 - i * 0.001)
    |> circle()
    |> colored(hsl(50 - i * 0.12, 95, lightness))
  end

disc =
  inner_stars
  |> in_spiral(spacing: 7.2)
  |> change_each(fn star, t ->
    star
    |> rotate(200 * (1 - t))
    |> sway(by: 140 * (1 - t), every: 8)
  end)
  |> spin(every: 8)

stars =
  0.6
  |> circle()
  |> repeat(500)
  |> in_spiral(spacing: 11)
  |> fade(to: 0, every: 2)
  |> one_by_one(gap: 0.37)

show([stars, disc], background: "#05060c", size: {480, 270})
