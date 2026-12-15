defmodule PipetteWeb.Gallery do
  @moduledoc """
  Stills for the homepage, rendered once at build time from the same bundled
  sketches the playground opens. Only featured IDs can select a sketch by URL.
  """

  alias PipetteWeb.Playground.Examples

  @featured [lace: 0.42, type_rings: 0, tunnel: 0.42]
  @entries for group <- Examples.groups(), example <- group.examples, into: %{}, do: {example.id, example}

  @sources for {id, _} <- @featured, into: %{}, do: {Atom.to_string(id), Map.fetch!(@entries, id).source}

  @sketches (for {id, time} <- @featured do
               %{source: source, label: label} = Map.fetch!(@entries, id)
               {scene, _} = Code.eval_string(source, [], file: "#{id}.exs")

               # Widen square scenes to fit the gallery without cutting off the artwork.
               {x, y, w, h} = scene.view
               width = max(w, h * 16 / 9)
               scene = %{scene | view: {x - (width - w) / 2, y, width, h}}
               image = scene |> Pipette.to_svg(at: time) |> Base.encode64()

               %{id: Atom.to_string(id), label: label, image: "data:image/svg+xml;base64," <> image}
             end)

  def sketches, do: @sketches
  def source(id), do: Map.get(@sources, id)
end
