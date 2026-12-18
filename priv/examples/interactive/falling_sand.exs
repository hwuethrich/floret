import Floret

# Hold the pointer down to pour sand. Watch it slide into dunes while
# the colors drift from pink to gold.
{columns, rows, size} = {60, 34, 4}

# Every grain gets its own shade of the sunset, from pink to gold.
sand = fn phase ->
  hsl(15 + 35 * :math.sin(phase) + Enum.random(-5..5), 80, Enum.random(58..70))
end

# Sand at rest never moves again, so each column keeps a pile of colors,
# top grain first. Only the falling grains, {x, y, color}, need to move.
# The box starts with low dunes in stripes.
piles =
  Map.new(0..(columns - 1), fn x ->
    height = round(7 + 4 * :math.sin(x / 8) + 2 * :math.cos(x / 5))
    {x, for(y <- (rows - height)..(rows - 1), do: sand.(y / 2))}
  end)

# A cell is free when it is inside the box and above the pile in its column.
free? = fn piles, {x, y} -> x in 0..(columns - 1) and y < rows - length(piles[x]) end

# A grain tries the cell below, then both diagonals in random order.
# If all three are taken, it comes to rest on top of its pile.
fall = fn {x, y, color}, {piles, falling} ->
  side = Enum.random([-1, 1])

  case Enum.find([{x, y + 1}, {x + side, y + 1}, {x - side, y + 1}], &free?.(piles, &1)) do
    {x, y} -> {piles, [{x, y, color} | falling]}
    nil -> {Map.update!(piles, x, &[color | &1]), falling}
  end
end

pour = fn %{piles: piles, falling: falling}, input ->
  # A spout drifts along the top and pours a little by itself.
  spout = {round(columns / 2 + 24 * :math.sin(input.t / 4)), 0}

  hand =
    case input do
      %{down: true, pointer: {px, py}} ->
        for _ <- 1..3,
            do: {floor(px / size + columns / 2) + Enum.random(-2..2), floor(py / size + rows / 2)}

      _ ->
        []
    end

  new = for {x, y} <- [spout | hand], free?.(piles, {x, y}), do: {x, y, sand.(input.t / 2)}

  # Move the lowest grains first, so the ones above can land on them.
  {piles, falling} =
    (new ++ falling) |> Enum.sort_by(fn {_, y, _} -> -y end) |> Enum.reduce({piles, []}, fall)

  # When the box holds too much, the floor swallows the bottom row.
  full? = piles |> Map.values() |> List.flatten() |> length() > 700
  piles = if full?, do: Map.new(piles, fn {x, pile} -> {x, Enum.drop(pile, -1)} end), else: piles
  %{piles: piles, falling: falling}
end

grain = fn x, y, color ->
  square(size - 0.5)
  |> colored(color)
  |> move((x - columns / 2 + 0.5) * size, (y - rows / 2 + 0.5) * size)
end

view = fn %{piles: piles, falling: falling} ->
  resting =
    for {x, pile} <- piles,
        {color, i} <- Enum.with_index(pile),
        do: grain.(x, rows - length(pile) + i, color)

  resting ++ for {x, y, color} <- falling, do: grain.(x, y, color)
end

# Outside the playground the picture plays its first four seconds.
%{piles: piles, falling: []}
|> simulate(pour, view, seconds: 4)
|> show(size: {columns * size, rows * size}, background: "#20183a")
