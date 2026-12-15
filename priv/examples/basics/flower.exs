import Pipette

count = 4 * 2

ellipse(12, 38)
|> move(0, -45)
|> repeat(count)
|> in_fan()
|> colored(["#ff5c7d", "#44d5ff"])
|> spin(every: 8)
