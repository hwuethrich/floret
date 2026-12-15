import Pipette

1..100
|> Enum.map(&(:math.sin(&1 / 10) * 20 + 25))
|> to_art()
|> in_spiral()
|> colored([:purple, :blue, :cyan])
|> spin(every: 20)
|> show()
