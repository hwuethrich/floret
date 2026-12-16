import Floret

# Change a year to speed up a planet, or give it more moons.
defmodule Planet do
  defstruct [:size, :distance, :color, :year, moons: 0]
end

defimpl Floret.Drawable, for: Planet do
  def draw(p) do
    path = circle(p.distance) |> outlined("#433e68", width: 0.5)
    planet = circle(p.size) |> colored(p.color)

    moons =
      circle(1)
      |> repeat(p.moons)
      |> in_ring(radius: p.size + 3)
      |> spin(every: p.year / 5)

    tail =
      circle(0.8)
      |> colored(p.color)
      |> orbit(radius: p.distance, every: p.year)
      |> trail(18, gap: p.year / 160)

    system = orbit([planet, moons], radius: p.distance, every: p.year)
    group([path, tail, system])
  end
end

sun = circle(9) |> colored([:white, :gold], around: true) |> glowing(6)

planets = [
  %Planet{size: 2, distance: 19, color: :coral, year: 2},
  %Planet{size: 4, distance: 35, color: :turquoise, year: 4, moons: 1},
  %Planet{size: 5, distance: 56, color: :salmon, year: 8, moons: 2},
  %Planet{size: 3, distance: 76, color: :orchid, year: 12}
]

[sun | Enum.map(planets, &draw/1)]
|> show(size: {176, 176}, background: "#110e28")
