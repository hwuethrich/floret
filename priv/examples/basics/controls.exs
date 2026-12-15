import Pipette

petals = slider(:petals, 3..16, default: 8)
hue = value(slider(:hue, 0..360, default: 265))
rpm = slider(:speed, 1..15, default: 5)

palette = [hsl(hue, 95, 80), hsl(hue + 50, 90, 55)]

petal(34, 12)
|> move(up: 19)
|> repeat(value(petals))
|> in_fan()
|> colored(palette)
|> spin(every: 60 / value(rpm))
