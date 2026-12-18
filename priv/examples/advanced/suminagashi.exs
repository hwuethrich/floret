import Floret

# Suminagashi, "floating ink": ink dropped on still water, then printed on paper.
# Ink drops where the pointer rests. Drag across the water to comb the ink,
# hold space to swirl it and press C to clear the tray.
palette = slider(:palette, 1..3)
comb = slider(:comb, 4..24//4, default: 12)
{width, height} = {300, 200}

inks =
  Enum.at(
    [
      ["#1d2b4f", "#c4553a", "#e2b04a", "#2d6e70"],
      ["#14213d", "#6d597a", "#b56576", "#e9a27c"],
      ["#2b3a1f", "#bc6c25", "#5f6c37", "#d9a05b"]
    ],
    palette - 1
  )

# The marbling maths moves every point of every ring, so it lives in a
# module. Modules are compiled, which makes them much faster than
# anonymous functions in a sketch. Each ring is a color and a closed
# outline, newest first.
defmodule Ink do
  # A drop of radius r at c pushes each point p outwards to
  # c + (p - c) * sqrt(1 + r² / |p - c|²), so the ink keeps its area.
  def drop(rings, {cx, cy}, r, color) do
    pushed =
      shift(rings, fn {x, y} ->
        {dx, dy} = {x - cx, y - cy}
        k = :math.sqrt(1 + r * r / max(dx * dx + dy * dy, 0.01))
        {cx + dx * k, cy + dy * k}
      end)

    outline =
      for i <- 0..39 do
        a = 2 * :math.pi() * i / 40
        {cx + r * :math.cos(a), cy + r * :math.sin(a)}
      end

    [{color, outline} | pushed]
  end

  # A tine drawn from a to b drags each point along the stroke, less the
  # farther it lies from the line: z * 0.5^(distance / comb).
  def tine(rings, {ax, ay}, {bx, by}, comb) do
    {mx, my} = {bx - ax, by - ay}
    z = :math.sqrt(mx * mx + my * my)
    {ux, uy} = {mx / max(z, 0.001), my / max(z, 0.001)}

    shift(rings, fn {x, y} ->
      s = 1.6 * z * 0.5 ** (abs((x - bx) * uy - (y - by) * ux) / comb)
      {x + s * ux, y + s * uy}
    end)
  end

  # The water turns around a center, fastest close to it.
  def swirl(rings, {cx, cy}, angle) do
    shift(rings, fn {x, y} ->
      {dx, dy} = {x - cx, y - cy}
      a = angle * :math.exp(-:math.sqrt(dx * dx + dy * dy) / 70)
      {cx + dx * :math.cos(a) - dy * :math.sin(a), cy + dx * :math.sin(a) + dy * :math.cos(a)}
    end)
  end

  defp shift(rings, fun) do
    for {color, points} <- rings, do: {color, points |> Enum.map(fun) |> refine()}
  end

  # Every frame carries every point, so keep the outlines small: round to
  # a tenth of a unit and pull far-away points onto a box around the
  # paper. Segments that reach the paper are short, so they stay as they are.
  def outline(points) do
    points
    |> Enum.map(fn {x, y} ->
      {x |> max(-200.0) |> min(200.0) |> Float.round(1),
       y |> max(-150.0) |> min(150.0) |> Float.round(1)}
    end)
    |> Enum.dedup()
  end

  # Stretched outlines get a point in the middle of each long segment
  # that comes near the paper, where the detail shows.
  defp refine(points) when length(points) > 600, do: points

  defp refine([first | _] = points) do
    points
    |> Enum.zip(tl(points) ++ [first])
    |> Enum.flat_map(fn {{x1, y1} = p, {x2, y2}} ->
      long? = (x2 - x1) ** 2 + (y2 - y1) ** 2 > 36

      near? =
        min(x1, x2) < 190 and max(x1, x2) > -190 and min(y1, y2) < 140 and max(y1, y2) > -140

      if long? and near?, do: [p, {(x1 + x2) / 2, (y1 + y2) / 2}], else: [p]
    end)
  end
end

step = fn tray, input ->
  rings = if "c" in input.pressed, do: [], else: tray.rings

  # A drop falls every two-thirds of a second, except while combing. Away
  # from the pointer it falls near a slowly wandering spot, so the rings
  # stay almost concentric.
  n = tray.drops
  spot = input.pointer || {55 * :math.sin(0.23 * n), 35 * :math.sin(0.37 * n)}

  {rings, drops} =
    if rem(input.frame, 20) == 1 and not input.down,
      do: {Ink.drop(rings, spot, 9 + 4 * rem(n, 3), Enum.at(inks, rem(n, 4))), n + 1},
      else: {rings, n}

  rings =
    cond do
      input.down and tray.last != nil and input.pointer not in [nil, tray.last] ->
        Ink.tine(rings, tray.last, input.pointer, comb)

      " " in input.keys ->
        Ink.swirl(rings, input.pointer || {0, 0}, 2.5 * input.dt)

      true ->
        rings
    end

  %{tray | rings: Enum.take(rings, 24), drops: drops, last: input.pointer}
end

# The artist's seal: 墨 means ink.
seal =
  [
    rect(18, 18) |> colored("#b8322a"),
    text("墨", size: 12) |> colored("#efe6d2")
  ]
  |> group()
  |> rotate(-4)
  |> move(width / 2 - 20, height / 2 - 20)

# A sheet of paper on a dark table. The ink stays on the sheet.
sheet = rect(width, height) |> colored("#efe6d2") |> shadowed()

view = fn tray ->
  ink =
    for {color, points} <- Enum.reverse(tray.rings) do
      points |> Ink.outline() |> path(closed: true, center: false) |> colored(color)
    end

  [sheet, ink |> group() |> clipped_by(rect(width, height)), seal]
end

%{rings: [], drops: 0, last: nil}
|> simulate(step, view)
|> show(size: {width + 24, height + 24}, background: "#2a211c", grain: 0.25)
