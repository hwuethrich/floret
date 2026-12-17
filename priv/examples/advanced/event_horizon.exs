import Floret

# Tap to play the track, then steer with the pointer. Left and right bank the
# disk and pan the stars. Down tilts the disk toward you and shortens the jets.
# A comet follows the pointer and the echoes stretch it into a tail.
rings = slider(:rings, 6..16//2, default: 12)
echoes = slider(:echoes, 0..1, step: 0.1, default: 0.5)
bar = beats(4, bpm: 128)
bank = mouse(:x)
tilt = mouse(:y)
bass = music(:low)
treble = music(:high)

# Two layers of stars shift against the pointer, the nearer one farther.
stars = fn count, size, depth, seed ->
  circle(size)
  |> pulse(to: 2.4)
  |> by(treble)
  |> repeat(count)
  |> scattered(over: {520, 400}, seed: seed)
  |> colored([:white, :lavender, :skyblue, :lightpink])
  |> move(right: depth / 2, down: depth / 2)
  |> drift(left: depth)
  |> by(bank)
  |> drift(up: depth)
  |> by(tilt)
end

# Inner rings orbit faster than outer ones, and burn from white to violet.
disk =
  for k <- 0..(rings - 1) do
    heat = k / (rings - 1)
    radius = 44 + 120 * heat

    ellipse(2.2 - heat, 0.8)
    |> move(up: radius)
    |> repeat(round(radius / 2.4))
    |> in_fan()
    |> colored(hsl(52 - 95 * heat, 100, 86 - 52 * heat))
    |> spin(every: bar * :math.pow(radius / 44, 1.5) / 2)
    |> pulse(to: 1.16 - 0.1 * heat)
    |> by(bass)
  end

# Look at the disk from just above its plane. The pointer banks and tilts it.
view = fn pic ->
  pic
  |> scale(height: 0.28)
  |> pulse(height: 2.3)
  |> by(tilt)
  |> rotate(-14)
  |> sway(by: 28)
  |> by(bank)
end

# The whole disk goes behind the hole and its lower half again in front.
far_side = view.(disk)
near_side = disk |> view.() |> clipped_by(rect(520, 200) |> move(down: 100))

# Each frequency band lights a knot in both jets, low notes near the core.
jets =
  bands(:music, 24)
  |> Enum.with_index(fn signal, i ->
    knot =
      circle(2.6 - i * 0.07)
      |> pulse(to: 3.2)
      |> by(signal)
      |> move(up: 42 + 7 * i)

    [knot, flip(knot)]
    |> colored(hsl(178 + i * 5, 100, 70 - i))
  end)
  |> glowing(2.5)
  |> pulse(height: 0.45)
  |> by(tilt)
  |> rotate(-14)
  |> sway(by: 28)
  |> by(bank)

# The shadow, its photon ring and the far side of the disk bent over the top.
hole = circle(31) |> colored(:black)

photon_ring =
  ring(33.5, 2.2)
  |> colored(:lightyellow)
  |> pulse(to: 1.12)
  |> by(beat(:music))

lensing =
  [
    arc(43, from: -75, to: 75) |> stroke(:orange, width: 3.2),
    arc(39, from: 115, to: 245) |> stroke(:orangered, width: 1.4) |> opacity(0.6)
  ]
  |> pulse(to: 1.1)
  |> by(music(:mid))

halo =
  [photon_ring, lensing]
  |> glowing(4.5)
  |> rotate(-14)
  |> sway(by: 28)
  |> by(bank)

# Matter falls in across the disk on every beat, leaving collapsing echoes.
infall =
  ring(40, 0.9)
  |> colored(:peachpuff)
  |> opacity(0.3)
  |> pulse(to: 3.4)
  |> by(beat(:music))
  |> view.()

comet =
  [circle(5.5) |> colored(:cyan) |> opacity(0.35), circle(2.2) |> colored(:white)]
  |> glowing(4)
  |> pulse(to: 1.8)
  |> by(treble)
  |> move(left: 230, up: 170)
  |> drift(right: 460)
  |> by(bank)
  |> drift(down: 340)
  |> by(tilt)

[
  stars.(220, 0.5, 14, 7),
  stars.(70, 0.9, 40, 19),
  far_side,
  jets,
  infall,
  hole,
  halo,
  near_side,
  comet
]
|> show(
  size: {460, 340},
  background: "#02010a",
  feedback: echoes,
  chromatic: beat(:music),
  grain: 0.06
)
|> play("assets/afterglow.mp3", volume: 0.7)
