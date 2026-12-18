import Floret

# Langton's ant turns right on a light cell and left on a dark one, flips the
# cell and steps on. Wait for its highway, then click to drop cells in its way.
{columns, rows, size} = {90, 50, 4}
speed = slider(:speed, 1..200, default: 80)

# The ant knows the dark cells, where it stands, which way it faces
# and how many steps it took. The board wraps around at the edges.
start = {MapSet.new(), {58, 24}, {0, -1}, 0}

flip = fn cells, cell ->
  if cell in cells, do: MapSet.delete(cells, cell), else: MapSet.put(cells, cell)
end

walk = fn {cells, {x, y} = ant, {dx, dy}, count} ->
  {dx, dy} = if ant in cells, do: {dy, -dx}, else: {-dy, dx}
  next = {Integer.mod(x + dx, columns), Integer.mod(y + dy, rows)}
  {flip.(cells, ant), next, {dx, dy}, count + 1}
end

click = fn {px, py}, {cells, ant, heading, count} ->
  {x, y} = {floor(px / size + columns / 2), floor(py / size + rows / 2)}

  if x in 0..(columns - 1) and y in 0..(rows - 1),
    do: {flip.(cells, {x, y}), ant, heading, count},
    else: {cells, ant, heading, count}
end

# Around step 10,000 the highway leaves the mess, wraps around the edges
# and crashes back into it. A while later the ant starts over.
step = fn state, input ->
  state = Enum.reduce(input.clicks, state, click)
  state = Enum.reduce(1..speed, state, fn _, state -> walk.(state) end)
  if elem(state, 3) > 15_000, do: start, else: state
end

board = rect(columns * size, rows * size) |> colored("#101826")

place = fn shape, {x, y} ->
  move(shape, (x - columns / 2 + 0.5) * size, (y - rows / 2 + 0.5) * size)
end

# One gradient spans the whole board, so each cell takes the color of its place.
view = fn {cells, ant, _, _} ->
  tiles =
    [space(columns * size, rows * size) | Enum.map(cells, &place.(square(size - 0.5), &1))]
    |> group()
    |> colored([:yellowgreen, :turquoise, :royalblue, :mediumorchid, :hotpink], angle: 45)

  [board, tiles, circle(size) |> colored(:gold) |> glowing() |> place.(ant)]
end

start
|> simulate(step, view, fps: 15)
|> show(margin: 8, background: "#0a0f18")
