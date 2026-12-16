import Floret

# A slow turn around a fast orbit makes a changing pair of trails.
circle(3)
|> orbit(radius: 32, every: 2)
|> scale(height: 0.45)
|> move(right: 20)
|> spin(every: 7)
|> trail(28, gap: 0.025)
|> repeat(2)
|> in_fan()
|> colored([:turquoise, :coral])
|> glowing(1.6)
|> show(size: {122, 122}, background: "#090a25")
