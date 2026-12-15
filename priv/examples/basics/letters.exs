import Pipette

"Pipette"
|> String.graphemes()
|> Enum.map(&text(&1, size: 26))
|> in_row(gap: 1)
|> colored(from: :gold, to: :hotpink)
|> sway(by: 10, every: 4)
