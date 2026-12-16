defmodule Floret.Docs.Markdown do
  @moduledoc """
  ExDoc adapter for trusted, executable Floret examples. Loaded only by mix docs.
  """
  @behaviour ExDoc.Markdown

  alias ExDoc.Markdown.Earmark

  @impl true
  defdelegate available?(), to: Earmark

  @impl true
  def to_ast(markdown, opts) do
    markdown
    |> Earmark.to_ast(opts)
    |> Enum.map(&render(&1, opts))
  end

  defp render({:pre, attrs, [{:code, [class: "floret"], [source], meta}], block}, opts) do
    location = Keyword.take(opts, [:file, :line])
    value = Floret.Script.eval("import Floret\n" <> source, location)
    scene = scene(value)
    code = {:pre, attrs, [{:code, [class: "elixir"], [source], meta}], block}

    {:figure, [class: "floret-example"], [code, preview(scene, source)], %{}}
  rescue
    error ->
      Mix.raise("""
      Floret example failed in #{opts[:file]} near line #{opts[:line]}:
      #{source}

      #{Exception.message(error)}
      """)
  end

  defp render({tag, attrs, children, meta}, opts) do
    {tag, attrs, Enum.map(children, &render(&1, opts)), meta}
  end

  defp render(text, _opts), do: text

  defp scene(%Floret.Export{picture: picture}), do: scene(picture)
  defp scene(%Floret.Scene{} = scene), do: scene
  defp scene(picture), do: Floret.show(picture)

  defp preview(scene, source) do
    # Keep SVG references local to each image. A still also works without JS.
    still = Floret.at(scene)
    url = "data:image/svg+xml;base64," <> Base.encode64(Floret.to_svg(still))
    alt = source |> String.split("\n", parts: 2) |> hd() |> String.trim_leading("# ")
    image = {:img, [src: url, alt: alt, loading: "lazy"], [], %{}}

    attrs =
      if still.picture == scene.picture and is_nil(scene.song) do
        []
      else
        {reel, sliders} = Floret.Asobi.compile(scene)
        ["data-reel": JSON.encode!(reel), "data-sliders": JSON.encode!(sliders)]
      end

    {:div, [class: "floret-preview"] ++ attrs, [image], %{}}
  end
end
