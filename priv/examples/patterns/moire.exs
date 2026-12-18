import Floret

# Two sets of fine rings, one drifting a few steps past the other.
# Where their lines fall in and out of step, broad bands sweep across.
# Set wander to 0, then pull it up slowly.
wander = slider(:wander, 0..40//4, default: 16)
gap = 2

rings = fn ink ->
  for i <- 1..div(200, gap) do
    circle(i * gap) |> outlined(ink, width: gap / 2)
  end
end

# The first set breathes in place.
still = rings.("#1b1f4a") |> pulse(to: 1.03, every: 11, ease: :smooth)

# The second set glides back and forth, its ink mixing like a print.
drifting =
  rings.("#6b1d3a")
  |> blended(:multiply)
  |> move(left: wander / 2)
  |> drift(right: wander, every: 13, ease: :smooth)

[still, drifting]
|> show(size: {240, 135}, background: "#f3ead7")
