defmodule PipetteWeb.Gallery do
  @moduledoc """
  Animated homepage previews compiled once at build time from the same bundled
  sketches the playground opens. Only featured IDs can select a sketch by URL.
  """

  alias PipetteWeb.Playground.Examples

  @featured [:lace, :type_rings, :tunnel]
  @entries for group <- Examples.groups(), example <- group.examples, into: %{}, do: {example.id, example}

  @sources for id <- @featured, into: %{}, do: {Atom.to_string(id), Map.fetch!(@entries, id).source}

  @sketches (for id <- @featured do
               %{source: source, label: label} = Map.fetch!(@entries, id)
               scene = Pipette.Script.eval(source, file: "#{id}.exs")

               # Widen square scenes to fit the gallery without cutting off the artwork.
               {x, y, w, h} = scene.view
               width = max(w, h * 16 / 9)
               scene = %{scene | view: {x - (width - w) / 2, y, width, h}}
               reel = scene |> Pipette.Asobi.to_reel() |> JSON.encode!()
               %{id: Atom.to_string(id), label: label, reel: reel}
             end)

  def sketches, do: @sketches
  def source("jellyfish"), do: :jellyfish |> PipetteWeb.GuideLive.Examples.get() |> elem(0)
  def source(id), do: Map.get(@sources, id)
end
