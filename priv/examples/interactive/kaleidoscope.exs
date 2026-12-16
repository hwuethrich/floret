import Floret

# Set the number of slices. Twist and tint move the glass.
slices = value(slider(:slices, 3..12, default: 6))
twist = slider(:twist, 0..100, default: 42)
tint = slider(:tint)

[
  ellipse(19, 46) |> colored(:hotpink) |> move(14, -53),
  ring(23, 9) |> colored(:gold) |> move(19, -45),
  droplet(38) |> shift_color([:turquoise, :orchid]) |> by(tint) |> move(6, -66),
  star(5, 17) |> colored(:lemonchiffon) |> move(4, -23)
]
|> sway(by: 28)
|> by(twist)
|> kaleidoscope(slices)
|> spin(every: 30)
|> show(size: {212, 212}, background: "#230f4a")
