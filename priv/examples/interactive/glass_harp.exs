import Floret

# Tap a bead to start, then sweep across the strings.
# These notes form two octaves of a pentatonic scale.
notes = [60, 62, 64, 67, 69, 72, 74, 76, 79, 81, 84]

for note <- notes do
  ink = hsl(180 + 6 * (note - 60), 90, 72)
  length = 150 - 4 * (note - 60)

  string =
    rect(12, length)
    |> colored([ink, "#161038"], angle: 0)
    |> pulse(width: 1.35, every: 0.5)
    |> while_hovered()
    |> sounding(note)

  bead =
    circle(8)
    |> colored([:white, ink, "#4f358f"], around: {-2, -3, 11})
    |> bounce(height: 6, every: 0.38)
    |> when_clicked()
    |> sounding(note)

  [bead, string] |> in_column(gap: 2)
end
|> in_row(gap: 4, align: :bottom)
|> show(margin: 12, background: "#100d29")
