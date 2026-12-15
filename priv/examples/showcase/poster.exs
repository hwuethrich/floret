import Pipette

# Fit whole phrases around each circle.
phrase = "ELIXIR • PIPETTE • あそび • "

rings = [
  {62, 5},
  {80, 11},
  {100, 4},
  {120, 15},
  {144, 5},
  {168, 19},
  {198, 6},
  {232, 22}
]

bands =
  Enum.with_index(rings, fn {r, size}, i ->
    n = round(6 * r / size / String.length(phrase))
    line = String.duplicate(phrase, max(1, n))
    font_size = 6 * r / String.length(line)
    ink = if rem(i, 2) == 0, do: :cyan, else: :deeppink

    line
    |> String.graphemes()
    |> Enum.map(&text(&1, size: font_size))
    |> in_ring(radius: r, facing_out: true)
    |> colored(ink)
    |> fade(to: 0.1, every: 4 / (1 + rem(i, 3)))
    |> one_by_one()
  end)

lines = for i <- 1..9, do: ring(50 + i * 21.5, 0.25)
word = text("あそび", size: 30) |> glowing(3)

[opacity(lines, 0.3), glowing(bands, 1), word]
|> show(background: "#05060c", size: {480, 270})
