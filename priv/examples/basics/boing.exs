import Floret

# Try your name. Each letter gets a turn.
"BOING!"
|> String.graphemes()
|> Enum.map(&text(&1, size: 32, font: "monospace"))
|> in_row(gap: 1)
|> colored([:gold, :coral, :hotpink, :turquoise])
|> bounce(height: 24, every: 1.6)
|> one_by_one()
|> show(margin: 10, background: "#31134e")
