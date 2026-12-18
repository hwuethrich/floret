import Floret

# Click the preview to start the groove, then click pads to change the tune.
# The playhead takes one step on every kick it hears and plays the lit pads.

# Each row has a name, a note or drum, a color and the steps it starts with.
rows = [
  {"C", 72, :gold, [0, 4]},
  {"A", 69, :coral, [2, 6]},
  {"G", 67, :hotpink, [1, 5, 7]},
  {"E", 64, :orchid, [3]},
  {"clap", :clap, :skyblue, [2, 6]},
  {"hat", :hat, :turquoise, [1, 3, 5, 7]}
]

{steps, gap} = {8, 22}

# A pad is a {row, step} pair. The state keeps the lit ones in a set.
start =
  for {{_, _, _, played}, row} <- Enum.with_index(rows), step <- played, into: MapSet.new() do
    {row, step}
  end

# Where a pad sits, and which pad sits under a point.
spot = fn {row, step} -> {(step - 3.5) * gap + 12, (row - 2.5) * gap} end
pad_at = fn {x, y} -> {round(y / gap + 2.5), round((x - 12) / gap + 3.5)} end

toggle_pad = fn point, pads ->
  {row, step} = pad = pad_at.(point)

  cond do
    pad in pads -> MapSet.delete(pads, pad)
    row in 0..(length(rows) - 1) and step in 0..(steps - 1) -> MapSet.put(pads, pad)
    true -> pads
  end
end

# The groove's kicks keep time. After each step the playhead rests a moment,
# because the ear also hears a few beats in between. In silence it walks alone.
tick = fn {pads, now, rest}, %{clicks: clicks, dt: dt, music: music} ->
  pads = Enum.reduce(clicks, pads, toggle_pad)
  silent = music.volume == 0

  if rest <= 0 and (music.beat or silent),
    do: {pads, rem(now + 1, steps), if(silent, do: 0.5, else: 0.3)},
    else: {pads, now, rest - dt}
end

view = fn {pads, now, rest} ->
  for {{name, sound, ink, _}, row} <- Enum.with_index(rows), step <- -1..(steps - 1) do
    {x, y} = spot.({row, step})
    on = {row, step} in pads

    pad =
      cond do
        step == -1 -> text(name, size: 7, font: "monospace") |> colored(ink)
        on and step == now -> square(18) |> colored(:white) |> glowing(5, color: ink)
        on -> square(16) |> colored(ink)
        step == now -> square(16) |> colored(ink) |> opacity(0.4)
        true -> square(16) |> colored(ink) |> opacity(0.15)
      end

    # Once rested, the lit pads of the next step wait for a kick to sound.
    if on and rest <= 0 and step == rem(now + 1, steps),
      do: pad |> on_beat(:music) |> sounding(sound) |> move(x, y),
      else: move(pad, x, y)
  end
end

{start, 0, 0}
|> simulate(tick, view)
|> play("assets/groove.mp3", volume: 0.5)
|> show(size: {256, 144}, background: "#17112b")
