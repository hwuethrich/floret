defmodule Floret.Docs.Markdown do
  @moduledoc """
  ExDoc adapter for trusted, executable Floret examples. Loaded only by mix docs.
  """
  @behaviour ExDoc.Markdown

  alias ExDoc.Markdown.Earmark
  alias Floret.Slider
  alias FloretWeb.Playground.DocExamples
  alias FloretWeb.Router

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
    script = DocExamples.script(source)

    evaluate = fn values ->
      Slider.collect(values, fn -> script |> Floret.Script.eval(location) |> scene() end)
    end

    {scene, controls} = evaluate.(%{})
    code = {:pre, attrs, [{:code, [class: "elixir"], [source], meta}], block}
    column = {:div, [class: "floret-source"], [code, playground_link(script)], %{}}

    {:figure, [class: "floret-example"], [column, preview(scene, source, controls, evaluate)], %{}}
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

  defp playground_link(script) do
    # ExDoc checks extensionless links as references to other guides.
    path = "../" <> Router.playground_path() <> "/index.html?doc=" <> DocExamples.id(script)
    attrs = [class: "floret-open", href: path, target: "_blank", rel: "noopener"]
    icon = {:i, [class: "ri-external-link-line", "aria-hidden": "true"], [], %{}}
    {:a, attrs, ["Open in playground", icon], %{}}
  end

  defp scene(%Floret.Export{picture: picture}), do: scene(picture)
  defp scene(%Floret.Scene{} = scene), do: scene
  defp scene(picture), do: Floret.show(picture)

  defp preview(scene, source, controls, evaluate) do
    # Keep SVG references local to each image. A still also works without JS.
    still = Floret.at(scene)
    url = svg_url(still)
    alt = source |> String.split("\n", parts: 2) |> hd() |> String.trim_leading("# ")
    image = {:img, [src: url, alt: alt, loading: "lazy"], [], %{}}

    attrs =
      if still.picture == scene.picture and is_nil(scene.song) and scene.screen == %{} and is_nil(scene.grain) do
        variants(controls, evaluate, url)
      else
        {reel, sliders} = Floret.Asobi.compile(scene)
        ["data-reel": JSON.encode!(reel), "data-sliders": JSON.encode!(sliders)]
      end

    {:div, [class: "floret-preview"] ++ attrs, [image], %{}}
  end

  defp svg_url(scene), do: "data:image/svg+xml;base64," <> Base.encode64(Floret.to_svg(scene))

  # Precompute small value/1 sliders. Leave large ranges and combinations
  # of controls to the playground so the static page stays small.
  defp variants([%{min: low, max: high, step: step} = spec], evaluate, default)
       when is_integer(step) and high - low < 24 * step do
    images =
      for n <- low..high//step, into: %{} do
        if n == spec.default do
          {n, default}
        else
          {scene, _} = evaluate.(%{spec.name => n})
          {n, svg_url(scene)}
        end
      end

    ["data-stills": JSON.encode!(%{spec: spec, images: images})]
  end

  defp variants(_, _, _), do: []
end
