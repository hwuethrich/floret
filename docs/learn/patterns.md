# Patterns

A change of layout can turn a tray of beads into a sunflower. Start with
identical circles, then give each one a size and a color of its own.

## Arrange copies

Here are 24 circles in six columns. The palette repeats in the order the
circles were made.

```floret
# Four rows of alternating beads
import Floret

circle(4)
|> repeat(24)
|> in_grid(columns: 6, gap: 3)
|> colored([:turquoise, :orchid])
```

Change `columns: 6` to `columns: 5`. Why do the colors form a checkerboard
now? Each new row starts on the other color when the row length is odd.

## Give each bead an index

A `for` comprehension builds a list from a range. Here `i` runs from 0
through 23. Dividing by the count gives each bead a position `t` between
zero and one. Use that same number for size and hue.

```floret
# A color wheel of growing beads
import Floret

count = 24

beads =
  for i <- 0..(count - 1) do
    t = i / count

    circle(4)
    |> scale(0.3 + t)
    |> colored(hsl(360 * t, 85, 65))
  end

in_ring(beads, radius: 43)
```

The list determines **what** to draw. `Floret.in_ring/2` determines
**where**. Replace the last line with `in_grid(beads, columns: 6)`
to see the same colors in reading order.

## Grow a seed head

`Floret.in_spiral/2` places each seed a little farther from the center,
turning by the golden angle each time. Move **spacing** to see the seeds
pack together or spread apart. The fixed frame keeps their size constant.

```floret
# A spiral of 100 seeds
import Floret

spacing = slider(:spacing, 2..6, default: 4)

seeds =
  for i <- 1..100 do
    circle(1 + i / 80)
    |> colored(hsl(45 - i * 0.9, 90, 65))
  end

seeds
|> in_spiral(spacing: value(spacing))
|> show(size: {132, 132})
```

## Draw a landscape from points

A comprehension can produce coordinates too. `Floret.noise/4` gives
nearby samples similar heights, so the points form a ridge. Two extra
corners close the shape along the bottom.

```floret
# A mountain ridge with a different skyline for each seed
import Floret

seed = value(slider(:seed, 1..12, default: 5))

ridge =
  for x <- 0..60 do
    n = noise(x / 10, seed: seed)
    {x, 20 * n}
  end

corners = ridge ++ [{60, 24}, {0, 24}]

corners
|> path(closed: true)
|> colored(from: :cyan, to: :slateblue, angle: 90)
|> show(margin: 2)
```

Move **seed** away from five and back again. The same seed gives you the
same mountains. To draw a trail along the ridge, try `ridge |> path(smooth: true) |> stroke(:gold)`.
See `Floret.path/2` for more ways to connect the points.
