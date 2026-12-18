import Floret

# A harmonograph: one pendulum swings the pen side to side, another up and
# down, and friction slowly calms both. Try 1 and 2, then 4 and 3.
across = slider(:across, 1..6, default: 2)
down = slider(:down, 1..6, default: 3)
damping = slider(:damping, 1..10, default: 4)

# Where the pen is after t seconds. Both swings shrink as they lose energy,
# and the extra 0.02 makes each loop just miss the one before.
pen = fn t ->
  fade = :math.exp(-damping * t / 150)
  x = 150 * fade * :math.sin(across * t + 1.6)
  y = 80 * fade * :math.sin((down + 0.02) * t)
  {x, y}
end

# Trace the curve in 300 short strokes that run from gold to violet.
strokes =
  for i <- 0..299 do
    for(j <- 0..5, do: pen.((5 * i + j) * 0.05))
    |> path(smooth: true, center: false)
    |> stroke(hsl(50 - 0.5 * i, 90, 66), width: 0.6)
  end

# The pen draws for ten seconds. Then the paper rests and clears.
animate([every: 12, fps: 20], fn t ->
  drawn = min(round(375 * t), 300)
  {x, y} = pen.(0.25 * drawn)
  tip = if drawn < 300, do: circle(2) |> colored(:white) |> glowing(3), else: nothing()

  [Enum.take(strokes, drawn), move(tip, x, y)]
  |> group()
  |> opacity(min(1, 10 * (1 - t)))
end)
|> show(size: {320, 180}, background: "#141127")
