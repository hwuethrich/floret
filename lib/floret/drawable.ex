defprotocol Floret.Drawable do
  @moduledoc """
  Describes how to draw a value as an immutable picture.

  Implement this protocol for a struct to give it a default appearance.
  Lists and other enumerables draw each element using its own implementation.
  Here the number of rays belongs to the data. The drawing code lives in
  one implementation that works for both a single sun and a whole row.

  ```floret
  # Three suns with different numbers of rays
  import Floret

  defmodule Sun do
    defstruct rays: 8
  end

  defimpl Floret.Drawable, for: Sun do
    def draw(%Sun{rays: count}) do
      rays =
        rect(2, 5)
        |> move(up: 12)
        |> repeat(count)
        |> in_fan()

      [circle(7), rays]
      |> group()
      |> colored(:gold)
    end
  end

  [%Sun{rays: 5}, %Sun{}, %Sun{rays: 12}]
  |> draw()
  ```

  Once implemented, the struct works anywhere a picture does, so
  `%Sun{} |> move(right: 20) |> spin(every: 4)` needs no `draw/1`.
  Numbers, text, atoms and maps still need an explicit `draw/1`, so a
  value in the wrong argument raises an error instead of drawing.

  In a Mix project, put the struct and its implementation in a source
  file and import `Floret` inside the implementation. The playground
  also accepts a struct literal immediately after the module definition.
  """
  @fallback_to_any true
  @doc """
  Convert a value to a picture. Use `Floret.draw/1` to dispatch by type.

  ```floret
  # A disc, a digit and a word
  [8, "8", :eight]
  |> Floret.Drawable.draw()
  |> colored([:coral, :gold, :turquoise])
  |> show(margin: 6)
  ```
  """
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
