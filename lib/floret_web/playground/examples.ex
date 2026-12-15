defmodule FloretWeb.Playground.Examples do
  @moduledoc "Ordered playground examples, embedded at compile time for offline use."

  @directory Path.expand("../../../priv/examples", __DIR__)
  @sections [
    {:basics, "Floret",
     [
       flower: "Spinning flower",
       controls: "Flower sliders",
       garden: "Wildflower garden",
       discs: "Data to discs",
       fireworks: "Fireworks",
       spiral: "Sine spiral",
       bars: "Dancing bars",
       letters: "Type wave",
       slider: "Kaleidoscope",
       sun: "Sunburst",
       orbit: "Orbit",
       still: "Still bloom"
     ]},
    {:showcase, "Asobi showcase",
     [
       galaxy: "Spiral galaxy",
       tunnel: "Neon tunnel",
       orbits: "Planetary orbits",
       lace: "Folding lace",
       seigaiha: "Seigaiha waves",
       spectrum: "Radial spectrum",
       led_wall: "LED wall",
       type_rings: "Type rings",
       poster: "Kinetic poster",
       moire: "Moiré",
       phyllotaxis: "Phyllotaxis",
       bubble_sort: "Bubble sort"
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

  def initial_source do
    [%{examples: [first | _]} | _] = groups()
    first.source
  end
end
