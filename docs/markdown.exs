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
    path = "../" <> Router.doc_example_path(DocExamples.load_key(script))
    attrs = [class: "floret-open", href: path, target: "_blank", rel: "noopener"]
    icon = {:i, [class: "ri-external-link-line", "aria-hidden": "true"], [], %{}}
    {:a, attrs, ["Open in playground", icon], %{}}
  end

  defp scene(%Floret.Export{picture: picture}), do: scene(picture)
  defp scene(%Floret.Scene{} = scene), do: scene
  # The docs play the pre-rendered frames. The playground link runs it live.
  defp scene(%Floret.Simulation{} = sim), do: Floret.Simulation.bake_scene(sim)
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
        ["data-reel": JSON.encode!(Floret.Asobi.to_reel(scene))]
      end

    {:div, [class: "floret-preview"] ++ attrs, [image], %{}}
  end

  defp svg_url(scene), do: "data:image/svg+xml;base64," <> Base.encode64(Floret.to_svg(scene))

  # Precompute a still for each step of a single small slider. Leave large
  # ranges and combinations of sliders to the playground so the page stays small.
  defp variants([%{min: low, max: high, step: step} = spec], evaluate, default) when (high - low) / step < 24 do
    count = round((high - low) / step)

    images =
      for i <- 0..count do
        n = if is_integer(step), do: low + i * step, else: Float.round(low + i * step, 10)

        if n == spec.default do
          default
        else
          {scene, _} = evaluate.(%{spec.name => n})
          svg_url(scene)
        end
      end

    ["data-stills": JSON.encode!(%{spec: Map.delete(spec, :value), images: images})]
  end

  defp variants(_, _, _), do: []
end
