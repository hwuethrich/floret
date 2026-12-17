# Interaction

A sketch can respond to your hand in two ways. A slider gives Elixir a
number, and the playground draws the sketch again when you move it. A live
input such as the pointer steers a motion while it plays. Use
`Floret.by/2` after a motion to give control to a live input. You can try
each control on this page.

## Twist a pinwheel

Drag **twist** slowly. Each blade turns around its own base because the
slider turns the petal before you make the copies.

```floret
# A pinwheel controlled by a slider
import Floret

twist = slider(:twist, -90..90//15, default: 0)

petal(26, 9)
|> rotate(twist)
|> move(up: 12)
|> repeat(12)
|> in_fan()
|> colored([:turquoise, :orchid, :gold])
|> show(size: {88, 88})
```

`twist` is an ordinary number of degrees, just like the petal count in the
first chapter. In the playground, each step of the slider runs the sketch
again. A saved file keeps the angle you chose. To turn the blades while
they move, give the motion a live input instead.

## Follow the pointer

Move across the eyes, drag on a touchscreen, or focus the picture and
use the arrow keys. One `Floret.mouse/1` input controls horizontal travel,
the other controls vertical travel.

```floret
# Two eyes looking toward the pointer
import Floret

pupil =
  circle(7)
  |> colored(:indigo)
  |> move(left: 6, up: 6)
  |> drift(right: 12)
  |> by(mouse(:x))
  |> drift(down: 12)
  |> by(mouse(:y))

eye = group([circle(17), pupil])

[eye, eye]
|> in_row(gap: 4)
|> show(size: {88, 52})
```

The pupil starts six units left of center and can travel twelve units
right. At the halfway point it looks straight ahead. Both eyes use the
same pupil, so they always agree.

## Tap a key or flip a switch

Focus the picture and press **A**. Then tap **S** twice.
The buttons below the hearts work on touchscreens too.

```floret
# A quick pulse and a lasting change
import Floret

beat = heart(18) |> pulse(to: 1.8)

[
  by(beat, key("a")),
  by(beat, toggle("s"))
]
|> in_row(gap: 6)
|> colored([:coral, :turquoise])
|> show(size: {84, 50})
```

`Floret.key/1` gives the coral heart a quick pulse, even if you keep
holding **A**. `Floret.toggle/1` keeps the turquoise heart large until
you press **S** again. Both hearts use the same motion.

## Turn the petals into an instrument

Start at the top and tap the petals in order to play a scale. Each
petal has its own note. `Floret.when_clicked/2` starts a short pulse, and
`Floret.sounding/2` plays the note on the same tap.

```floret
# A musical flower with eight notes
import Floret

[60, 62, 64, 65, 67, 69, 71, 72]
|> Enum.map(fn note ->
  petal(24, 12)
  |> pulse(to: 1.25, every: 0.3)
  |> when_clicked()
  |> sounding(note)
  |> move(up: 6)
end)
|> in_fan()
|> colored([:gold, :coral, :hotpink])
|> show(margin: 5)
```

Add 12 to each note to play an octave higher. For the reverse experiment,
try the microphone example in `Floret.mic/1` and use your voice to change
the size of a flower.
