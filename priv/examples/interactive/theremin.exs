import Floret

# Click the screen for sound, then play it like a theremin: sweep left and right
# for the note and raise your hand for a bigger wave. Wave up and down to play again.
notes = [55, 57, 60, 62, 64, 67, 69, 72, 74, 76, 79, 81]
{width, height} = screen = {320, 180}
lane = width / length(notes)

# A grid of pads. Each pad plays its lane's note when the pointer comes over it.
pads =
  for {note, i} <- Enum.with_index(notes), row <- 0..3 do
    rect(lane - 1, height / 4 - 1)
    |> colored(hsl(320 - 15 * i, 90, 62))
    |> flash(from: 0.08, to: 0.5, every: 1.5)
    |> while_hovered()
    |> sounding(note)
    |> move(lane * (i + 0.5) - width / 2, height / 4 * (row + 0.5) - height / 2)
  end

# The wave glides towards the hand: pitch from its lane, loudness from its height.
glide = fn wave, %{pointer: pointer, t: t, dt: dt} ->
  # Nobody playing? A ghost hand wanders over the screen.
  {x, y} = pointer || {130 * :math.sin(0.4 * t), 60 * :math.sin(1.1 * t)}
  lane_at = floor((x + width / 2) / lane) |> max(0) |> min(length(notes) - 1)
  note = wave.note + (Enum.at(notes, lane_at) - wave.note) * min(1, 8 * dt)
  loud = wave.loud + (0.5 - y / height - wave.loud) * min(1, 6 * dt)
  %{note: note, loud: loud, phase: wave.phase + dt * 2 ** ((note - 55) / 12)}
end

draw = fn %{note: note, loud: loud, phase: phase} ->
  cycles = 2 * 2 ** ((note - 55) / 12)

  points =
    for i <- 0..160 do
      u = i / 160
      swing = :math.sin(2 * :math.pi() * (cycles * u - 2 * phase))
      {width * (u - 0.5), -(10 + 70 * loud) * :math.sin(:math.pi() * u) * swing}
    end

  trace = path(points, smooth: true, center: false)
  ink = hsl(320 - 15 * (note - 55) / 2.4, 100, 70)

  [
    pads,
    trace |> outlined(ink, width: 5) |> blurred(4),
    trace |> outlined(:white, width: 1.6) |> glowing(3, color: ink)
  ]
end

%{note: 64, loud: 0.5, phase: 0}
|> simulate(glide, draw)
|> show(size: screen, background: "#0c0820")
