defmodule Floret.Picture do
  @moduledoc """
  An immutable scene tree. Each node caches its layout box and an upper
  bound on its distance from the origin, including motion. No renderer
  or mutable drawing context is involved.

  Pictures implement `Enumerable`. Use `Enum.map/2` to change the pieces
  of a composition and `Floret.group/1` to layer them again.

  ```floret
  # A row of stars with increasing tilt
  star(5, 10)
  |> repeat(5)
  |> in_row(gap: 6)
  |> Enum.with_index(fn star, i ->
    rotate(star, i * 12, around: :center)
  end)
  |> group()
  |> colored(:gold)
  ```
  """
  alias Floret.Geometry, as: G

  @enforce_keys [:node, :box, :radius]
  defstruct [:node, :box, :radius]

  @typedoc "The top-left coordinates, width and height of a layout box."
  @type box :: {number(), number(), number(), number()}
  @type t :: %__MODULE__{node: tuple() | :empty, box: box(), radius: number()}

  @doc false
  @spec new(tuple() | :empty, box(), number() | nil) :: t()
  def new(node, box, radius \\ nil) do
    %__MODULE__{node: node, box: box, radius: radius || G.reach(box)}
  end

  @doc false
  def empty, do: new(:empty, {0, 0, 0, 0})

  @doc false
  def wrap(pic, kind, value), do: %{pic | node: {kind, value, pic}}

  @doc """
  Return the immediate pictures of a composition, retaining placements and motions.

  Use `Enum.to_list/1` for the same list through the `Enumerable` protocol.

  ```elixir
  row = Floret.in_row([Floret.star(), Floret.heart()])
  length(Floret.Picture.parts(row)) # 2
  ```
  """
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
            {:motion, word} -> Floret.Motion.motion(part, word)
            _ -> wrap(part, kind, param)
          end
        end)
    end
  end

  def parts(pic), do: [pic]

  @doc false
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

  @doc false
  def coerce(%__MODULE__{} = pic), do: pic
  # Inside another picture a simulation plays its pre-rendered frames.
  def coerce(sim) when is_struct(sim, Floret.Simulation), do: Floret.Simulation.bake(sim)

  def coerce(items) do
    cond do
      # A struct with its own Floret.Drawable implementation draws itself.
      # Plain data such as numbers and text still needs an explicit draw/1.
      own_drawing?(items) ->
        items |> Floret.Drawable.draw() |> coerce()

      Enumerable.impl_for(items) ->
        items |> Floret.Layout.collect() |> Enum.map(&coerce/1) |> group()

      is_struct(items) ->
        raise ArgumentError,
              "Expected a Floret drawing. Implement Floret.Drawable for #{inspect(items.__struct__)} to draw it."

      true ->
        raise ArgumentError, "Expected a Floret drawing. Use draw(value) to draw data."
    end
  end

  defp own_drawing?(value) when is_struct(value), do: Floret.Drawable.impl_for(value) not in [nil, Floret.Drawable.Any]

  defp own_drawing?(_value), do: false

  @doc false
  def move(pic, opts) do
    {dx, dy} = opts |> Keyword.validate!([:right, :left, :down, :up]) |> G.offset()
    move(pic, dx, dy)
  end

  @doc false
  def move(pic, dx, dy) when is_number(dx) and is_number(dy) do
    pic = coerce(pic)

    if (dx == 0 and dy == 0) or pic.node == :empty do
      pic
    else
      new({:move, {dx, dy}, pic}, G.translate(pic.box, dx, dy))
    end
  end

  def move(_, _, _), do: raise(ArgumentError, "Expected numeric offsets for move")

  @doc false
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

  @doc false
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

defimpl Enumerable, for: Floret.Picture do
  def reduce(pic, acc, fun), do: Enumerable.List.reduce(Floret.Picture.parts(pic), acc, fun)
  def count(pic), do: {:ok, length(Floret.Picture.parts(pic))}
  def member?(_, _), do: {:error, __MODULE__}
  def slice(_), do: {:error, __MODULE__}
end
