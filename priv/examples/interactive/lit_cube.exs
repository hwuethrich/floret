import Floret

# Move the pointer to turn the cube. Left and right spin it on the floor, and
# the pointer's height is your eye level. Every view is a real perspective
# drawing, lit by a warm lamp that casts the shadow. Walk the lamp around the
# cube with the slider; at ±150° it shines from behind.
hue = slider(:hue, 0..330//30, default: 210)
lamp = slider(:lamp, -150..150//30, default: -60)

turns = 51
heights = 7

dot = fn {a, b, c}, {x, y, z} -> a * x + b * y + c * z end
add = fn {a, b, c}, {x, y, z} -> {a + x, b + y, c + z} end
sub = fn {a, b, c}, {x, y, z} -> {a - x, b - y, c - z} end

normalize = fn {x, y, z} ->
  n = :math.sqrt(x * x + y * y + z * z)
  {x / n, y / n, z / n}
end

# The lamp stands 40° above the floor.
a = lamp * :math.pi() / 180
light = normalize.({:math.sin(a) * 1.2, 1.0, :math.cos(a) * 1.2})

# The cube's paint, from the hue slider.
{pr, pg, pb, _} = hsl(hue, 62, 58)
paint = {pr / 255, pg / 255, pb / 255}

shade = fn normal, eye ->
  lambert = max(0, dot.(normal, light))
  shine = max(0, dot.(normal, normalize.(add.(light, eye)))) ** 60
  {r, g, b} = paint

  channel = fn albedo, sky, sun ->
    v = albedo * (sky + sun * (0.15 + 0.95 * lambert)) + 0.75 * shine
    round(255 * min(1, v) ** (1 / 1.15))
  end

  rgb(channel.(r, 0.2, 1.0), channel.(g, 0.24, 0.93), channel.(b, 0.36, 0.82))
end

# Camera: tilt the world toward the eye, then divide by distance.
project = fn {x, y, z}, pitch ->
  {s, c} = {:math.sin(pitch), :math.cos(pitch)}
  yc = y * c - z * s
  zc = y * s + z * c
  k = 230 / (7.5 - zc)
  {Float.round(x * k, 1), Float.round(-yc * k + 20, 1)}
end

turn = fn {x, y, z}, yaw ->
  {s, c} = {:math.sin(yaw), :math.cos(yaw)}
  {x * c + z * s, y, z * c - x * s}
end

faces = [
  {{1, 0, 0}, [{1, -1, -1}, {1, 1, -1}, {1, 1, 1}, {1, -1, 1}]},
  {{-1, 0, 0}, [{-1, -1, 1}, {-1, 1, 1}, {-1, 1, -1}, {-1, -1, -1}]},
  {{0, 1, 0}, [{-1, 1, -1}, {-1, 1, 1}, {1, 1, 1}, {1, 1, -1}]},
  {{0, 0, 1}, [{-1, -1, 1}, {1, -1, 1}, {1, 1, 1}, {-1, 1, 1}]},
  {{0, 0, -1}, [{1, -1, -1}, {-1, -1, -1}, {-1, 1, -1}, {1, 1, -1}]}
]

polygon = fn points, pitch ->
  points |> Enum.map(&project.(&1, pitch)) |> path(closed: true, center: false)
end

# Slide a point along the light until it reaches the floor (y = -1).
{lx, ly, lz} = light
cast = fn {x, y, z} -> {x - lx * (y + 1) / ly, -1, z - lz * (y + 1) / ly} end

view = fn yaw, pitch ->
  eye = {0.0, :math.sin(pitch), :math.cos(pitch)}
  camera = {0.0, 7.5 * :math.sin(pitch), 7.5 * :math.cos(pitch)}

  # The shadow is where the faces land on the floor, plus a dark rim
  # where the cube touches it.
  shadow =
    for {_, quad} <- faces do
      quad |> Enum.map(&(&1 |> turn.(yaw) |> cast.())) |> polygon.(pitch)
    end
    |> colored("#06040f")
    |> opacity(0.7)

  contact =
    [{-1.08, -1, -1.08}, {1.08, -1, -1.08}, {1.08, -1, 1.08}, {-1.08, -1, 1.08}]
    |> Enum.map(&turn.(&1, yaw))
    |> polygon.(pitch)
    |> colored(rgb(0, 0, 0, 0.5))

  # Only the faces that look toward the eye.
  sides =
    for {normal, quad} <- faces,
        n = turn.(normal, yaw),
        dot.(n, sub.(camera, n)) > 0 do
      top = elem(n, 1) > 0.5
      # Each face darkens toward the floor, or toward the back on the lid.
      {r, g, b, _} = base = shade.(n, eye)
      k = if top, do: 0.82, else: 0.6
      darker = rgb(round(r * k), round(g * k), round(b * k))

      quad
      |> Enum.map(&turn.(&1, yaw))
      |> polygon.(pitch)
      |> colored(from: base, to: darker, angle: if(top, do: 160, else: 180))
    end

  # A thin rim of light along the top edges that face the lamp.
  rims =
    for {normal, quad} <- faces,
        elem(normal, 1) == 0,
        n = turn.(normal, yaw),
        dot.(n, sub.(camera, n)) > 0 do
      glint = Float.round(0.25 + 0.75 * max(0, dot.(n, light)), 1)

      quad
      |> Enum.filter(fn {_, y, _} -> y == 1 end)
      |> Enum.map(&project.(turn.(&1, yaw), pitch))
      |> path(center: false)
      |> outlined(rgb(255, 255, 255, glint), width: 1.2)
    end

  [blurred([shadow, contact], 4), sides, rims]
end

circle_on_floor = fn radius, pitch ->
  for i <- 0..47 do
    a = i * :math.pi() / 24
    {radius * :math.cos(a), -1, radius * :math.sin(a)}
  end
  |> polygon.(pitch)
end

floor = fn pitch ->
  pool = circle_on_floor.(5.4, pitch) |> colored(["#4a4266", "#2a2442", "#0b0914"], around: true)

  rings =
    for r <- [2.2, 3.4, 4.6] do
      circle_on_floor.(r, pitch) |> outlined(rgb(190, 180, 255, 0.16 - r * 0.02), width: 1)
    end

  [pool | rings]
end

animate([every: 1, fps: heights], fn h ->
  pitch = (60 - 54 * round(h * heights) / (heights - 1)) * :math.pi() / 180

  # Half a turn across the picture in steps of 3.6°. A quarter turn looks
  # the same, so draw 25 views and show each one twice.
  views = List.to_tuple(for j <- 0..24, do: view.((-45 + 3.6 * j) * :math.pi() / 180, pitch))

  spinning =
    animate([every: 1, fps: turns], fn s -> elem(views, rem(round(s * turns), 25)) end)
    |> by(mouse(:x))

  [floor.(pitch), spinning]
end)
|> by(mouse(:y))
|> show(size: {460, 340}, background: "#0b0914")
