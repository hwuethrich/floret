import Pipette

values = Enum.sort_by(1..28, &rem(&1 * 37, 29))

# Save a new row only when two bars swap.
history =
  for last <- (length(values) - 1)..1//-1,
      i <- 0..(last - 1),
      reduce: [values] do
    [row | _] = steps ->
      case Enum.split(row, i) do
        {left, [a, b | rest]} when a > b ->
          [left ++ [b, a | rest] | steps]

        _ ->
          steps
      end
  end

bar = fn n ->
  rect(5, n * 4)
  |> colored(hsl(n * 11 + 170, 85, 62))
end

# Hold the sorted row before looping.
rows = Enum.reverse(history)
count = length(rows)

[every: 8, fps: 30]
|> animate(fn t ->
  index = min(trunc(t * (count + 40)), count - 1)

  rows
  |> Enum.at(index)
  |> Enum.map(bar)
  |> in_row(gap: 4, align: :bottom)
end)
|> glowing(2)
|> show(background: "#0c0d14", size: {270, 150})
