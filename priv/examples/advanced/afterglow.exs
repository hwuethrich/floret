import Floret

# Tap to play Afterglow. Expand the preview and turn up the echoes.
# Change the number of lobes to switch patterns while the track plays.
lobes = slider(:lobes, 2..8, default: 3)
hue = 60 * lobes
bar = beats(4, bpm: 128)
bass = music(:low)
treble = music(:high)

# Draw a winding ribbon with a stack of fine, closed curves.
ribbon =
  for i <- 0..31 do
    phase = 2 * :math.pi() * i / 32

    points =
      for j <- 0..143 do
        t = 2 * :math.pi() * j / 144
        wave = lobes * t + phase
        r = 102 + 22 * :math.cos(lobes * t) + 18 * :math.cos(wave)
        angle = t + 0.21 * :math.sin(wave)
        {r * :math.cos(angle), r * :math.sin(angle)}
      end

    points
    |> path(closed: true, center: false)
    |> outlined(hsl(hue + i * 5, 100, 64), width: 0.55)
    |> pulse(to: 1.19, every: 2 * bar)
    |> delay(bar * i / 16)
  end
  |> spin(every: 8 * bar)

# Each frequency drives two opposing spokes, from sub-bass to hi-hats.
spectrum =
  bands(:music, 64)
  |> Enum.with_index(fn signal, i ->
    spoke = rect(1.3, 5) |> move(up: 2.5) |> pulse(height: 7) |> by(signal)
    tip = circle(0.9) |> move(up: 9) |> drift(up: 36) |> by(signal)

    [spoke, tip]
    |> colored(hsl(hue - 14 + i * 2.5, 100, 70))
    |> move(up: 37)
  end)

halo =
  (spectrum ++ Enum.reverse(spectrum))
  |> in_fan()
  |> spin(every: 16 * bar, clockwise: false)
  |> glowing(1.2)

# Bright dust and the two ribbons respond to different parts of the mix.
dust =
  circle(0.55)
  |> pulse(to: 2.4)
  |> by(treble)
  |> repeat(280)
  |> scattered(over: {500, 500}, seed: 31)
  |> colored([:skyblue, :orchid, :turquoise])
  |> spin(every: 24 * bar)

outer = ribbon |> pulse(to: 1.24) |> by(bass)
inner = ribbon |> mirror() |> scale(0.69) |> pulse(to: 1.3) |> by(music(:mid))

core =
  ring(18, 1.5)
  |> colored(hsl(hue, 100, 50))
  |> pulse(to: 1.8)
  |> by(beat(:music))
  |> glowing(3)

[dust, outer, inner, halo, core]
|> show(
  size: {420, 330},
  background: "#030214",
  feedback: slider(:echoes, 0..1, step: 0.1, default: 0.6),
  chromatic: beat(:music)
)
|> play("assets/afterglow.mp3", volume: 0.7)
