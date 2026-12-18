import Floret

# Three double pendulums, let go a hair's breadth apart, swing as one white
# pendulum until chaos splits it into colors. Click to hold them out toward
# the pointer and let go again. Each extra decimal makes the gap ten times
# smaller, yet buys only a few more seconds.
decimals = slider(:decimals, 1..9, default: 3)
gap = 10 ** -decimals
arm = 38

# Each pendulum is two equal arms on a hinge: the angles of the upper and
# lower arm from straight down, and how fast each one turns.
defmodule Pendulum do
  @g 9.81

  # How fast the angles and the speeds change, from Lagrange's equations.
  def rates({a, b, va, vb}) do
    d = a - b
    k = 3 - :math.cos(2 * d)
    fa = -3 * @g * :math.sin(a) - @g * :math.sin(a - 2 * b)
    fa = (fa - 2 * :math.sin(d) * (va * va * :math.cos(d) + vb * vb)) / k
    fb = 2 * :math.sin(d) * (2 * va * va + 2 * @g * :math.cos(a) + vb * vb * :math.cos(d)) / k
    {va, vb, fa, fb}
  end

  # One Runge–Kutta step: take the rates at the start, twice in the middle
  # and at the end, then move by their weighted average.
  def step(s, h) do
    k1 = rates(s)
    k2 = rates(nudge(s, k1, h / 2))
    k3 = rates(nudge(s, k2, h / 2))
    k4 = rates(nudge(s, k3, h))
    s |> nudge(k1, h / 6) |> nudge(k2, h / 3) |> nudge(k3, h / 3) |> nudge(k4, h / 6)
  end

  defp nudge({a, b, c, d}, {ka, kb, kc, kd}, h),
    do: {a + h * ka, b + h * kb, c + h * kc, d + h * kd}
end

# Where the two bobs hang, in drawing units.
joints = fn {a, b, _, _} ->
  {x, y} = {arm * :math.sin(a), arm * :math.cos(a)}
  {{x, y}, {x + arm * :math.sin(b), y + arm * :math.cos(b)}}
end

# All three start at rest, held out straight, each a gap further round.
release = fn degrees ->
  starts = for i <- 0..2, do: degrees + i * gap

  pendulums =
    for d <- starts do
      a = d * :math.pi() / 180
      {{a, a, 0, 0}, []}
    end

  %{starts: starts, t: 0.0, pendulums: pendulums}
end

swing = fn world, input ->
  world =
    case List.last(input.clicks) do
      nil -> world
      {x, y} -> release.(round(:math.atan2(x, y) * 180 / :math.pi()))
    end

  # Four small steps per frame keep the motion smooth and the energy steady.
  pendulums =
    for {state, trail} <- world.pendulums do
      state = Enum.reduce(1..4, state, fn _, s -> Pendulum.step(s, input.dt / 4) end)
      {_, tip} = joints.(state)
      {state, Enum.take([tip | trail], 90)}
    end

  %{world | t: world.t + input.dt, pendulums: pendulums}
end

hues = [350, 155, 210]
label = fn words, color -> text(words, size: 8, font: "monospace") |> colored(color) end

dial = [
  ring(2 * arm + 5, 0.5) |> colored("#2c3354"),
  line(3) |> move(right: 2 * arm + 8) |> repeat(12) |> in_fan() |> stroke("#2c3354", width: 0.6)
]

draw_pendulum = fn {state, trail}, hue ->
  {elbow, tip} = joints.(state)

  # The trail darkens into the night in short pieces, oldest first.
  fading =
    trail
    |> Enum.chunk_every(10, 9, :discard)
    |> Enum.with_index(fn points, i ->
      path(points, center: false, smooth: true) |> stroke(hsl(hue, 85, 58 - 5 * i), width: 1.6)
    end)
    |> Enum.reverse()

  rods = path([{0, 0}, elbow, tip], center: false) |> stroke(hsl(hue, 85, 62), width: 1.3)
  bobs = for {{x, y}, r} <- [{elbow, 3}, {tip, 4}], do: circle(r) |> move(x, y)

  # Screen blending adds the three colors up to white where they overlap.
  group(fading ++ [rods, bobs |> colored(hsl(hue, 90, 64))]) |> blended(:screen)
end

view = fn world ->
  # The starting angles on the left, the time since letting go on the right.
  angles =
    for {degrees, hue} <- Enum.zip(world.starts, hues) do
      label.("#{:erlang.float_to_binary(degrees, decimals: decimals)}°", hsl(hue, 85, 66))
    end

  clock = label.("#{:erlang.float_to_binary(world.t, decimals: 1)} s", "#c9cde0")

  [
    dial,
    angles |> in_column(gap: 5) |> move(left: 122),
    clock |> move(right: 122),
    Enum.zip_with(world.pendulums, hues, draw_pendulum),
    circle(2.5) |> colored("#c9cde0")
  ]
end

release.(126)
|> simulate(swing, view)
|> show(size: {320, 180}, background: "#0c0f1d")
