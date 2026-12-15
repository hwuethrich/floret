import Pipette

bar = rect(4, 12)

bars =
  for n <- 1..24 do
    bar
    |> colored(hsl(160 + 6 * n, 90, 65))
    |> pulse(height: 5, from: :bottom, every: 2)
    |> delay(n / 24)
  end

in_row(bars, gap: 2, align: :bottom)
