import Floret

# Sweep the jar through the swarm to catch fireflies. Click to let them go.
# Move the pointer away and the jar goes hunting by itself.
flies = for id <- 1..30, do: {id, {rem(id * 137, 320) - 160, rem(id * 61, 140) - 90}, 0}

# Each firefly drifts along its own noise path, off one edge and back on the other.
# Freed ones dart away and can't be caught again for a moment.
wander = fn {id, {x, y}, wait}, t, dt ->
  {heading, speed} = {12 * noise(id, t / 4), (18 + 60 * wait) * dt}
  {x, y} = {x + speed * :math.cos(heading), y + speed * :math.sin(heading)}
  {id, {x - 340 * floor((x + 170) / 340), y - 200 * floor((y + 100) / 200)}, max(wait - dt, 0)}
end

step = fn state, %{t: t, dt: dt, pointer: pointer, clicks: clicks} ->
  # The jar glides after the pointer. Nobody there? It flies a figure eight every ten seconds.
  lap = t * :math.pi() / 5
  {tx, ty} = pointer || {120 * :math.sin(lap), 12 + 28 * :math.sin(2 * lap)}
  {x, y, _} = state.jar
  {x, y} = {x + (tx - x) * 5 * dt, y + (ty - y) * 5 * dt}

  {netted, free} =
    state.flies
    |> Enum.map(&wander.(&1, t, dt))
    |> Enum.split_with(fn {_, {fx, fy}, wait} ->
      wait == 0 and abs(fx - x) < 15 and abs(fy - y) < 18
    end)

  inside = state.inside ++ Enum.map(netted, &elem(&1, 0))
  count = state.count + length(netted)

  # A click, or a full jar, pops the lid.
  if clicks != [] or length(inside) >= 12 do
    freed = for id <- inside, do: {id, {x, y - 20}, 1.5}
    %{t: t, jar: {x, y, (tx - x) / 4}, flies: free ++ freed, inside: [], count: count}
  else
    %{t: t, jar: {x, y, (tx - x) / 4}, flies: free, inside: inside, count: count}
  end
end

# Mostly dim, now and then a bright blink.
firefly = fn id, t ->
  blink = ((1 + :math.sin(2 * t + 5 * id)) / 2) ** 4
  circle(2.2) |> colored(:khaki) |> opacity(0.15 + 0.85 * blink)
end

outline = [{-10, -22}, {10, -22}, {16, -12}, {16, 12}, {10, 20}, {-10, 20}, {-16, 12}, {-16, -12}]
glass = path(outline, closed: true, smooth: true) |> colored("#a8dcef30")
shine = rect(2.5, 22) |> colored(:white) |> opacity(0.3) |> move(-10, -2)
lid = rect(23, 5) |> colored(:peru) |> move(up: 24)

# Two rows of grass, each one path with a noisy tip for every blade.
grass = fn seed, color ->
  tips =
    for i <- -35..35,
        do: [{5 * i, 94}, {5 * i + 10 * noise(i, seed) - 3, 72 - 30 * noise(i / 4, seed)}]

  path([{-180, 200} | List.flatten(tips)] ++ [{180, 200}], closed: true, center: false)
  |> colored(color)
end

meadow = [
  circle(13) |> colored(:lemonchiffon) |> glowing(6) |> move(125, -60),
  [ellipse(150, 60) |> move(-90, 100), ellipse(170, 60) |> move(110, 110)] |> colored("#102a35"),
  grass.(1, "#164532") |> move(-2, -4),
  grass.(2, "#0b2a20")
]

view = fn %{t: t, jar: {x, y, tilt}, inside: inside} = state ->
  free = for {id, {fx, fy}, _} <- state.flies, do: firefly.(id, t) |> move(fx, fy)

  jarred =
    for id <- inside,
        do: move(firefly.(id, t), 20 * noise(id, t / 3) - 10, 26 * noise(id, t / 3, 9) - 12)

  light = circle(30) |> colored(:gold) |> opacity(length(inside) / 20) |> blurred(12)
  jar = group([light, stroke(glass, "#d8f3fa", width: 1.2), glowing(jarred, 3), shine, lid])

  [
    meadow,
    group(free) |> glowing(3),
    jar |> rotate(max(min(tilt, 20), -20)) |> move(x, y),
    text("✦ #{state.count}", size: 14) |> colored(:khaki) |> move(-138, -72)
  ]
end

%{t: 0, jar: {0, 0, 0}, flies: flies, inside: [], count: 0}
|> simulate(step, view)
|> show(size: {320, 180}, background: "#0a1730")
