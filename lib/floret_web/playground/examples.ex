defmodule FloretWeb.Playground.Examples do
  @moduledoc "Ordered playground examples, embedded at compile time for offline use."

  @directory Path.expand("../../../priv/examples", __DIR__)
  @sections [
    {:basics, "Getting started",
     [
       hello_floret: "Hello, Floret",
       inchworm: "Inchworm",
       color_theory: "Color theory",
       boing: "Boing!",
       fireflies: "Fireflies",
       comet_tails: "Comet tails"
     ]},
    {:patterns, "Generative art",
     [
       sunflower: "Sunflower",
       truchet_tiles: "Truchet tiles",
       alpine_dusk: "Alpine dusk",
       paper_butterfly: "Paper butterfly",
       string_art: "String art",
       chladni_plates: "Chladni plates"
     ]},
    {:interactive, "Play with it",
     [
       whos_there: "Who’s there?",
       kaleidoscope: "Kaleidoscope",
       lights_out: "Lights out",
       pebbles: "Pebbles",
       paper_boat: "Paper boat",
       pocket_drums: "Pocket drums",
       sing_to_me: "Sing to me",
       glass_harp: "Glass harp"
     ]},
    {:advanced, "Going further",
     [
       orrery: "Orrery",
       fireworks: "Fireworks",
       cellular_automata: "Cellular automata",
       game_of_life: "Game of Life",
       off_air: "Off air",
       disco_garden: "Disco garden",
       afterglow: "Afterglow",
       suminagashi: "Suminagashi",
       event_horizon: "Event horizon",
       lit_cube: "Lit cube"
     ]}
  ]

  @groups (for {section, title, entries} <- @sections do
             examples =
               for {id, label} <- entries do
                 path = Path.join([@directory, Atom.to_string(section), "#{id}.exs"])
                 @external_resource path
                 %{id: id, label: label, source: path |> File.read!() |> String.trim_trailing()}
               end

             %{id: section, title: title, examples: examples}
           end)

  def groups, do: @groups

  def id_for_source(source) do
    Enum.find_value(@groups, fn group ->
      Enum.find_value(group.examples, fn example -> if example.source == source, do: example.id end)
    end)
  end

  def initial_source do
    [%{examples: [first | _]} | _] = groups()
    first.source
  end
end
