defmodule FloretWeb.Gallery do
  @moduledoc """
  Animated homepage previews compiled once at build time from the same bundled
  sketches the playground opens. Only bundled IDs can select a sketch by URL.
  """

  alias FloretWeb.Playground.Examples

  @featured ~w(alpine_dusk paper_butterfly disco_garden fireworks fractal_tree fireflies truchet_tiles afterglow sunflower kaleidoscope aurora orrery)
  @entries for group <- Examples.groups(), example <- group.examples, into: %{}, do: {Atom.to_string(example.id), example}

  @garden_path "priv/examples/home/garden.exs"
  @external_resource @garden_path
  @garden_source @garden_path |> File.read!() |> String.trim_trailing()

  @sketches (for id <- @featured do
               %{source: source, label: label} = Map.fetch!(@entries, id)
               # A sketch that ends in save/2 shows the picture it saves.
               scene =
                 case Floret.Script.eval(source, file: "#{id}.exs") do
                   %Floret.Export{picture: picture} -> picture
                   scene -> scene
                 end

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

  def count, do: map_size(@entries)
  def sketches, do: @sketches
  def garden, do: @garden
  def source("garden"), do: @garden_source
  def source(id), do: get_in(@entries, [id, :source])
end
