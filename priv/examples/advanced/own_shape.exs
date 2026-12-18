import Floret

# Teach Floret a shape of your own. Give the big flower more petals,
# or change the pattern of the wreath.

# A struct is a map with a name and a fixed set of fields.
defmodule Flower do
  defstruct petals: 6, size: 12, heart: "#4a2341"
end

# A protocol is a function that many types share, each in its own way.
# Floret.Drawable has one function, draw/1, and Floret already implements
# it for numbers, text and pictures. Implement it for Flower, and every
# layout knows how to draw a flower.
defimpl Floret.Drawable, for: Flower do
  def draw(%Flower{petals: n, size: r, heart: heart}) do
    petals = petal(r, r * 0.6) |> move(up: r * 0.42) |> repeat(n) |> in_fan()
    shine = petals |> scale(0.55) |> colored(rgb(255, 255, 255, 0.35))

    # Like a circle, the petals have no color of their own. colored/2 paints them.
    group([petals, shine, colored(circle(r / 3.5), heart)])
  end
end

palette = ["#ff8a7a", "#ffc65c", "#f7a1c4", "#c9a7ff", "#8fd3c8"]
leaf = petal(14, 6) |> rotate(90) |> colored("#5fae8b")

# Layouts call draw/1 on every item, so flowers and leaves share a list.
wreath =
  [%Flower{petals: 5, size: 10}, leaf]
  |> List.duplicate(10)
  |> List.flatten()
  |> in_ring(radius: 66, facing_out: true)
  |> colored(palette)
  |> spin(every: 120, clockwise: false)

# draw/1 turns a flower into a picture, ready to color, spin and glow.
centerpiece =
  [
    %Flower{petals: 9, size: 38, heart: "#ffc65c"} |> draw() |> colored("#ff7f6e"),
    %Flower{petals: 9, size: 24, heart: :gold} |> draw() |> colored("#ffc65c") |> rotate(20)
  ]
  |> spin(every: 80)
  |> glowing(3)

# Struct update syntax copies a flower with a few fields changed.
bud = %Flower{petals: 5, size: 7}
spots = for col <- -6..6, row <- -7..7, rem(col + row, 2) == 0, do: {28 * col, 15 * row}

# Leave a clearing for the wreath. The two halves turn opposite ways.
wallpaper =
  for {x, y} <- spots, x * x + y * y > 92 * 92 do
    %{bud | petals: 4 + round(4 * noise(x / 50, y / 50))}
    |> draw()
    |> spin(every: 30, clockwise: x < 0)
    |> move(x, y)
  end
  |> colored(palette)
  |> opacity(0.4)

[wallpaper, wreath, centerpiece]
|> show(size: {352, 198}, background: "#1d1838")
