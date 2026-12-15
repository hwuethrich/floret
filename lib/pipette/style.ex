defmodule Pipette.Style do
  @moduledoc "Paint, masking and compositing operations."
  alias Pipette.Color
  alias Pipette.Geometry
  alias Pipette.Picture
  alias Pipette.Shapes

  def colored(pic, colors, opts) do
    pic = Picture.coerce(pic)

    {colors, opts} =
      if is_list(colors) and Keyword.keyword?(colors) and colors != [],
        do: {nil, Keyword.merge(colors, opts)},
        else: {colors, opts}

    opts = Keyword.validate!(opts, [:from, :to, :angle, :around, all: false])

    if Enum.any?([:from, :to, :angle, :around], &Keyword.has_key?(opts, &1)) do
      colors = gradient_colors(List.wrap(colors), opts)
      Picture.wrap(pic, :gradient, {colors, opts[:angle] || 0, radial(opts[:around])})
    else
      palette = colors |> List.wrap() |> Color.palette() |> List.to_tuple()

      paint = fn p, i ->
        Picture.wrap(p, :paint, {elem(palette, rem(i, tuple_size(palette))), opts[:all]})
      end

      case pic.node do
        {:group, items} -> Picture.group(Enum.with_index(items, paint))
        _ -> paint.(pic, 0)
      end
    end
  end

  defp gradient_colors(colors, opts) do
    cond do
      opts[:from] || opts[:to] || length(colors) < 2 ->
        [a, b | _] = colors ++ [:crimson, :navy]
        Color.palette([opts[:from] || a, opts[:to] || b])

      length(colors) > 16 ->
        raise ArgumentError, "A gradient takes at most 16 colors"

      true ->
        Color.palette(colors)
    end
  end

  defp radial(nil), do: false
  defp radial(flag) when is_boolean(flag), do: flag

  defp radial({x, y, r}) when is_number(x) and is_number(y), do: {x, y, Geometry.positive!(r, "Gradient radius")}

  defp radial(_), do: raise(ArgumentError, "Use around: true or around: {x, y, radius}")

  def outlined(pic, color, opts), do: stroke_style(pic, color, opts, %{fill: nil})
  def stroke(pic, color, opts), do: stroke_style(pic, color, opts, %{})

  defp stroke_style(pic, color, opts, base) do
    {color, opts} = if is_list(color), do: {:auto, Keyword.merge(color, opts)}, else: {color, opts}
    width = Geometry.positive!(Keyword.validate!(opts, width: 1)[:width], "Stroke width")
    style = Map.merge(base, %{stroke: Color.parse(color), width: width})
    pic = Picture.coerce(pic)
    Picture.new({:style, style, pic}, Geometry.grow(pic.box, width / 2), pic.radius + width / 2)
  end

  def opacity(pic, alpha) do
    pic = Picture.coerce(pic)

    case Geometry.fraction!(alpha) do
      n when n == 1 -> pic
      n when n == 0 -> Picture.new({:space}, pic.box)
      _ -> Picture.wrap(pic, :alpha, alpha)
    end
  end

  def glowing(pic, size, opts) do
    size = Geometry.nonnegative!(size, "Glow size")
    color = Keyword.validate!(opts, [:color])[:color]
    effect(pic, {:glow, size, color && Color.parse(color)}, size * 3)
  end

  def blurred(pic, size), do: effect(pic, {:blur, Geometry.nonnegative!(size, "Blur")}, size * 3)

  def blended(pic, mode) when mode in [:screen, :multiply, :overlay, :lighten, :darken, :difference] do
    Picture.wrap(Picture.coerce(pic), :blend, mode)
  end

  def blended(_, _), do: raise(ArgumentError, "Unsupported blend mode")

  def shadowed(pic, opts) do
    opts = Keyword.validate!(opts, down: 2, right: 0, blur: 3, color: :black, opacity: 0.4)
    blur = Geometry.nonnegative!(opts[:blur], "Blur")
    {r, g, b, a} = Color.parse(opts[:color])
    color = {r, g, b, a * Geometry.fraction!(opts[:opacity])}
    {x, y} = {opts[:right], opts[:down]}
    effect(pic, {:shadow, x, y, blur, color}, 3 * blur + max(abs(x), abs(y)))
  end

  defp effect(pic, fx, extra) do
    pic = Picture.coerce(pic)
    Picture.new({:effect, fx, pic}, Geometry.grow(pic.box, extra))
  end

  def clipped_by(pic, nil) do
    pic = Picture.coerce(pic)
    {cx, cy} = Geometry.center(pic.box)
    radius = min(Geometry.width(pic.box), Geometry.height(pic.box)) * 0.4
    clipped_by(pic, Picture.move(Shapes.circle(radius), cx, cy))
  end

  def clipped_by(pic, mask) do
    mask = Picture.coerce(mask)
    Picture.new({:effect, {:clip, mask}, Picture.coerce(pic)}, mask.box, mask.radius)
  end

  def kaleidoscope(pic, n, opts) do
    pic = Picture.coerce(pic)
    Geometry.count!(n, 2..256)
    mirror = Keyword.validate!(opts, mirror: true)[:mirror]
    count = if mirror, do: n * 2, else: n
    arc = 360 / count
    points = [{0, 0} | for(i <- 0..12, do: Geometry.polar(pic.radius * 1.02, i * arc / 12))]
    mask = Shapes.path(points, closed: true, center: false)
    slice = clipped_by(pic, mask)

    copies =
      for i <- 0..(count - 1) do
        if mirror and rem(i, 2) == 1 do
          slice |> Picture.scale(width: -1) |> Picture.rotate((i + 1) * arc)
        else
          Picture.rotate(slice, i * arc)
        end
      end

    Picture.new({:tiles, copies}, Geometry.centered(2 * pic.radius, 2 * pic.radius), pic.radius)
  end

  def trail(pic, n, opts) do
    Geometry.count!(n, 1..256)
    gap = Geometry.nonnegative!(Keyword.validate!(opts, gap: 1 / 15)[:gap], "Trail gap")
    pic = Picture.coerce(pic)

    echoes =
      for i <- n..1//-1 do
        pic |> Pipette.Motion.delay(gap * i) |> opacity(0.55 * (n - i + 1) / n)
      end

    Picture.group(echoes ++ [pic])
  end
end
