import Floret

# Connect pin i to pin i × factor, wrapping around the circle.
# Compare 2, 3 and 17.
factor = value(slider(:factor, 2..30, default: 3))
pins = 180

pin = fn i ->
  angle = 2 * :math.pi() * i / pins
  {90 * :math.cos(angle), 90 * :math.sin(angle)}
end

for i <- 0..(pins - 1), j = rem(i * factor, pins), i != j do
  [pin.(i), pin.(j)]
  |> path(center: false)
  |> stroke(hsl(198 + i, 90, 70), width: 0.45)
  |> opacity(0.75)
end
|> show(size: {200, 200}, background: "#150c31")
