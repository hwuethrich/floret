import Pipette

# Sample one light curve for the entire wall.
led =
  circle(2.8)
  |> animate(2, fn dot, t ->
    wave = (1 + :math.cos(2 * :math.pi() * t)) / 2
    opacity(dot, 0.07 + 0.93 * wave ** 6)
  end)

arms = 3
columns = 60
rows = 34

lights =
  for row <- 1..rows, col <- 1..columns do
    x = col - (columns + 1) / 2
    y = row - (rows + 1) / 2
    radius = :math.sqrt(x * x + y * y)
    angle = :math.atan2(y, x) / (2 * :math.pi())
    phase = radius / 16 + arms * angle
    delay(led, 2 * (phase - floor(phase)))
  end

lights
|> in_grid(columns: columns, gap: 2.4)
|> colored(from: :deeppink, to: :gold, angle: 30)
|> glowing(2)
|> show(background: "#05040a", size: {480, 270})
