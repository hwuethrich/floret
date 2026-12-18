import Floret

# Tumbling blocks: three diamonds of light, mid and dark cloth look like a cube.
# Now and then a block tumbles a third of a turn. Change the seed to sew a new quilt.
seed = slider(:seed, 1..50, default: 7)
:rand.seed(:exsss, seed)
size = 22

# The six corners of a hexagon, clockwise from the top.
corner = fn k ->
  angle = :math.pi() * (60 * k - 90) / 180
  {size * :math.cos(angle), size * :math.sin(angle)}
end

diamond = fn corners ->
  path([{0, 0} | Enum.map(corners, corner)], closed: true, center: false)
end

# A block is a light top and two shaded sides of one fabric, with dark seams.
block = fn hue ->
  [
    diamond.([5, 0, 1]) |> colored(hsl(hue, 60, 80)),
    diamond.([1, 2, 3]) |> colored(hsl(hue, 48, 56)),
    diamond.([3, 4, 5]) |> colored(hsl(hue, 45, 31))
  ]
  |> group()
  |> stroke("#221a2e", width: 1.2)
end

blocks = Enum.map([8, 40, 165, 340, 222], block)

# Every other row shifts by half a block, so the hexagons interlock.
{dx, dy} = {:math.sqrt(3) * size, 1.5 * size}

quilt =
  for row <- -4..4, column <- -5..5 do
    turn = 120 * :rand.uniform(3)
    x = (column + rem(row + 4, 2) / 2) * dx
    %{at: {x, row * dy}, block: Enum.random(blocks), angle: turn, goal: turn}
  end

# Every quarter second another block starts to tumble. It turns until it reaches its goal.
step = fn tiles, %{frame: frame, dt: dt} ->
  tiles =
    if rem(frame, 5) == 0 do
      tumble = fn tile -> %{tile | goal: tile.goal + 120} end
      List.update_at(tiles, :rand.uniform(length(tiles)) - 1, tumble)
    else
      tiles
    end

  for tile <- tiles do
    %{tile | angle: min(tile.angle + 180 * dt, tile.goal)}
  end
end

# Blocks still on their way are drawn last, lifted by a shadow.
view = fn tiles ->
  {resting, turning} = Enum.split_with(tiles, &(&1.angle == &1.goal))
  place = fn %{at: {x, y}, block: block, angle: angle} -> block |> rotate(angle) |> move(x, y) end

  Enum.map(resting, place) ++ Enum.map(turning, &shadowed(place.(&1), down: 3, blur: 4))
end

quilt
|> simulate(step, view, fps: 20)
|> show(size: {320, 180}, background: "#221a2e")
