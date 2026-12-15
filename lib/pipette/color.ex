defmodule Pipette.Color do
  @moduledoc "CSS names, hex colors and numeric RGBA colors."
  @external_resource Path.join(__DIR__, "css_colors.txt")
  @names (for line <- File.stream!(@external_resource), into: %{} do
            [name, hex] = String.split(line)
            {name, "#" <> hex}
          end)

  def rgb(r, g, b, a \\ 1) when r in 0..255 and g in 0..255 and b in 0..255 do
    {r, g, b, Pipette.Geometry.fraction!(a)}
  end

  def hsl(h, s, l) when is_number(h) and is_number(s) and is_number(l) do
    h = h / 30
    l = min(1, max(0, l / 100))
    amp = min(1, max(0, s / 100)) * min(l, 1 - l)

    channel = fn offset ->
      k = h + offset - 12 * :math.floor((h + offset) / 12)
      round(255 * (l - amp * max(-1, min(1, min(k - 3, 9 - k)))))
    end

    rgb(channel.(0), channel.(8), channel.(4))
  end

  def parse(:auto), do: :auto
  def parse(:transparent), do: {0, 0, 0, 0}
  def parse({r, g, b}), do: rgb(r, g, b)
  def parse({r, g, b, a}), do: rgb(r, g, b, a)
  def parse(name) when is_atom(name), do: parse(Atom.to_string(name))

  def parse("#" <> hex) do
    case Base.decode16(hex, case: :mixed) do
      {:ok, <<r, g, b>>} -> {r, g, b, 1}
      {:ok, <<r, g, b, a>>} -> {r, g, b, a / 255}
      _ -> raise ArgumentError, "Expected a six-digit hex color like #ff5c7d or #RRGGBBAA"
    end
  end

  def parse(name) when is_binary(name) do
    case Map.fetch(@names, String.downcase(name)) do
      {:ok, hex} -> parse(hex)
      :error -> raise ArgumentError, "Unknown color #{inspect(name)}"
    end
  end

  def parse(_), do: raise(ArgumentError, "Expected a color name, RGB tuple or hex color")

  def palette([_ | _] = colors), do: Enum.map(colors, &parse/1)
  def palette(_), do: raise(ArgumentError, "Give colored a nonempty palette of colors")

  # Like the player, interpolate hue along the shorter arc in OKLCH.
  def mix(a, b, t) do
    {l1, c1, h1, a1} = oklch(a)
    {l2, c2, h2, a2} = oklch(b)
    alpha = a1 * (1 - t) + a2 * t
    u = if alpha > 0, do: t * a2 / alpha, else: t
    l = l1 + (l2 - l1) * u
    c = c1 + (c2 - c1) * u
    delta = :math.atan2(:math.sin(h2 - h1), :math.cos(h2 - h1))
    hue = if c > 0, do: h1 + delta * u * c2 / c, else: h1
    x = c * :math.cos(hue)
    y = c * :math.sin(hue)
    p = (l + 0.3963377774 * x + 0.2158037573 * y) ** 3
    q = (l - 0.1055613458 * x - 0.0638541728 * y) ** 3
    r = (l - 0.0894841775 * x - 1.291485548 * y) ** 3

    {srgb(4.0767416621 * p - 3.3077115913 * q + 0.2309699292 * r),
     srgb(-1.2684380046 * p + 2.6097574011 * q - 0.3413193965 * r),
     srgb(-0.0041960863 * p - 0.7034186147 * q + 1.707614701 * r), alpha}
  end

  defp oklch({red, green, blue, alpha}) do
    [r, g, b] = Enum.map([red, green, blue], &linear(&1 / 255))
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    x = 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s
    y = 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s

    {0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s, :math.sqrt(x * x + y * y),
     :math.atan2(y, x), alpha}
  end

  defp linear(v) when v <= 0.04045, do: v / 12.92
  defp linear(v), do: ((v + 0.055) / 1.055) ** 2.4

  defp srgb(n) do
    v = max(0, min(1, n))
    round(255 * if(v <= 0.0031308, do: 12.92 * v, else: 1.055 * v ** (1 / 2.4) - 0.055))
  end
end
