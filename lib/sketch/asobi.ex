defmodule Sketch.Asobi do
  @moduledoc "Encode a Sketch drawing as plain Asobi Canvas reel v1 data."

  def to_reel({:spin, seconds, drawing}) when is_number(seconds) and seconds > 0 do
    reel = fan_reel(drawing)
    word = %{"is" => "spin", "every" => seconds}
    %{reel | "scene" => ["word", word, reel["scene"], [-84, -84, 168, 168]]}
  end

  def to_reel(drawing), do: fan_reel(drawing)

  defp fan_reel({:colored, {:fan, count, {:move, x, y, {:ellipse, rx, ry}}}, palette})
       when is_integer(count) and count in 2..256 and is_list(palette) and palette != [] do
    size = length(palette)

    petals =
      for i <- 0..(count - 1) do
        angle = 2 * :math.pi() * i / count
        c = :math.cos(angle)
        s = :math.sin(angle)
        translated = ["move", x, y, ["draw", 0, rem(i, size)]]
        ["place", [c, s, -s, c, 0, 0], translated]
      end

    %{
      "asobi" => "canvas",
      "v" => 1,
      "fps" => 60,
      "view" => [-100, -100, 200, 200],
      "background" => [7, 8, 18, 1],
      "colors" => Enum.map(palette, fn {r, g, b} -> [r, g, b, 1] end),
      "gradients" => [],
      "looks" => for(i <- 0..(size - 1), do: %{"fill" => i}),
      "shapes" => [["ellipse", rx, ry]],
      "fonts" => [],
      "shared" => [],
      "code" => nil,
      "error" => nil,
      "scene" => ["group", petals]
    }
  end

  defp fan_reel(_) do
    raise ArgumentError,
          "Expected a Sketch drawing. Finish the fan with colored and optionally spin."
  end
end
