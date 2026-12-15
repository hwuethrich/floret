defmodule PipetteWeb.Gallery do
  @moduledoc """
  Animated homepage previews compiled once at build time from the same bundled
  sketches the playground opens. Only featured IDs can select a sketch by URL.
  """

  alias PipetteWeb.HomeLive.Sketch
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

  @jellyfish elem(PipetteWeb.GuideLive.Examples.get(:jellyfish), 0)

  # Build the download on the host so it also works offline. Only include
  # public sketches, never editor contents or the visitor's current draft.
  @external_resource Path.expand("../../public/vendor/asobi/LICENSE", __DIR__)
  files =
    for group <- Examples.groups(), example <- group.examples do
      {~c"#{group.id}/#{example.id}.exs", example.source <> "\n"}
    end

  credits = """
  Open a sketch in the Pipette playground by pasting its Elixir code and pressing Run.
  Pipette was created by Hannes Wüthrich. The showcase sketches adapt examples from
  Hayato1031’s Asobi (https://github.com/Hayato1031/asobi). See ASOBI-LICENSE.
  """

  {:ok, {_, zip}} =
    :zip.create(
      ~c"pipette-examples.zip",
      [
        {~c"README.txt", credits},
        {~c"ASOBI-LICENSE", File.read!(@external_resource)},
        {~c"home/flower.exs", Sketch.flower().source <> "\n"},
        {~c"home/list.exs", Sketch.numbers().source <> "\n"},
        {~c"home/jellyfish.exs", @jellyfish <> "\n"} | files
      ],
      [:memory]
    )

  @archive "data:application/zip;base64," <> Base.encode64(zip)
  def archive, do: @archive
  def sketches, do: @sketches
  def source("jellyfish"), do: @jellyfish
  def source(id), do: Map.get(@sources, id)
end
