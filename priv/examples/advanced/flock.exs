import Floret

# Boids: each bird only watches its neighbors, yet the flock moves as one.
# Move the pointer through the flock to scatter it. Press and hold to call it in.
{width, height} = sky = {320, 180}
{sight, room} = {24, 10}
:rand.seed(:exsss, 11)

# Each bird is its position and its velocity: {x, y, vx, vy}.
birds =
  for _ <- 1..90 do
    {x, y} = {(:rand.uniform() - 0.5) * width, (:rand.uniform() - 0.5) * height}
    a = 2 * :math.pi() * :rand.uniform()
    {x, y, 50 * :math.cos(a), 50 * :math.sin(a)}
  end

# Sort the birds into squares as wide as they can see. A bird then only
# checks its own square and the eight around it, not the whole flock.
cell = fn {x, y, _, _} -> {floor(x / sight), floor(y / sight)} end

neighbors = fn {x, y, _, _} = bird, grid ->
  {cx, cy} = cell.(bird)

  for dx <- -1..1,
      dy <- -1..1,
      {ox, oy, _, _} = other <- Map.get(grid, {cx + dx, cy + dy}, []),
      other != bird and (ox - x) ** 2 + (oy - y) ** 2 < sight ** 2,
      do: other
end

# The three rules: fly toward the middle of your neighbors (cohesion),
# match their speed and heading (alignment) and keep some room (separation).
rules = fn {x, y, vx, vy}, flock ->
  n = length(flock)

  for {ox, oy, ovx, ovy} <- flock, reduce: {0, 0} do
    {ax, ay} ->
      d2 = max((x - ox) ** 2 + (y - oy) ** 2, 1)
      push = if d2 < room ** 2, do: 1500 / d2, else: 0

      {ax + (0.8 * (ox - x) + 1.6 * (ovx - vx)) / n + push * (x - ox),
       ay + (0.8 * (oy - y) + 1.6 * (ovy - vy)) / n + push * (y - oy)}
  end
end

# The pointer is a hawk the birds flee. While pressed, it is food instead.
pointer = fn
  _bird, %{pointer: nil} ->
    {0, 0}

  {x, y, _, _}, %{pointer: {px, py}, down: true} ->
    {3 * (px - x), 3 * (py - y)}

  {x, y, _, _}, %{pointer: {px, py}} ->
    d2 = max((px - x) ** 2 + (py - y) ** 2, 25)
    if d2 < 50 ** 2, do: {50_000 * (x - px) / d2, 50_000 * (y - py) / d2}, else: {0, 0}
end

# Near the edge of the sky, birds turn back, harder the farther out they fly.
edge = fn v, size ->
  limit = size / 2 - 30

  cond do
    v > limit -> 8 * (limit - v)
    v < -limit -> 8 * (-limit - v)
    true -> 0
  end
end

fly = fn birds, %{dt: dt} = input ->
  grid = Enum.group_by(birds, cell)

  for {x, y, vx, vy} = bird <- birds do
    {ax, ay} = rules.(bird, neighbors.(bird, grid))
    {fx, fy} = pointer.(bird, input)
    {ax, ay} = {ax + fx + edge.(x, width), ay + fy + edge.(y, height)}

    # A little restlessness keeps the flock from freezing into a lattice.
    {vx, vy} = {vx + (ax + 40 * :rand.normal()) * dt, vy + (ay + 40 * :rand.normal()) * dt}

    # Birds never hover and never race.
    speed = :math.sqrt(vx * vx + vy * vy)
    k = min(max(speed, 45), 95) / max(speed, 0.01)
    {x + vx * k * dt, y + vy * k * dt, vx * k, vy * k}
  end
end

dart = path([{5, 0}, {-4, 3}, {-2, 0}, {-4, -3}], closed: true, center: false)

# Each bird takes its color from its heading, so birds flying together
# share a color.
view = fn birds ->
  for {x, y, vx, vy} <- birds do
    heading = :math.atan2(vy, vx)

    dart
    |> rotate(heading * 180 / :math.pi())
    |> colored(hsl(250 + 90 * :math.sin(heading), 75, 68))
    |> move(x, y)
  end
end

# Feedback keeps a fading copy of earlier frames, so each bird leaves a trail.
birds
|> simulate(fly, view)
|> show(size: sky, background: "#0b1626", feedback: 0.35)
