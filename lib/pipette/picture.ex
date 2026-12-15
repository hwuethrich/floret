defmodule Pipette.Picture do
  @moduledoc """
  An immutable scene tree. Each node caches its layout box and an upper
  bound on its distance from the origin, including motion. No renderer
  or mutable drawing context is involved.
  """
  alias Pipette.Geometry, as: G

  @enforce_keys [:node, :box, :radius]
  defstruct [:node, :box, :radius]

  @type t :: %__MODULE__{node: tuple() | :empty, box: G.box(), radius: number()}

  @doc false
  @spec new(tuple() | :empty, G.box(), number() | nil) :: t()
  def new(node, box, radius \\ nil) do
    %__MODULE__{node: node, box: box, radius: radius || G.reach(box)}
  end

  def empty, do: new(:empty, {0, 0, 0, 0})
  def wrap(pic, kind, value), do: %{pic | node: {kind, value, pic}}

  @doc "The immediate pictures of a composition, retaining placements and motions."
  @spec parts(t()) :: [t()]
  def parts(%{node: {:group, children}}), do: children
  def parts(%{node: :empty}), do: []

  # Placements and motion can follow a part. Splitting a composite effect
  # (such as opacity) would change overlaps and the bounds of the layer.
  def parts(%{node: {kind, param, %__MODULE__{} = child}} = pic) when kind in [:move, :place, :motion, :delay, :paint] do
    case parts(child) do
      [^child] ->
        [pic]

      children ->
        Enum.map(children, fn part ->
          case {kind, param} do
            {:move, {x, y}} -> move(part, x, y)
            {:place, m} -> place(part, m, nil)
            {:motion, word} -> Pipette.Motion.motion(part, word)
            _ -> wrap(part, kind, param)
          end
        end)
    end
  end

  def parts(pic), do: [pic]

  def group(children) do
    case Enum.reject(children, &(&1.node == :empty)) do
      [] ->
        empty()

      [first | rest] = pics ->
        {box, reach} =
          Enum.reduce(rest, {first.box, first.radius}, fn pic, {box, reach} ->
            {G.union(pic.box, box), max(pic.radius, reach)}
          end)

        new({:group, pics}, box, reach)
    end
  end

  def coerce(%__MODULE__{} = pic), do: pic

  def coerce(items) do
    if Enumerable.impl_for(items) do
      items |> Pipette.Layout.collect() |> Enum.map(&coerce/1) |> group()
    else
      raise ArgumentError, "Expected a Pipette drawing. Use draw(value) to draw data."
    end
  end

  def move(pic, opts) do
    {dx, dy} = opts |> Keyword.validate!([:right, :left, :down, :up]) |> G.offset()
    move(pic, dx, dy)
  end

  def move(pic, dx, dy) when is_number(dx) and is_number(dy) do
    pic = coerce(pic)

    if (dx == 0 and dy == 0) or pic.node == :empty do
      pic
    else
      new({:move, {dx, dy}, pic}, G.translate(pic.box, dx, dy))
    end
  end

  def move(_, _, _), do: raise(ArgumentError, "Expected numeric offsets for move")

  def rotate(pic, degrees, opts \\ []) do
    pic = coerce(pic)
    opts = Keyword.validate!(opts, around: :origin)
    {x, y} = G.anchor(pic.box, opts[:around])
    a = G.radians(degrees)
    c = :math.cos(a)
    s = :math.sin(a)

    if x == 0 and y == 0 do
      place(pic, {c, s, -s, c, 0, 0}, pic.radius)
    else
      place(pic, {c, s, -s, c, x - c * x + s * y, y - s * x - c * y}, nil)
    end
  end

  def scale(pic, factor, opts \\ [])
  def scale(pic, opts, []) when is_list(opts), do: scale(pic, 1, opts)

  def scale(pic, factor, opts) when is_number(factor) do
    pic = coerce(pic)
    opts = Keyword.validate!(opts, width: factor, height: factor, from: :origin)
    {x, y} = G.anchor(pic.box, opts[:from])
    {a, b} = {opts[:width], opts[:height]}
    place(pic, {a, 0, 0, b, x * (1 - a), y * (1 - b)}, nil)
  end

  defp place(%{node: :empty} = pic, _, _), do: pic
  defp place(pic, m, radius), do: new({:place, m, pic}, G.transform(pic.box, m), radius)
end

defimpl Enumerable, for: Pipette.Picture do
  def reduce(pic, acc, fun), do: Enumerable.List.reduce(Pipette.Picture.parts(pic), acc, fun)
  def count(pic), do: {:ok, length(Pipette.Picture.parts(pic))}
  def member?(_, _), do: {:error, __MODULE__}
  def slice(_), do: {:error, __MODULE__}
end
