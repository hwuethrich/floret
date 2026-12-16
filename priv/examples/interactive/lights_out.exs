import Floret

# Tap a window to make it flicker. Press L to swap the night shifts.
moon = circle(13) |> colored(:lemonchiffon) |> move(67, -66)
stars = circle(0.7) |> repeat(42) |> scattered(over: {220, 64}, seed: 7)
shift = toggle("l")

# Some neighbors stay up late. Each window has its own switch.
window = fn i ->
  colors = ["#383559", "#ffe78b"]
  order = if noise(i) < 0.35, do: Enum.reverse(colors), else: colors
  lamp = rect(11, 15) |> shift_color(order) |> by(shift)

  glow =
    rect(11, 15)
    |> colored("#ffb548")
    |> fade(from: 0, to: 1, every: 1, ease: :snap)
    |> when_clicked(toggle: true)

  group([lamp, glow])
end

towers =
  for {floors, paint} <- [{3, "#6c588b"}, {5, "#544371"}, {4, "#855889"}, {3, "#674882"}] do
    block = rect(52, floors * 21 + 10) |> colored(paint)
    windows = 1..(floors * 3) |> Enum.map(window) |> in_grid(columns: 3, gap: 5)
    group([block, windows])
  end

street = towers |> in_row(align: :bottom, gap: 4) |> move(down: 29)

[move(stars, up: 55), moon, street]
|> show(size: {240, 174}, background: "#211b40")
