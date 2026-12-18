# Drawing with data

Draw a list of numbers twice, first as discs and then as a bar chart.
Once you can choose how to draw a number, you can give your own data
types a picture too. We’ll use a jellyfish.

## Draw the values directly

`Floret.draw/1` turns a number into a disc with that radius. Give it a
list and it draws the items side by side.

```floret
# A row of discs sized by their values
import Floret

[4, 8, 6, 12, 9]
|> draw()
|> colored([:turquoise, :orchid])
|> show(margin: 4)
```

Replace `8` with `"8"`. A string draws as text, so you’ll see the digit
among the discs. You can mix numbers, strings, atoms and pictures in
the same list.

## Choose what a number means

If you want to compare heights, give every bar the same width. Use
`Enum.map/2` to turn each number into a label and a bar, then line
up the results along the bottom.

```floret
# Five labeled bars
import Floret

[4, 8, 6, 12, 9]
|> Enum.map(fn n ->
  label = text(to_string(n), size: 6)
  bar = colored(rect(9, n * 2), :coral)
  in_column([label, bar], gap: 2)
end)
|> in_row(gap: 4, align: :bottom)
|> show(margin: 4)
```

Try inserting `|> Enum.sort()` before `Enum.map/2`. Both the numbers and
the bars move together because each pair is one picture.

## Teach draw about a jellyfish

If a value has a natural appearance you’ll reuse, implement the
`Floret.Drawable` protocol for its struct. Here a jellyfish has two
fields. Its color sets the ink and its period sets the time for one
swim cycle.

Read the last few lines first. They create three jellyfish and draw the
list. The function above them describes how to draw **one** jellyfish.

```floret
# Three jellyfish, three speeds
import Floret

defmodule Jelly do
  defstruct color: :cyan, period: 3
end

defimpl Floret.Drawable, for: Jelly do
  def draw(%Jelly{color: ink, period: t}) do
    mask = move(rect(30, 18), up: 6)
    bell =
      circle(15)
      |> clipped_by(mask)
      |> colored(from: :white, to: ink)

    arms =
      wave(24, 3, 2)
      |> rotate(90)
      |> repeat(5)
      |> in_row(gap: 2)
      |> drift(down: 4, every: t)
      |> one_by_one()
      |> move(down: 10)

    eye = colored(circle(1.5), :navy)
    eyes = in_row([eye, eye], gap: 7)

    [arms, bell, eyes]
    |> group()
    |> colored(ink)
    |> pulse(width: 0.8, every: t)
    |> drift(up: 14, every: t)
  end
end

[
  %Jelly{},
  %Jelly{color: :hotpink, period: 2},
  %Jelly{color: :gold, period: 4}
]
|> draw()
|> glowing(2)
|> show(margin: 1)
```

Pattern matching gives the color and period local names, `ink` and `t`.
The bell is a circle cut by a rectangle using `Floret.clipped_by/2`.
The arms are five copies of a wave, each starting a little later.

Open the sketch and add `%Jelly{color: :lime, period: 5}` to the list.
Which jellyfish swims the fastest? Try changing the number of arms
inside `draw/1` and watch all four change at once.

Once `Jelly` implements the protocol, a single jellyfish works anywhere a
picture does. Try replacing the list with
`%Jelly{color: :hotpink} |> rotate(20) |> glowing(2)`.

## Where to go next

Use `Enum.map/2` when you want to choose a different picture for the
same data. Use `Floret.Drawable` when you want `draw/1` to recognize your
own type. For a larger sketch, open **Examples → Planetary orbits** in
the playground and look for the implementation for a planet.
