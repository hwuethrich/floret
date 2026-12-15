import Pipette

ink = "#22252e"
red = "#e2432f"
paper = "#f1ebdd"

# Each band repeats its phrase twice.
band = fn phrase, size, radius ->
  phrase
  |> String.duplicate(2)
  |> String.graphemes()
  |> Enum.map(&text(&1, size: size))
  |> in_ring(radius: radius, facing_out: true)
end

outer = band.("ELIXIR IS PLAY • PIPETTE • ", 9, 78)
middle = band.("あそび・遊び・", 13, 52)
inner = band.("to_art • ", 8, 28)

show(
  [
    [outer, inner] |> colored(ink) |> spin(every: 12),
    middle |> colored(red) |> spin(every: 12, clockwise: false),
    18 |> heart() |> colored(red) |> pulse(to: 1.15, every: 2)
  ],
  background: paper,
  grain: 0.08
)
