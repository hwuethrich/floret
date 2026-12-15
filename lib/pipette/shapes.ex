defmodule Pipette.Shapes do
  @moduledoc "Primitives centered at the origin, with y increasing down the canvas."
  import Pipette.Geometry, only: [centered: 2, positive!: 2, count!: 2, polar: 2]

  alias Pipette.Geometry
  alias Pipette.Picture

  def circle(r) do
    positive!(r, "Radius")
    Picture.new({:shape, {:circle, r}}, centered(2 * r, 2 * r), r)
  end

  def ellipse(rx, ry) do
    positive!(rx, "Ellipse radii")
    positive!(ry, "Ellipse radii")
    Picture.new({:shape, {:ellipse, rx, ry}}, centered(2 * rx, 2 * ry), max(rx, ry))
  end

  def rect(w, h) do
    box = centered(positive!(w, "Width"), positive!(h, "Height"))
    Picture.new({:shape, {:rect, box}}, box)
  end

  def space(w, h), do: Picture.new({:space}, centered(positive!(w, "Width"), positive!(h || w, "Height")))

  def text(value, opts) do
    opts = Keyword.validate!(opts, size: 16, font: "sans-serif")
    size = positive!(opts[:size], "Font size")
    font = opts[:font] |> List.wrap() |> Enum.map(&to_string/1)
    string = to_string(value)

    if string == "" do
      Picture.empty()
    else
      # The player measures actual glyphs. Layout uses an estimate in em.
      width = Enum.sum(for <<cp::utf8 <- string>>, do: if(cp > 255, do: 1, else: 0.62))
      Picture.new({:shape, {:text, string, size, font}}, centered(width * size, size * 1.2))
    end
  end

  def triangle(s) do
    h = positive!(s, "Side") * :math.sqrt(3) / 2
    path([{0, -h / 2}, {s / 2, h / 2}, {-s / 2, h / 2}], closed: true)
  end

  def polygon(n, r) do
    count!(n, 3..4096)
    positive!(r, "Radius")
    polyline(for(i <- 0..(n - 1), do: polar(r, i * 360 / n)), true, false)
  end

  def star(n, r, opts) do
    count!(n, 2..2048)
    positive!(r, "Radius")
    opts = Keyword.validate!(opts, inner: r * 0.45)
    inner = positive!(opts[:inner], "Inner radius")

    points =
      for i <- 0..(2 * n - 1), do: polar(if(rem(i, 2) == 0, do: r, else: inner), i * 180 / n)

    polyline(points, true, false)
  end

  def line(length) do
    positive!(length, "Length")
    path([{0, 0}, {length, 0}], [])
  end

  def path(points, opts) do
    opts = Keyword.validate!(opts, closed: false, smooth: false, center: true)

    points =
      Enum.map(points, fn
        {x, y} when is_number(x) and is_number(y) -> {x, y}
        [x, y] when is_number(x) and is_number(y) -> {x, y}
        _ -> raise ArgumentError, "Path points must be {x, y} pairs"
      end)

    if length(points) < 2, do: raise(ArgumentError, "A path needs at least two points")
    {cx, cy} = if opts[:center], do: Geometry.center(Geometry.enclosing(points)), else: {0, 0}
    polyline(for({x, y} <- points, do: {x - cx, y - cy}), opts[:closed], opts[:smooth])
  end

  defp polyline([first | rest] = points, closed, smooth) do
    lines = if smooth, do: curves(points, closed), else: Enum.map(rest, &{:line, &1})
    commands = [{:move, first} | lines] ++ if(closed, do: [:close], else: [])
    draw_path(commands, Geometry.enclosing(points), closed)
  end

  # Catmull–Rom interpolation, expressed as cubic Bézier segments.
  defp curves([first, second | _] = points, closed) do
    last = List.last(points)
    padded = if closed, do: [last | points] ++ [first, second], else: [first | points] ++ [last]

    for [{ax, ay}, {bx, by}, {cx, cy}, {dx, dy}] <- Enum.chunk_every(padded, 4, 1, :discard) do
      {:curve, {bx + (cx - ax) / 6, by + (cy - ay) / 6}, {cx - (dx - bx) / 6, cy - (dy - by) / 6}, {cx, cy}}
    end
  end

  defp draw_path(commands, box, closed, rule \\ :nonzero) do
    pic = Picture.new({:shape, {:path, commands, rule}}, box)
    if closed, do: pic, else: Picture.wrap(pic, :style, %{fill: nil, stroke: :auto, width: 1})
  end

  def arc(radius, opts) do
    positive!(radius, "Radius")
    opts = Keyword.validate!(opts, from: 0, to: 180)
    points = arc_points(radius, opts[:from], opts[:to])
    polyline(points, false, true)
  end

  defp arc_points(radius, from, to) do
    steps = min(360, max(2, ceil(abs(to - from) / 6)))
    for i <- 0..steps, do: polar(radius, from + (to - from) * i / steps)
  end

  def ring(r, t) do
    positive!(t, "Thickness")

    if t >= r do
      circle(r)
    else
      commands =
        Enum.flat_map([r, r - t], fn radius ->
          [first | rest] = radius |> arc_points(0, 360) |> Enum.drop(-1)
          [{:move, first} | curves([first | rest], true)] ++ [:close]
        end)

      draw_path(commands, centered(2 * r, 2 * r), true, :evenodd)
    end
  end

  def wave(length, height, waves) do
    positive!(length, "Length")
    positive!(height, "Height")
    n = count!(round(positive!(waves, "Waves") * 2), 1..4096)
    dx = length / n

    curves =
      for i <- 0..(n - 1) do
        x = i * dx - length / 2
        y = if rem(i, 2) == 0, do: -2 * height / 3, else: 2 * height / 3
        {:curve, {x + 0.42 * dx, y}, {x + 0.58 * dx, y}, {x + dx, 0}}
      end

    draw_path([{:move, {-length / 2, 0}} | curves], centered(length, height), false)
  end

  def heart(size) do
    r = positive!(size, "Size") / 2

    draw_path(
      [
        {:move, {0, r}},
        {:curve, {-0.35 * r, 0.63 * r}, {-r, 0.12 * r}, {-r, -0.38 * r}},
        {:curve, {-r, -1.1 * r}, {-0.24 * r, -1.18 * r}, {0, -0.58 * r}},
        {:curve, {0.24 * r, -1.18 * r}, {r, -1.1 * r}, {r, -0.38 * r}},
        {:curve, {r, 0.12 * r}, {0.35 * r, 0.63 * r}, {0, r}},
        :close
      ],
      centered(size, size),
      true
    )
  end

  def drop(height) do
    # Two quarter-circle curves form the rounded base of the Pipette mark.
    unit = positive!(height, "Height") / 86
    point = fn x, y -> {x * unit, y * unit} end
    tip = point.(8, -43)

    draw_path(
      [
        {:move, tip},
        {:curve, point.(-12, -27), point.(-28, -3), point.(-28, 15)},
        {:curve, point.(-28, 30.464), point.(-15.464, 43), point.(0, 43)},
        {:curve, point.(15.464, 43), point.(28, 30.464), point.(28, 15)},
        {:curve, point.(28, -5), point.(3.2, -15), tip},
        :close
      ],
      centered(56 * unit, height),
      true
    )
  end

  def petal(length, width) do
    positive!(length, "Length")
    x = positive!(width, "Width") * 2 / 3

    draw_path(
      [
        {:move, {0, 0}},
        {:curve, {-x, -0.25 * length}, {-x, -0.75 * length}, {0, -length}},
        {:curve, {x, -0.75 * length}, {x, -0.25 * length}, {0, 0}},
        :close
      ],
      {-width / 2, -length, width, length},
      true
    )
  end
end
