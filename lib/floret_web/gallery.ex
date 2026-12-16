defmodule FloretWeb.Gallery do
  @moduledoc """
  Animated homepage previews compiled once at build time from the same bundled
  sketches the playground opens. Only bundled IDs can select a sketch by URL.
  """

  alias FloretWeb.HomeLive.Sketch
  alias FloretWeb.Playground.Examples

  @featured ~w(alpine_dusk paper_butterfly disco_garden)
  @entries for group <- Examples.groups(), example <- group.examples, into: %{}, do: {Atom.to_string(example.id), example}

  @garden_path "priv/examples/home/garden.exs"
  @external_resource @garden_path
  @garden_source @garden_path |> File.read!() |> String.trim_trailing()

  @sketches (for id <- @featured do
               %{source: source, label: label} = Map.fetch!(@entries, id)
               scene = Floret.Script.eval(source, file: "#{id}.exs")

               # The gallery draws the scene directly, without loading music.
               reel = %{scene | song: nil} |> Floret.Asobi.to_reel() |> JSON.encode!()
               %{id: id, label: label, reel: reel, music: not is_nil(scene.song)}
             end)

  # Each equally spaced flower occupies one cell in a transparent strip.
  # The homepage can plant more copies without evaluating Elixir on each click.
  garden = Floret.Script.eval(@garden_source, file: "garden.exs")

  @garden %{
    count: Enum.count(garden.picture),
    reel: JSON.encode!(Floret.Asobi.to_reel(%{garden | background: Floret.Color.parse(:transparent)}))
  }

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
  Start with basics/hello_floret.exs. Disco garden and Afterglow use the playground's built-in music.
  Hannes Wüthrich created Floret as a tribute to Hayato1031’s asobi.
  Fireworks adapts hanabi.rb from https://github.com/Hayato1031/asobi. See ASOBI-LICENSE.
  """

  {:ok, {_, zip}} =
    :zip.create(
      ~c"floret-examples.zip",
      [
        {~c"README.txt", credits},
        {~c"ASOBI-LICENSE", File.read!(@license)},
        {~c"home/garden.exs", @garden_source <> "\n"},
        {~c"home/flower.exs", Sketch.flower().source <> "\n"},
        {~c"home/list.exs", Sketch.numbers().source <> "\n"} | files
      ],
      [:memory]
    )

  @archive "data:application/zip;base64," <> Base.encode64(zip)
  def archive, do: @archive
  def count, do: map_size(@entries)
  def sketches, do: @sketches
  def garden, do: @garden
  def source("garden"), do: @garden_source
  def source(id), do: get_in(@entries, [id, :source])
end
