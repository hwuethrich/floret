import Pipette

count = Enum.sum([5, 7])

ellipse(7, 32)
|> move(0, -53)
|> repeat(count)
|> in_fan()
|> colored(["#ffc64b", "#ff754a"])
|> spin(every: 2)
