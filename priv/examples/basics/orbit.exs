import Pipette

count = 24

ellipse(6, 6)
|> move(0, -72)
|> repeat(count)
|> in_fan()
|> colored(["#cbb0ff", "#7363e6", "#88ffe4"])
|> spin(every: 12)
