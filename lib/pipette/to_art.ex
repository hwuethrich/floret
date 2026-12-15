defprotocol Pipette.ToArt do
  @moduledoc """
  Convert a value to a picture. Implement this for a domain struct to give
  it a visual representation, including inside lists and tables.
  """
  @fallback_to_any true
  @spec to_art(t, keyword()) :: Pipette.Picture.t()
  def to_art(value, options)
end

defimpl Pipette.ToArt, for: Pipette.Picture do
  def to_art(pic, _), do: pic
end

defimpl Pipette.ToArt, for: [Integer, Float] do
  alias Pipette.Geometry
  alias Pipette.Picture
  alias Pipette.Shapes
  alias Pipette.Style

  def to_art(n, _) when n == 0, do: Picture.empty()

  def to_art(n, opts) do
    pic =
      case opts[:as] do
        nil ->
          Shapes.circle(abs(n))

        fun when is_function(fun, 1) ->
          Picture.coerce(fun.(abs(n)))

        %Picture{} = shape ->
          size = Geometry.positive!(Geometry.size(shape.box), "Template size")
          Picture.scale(shape, 2 * abs(n) / size)

        _ ->
          raise ArgumentError, "Use as: with a picture or a unary function"
      end

    if n < 0, do: Style.outlined(pic, :auto, width: min(abs(n) / 3, 1)), else: pic
  end
end

defimpl Pipette.ToArt, for: Atom do
  def to_art(nil, _), do: Pipette.Picture.empty()
  def to_art(atom, opts), do: Pipette.ToArt.to_art(Atom.to_string(atom), opts)
end

defimpl Pipette.ToArt, for: BitString do
  def to_art(string, opts), do: Pipette.Shapes.text(string, Keyword.take(opts, [:size, :font]))
end

defimpl Pipette.ToArt, for: [List, Range, Any] do
  alias Pipette.Layout
  alias Pipette.ToArt

  def to_art(items, opts) do
    if !Enumerable.impl_for(items),
      do: raise(Protocol.UndefinedError, protocol: ToArt, value: items)

    items = Layout.collect(items)
    cell_opts = Keyword.drop(opts, [:gap, :align])
    cell = &ToArt.to_art(&1, cell_opts)

    if Enum.any?(items, &is_list/1) do
      rows =
        Enum.map(items, fn row ->
          if is_list(row), do: row |> Layout.collect() |> Enum.map(cell), else: cell.(row)
        end)

      Layout.table(rows, opts, :list)
    else
      items
      |> Enum.map(cell)
      |> Layout.arrange_line(:row,
        gap: Keyword.get(opts, :gap, 4),
        align: Keyword.get(opts, :align, :center)
      )
    end
  end
end

defimpl Pipette.ToArt, for: Map do
  alias Pipette.Layout
  alias Pipette.ToArt

  def to_art(map, opts) do
    cell_opts = Keyword.drop(opts, [:align, :gap])

    rows =
      for {key, value} <- map |> Layout.collect() |> Enum.sort() do
        [ToArt.to_art(key, []), ToArt.to_art(value, cell_opts)]
      end

    Layout.table(rows, opts, :map)
  end
end
