import Floret

# A winter card with snowflakes grown from a seed. Change the seed until
# you like the flakes, then choose Download SVG under the preview.
seed = slider(:seed, 1..99, default: 57)

{ink, frost, gold} = {"#0d1b38", "#e4f2ff", "#f3cf86"}

# One arm is a spine with up to four pairs of twigs, shorter toward the tip.
# Noise picks each twig's length, so the same seed grows the same flake.
snowflake = fn seed, radius ->
  twigs =
    for i <- 1..4,
        at = radius * i / 5,
        reach = (radius - at) * (1.8 * noise(i, seed: seed) - 0.3),
        reach > 2 do
      path(
        [{-0.87 * reach, -at - reach / 2}, {0, -at}, {0.87 * reach, -at - reach / 2}],
        center: false
      )
    end

  arm = group([path([{0, 0}, {0, -radius}], center: false) | twigs])

  [arm |> repeat(6) |> in_fan(), polygon(6, radius / 7)]
  |> stroke(frost, width: radius / 28)
end

sky = rect(480, 270) |> colored([ink, "#284b80"], angle: 0)

# Soft drifts along the bottom, the same way a ridge is drawn from noise.
hills =
  for x <- -240..240//8 do
    {x, 105 - 14 * noise(x / 60, seed: seed)}
  end

ground = path(hills ++ [{240, 135}, {-240, 135}], closed: true, center: false)

snow =
  circle(1.4)
  |> repeat(70)
  |> scattered(over: {480, 270}, seed: seed)
  |> colored(frost)
  |> opacity(0.6)

small_flakes =
  for {x, y, r} <- [{-10, -92, 14}, {192, 80, 16}, {218, -98, 10}, {-205, -100, 9}] do
    snowflake.(seed + r, r) |> spin(every: 3 * r) |> move(x, y)
  end

big_flake =
  snowflake.(seed, 92)
  |> glowing(4, color: "#7fb3ff")
  |> spin(every: 120)
  |> move(-115, -8)

greeting = [
  text("Warm wishes", size: 34, font: ["Georgia", "serif"]) |> colored(gold) |> move(100, -18),
  rect(70, 1.5) |> colored(gold) |> move(100, 8),
  text("for the longest night", size: 14, font: ["Georgia", "serif"])
  |> colored(frost)
  |> move(100, 30)
]

frame = rect(456, 246) |> outlined(gold, width: 1.5)

# save/2 turns the finished card into a file for the download link. The
# frame from show/2 becomes the page, and the file keeps the seed you chose.
# An SVG holds one still frame, so the flakes stop turning but print sharply
# at any size. Name it card.html instead to keep them moving.
[sky, colored(ground, "#c9daf0"), snow, small_flakes, big_flake, greeting, frame]
|> show(size: {480, 270})
|> save("card.svg")
