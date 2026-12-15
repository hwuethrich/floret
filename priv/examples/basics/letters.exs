import Pipette

"Pipette"
|> String.graphemes()
|> to_art(gap: 1, size: 26)
|> colored(from: :gold, to: :hotpink)
|> sway(by: 10, every: 4)
