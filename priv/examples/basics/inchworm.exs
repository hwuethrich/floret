import Floret

# Add another number to give the worm a longer tail.
eye = circle(2) |> colored(:midnightblue) |> move(4, -3)
smile = arc(3, from: 90, to: 270) |> stroke(:midnightblue) |> move(4, 2)
head = group([colored(circle(11), :gold), eye, smile])

[4, 6, 8, 10, 10, 9, head]
|> draw()
|> colored([:aquamarine, :yellowgreen, :gold])
|> bounce(height: 13, every: 1.6)
|> one_by_one(gap: 0.14)
|> show(margin: 9, background: "#143d33")
