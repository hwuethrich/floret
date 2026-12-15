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
  {1.6, 18, :skyblue, 2},
  {2.6, 32, :tomato, 4},
  {2.0, 46, :orchid, 8},
  {3.2, 62, :aquamarine, 8}
]

orbits =
  for {size, distance, color, year} <- planets do
    Planet
    |> struct(
      size: size,
      distance: distance,
      color: color,
      year: year
    )
    |> draw()
  end

[sun | orbits]
|> group()
|> show(background: "#080a14", grain: 0.04)
