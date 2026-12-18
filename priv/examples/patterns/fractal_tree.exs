import Floret

# A tree is a branch with two smaller trees on its tip. Drag the depth
# down to 1 and back up to watch the recursion unfold, fork by fork.
defmodule Tree do
  @blossoms ["#ffd6e0", "#ff9ebb", "#fff4e6", "#f26b98"]

  # At depth zero no branch is left, only a blossom.
  def grow(0, _length, _spread) do
    circle(2 + 2 * :rand.uniform())
    |> colored(Enum.random(@blossoms))
  end

  # Otherwise draw a tapering branch and grow two smaller trees on its tip.
  # Each one sways about its own base, so the wind adds up toward the tips.
  def grow(depth, length, spread) do
    {base, tip} = {0.8 * depth, 0.8 * (depth - 1)}

    branch =
      [{-base, 0}, {base, 0}, {tip, -length - 1}, {-tip, -length - 1}]
      |> path(closed: true, center: false)
      |> colored("#2c1a33")

    twigs =
      for side <- [-1, 1] do
        grow(depth - 1, length * (0.68 + 0.18 * :rand.uniform()), spread)
        |> rotate(side * spread + 12 * (:rand.uniform() - 0.5))
        |> sway(by: 1 + 5 / depth, every: 2.4 + depth / 2.5)
        |> move(up: length)
      end

    [branch | twigs]
  end
end

depth = slider(:depth, 1..9, default: 8)
spread = slider(:spread, 10..45, default: 28)

# Each twig is a little random. Change the seed to grow a different tree.
:rand.seed(:exsss, 4)

sky = rect(320, 180) |> colored(["#160f26", "#56386c", "#e98a7e"], angle: 0) |> move(0, -82)
moon = circle(16) |> colored("#fff1d0") |> glowing(10) |> move(112, -134)
hill = ellipse(210, 34) |> colored("#160f26") |> move(0, 22)

# A few petals let go and ride the wind down to the hill.
falling =
  animate(8, fn t ->
    for i <- 1..7 do
      s = :math.fmod(t + i / 7, 1)

      petal(6, 3)
      |> rotate(320 * s + 50 * i)
      |> colored("#ffc2d4")
      |> opacity(1 - s)
      |> move(-120 + 30 * i + 50 * s, -110 + 120 * s + 6 * :math.sin(10 * s + i))
    end
  end)

[sky, moon, hill, Tree.grow(depth, 40, spread), falling]
|> show(view: {-160, -172, 320, 180}, background: "#160f26")
