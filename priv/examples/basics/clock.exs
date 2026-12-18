import Floret

# A clock face: marks in a ring and hands turned with rotate.
# For a wobblier tick, change 12 to 6 in the spring below.
ink = "#2b2d52"

face = [
  circle(72) |> colored(ink) |> shadowed(down: 4, blur: 10),
  circle(67) |> colored(["#fffaf0", "#f6e2c0"], around: true),
  circle(1) |> repeat(60) |> in_ring(radius: 61) |> colored(ink),
  petal(10, 6) |> repeat(12) |> in_ring(radius: 53, facing_out: true) |> colored(:coral)
]

# Each hand is a petal pointing up from the center.
# They start at ten past ten and turn at the real pace.
hours = petal(36, 11) |> colored(ink) |> rotate(305) |> spin(every: 43_200)
minutes = petal(54, 9) |> colored(ink) |> rotate(60) |> spin(every: 3600)

# The second hand jumps a sixtieth of a turn each second.
# A spring makes it overshoot the mark and settle back.
spring = fn f -> 1 - :math.exp(-12 * f) * :math.cos(30 * f) end

seconds =
  animate([every: 60, fps: 24], fn t ->
    s = 60 * t
    tick = floor(s) + spring.(s - floor(s))

    rect(1.6, 76)
    |> move(up: 22)
    |> colored(:crimson)
    |> rotate(6 * tick)
  end)

pin = [colored(circle(4), :crimson), colored(circle(1.5), "#fffaf0")]

# Tick on even seconds, tock on odd ones.
tick_tock =
  ["tick", "tock"]
  |> Enum.map(&text(&1, size: 22, font: "Georgia"))
  |> in_row(gap: 190)
  |> colored("#fffaf0")
  |> flash(from: 0.2, every: 2)
  |> one_by_one()

[tick_tock, face, hours, minutes, seconds, pin]
|> show(size: {320, 180}, background: "#58a39d")
