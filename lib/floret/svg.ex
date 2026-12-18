defmodule Floret.SVG do
  @moduledoc """
  Render a still as SVG. Reuse the resolved paints and interned geometry
  from the Canvas compiler so both renderers inherit colors identically.
  """
  alias Floret.Asobi
  alias Floret.Frame
  alias Floret.Scene

  def render(pic, opts) do
    opts = Keyword.validate!(opts, at: 0)
    scene = if is_struct(pic, Scene) or is_struct(pic, Floret.Simulation), do: pic, else: Scene.new(pic, [])
    reel = scene |> Frame.at(opts[:at]) |> Asobi.to_reel()
    [x, y, w, h] = reel["view"]

    doc = %{
      colors: List.to_tuple(reel["colors"]),
      looks: List.to_tuple(reel["looks"]),
      fonts: List.to_tuple(reel["fonts"])
    }

    shapes =
      Enum.with_index(reel["shapes"], fn shape, i ->
        ~s(<g id="s#{i}">#{shape(shape, doc)}</g>)
      end)

    gradients = Enum.with_index(reel["gradients"], &gradient(&1, &2, doc))
    body = draw(reel["scene"], doc, "p")

    """
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="#{x} #{y} #{w} #{h}" stroke-linecap="round" stroke-linejoin="round">
    <defs>#{shapes}#{gradients}</defs>
    <rect x="#{x}" y="#{y}" width="#{w}" height="#{h}" fill="#{rgba(reel["background"])}"/>
    #{body}
    </svg>
    """
  end

  defp draw(["draw", s, l], doc, _) do
    look = elem(doc.looks, l)
    fill = paint(doc, look["fill"])
    stroke = paint(doc, look["stroke"])

    ~s(<use href="#s#{s}" fill="#{fill}" stroke="#{stroke}" stroke-width="#{look["width"] || 1}"/>)
  end

  defp draw([kind, items], doc, id) when kind in ["group", "tiles"] do
    items |> Enum.with_index(fn child, i -> draw(child, doc, "#{id}-#{i}") end) |> Enum.join()
  end

  defp draw(["move", x, y, pic], doc, id), do: ~s|<g transform="translate(#{x} #{y})">#{draw(pic, doc, id)}</g>|

  defp draw(["place", matrix, pic], doc, id),
    do: ~s|<g transform="matrix(#{Enum.join(matrix, " ")})">#{draw(pic, doc, id)}</g>|

  defp draw(["look", layer, pic], doc, id) do
    child = draw(pic, doc, id <> "x")

    case layer do
      %{"alpha" => a} ->
        ~s(<g opacity="#{a}">#{child}</g>)

      %{"blend" => mode} ->
        ~s(<g style="mix-blend-mode:#{mode}">#{child}</g>)

      %{"sheet" => [g, x, y, w, h]} ->
        mask(
          child,
          ~s|<rect x="#{x}" y="#{y}" width="#{w}" height="#{h}" fill="url(#g#{g})"/>|,
          id
        )

      %{"effects" => [["clip", clip]]} ->
        mask(draw(clip, doc, id <> "m"), child, id)

      %{"effects" => [effect]} ->
        ~s|<defs><filter id="#{id}" x="-200%" y="-200%" width="500%" height="500%">#{filter(effect, doc)}</filter></defs><g filter="url(##{id})">#{child}</g>|
    end
  end

  defp mask(window, child, id) do
    ~s|<defs><mask id="#{id}" style="mask-type:alpha">#{window}</mask></defs><g mask="url(##{id})">#{child}</g>|
  end

  defp filter(["blur", size], _), do: ~s(<feGaussianBlur stdDeviation="#{size}"/>)

  defp filter(["glow", size], _),
    do:
      ~s(<feGaussianBlur stdDeviation="#{size}" result="halo"/><feMerge><feMergeNode in="halo"/><feMergeNode in="SourceGraphic"/></feMerge>)

  defp filter(["glow", size, c], doc), do: filter(["shadow", 0, 0, size, c], doc)

  defp filter(["shadow", x, y, n, c], doc),
    do: ~s(<feDropShadow dx="#{x}" dy="#{y}" stdDeviation="#{n}" flood-color="#{paint(doc, c)}"/>)

  defp shape(["circle", r], _), do: ~s(<circle r="#{r}"/>)
  defp shape(["ellipse", x, y], _), do: ~s(<ellipse rx="#{x}" ry="#{y}"/>)

  defp shape(["rect", x, y, w, h], _), do: ~s(<rect x="#{x}" y="#{y}" width="#{w}" height="#{h}"/>)

  defp shape(["path", data, rule], _), do: ~s(<path d="#{path(data)}" fill-rule="#{rule}"/>)

  defp shape(["text", value, size, font, _, _, _], doc) do
    family = doc.fonts |> elem(font) |> Enum.join(",") |> escape()

    ~s(<text text-anchor="middle" dominant-baseline="central" font-size="#{size}" font-family="#{family}">#{escape(value)}</text>)
  end

  defp path([]), do: []

  defp path([op | data]) do
    {name, n} = elem({{"M", 2}, {"L", 2}, {"C", 6}, {"Q", 4}, {"Z", 0}}, op)
    {args, tail} = Enum.split(data, n)
    [name, Enum.join(args, " ") | path(tail)]
  end

  defp gradient(["linear", x, y, a, b, colors], i, doc),
    do:
      ~s(<linearGradient id="g#{i}" gradientUnits="userSpaceOnUse" x1="#{x}" y1="#{y}" x2="#{a}" y2="#{b}">#{stops(colors, doc)}</linearGradient>)

  defp gradient(["radial", x, y, r, colors], i, doc),
    do:
      ~s(<radialGradient id="g#{i}" gradientUnits="userSpaceOnUse" cx="#{x}" cy="#{y}" r="#{r}">#{stops(colors, doc)}</radialGradient>)

  defp stops(colors, doc) do
    Enum.with_index(colors, fn color, i ->
      ~s(<stop offset="#{i / (length(colors) - 1)}" stop-color="#{paint(doc, color)}"/>)
    end)
  end

  defp paint(_, nil), do: "none"
  defp paint(doc, id), do: rgba(elem(doc.colors, id))
  defp rgba(color), do: "rgba(#{Enum.join(color, ",")})"

  defp escape(s) do
    s
    |> String.replace("&", "&amp;")
    |> String.replace("<", "&lt;")
    |> String.replace(">", "&gt;")
    |> String.replace("\"", "&quot;")
  end
end
