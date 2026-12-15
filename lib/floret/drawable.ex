defprotocol Floret.Drawable do
  @moduledoc """
  Describes how to draw a value as an immutable picture.

  Implement this protocol for a struct to give it a default appearance.
  Lists and other enumerables draw each element using its own implementation.
  """
  @fallback_to_any true
  @spec draw(t()) :: Floret.Picture.t()
  def draw(value)
end

defimpl Floret.Drawable, for: Floret.Picture do
  def draw(pic), do: pic
end

defimpl Floret.Drawable, for: [Integer, Float] do
  def draw(n) when n == 0, do: Floret.Picture.empty()
  def draw(n), do: Floret.Shapes.circle(n)
end

defimpl Floret.Drawable, for: Atom do
  def draw(nil), do: Floret.Picture.empty()
  def draw(atom), do: Floret.Shapes.text(Atom.to_string(atom), [])
end

defimpl Floret.Drawable, for: BitString do
  def draw(string), do: Floret.Shapes.text(string, [])
end

defimpl Floret.Drawable, for: Map do
  alias Floret.Layout

  def draw(map) do
    map
    |> Layout.collect()
    |> Enum.sort()
    |> Enum.flat_map(fn {key, value} -> [key, value] end)
    |> Layout.in_grid(columns: 2, gap: 4)
  end
end

defimpl Floret.Drawable, for: Any do
  def draw(items) do
    if Enumerable.impl_for(items) do
      Floret.Layout.line(items, :row, gap: 4)
    else
      raise Protocol.UndefinedError, protocol: Floret.Drawable, value: items
    end
  end
end
