defmodule Pipette.Geometry do
  @moduledoc false
  @type point :: {number(), number()}
  @type box :: {number(), number(), number(), number()}
  @type matrix :: {number(), number(), number(), number(), number(), number()}

  def positive!(n, _) when is_number(n) and n > 0, do: n
  def positive!(_, label), do: raise(ArgumentError, "#{label} must be positive")

  def nonnegative!(n, _) when is_number(n) and n >= 0, do: n
  def nonnegative!(_, label), do: raise(ArgumentError, "#{label} must be nonnegative")

  def fraction!(n) when is_number(n) and n >= 0 and n <= 1, do: n
  def fraction!(_), do: raise(ArgumentError, "Expected a number from 0 to 1")

  def count!(n, range) do
    unless is_integer(n) and n in range,
      do: raise(ArgumentError, "Expected an integer count in #{inspect(range)}")

    n
  end

  def centered(w, h), do: {-w / 2, -h / 2, w, h}
  def center({x, y, w, h}), do: {x + w / 2, y + h / 2}
  def width({_, _, w, _}), do: w
  def height({_, _, _, h}), do: h
  def size(box), do: max(width(box), height(box))
  def grow({x, y, w, h}, n), do: {x - n, y - n, w + 2 * n, h + 2 * n}
  def translate({x, y, w, h}, dx, dy), do: {x + dx, y + dy, w, h}

  def union({x, y, w, h}, {a, b, c, d}) do
    {min(x, a), min(y, b), max(x + w, a + c) - min(x, a), max(y + h, b + d) - min(y, b)}
  end

  def enclosing(points) do
    {xs, ys} = Enum.unzip(points)
    {l, r} = Enum.min_max(xs)
    {t, b} = Enum.min_max(ys)
    {l, t, r - l, b - t}
  end

  def reach({x, y, w, h}) do
    a = max(abs(x), abs(x + w))
    b = max(abs(y), abs(y + h))
    :math.sqrt(a * a + b * b)
  end

  def radians(degrees), do: degrees * :math.pi() / 180

  def polar(r, degrees) do
    a = radians(degrees)
    {r * :math.sin(a), -r * :math.cos(a)}
  end

  def anchor(_, :origin), do: {0, 0}
  def anchor(_, {x, y}) when is_number(x) and is_number(y), do: {x, y}

  def anchor({x, y, w, h}, side) do
    case side do
      :center -> {x + w / 2, y + h / 2}
      :top -> {x + w / 2, y}
      :bottom -> {x + w / 2, y + h}
      :left -> {x, y + h / 2}
      :right -> {x + w, y + h / 2}
      :top_left -> {x, y}
      :top_right -> {x + w, y}
      :bottom_left -> {x, y + h}
      :bottom_right -> {x + w, y + h}
      _ -> raise ArgumentError, "Expected an anchor name or {x, y}"
    end
  end

  def offset(opts) do
    {Keyword.get(opts, :right, 0) - Keyword.get(opts, :left, 0),
     Keyword.get(opts, :down, 0) - Keyword.get(opts, :up, 0)}
  end

  def transform({x, y, w, h}, {a, b, c, d, e, f}) do
    enclosing(for i <- [x, x + w], j <- [y, y + h], do: {a * i + c * j + e, b * i + d * j + f})
  end
end
