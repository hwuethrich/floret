import Pipette

defmodule Planet do
  @moduledoc false
  defstruct [:size, :distance, :color, :year]
end

# Teach Pipette how to draw a planet.
defimpl Pipette.Drawable, for: Planet do
  def draw(p) do
    path =
      circle(p.distance)
      |> outlined("#414b7c", width: 0.45)

    planet =
      circle(p.size)
      |> colored(p.color)
      |> orbit(radius: p.distance, every: p.year)
      |> trail(30, gap: 0.02)
      |> glowing(2)

    group([path, planet])
  end
end

sun =
  circle(8)
  |> colored([:white, :gold], around: true)
  |> glowing(9)

planets = [
  %Planet{size: 1.6, distance: 18, color: :skyblue, year: 2},
  %Planet{size: 2.6, distance: 32, color: :tomato, year: 4},
  %Planet{size: 2.0, distance: 46, color: :orchid, year: 8},
  %Planet{size: 3.2, distance: 62, color: :aquamarine, year: 8}
]

orbits = Enum.map(planets, &draw/1)

[sun | orbits]
|> group()
|> show(background: "#080a14", grain: 0.04)
