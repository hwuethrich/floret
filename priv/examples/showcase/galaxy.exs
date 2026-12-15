import Pipette

# The inner stars twist farther than the rim.
count = 1100

inner_stars =
  for i <- 1..count do
    lightness = 80 - i * 0.02

    circle(1.9 - i * 0.001)
    |> colored(hsl(50 - i * 0.12, 95, lightness))
  end

disc =
  inner_stars
  |> in_spiral(spacing: 7.2)
  |> Enum.with_index(fn star, i ->
    t = i / count

    star
    |> rotate(200 * (1 - t))
    |> sway(by: 140 * (1 - t), every: 8)
  end)
  |> group()
  |> spin(every: 8)

stars =
  circle(0.6)
  |> repeat(500)
  |> in_spiral(spacing: 11)
  |> fade(to: 0, every: 2)
  |> one_by_one(gap: 0.37)

show([stars, disc], background: "#05060c", size: {480, 270})
