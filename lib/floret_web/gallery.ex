defmodule FloretWeb.Gallery do
  @moduledoc """
  Animated homepage previews compiled once at build time from the same bundled
  sketches the playground opens. Only featured IDs can select a sketch by URL.
  """

  alias FloretWeb.HomeLive.Sketch
  alias FloretWeb.Playground.DocExamples
  alias FloretWeb.Playground.Examples

  @featured [:lace, :type_rings, :tunnel]
  @entries for group <- Examples.groups(), example <- group.examples, into: %{}, do: {example.id, example}

  @sources for id <- [:garden | @featured], into: %{}, do: {Atom.to_string(id), Map.fetch!(@entries, id).source}

  @sketches (for id <- @featured do
               %{source: source, label: label} = Map.fetch!(@entries, id)
               scene = Floret.Script.eval(source, file: "#{id}.exs")

               # Widen square scenes to fit the gallery without cutting off the artwork.
               {x, y, w, h} = scene.view
               width = max(w, h * 16 / 9)
               scene = %{scene | view: {x - (width - w) / 2, y, width, h}}
               reel = scene |> Floret.Asobi.to_reel() |> JSON.encode!()
               %{id: Atom.to_string(id), label: label, reel: reel}
             end)

  # Each equally spaced flower occupies one cell in a transparent strip.
  # The homepage can plant more copies without evaluating Elixir on each click.
  garden = Floret.Script.eval(@sources["garden"], file: "garden.exs")

  @garden %{
    count: Enum.count(garden.picture),
    reel: JSON.encode!(Floret.Asobi.to_reel(%{garden | background: Floret.Color.parse(:transparent)}))
  }

  # Keep the original download and ?example=jellyfish bookmark in sync with Learn.
  @data_chapter "docs/learn/drawing-with-data.md"
  @external_resource @data_chapter
  [jellyfish] =
    @data_chapter
    |> File.read!()
    |> DocExamples.scripts()
    |> Enum.filter(&String.contains?(&1, "defmodule Jelly do"))

  @jellyfish jellyfish

  # Build the download on the host so it also works offline. Only include
  # public sketches, never editor contents or the visitor's current draft.
  @license Path.expand("../../assets/vendor/asobi/LICENSE", __DIR__)
  @external_resource @license
  files =
    for group <- Examples.groups(), example <- group.examples do
      {~c"#{group.id}/#{example.id}.exs", example.source <> "\n"}
    end

  credits = """
  Open a sketch in the Floret playground by pasting its Elixir code and pressing Run.
  Floret was created by Hannes Wüthrich. The showcase sketches adapt examples from
  Hayato1031’s Asobi (https://github.com/Hayato1031/asobi). See ASOBI-LICENSE.
  """

  {:ok, {_, zip}} =
    :zip.create(
      ~c"floret-examples.zip",
      [
        {~c"README.txt", credits},
        {~c"ASOBI-LICENSE", File.read!(@license)},
        {~c"home/flower.exs", Sketch.flower().source <> "\n"},
        {~c"home/list.exs", Sketch.numbers().source <> "\n"},
        {~c"home/jellyfish.exs", @jellyfish <> "\n"} | files
      ],
      [:memory]
    )

  @archive "data:application/zip;base64," <> Base.encode64(zip)
  def archive, do: @archive
  def sketches, do: @sketches
  def garden, do: @garden
  def source("jellyfish"), do: @jellyfish
  def source(id), do: Map.get(@sources, id)
end
