defmodule Pipette.Layout do
  @moduledoc "Arrange enumerables of pictures or values using their measured bounds."
  alias Pipette.Drawable
  alias Pipette.Geometry, as: G
  alias Pipette.Picture

  def collect(items) do
    items = Enum.take(items, 10_001)
    if length(items) > 10_000, do: raise(ArgumentError, "Use at most 10,000 items per layout")
    items
  end

  defp parts(%Picture{} = pic), do: Picture.parts(pic)
  defp parts(items), do: items |> collect() |> Enum.map(&Drawable.draw/1)

  def repeat(pic, n), do: List.duplicate(Picture.coerce(pic), G.count!(n, 0..10_000))

  defp map_pictures(pics, fun), do: pics |> Enum.with_index(fun) |> Picture.group()

  def line(items, axis, opts) do
    pictures = parts(items)
    opts = Keyword.validate!(opts, gap: 0, align: :center)
    pics = Enum.reject(pictures, &(&1.node == :empty))
    sizes = Enum.map(pics, fn pic -> dimensions(pic, axis) end)
    max_cross = sizes |> Enum.map(&elem(&1, 1)) |> Enum.max(fn -> 0 end)
    starts = offsets(Enum.map(sizes, &elem(&1, 0)), opts[:gap])
    align = alignment(opts[:align], axis)

    [pics, sizes, starts]
    |> Enum.zip_with(fn [pic, {size, cross}, start] ->
      u = start + size / 2
      v = align * (max_cross - cross) / 2
      if axis == :row, do: center_at(pic, u, v), else: center_at(pic, v, u)
    end)
    |> Picture.group()
  end

  defp dimensions(pic, :row), do: {G.width(pic.box), G.height(pic.box)}
  defp dimensions(pic, :column), do: {G.height(pic.box), G.width(pic.box)}
  defp alignment(:center, _), do: 0
  defp alignment(:top, :row), do: -1
  defp alignment(:bottom, :row), do: 1
  defp alignment(:left, :column), do: -1
  defp alignment(:right, :column), do: 1

  defp alignment(side, axis), do: raise(ArgumentError, "Invalid alignment #{inspect(side)} for a #{axis}")

  defp offsets(sizes, gap) do
    start = -(Enum.sum(sizes) + gap * (length(sizes) - 1)) / 2
    {positions, _} = Enum.map_reduce(sizes, start, fn size, x -> {x, x + size + gap} end)
    positions
  end

  defp center_at(pic, x, y) do
    {cx, cy} = G.center(pic.box)
    Picture.move(pic, x - cx, y - cy)
  end

  def in_grid(items, opts) do
    pics = parts(items)
    n = length(pics)
    opts = Keyword.validate!(opts, columns: max(1, ceil(:math.sqrt(n))), gap: 0)
    cols = G.count!(opts[:columns], 1..10_000)
    rows = ceil(n / cols)
    w = largest(pics, &G.width/1) + opts[:gap]
    h = largest(pics, &G.height/1) + opts[:gap]

    map_pictures(pics, fn pic, i ->
      center_at(
        pic,
        (rem(i, cols) - (min(cols, n) - 1) / 2) * w,
        (div(i, cols) - (rows - 1) / 2) * h
      )
    end)
  end

  def in_fan(items, opts) do
    pics = parts(items)
    n = length(pics)
    over = Keyword.validate!(opts, over: 360)[:over]

    map_pictures(pics, fn pic, i ->
      angle = if abs(over) >= 360 or n == 1, do: i / n * over, else: (i / (n - 1) - 0.5) * over
      Picture.rotate(pic, angle)
    end)
  end

  def in_ring(items, opts) do
    pics = parts(items)
    n = length(pics)
    opts = Keyword.validate!(opts, [:radius, facing_out: false])
    auto = largest(pics, &G.size/1) * 0.55 / :math.sin(:math.pi() / max(2, n))
    radius = G.nonnegative!(opts[:radius] || auto, "Radius")

    map_pictures(pics, fn pic, i ->
      angle = 360 * (i / n)
      pic = center_at(pic, 0, 0)
      pic = if opts[:facing_out], do: Picture.rotate(pic, angle), else: pic
      {x, y} = G.polar(radius, angle)
      Picture.move(pic, x, y)
    end)
  end

  def in_spiral(items, opts) do
    pics = parts(items)
    spacing = Keyword.validate!(opts, spacing: largest(pics, &G.size/1))[:spacing]
    G.nonnegative!(spacing, "Spacing")
    golden = 180 * (3 - :math.sqrt(5))

    map_pictures(pics, fn pic, i ->
      {x, y} = G.polar(spacing * :math.sqrt(i), golden * i)
      center_at(pic, x, y)
    end)
  end

  def scattered(items, opts) do
    pics = parts(items)
    opts = Keyword.validate!(opts, [:over, seed: 0])
    auto = largest(pics, &G.size/1) * 2 * :math.sqrt(length(pics))

    {w, h} =
      case opts[:over] || auto do
        {w, h} -> {w, h}
        [w, h] -> {w, h}
        n when is_number(n) -> {n, n}
      end

    {placed, _} =
      Enum.map_reduce(pics, :rand.seed_s(:exsss, opts[:seed]), fn pic, state ->
        {x, state} = :rand.uniform_s(state)
        {y, state} = :rand.uniform_s(state)
        {center_at(pic, (x - 0.5) * w, (y - 0.5) * h), state}
      end)

    Picture.group(placed)
  end

  defp largest(pics, measure), do: pics |> Enum.map(&measure.(&1.box)) |> Enum.max(fn -> 0 end)
end
