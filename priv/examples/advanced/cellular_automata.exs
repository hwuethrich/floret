import Floret

# Try rules 30, 90, 110 and 150. One cell starts the entire pattern.
import Bitwise
rule = value(slider(:rule, 0..255, default: 90))

# Each neighborhood is a three-bit number. Its bit in the rule
# tells us whether the center cell will be alive in the next row.
next = fn row ->
  [0 | row ++ [0]]
  |> Enum.chunk_every(3, 1, :discard)
  |> Enum.map(fn [left, center, right] ->
    index = 4 * left + 2 * center + right
    band(rule >>> index, 1)
  end)
end

zeros = List.duplicate(0, 32)
first = zeros ++ [1] ++ zeros

first
|> Stream.iterate(next)
|> Stream.take(33)
|> Enum.with_index(fn row, y ->
  ink = hsl(40 - 2 * y, 94, 65)

  for cell <- row do
    if cell == 1, do: colored(square(4), ink), else: space(4)
  end
end)
|> List.flatten()
|> in_grid(columns: 65, gap: 0.4)
|> show(margin: 9, background: "#2f1642")
