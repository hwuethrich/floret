defmodule Sketch do
  @moduledoc """
  Build an immutable drawing by translating an ellipse, arranging copies in
  a fan and coloring the result. Optionally spin the whole fan.
  """

  defguardp positive(n) when is_number(n) and n > 0

  @doc "An ellipse centered at the origin, specified by its two radii."
  def ellipse(rx, ry) when positive(rx) and positive(ry), do: {:ellipse, rx, ry}
  def ellipse(_, _), do: raise(ArgumentError, "Ellipse radii must be positive numbers")

  @doc "Translate an ellipse before rotating its copies."
  def move({:ellipse, _, _} = shape, x, y) when is_number(x) and is_number(y),
    do: {:move, x, y, shape}

  def move(_, _, _), do: raise(ArgumentError, "Use move on an ellipse with numeric offsets")

  @doc "Make 2 to 256 copies of a translated ellipse."
  def repeat({:move, _, _, _} = shape, count) when is_integer(count) and count in 2..256,
    do: {:repeat, count, shape}

  def repeat({:move, _, _, _}, _),
    do: raise(ArgumentError, "Repeat count must be an integer from 2 to 256")

  def repeat(_, _), do: raise(ArgumentError, "Use move before repeat")

  @doc "Distribute the copies evenly around the origin."
  def in_fan({:repeat, count, shape}), do: {:fan, count, shape}
  def in_fan(_), do: raise(ArgumentError, "Use repeat before in_fan")

  @doc "Cycle through a nonempty list of #RRGGBB colors."
  def colored({:fan, _, _} = fan, [_ | _] = palette) when is_list(palette),
    do: {:colored, fan, Enum.map(palette, &parse_color/1)}

  def colored({:fan, _, _}, _),
    do: raise(ArgumentError, "Give colored a nonempty list of #RRGGBB colors")

  def colored(_, _), do: raise(ArgumentError, "Use in_fan before colored")

  @doc "Rotate a colored fan clockwise once every given number of seconds."
  def spin({:colored, _, _} = drawing, every: seconds) when positive(seconds),
    do: {:spin, seconds, drawing}

  def spin({:colored, _, _}, _),
    do: raise(ArgumentError, "Use spin(every: seconds) with a positive period")

  def spin(_, _), do: raise(ArgumentError, "Use colored before spin")

  defp parse_color("#" <> hex) when byte_size(hex) == 6 do
    case Base.decode16(hex, case: :mixed) do
      {:ok, <<r, g, b>>} -> {r, g, b}
      :error -> invalid_color()
    end
  end

  defp parse_color(_), do: invalid_color()
  defp invalid_color, do: raise(ArgumentError, "Expected a six-digit hex color like #ff5c7d")
end
