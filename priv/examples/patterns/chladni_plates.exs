import Floret

# Sand on a vibrating plate gathers where two waves cancel.
# Try 3, 5 and 11. Swap 2 for a different second frequency.
mode = value(slider(:mode, 3..12, default: 7))

# Both axes use the same waves. Calculate each pair of cosines once.
axis =
  for i <- 0..89 do
    t = :math.pi() * (i + 0.5) / 90
    {i, :math.cos(mode * t), :math.cos(2 * t)}
  end

gold = circle(0.55) |> colored(:gold)
ivory = circle(0.7) |> colored(:lemonchiffon)

# Sample one corner, then unfold it twice.
sand =
  for {i, a, b} <- axis, {j, c, d} <- axis, abs(a * d - b * c) < 0.15 do
    grain = if a * d > b * c, do: gold, else: ivory
    x = i + noise(i, j)
    y = j + noise(j, i)
    move(grain, x, y)
  end

half = group([sand, mirror(sand)])

[half, flip(half)]
|> show(size: {190, 190}, background: "#10242b")
