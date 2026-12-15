import Pipette

# Sample one light curve for the entire wall.
led =
  2.8
  |> circle()
  |> animate(2, fn dot, t ->
    wave = (1 + :math.cos(2 * :math.pi() * t)) / 2
    opacity(dot, 0.07 + 0.93 * wave ** 6)
  end)

arms = 3

led
|> repeat(60 * 34)
|> in_grid(columns: 60, gap: 2.4)
|> change_each(fn dot, _, i ->
  x = rem(i, 60) - 29.5
  y = div(i, 60) - 16.5
  radius = :math.sqrt(x * x + y * y)
  angle = :math.atan2(y, x) / (2 * :math.pi())
  phase = radius / 16 + arms * angle
  delay(dot, 2 * (phase - floor(phase)))
end)
|> colored(from: :deeppink, to: :gold, angle: 30)
|> glowing(2)
|> show(background: "#05040a", size: {480, 270})
