import Pipette

count = 16

ellipse(16, 41)
|> move(0, -42)
|> repeat(count)
|> in_fan()
|> colored(["#ff99c8", "#fff3aa"])
