import Floret

# Set the number of slices. Twist turns the glass and tint recolors the drop.
slices = slider(:slices, 3..12, default: 6)
twist = slider(:twist, -30..30, default: 12)
tint = slider(:tint, 170..300//5, default: 175)

[
  ellipse(19, 46) |> colored(:hotpink) |> move(14, -53),
  ring(23, 9) |> colored(:gold) |> move(19, -45),
  droplet(38) |> colored(hsl(tint, 65, 62)) |> move(6, -66),
  star(5, 17) |> colored(:lemonchiffon) |> move(4, -23)
]
|> rotate(twist)
|> kaleidoscope(slices)
|> spin(every: 30)
|> show(size: {212, 212}, background: "#230f4a")
