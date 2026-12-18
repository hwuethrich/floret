import Floret

# Conway's Game of Life. Click to wake or calm a cell. Hold space to pause.
# Change the seed for a new world.
{columns, rows, size} = {30, 20, 8}
:rand.seed(:exsss, 3)

start =
  for x <- 0..(columns - 1), y <- 0..(rows - 1), :rand.uniform() < 0.3, into: MapSet.new() do
    {x, y}
  end

# A cell with three neighbors comes alive. One with two stays as it is.
# The edges wrap around, so gliders come back from the other side.
neighbors = for dx <- -1..1, dy <- -1..1, {dx, dy} != {0, 0}, do: {dx, dy}

generation = fn cells ->
  cells
  |> Enum.flat_map(fn {x, y} ->
    for {dx, dy} <- neighbors, do: {Integer.mod(x + dx, columns), Integer.mod(y + dy, rows)}
  end)
  |> Enum.frequencies()
  |> Enum.filter(fn {cell, n} -> n == 3 or (n == 2 and cell in cells) end)
  |> MapSet.new(fn {cell, _} -> cell end)
end

toggle_cell = fn {px, py}, cells ->
  cell = {floor(px / size + columns / 2), floor(py / size + rows / 2)}

  cond do
    cell in cells ->
      MapSet.delete(cells, cell)

    elem(cell, 0) in 0..(columns - 1) and elem(cell, 1) in 0..(rows - 1) ->
      MapSet.put(cells, cell)

    true ->
      cells
  end
end

live = fn cells, input ->
  cells = Enum.reduce(input.clicks, cells, toggle_cell)
  if " " in input.keys, do: cells, else: generation.(cells)
end

board = rect(columns * size, rows * size) |> colored("#1d2433")

view = fn cells ->
  dots =
    for {x, y} <- cells do
      square(size - 1)
      |> colored(hsl(150 + 5 * x, 70, 62))
      |> move((x - columns / 2 + 0.5) * size, (y - rows / 2 + 0.5) * size)
    end

  [board | dots]
end

start
|> simulate(live, view, fps: 8)
|> show(margin: 8, background: "#10141f")
