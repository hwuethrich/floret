import Floret

# Rain on a window at night, with the city out of focus behind the glass.
# Try another seed for the beads, or add a drop to the list of runs.
{width, height} = pane = {256, 144}

# Big soft discs of light glow and dim, each on its own clock.
city =
  for i <- 1..24 do
    circle(7 + 16 * noise(i, seed: 3))
  end
  |> colored(["#ffb347", "#ff5e62", "#ffe08a", "#3fc1c9", "#f472b6", "#ff9f43"])
  |> scattered(over: {width + 20, height + 10}, seed: 11)
  |> fade(from: 0.75, to: 0.3, every: 5)
  |> one_by_one()
  |> blurred(6)

# Water is mostly clear, with a bright glint and a lit rim.
water = ["#ffffffee", "#c7d6ff22", "#dfe8ffbb"]

beads =
  for i <- 1..50 do
    r = 1 + 2.4 * noise(i, seed: 7)
    circle(r) |> colored(water, around: {-r / 3, -r / 2, 1.5 * r})
  end
  |> scattered(over: pane, seed: 4)
  |> pulse(to: 1.25, every: 7)
  |> one_by_one()

# Each run is {x, top, start}. Its drop swells, then slides down
# faster and faster, leaving a wet trail that slowly dries.
runs = [{-96, -60, 0.0}, {-38, -30, 0.55}, {12, -66, 0.25}, {64, -44, 0.75}, {104, -20, 0.4}]

slide = fn t ->
  for {x, top, start} <- runs do
    # How far this drop is through its own loop, from 0 to 1.
    p = t + start - floor(t + start)
    grow = min(1, 0.1 + 2 * p)
    fall = 600 * max(0, p - 0.4) ** 2

    trail =
      rect(2.2, fall + 0.1)
      |> colored(from: :transparent, to: "#eef3ffcc", angle: 90)
      |> opacity(min(1, 2 * (1 - p)))
      |> move(x, top + fall / 2)

    drop = droplet(12) |> colored(water, around: {-2, 2, 6}) |> scale(grow)
    [trail, move(drop, x, top + fall)]
  end
end

[city, beads, animate(6, slide)]
|> show(size: pane, background: "#0b0d1e")
