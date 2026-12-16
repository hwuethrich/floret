# Your first flower

Turn one petal into a spinning flower. Drag the slider to change the petal
count, or choose **Open in playground** to edit any example in a new tab.

## Draw one petal

A Floret sketch is an Elixir expression that returns a picture. `import Floret`
brings the drawing functions into scope. `petal(34, 12)` makes a petal
34 units long and 12 units wide. `colored(:coral)` fills it with coral.

```floret
# A single coral petal
import Floret

petal(34, 12)
|> colored(:coral)
```

The pipe `|>` passes the picture to the next function as its first
argument. You could write `colored(petal(34, 12), :coral)` and get the
same result. A pipeline lets you read the steps from top to bottom.

## Find the seam

`Floret.repeat/2` makes a list of copies. `Floret.in_fan/2` turns each one
a little farther around the same point. The two colors alternate as you go
around the flower.

```floret
# Change the number of petals
import Floret

petals = slider(:petals, 3..16, default: 8)

petal(34, 12)
|> repeat(value(petals))
|> in_fan()
|> colored([:coral, :gold])
```

Drag **petals** from eight to nine. Can you find two coral petals touching?
With an odd count, the first and last petals get the same color.

## Make room for a center

Move the petal **before** repeating it. Each copy now starts a little way
from the center. The order matters. Moving the finished fan would shift
the entire flower.

```floret
# A spinning flower with a golden center
import Floret

petals =
  petal(34, 12)
  |> move(up: 6)
  |> repeat(12)
  |> in_fan()
  |> colored([:coral, :hotpink])

center = colored(circle(9), :gold)

[petals, center]
|> group()
|> spin(every: 8)
|> show(margin: 6)
```

`Floret.group/1` layers the center over the petals. The group turns once
every eight seconds. If the preview is paused, press **Play**.

## Edit and save

Open the last sketch, change `up: 6` to `up: 14` and press **Run**
(⌘ + Enter or Ctrl + Enter). The petals move away from the center.
Try changing the radius in `circle(9)` to close the gap again.

To download the animation, add `|> save("flower.html")` at the end.
For a still, use `|> at(1) |> save("flower.svg")` instead. See
`Floret.save/2` for the available formats.

Keep a copy of the source before reloading the editor. Run only code you
trust, since a sketch can call JavaScript in the page.
