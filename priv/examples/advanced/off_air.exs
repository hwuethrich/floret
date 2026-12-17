import Floret

# Tune the picture with the sliders. Press P to lose resolution.
bars =
  rect(24, 80)
  |> repeat(7)
  |> in_row()
  |> colored([:white, :yellow, :cyan, :lime, :magenta, :red, :blue])

greys =
  for i <- 0..6 do
    shade = 40 * i
    rect(24, 14) |> colored(rgb(shade, shade, shade))
  end

signal = in_column([bars, in_row(greys)])
label = text("OFF AIR", size: 14, font: "monospace")
badge = group([colored(rect(82, 22), :black), label])
scan = line(168) |> stroke(:white) |> move(up: 46) |> drift(down: 92, every: 6)

[signal, opacity(scan, 0.6), badge]
|> show(
  size: {192, 112},
  crt: 0.65,
  glitch: slider(:glitch, 0..1, step: 0.1, default: 0.2),
  chromatic: slider(:fringe, 0..1, step: 0.1, default: 0.3),
  feedback: slider(:echo),
  pixelated: toggle("p")
)
