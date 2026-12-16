import Floret

# Tap a pad, or click the preview and play A S D F.
pads = [
  {"a", :kick, :coral},
  {"s", :snare, :gold},
  {"d", :hat, :turquoise},
  {"f", :clap, :orchid}
]

for {key, sound, ink} <- pads do
  letter = text(String.upcase(key), size: 16, font: "monospace")

  pad =
    [colored(circle(20), ink), colored(letter, "#161031")]
    |> pulse(to: 0.78, every: 0.2)
    |> when_clicked()
    |> sounding(sound)

  rim =
    ring(22, 1)
    |> colored(ink)
    |> pulse(to: 1.15, every: 0.2)
    |> when_pressed(key)
    |> sounding(sound)

  label = text(sound, size: 8) |> move(down: 33)
  group([pad, rim, label])
end
|> in_row(gap: 3)
|> show(margin: 9, background: "#161031")
