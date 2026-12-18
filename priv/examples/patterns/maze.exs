import Floret

# A maze carved by a depth-first backtracker, then walked from entrance to exit.
# Change the seed for a new maze.
seed = slider(:seed, 1..50, default: 7)
{columns, rows, size} = {24, 13, 10}
:rand.seed(:exsss, seed)

# The grid's cells, plus an exit door just past the bottom-right corner.
# Carving starts at the entrance door, just before the top-left corner.
{entrance, exit} = {{-1, 0}, {columns, rows - 1}}
cells = for x <- 0..(columns - 1), y <- 0..(rows - 1), into: MapSet.new([exit]), do: {x, y}

# Step into a random unvisited neighbor, or back up when there is none.
# The stack is always the way back to the entrance, so we keep it
# when the exit comes up: that is the solution.
carve = fn {[{x, y} = cell | rest] = stack, depth, passages, route} ->
  unvisited =
    for {dx, dy} <- [{1, 0}, {-1, 0}, {0, 1}, {0, -1}],
        next = {x + dx, y + dy},
        next in cells and not Map.has_key?(depth, next),
        do: next

  case Enum.shuffle(unvisited) do
    [next | _] ->
      route = if next == exit, do: Enum.reverse([next | stack]), else: route
      {[next | stack], Map.put(depth, next, depth[cell] + 1), [{cell, next} | passages], route}

    [] ->
      {rest, depth, passages, route}
  end
end

{_, depth, passages, route} =
  {[entrance], %{entrance => 0}, [], []}
  |> Stream.iterate(carve)
  |> Enum.find(fn {stack, _, _, _} -> stack == [] end)

deepest = Enum.max(Map.values(depth))
at = fn {x, y} -> {(x - (columns - 1) / 2) * size, (y - (rows - 1) / 2) * size} end

# Color each corridor by how far it lies from the entrance.
corridors =
  for {from, to} <- passages do
    [at.(from), at.(to)]
    |> path(center: false)
    |> stroke(hsl(190 + 140 * depth[to] / deepest, 65, 42), width: 6)
  end

steps = Enum.map(route, at)

walker =
  animate([every: length(steps) / 14, fps: 24], fn t ->
    # Walk for most of the loop, then rest at the exit.
    progress = min(t * 1.15, 1) * (length(steps) - 1)
    i = min(floor(progress), length(steps) - 2)
    {done, [{x1, y1}, {x2, y2} | _]} = Enum.split(steps, i)
    {x, y} = {x1 + (x2 - x1) * (progress - i), y1 + (y2 - y1) * (progress - i)}

    [
      path(done ++ [{x1, y1}, {x, y}], center: false) |> stroke("#ffe9a8", width: 2),
      circle(3.5) |> colored(:white) |> glowing(4, color: :gold) |> move(x, y)
    ]
  end)

[corridors, walker]
|> show(size: {256, 144}, background: "#0c1424")
