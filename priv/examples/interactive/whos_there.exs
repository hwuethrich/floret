import Floret

# Move the pointer or drag a finger. The same pupil fits every face.
pupil =
  circle(5)
  |> colored("#241633")
  |> move(-6, -5)
  |> drift(right: 12)
  |> by(mouse(:x))
  |> drift(down: 10)
  |> by(mouse(:y))

white = ellipse(11, 13)
eye = group([white, clipped_by(pupil, white)])

faces = [
  {circle(31), :coral, 2},
  {polygon(6, 33), :gold, 1},
  {square(54), :turquoise, 2},
  {droplet(63), :orchid, 1},
  {ellipse(34, 26), :yellowgreen, 2},
  {circle(30), :skyblue, 1}
]

for {shape, ink, count} <- faces do
  eyes = eye |> repeat(count) |> in_row(gap: 2)
  smile = arc(5, from: 100, to: 260) |> stroke("#241633", width: 1.8)
  group([colored(shape, ink), eyes, move(smile, down: 17)])
end
|> in_grid(columns: 3, gap: 8)
|> show(margin: 12, background: "#29194d")
