import Floret

# The same seed always brings back the same swarm.
circle(1.6)
|> repeat(48)
|> scattered(over: {180, 100}, seed: 23)
|> colored([:gold, :palegreen, :lemonchiffon])
|> flash(from: 0.12, every: 3)
|> one_by_one()
|> glowing(3)
|> drift(up: 5, right: 3, every: 6)
|> show(size: {200, 120}, background: "#061e2c")
