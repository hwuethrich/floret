import Pipette

for n <- 1..24 do
  rect(4, 12)
  |> colored(hsl(160 + 6 * n, 90, 65))
  |> pulse(height: 5, from: :bottom, every: 2)
  |> delay(n / 24)
end
|> in_row(gap: 2, align: :bottom)
