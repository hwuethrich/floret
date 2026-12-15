import Pipette

count = 4 * 2
petal = ellipse(12, 38)

petal
|> move(0, -45)
|> repeat(count)
|> in_fan()
|> colored(["#ff5c7d", "#44d5ff"])
|> spin(every: 8)
