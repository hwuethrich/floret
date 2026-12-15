import Pipette

# Each new seed turns by the golden angle.
seeds =
  for i <- 1..400 do
    seed = circle(1 + i * 0.008)
    colored(seed, hsl(45 - i * 0.27, 95, 60))
  end

seeds
|> in_spiral(spacing: 5.6)
|> pulse(every: 3, to: 1.5)
|> one_by_one()
|> glowing(1)
|> show(background: "#0b0a10")
