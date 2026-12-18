# Motion

A row of dots can jump as a group or ripple like a wave. The difference
is where you put time in the pipeline.

## Start together

`Floret.bounce/2` moves the row up and back once every two seconds.
Watch the space between the dots. It never changes.

```floret
# Nine dots bouncing together
import Floret

circle(4)
|> repeat(9)
|> in_row(gap: 3)
|> colored([:turquoise, :orchid])
|> bounce(height: 24, every: 2)
|> show(margin: 6)
```

## Pass the bounce along

Add `Floret.one_by_one/2` after the motion. Now each dot starts its
bounce a little later than its neighbor.

```floret
# A wave traveling along the row
import Floret

circle(4)
|> repeat(9)
|> in_row(gap: 3)
|> colored([:turquoise, :orchid])
|> bounce(height: 24, every: 2)
|> one_by_one(gap: 0.12)
|> show(margin: 6)
```

In the playground, try `gap: 0.25`. Eight gaps now span the full
two-second loop. Watch the first and last dots rise together.

## Trace a figure eight

For a path of your own, `Floret.animate/3` gives a function the original
picture and a fraction `t` of the loop. Over four seconds, the dot makes
one trip from side to side and two trips up and down. `Floret.trail/3`
draws earlier positions behind it.

```floret
# A gold comet tracing a figure eight
import Floret

circle(4)
|> colored(:gold)
|> animate(4, fn dot, t ->
  angle = 2 * :math.pi() * t
  x = 40 * :math.sin(angle)
  y = 18 * :math.sin(2 * angle)
  move(dot, x, y)
end)
|> trail(12)
|> show(margin: 5)
```

Change `2 * angle` to `3 * angle`. How many times does the comet
cross the middle now? To study a single instant, add `|> at(0.5)`
after the trail. `Floret.at/2` takes seconds, while `t` measures a
fraction of the loop.

## Animate or simulate

A ball thrown straight up follows a parabola. You can write down its
height for any moment, so `Floret.animate/2` draws one hop per second.

```floret
# A ball hopping along a formula
import Floret

animate(1, fn t ->
  circle(6)
  |> colored(:coral)
  |> move(0, 40 - 320 * t * (1 - t))
end)
|> show(size: {60, 100})
```

A real ball loses some height with every bounce. Each hop now depends
on the one before it, so there is no simple formula for `t`. Instead,
`Floret.simulate/4` keeps a state, here the height and the speed. Each
step lets gravity change the speed and the speed change the height.

```floret
# A ball that loses height with every bounce
import Floret

fall = fn {y, speed}, %{dt: dt} ->
  speed = speed + 400 * dt
  y = y + speed * dt
  if y > 40, do: {40, -0.85 * speed}, else: {y, speed}
end

{-40, 0}
|> simulate(fall, fn {y, _} ->
  circle(6) |> colored(:coral) |> move(0, y)
end)
|> show(size: {60, 100})
```

Use `animate` when you can say where everything is at time `t`. Use
`simulate` when the next frame depends on the previous one or on the
player's input.

Here the first ten seconds play in a loop. In the playground the ball
keeps bouncing until it rests. Try a kick on every click: match
`%{dt: dt, clicks: clicks}` in the step and set the speed to `-300`
when `clicks != []`.
