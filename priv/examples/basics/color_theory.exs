import Floret

# Slide the three lights together. What color is the center?
distance = value(slider(:distance, 0..40, default: 19))

circle(30)
|> move(up: distance)
|> repeat(3)
|> in_fan()
|> colored([:red, :lime, :blue])
|> Enum.map(&blended(&1, :screen))
|> show(size: {150, 150}, background: :black)
