import Floret

# Tap the preview to enable the mic. Hum low, then whistle high.
# Volume opens the mouth. Pitch changes the fur.
fur =
  star(22, 60, inner: 52)
  |> shift_color([:coral, :gold, :turquoise, :orchid])
  |> by(mic(:pitch))

eye = group([circle(11), colored(circle(6), "#321837"), move(circle(2), -2, -2)])
eyes = eye |> repeat(2) |> in_row(gap: 6) |> move(up: 13)

mouth =
  ellipse(15, 2)
  |> colored("#481740")
  |> pulse(height: 10)
  |> by(mic())
  |> move(down: 21)

cheek = ellipse(6, 3) |> colored(:deeppink) |> opacity(0.55)

[fur, eyes, mouth, move(cheek, -31, 5), move(cheek, 31, 5)]
|> show(size: {166, 142}, background: "#341852")
