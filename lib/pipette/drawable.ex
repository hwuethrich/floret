defprotocol Pipette.Drawable do
  @moduledoc """
  Describes how to draw a value as an immutable picture.

  Implement this protocol for a struct to give it a default appearance.
  Lists and other enumerables draw each element using its own implementation.
  """
  @fallback_to_any true
  @spec draw(t()) :: Pipette.Picture.t()
  def draw(value)
end

defimpl Pipette.Drawable, for: Pipette.Picture do
  def draw(pic), do: pic
end

defimpl Pipette.Drawable, for: [Integer, Float] do
  def draw(n) when n == 0, do: Pipette.Picture.empty()
  def draw(n), do: Pipette.Shapes.circle(n)
end

defimpl Pipette.Drawable, for: Atom do
  def draw(nil), do: Pipette.Picture.empty()
  def draw(atom), do: Pipette.Shapes.text(Atom.to_string(atom), [])
end

defimpl Pipette.Drawable, for: BitString do
  def draw(string), do: Pipette.Shapes.text(string, [])
end

defimpl Pipette.Drawable, for: Map do
  alias Pipette.Layout

  def draw(map) do
    map
    |> Layout.collect()
    |> Enum.sort()
    |> Enum.flat_map(fn {key, value} -> [key, value] end)
    |> Layout.in_grid(columns: 2, gap: 4)
  end
end

defimpl Pipette.Drawable, for: Any do
  def draw(items) do
    if Enumerable.impl_for(items) do
      Pipette.Layout.line(items, :row, gap: 4)
    else
      raise Protocol.UndefinedError, protocol: Pipette.Drawable, value: items
    end
  end
end
