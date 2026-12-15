defmodule Pipette.Layout do
  @moduledoc "Arrange enumerables of pictures or values using their measured bounds."
  alias Pipette.Geometry, as: G
  alias Pipette.Picture
  alias Pipette.ToArt

  def collect(items) do
    items = Enum.take(items, 10_001)
    if length(items) > 10_000, do: raise(ArgumentError, "Use at most 10,000 items per layout")
    items
  end

  def parts(%Picture{} = pic), do: Picture.parts(pic)
  def parts(items), do: items |> collect() |> Enum.map(&ToArt.to_art(&1, []))

  def repeat(pic, n), do: List.duplicate(Picture.coerce(pic), G.count!(n, 2..10_000))

  def change_each(items, fun) when is_function(fun, 1), do: change_each(items, fn pic, _, _ -> fun.(pic) end)

  def change_each(items, fun) when is_function(fun, 2), do: change_each(items, fn pic, t, _ -> fun.(pic, t) end)

  def change_each(items, fun) when is_function(fun, 3) do
    pics = parts(items)
    n = length(pics)
    map_pictures(pics, fn pic, i -> Picture.coerce(fun.(pic, i / n, i)) end)
  end

  defp map_pictures(pics, fun), do: pics |> Enum.with_index(fun) |> Picture.group()

  def line(items, axis, opts), do: items |> parts() |> arrange_line(axis, opts)

  # to_art has already converted each cell, including user-defined protocols.
  @doc false
  def arrange_line(pictures, axis, opts) do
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

  def table(rows, opts, kind) do
    gap = Keyword.get(opts, :gap, 4)
    align = alignment(Keyword.get(opts, :align, :center), :row)

    widths =
      for cells when is_list(cells) <- rows, {cell, i} <- Enum.with_index(cells), reduce: %{} do
        widths -> Map.update(widths, i, G.width(cell.box), &max(&1, G.width(cell.box)))
      end

    widths = widths |> Enum.sort() |> Enum.map(&elem(&1, 1))
    cols = widths |> Enum.zip(offsets(widths, gap)) |> List.to_tuple()
    heights = Enum.map(rows, fn row -> largest(List.wrap(row), &G.height/1) end)

    [rows, heights, offsets(heights, gap)]
    |> Enum.zip_with(fn [row, h, top] ->
      if is_list(row) do
        row
        |> Enum.with_index(fn pic, i ->
          {w, left} = elem(cols, i)
          flush = if kind == :map, do: 1 - 2 * i, else: 0
          x = left + w / 2 + flush * (w - G.width(pic.box)) / 2
          center_at(pic, x, top + h / 2 + align * (h - G.height(pic.box)) / 2)
        end)
        |> Picture.group()
      else
        center_at(row, 0, top + h / 2)
      end
    end)
    |> Picture.group()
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
