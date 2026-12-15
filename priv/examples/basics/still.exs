import Pipette

count = 16
petal = ellipse(16, 41)

petal
|> move(0, -42)
|> repeat(count)
|> in_fan()
|> colored(["#ff99c8", "#fff3aa"])
