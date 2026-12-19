defmodule FloretWeb.Playground.Examples do
  @moduledoc """
  Ordered playground examples, embedded at compile time for offline use.

  Each example has a difficulty `level` from 1 to 3 and the `features` it
  shows off. `still` picks the moment in seconds for its thumbnail, for
  sketches that start out empty. The description and the Floret functions
  each sketch calls are read from its source for the examples page search.
  """

  @directory Path.expand("../../../priv/examples", __DIR__)

  @features [:animation, :interactive, :sliders, :sound, :simulation]

  @sections [
    {:basics, "Getting started",
     [
       hello_floret: {"Hello, Floret", level: 1, features: [:animation]},
       inchworm: {"Inchworm", level: 1, features: [:animation]},
       color_theory: {"Color theory", level: 1, features: [:sliders]},
       boing: {"Boing!", level: 1, features: [:animation]},
       fireflies: {"Fireflies", level: 1, features: [:animation]},
       comet_tails: {"Comet tails", level: 1, features: [:animation]},
       clock: {"Clock", level: 2, features: [:animation]},
       aurora: {"Aurora", level: 2, features: [:animation]}
     ]},
    {:patterns, "Generative art",
     [
       sunflower: {"Sunflower", level: 1, features: [:animation, :sliders]},
       truchet_tiles: {"Truchet tiles", level: 1, features: [:sliders]},
       alpine_dusk: {"Alpine dusk", level: 2, features: [:animation, :sliders]},
       paper_butterfly: {"Paper butterfly", level: 2, features: [:animation]},
       string_art: {"String art", level: 1, features: [:sliders]},
       chladni_plates: {"Chladni plates", level: 2, features: [:sliders]},
       fractal_tree: {"Fractal tree", level: 2, features: [:animation, :sliders]},
       maze: {"Maze", level: 3, features: [:animation, :sliders]},
       moire: {"Moiré", level: 1, features: [:animation, :sliders]},
       harmonograph: {"Harmonograph", level: 2, features: [:animation, :sliders], still: 10},
       hex_quilt: {"Hex quilt", level: 2, features: [:animation, :sliders, :simulation]}
     ]},
    {:interactive, "Play with it",
     [
       whos_there: {"Who’s there?", level: 1, features: [:animation, :interactive]},
       kaleidoscope: {"Kaleidoscope", level: 1, features: [:animation, :sliders]},
       lights_out: {"Lights out", level: 2, features: [:animation, :interactive]},
       pebbles: {"Pebbles", level: 2, features: [:animation, :interactive, :simulation], still: 2},
       paper_boat: {"Paper boat", level: 2, features: [:animation, :interactive, :simulation], still: 5},
       pocket_drums: {"Pocket drums", level: 1, features: [:animation, :interactive, :sound]},
       sing_to_me: {"Sing to me", level: 1, features: [:animation, :interactive, :sound]},
       glass_harp: {"Glass harp", level: 1, features: [:animation, :interactive, :sound]},
       falling_sand: {"Falling sand", level: 3, features: [:animation, :interactive, :simulation], still: 5}
     ]},
    {:advanced, "Going further",
     [
       orrery: {"Orrery", level: 2, features: [:animation]},
       fireworks: {"Fireworks", level: 2, features: [:animation]},
       cellular_automata: {"Cellular automata", level: 2, features: [:sliders]},
       game_of_life: {"Game of Life", level: 2, features: [:animation, :interactive, :simulation]},
       off_air: {"Off air", level: 2, features: [:animation, :interactive, :sliders]},
       disco_garden: {"Disco garden", level: 2, features: [:animation, :interactive, :sound]},
       afterglow: {"Afterglow", level: 3, features: [:animation, :interactive, :sliders, :sound]},
       suminagashi: {"Suminagashi", level: 3, features: [:animation, :interactive, :sliders, :simulation], still: 5},
       event_horizon: {"Event horizon", level: 3, features: [:animation, :interactive, :sliders, :sound]},
       lit_cube: {"Lit cube", level: 3, features: [:animation, :interactive, :sliders]},
       flock: {"Flock", level: 3, features: [:animation, :interactive, :simulation]},
       double_pendulum:
         {"Double pendulum", level: 3, features: [:animation, :interactive, :sliders, :simulation], still: 5}
     ]}
  ]

  @api :functions |> Floret.__info__() |> Keyword.keys() |> MapSet.new()

  # The comment block at the top of a sketch, after `import Floret`.
  description = fn source ->
    source
    |> String.split("\n")
    |> Enum.drop_while(&(not String.starts_with?(&1, "#")))
    |> Enum.take_while(&String.starts_with?(&1, "#"))
    |> Enum.map_join(" ", &(&1 |> String.trim_leading("#") |> String.trim()))
  end

  functions = fn source ->
    {_, calls} =
      source
      |> Code.string_to_quoted!()
      |> Macro.prewalk(MapSet.new(), fn
        {name, _, args} = node, calls when is_atom(name) and is_list(args) -> {node, MapSet.put(calls, name)}
        node, calls -> {node, calls}
      end)

    calls |> MapSet.intersection(@api) |> Enum.sort()
  end

  @groups (for {section, title, entries} <- @sections do
             examples =
               for {id, {label, opts}} <- entries do
                 path = Path.join([@directory, Atom.to_string(section), "#{id}.exs"])
                 @external_resource path
                 source = path |> File.read!() |> String.trim_trailing()
                 opts = Keyword.validate!(opts, [:level, features: [], still: 0])

                 if !(opts[:level] in 1..3 and opts[:features] -- @features == []) do
                   raise ArgumentError, "invalid level or features for example #{id}: #{inspect(opts)}"
                 end

                 %{
                   id: id,
                   label: label,
                   source: source,
                   section: section,
                   level: opts[:level],
                   features: opts[:features],
                   still: opts[:still],
                   description: description.(source),
                   functions: functions.(source)
                 }
               end

             %{id: section, title: title, examples: examples}
           end)

  def groups, do: @groups

  @doc "Every example in playground order."
  def all, do: Enum.flat_map(@groups, & &1.examples)

  @doc "The features examples can be tagged with, in display order."
  def features, do: @features

  def id_for_source(source) do
    Enum.find_value(@groups, fn group ->
      Enum.find_value(group.examples, fn example -> if example.source == source, do: example.id end)
    end)
  end

  def initial_source do
    [%{examples: [first | _]} | _] = groups()
    first.source
  end

  @doc """
  Renders the thumbnail of an example as SVG. `mix floret.build` writes it
  next to the examples page, so the browser loads it like any image and
  the Popcorn bundle stays small. The still is letterboxed to 16:9 in the
  sketch's own background color.
  """
  def thumbnail(example) do
    scene =
      case Floret.Script.eval(example.source, file: "#{example.id}.exs") do
        %Floret.Export{picture: picture} -> picture
        scene -> scene
      end

    svg = Floret.to_svg(scene, at: example.still)
    [x, y, w, h] = ~r/viewBox="([^"]+)"/ |> Regex.run(svg, capture: :all_but_first) |> hd() |> parse_view()
    [background] = Regex.run(~r/<rect [^>]*fill="([^"]+)"\/>/, svg, capture: :all_but_first)
    {width, height} = if w / h > 16 / 9, do: {w, w * 9 / 16}, else: {h * 16 / 9, h}
    left = x - (width - w) / 2
    top = y - (height - h) / 2

    # A nested SVG keeps its own viewBox and clips anything drawn outside it.
    inner = String.replace(svg, "<svg ", ~s(<svg x="#{x}" y="#{y}" width="#{w}" height="#{h}" ), global: false)

    """
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="#{left} #{top} #{width} #{height}">
    <rect x="#{left}" y="#{top}" width="#{width}" height="#{height}" fill="#{background}"/>
    #{inner}</svg>
    """
  end

  defp parse_view(view), do: view |> String.split() |> Enum.map(&elem(Float.parse(&1), 0))

  @doc """
  Keeps the examples that match every search term and every feature, at
  any of the given levels. No levels means all of them.
  """
  def filter(examples, query, features, levels) do
    terms = query |> fold() |> String.split(~r/[\s,]+/, trim: true)

    Enum.filter(examples, fn example ->
      (levels == [] or example.level in levels) and
        Enum.all?(features, &(&1 in example.features)) and
        Enum.all?(terms, &String.contains?(search_text(example), &1))
    end)
  end

  defp search_text(example) do
    fold(Enum.join([example.label, example.description, example.id | example.functions ++ example.features], " "))
  end

  # Match "moire" with "Moiré" and "whos" with "Who’s".
  defp fold(text) do
    text
    |> String.normalize(:nfd)
    |> String.replace(~r/[\p{Mn}'’]/u, "")
    |> String.downcase()
  end
end
