import Floret

# Northern lights over a sleeping forest. Change a seed for new folds,
# or set a curtain's hue to 320 for a rare pink one.
sky = rect(320, 180) |> colored(["#02040f", "#061430", "#0b2a3d"], angle: 0)

stars =
  circle(0.6)
  |> repeat(70)
  |> scattered(over: {320, 120}, seed: 4)
  |> colored([:white, :lightcyan, :lemonchiffon])
  |> flash(from: 0.25, every: 3)
  |> one_by_one()
  |> move(up: 30)

# A curtain is a row of light rays. Each ray glows at its foot and fades upward.
# Noise lets neighbors share a height and hue, while brightness flickers faster.
curtain = fn seed, foot, reach, hue ->
  for i <- 0..64 do
    height = reach * (0.45 + noise(i / 6, seed: seed + 1))
    glow = hsl(hue + 30 * noise(i / 4, seed: seed), 90, 20 + 55 * noise(i / 1.5, seed: seed + 2))

    rect(6.5, height)
    |> colored([:transparent, "#9b5cff30", glow, glow], angle: 0)
    |> move(-200 + 6.25 * i, foot + 44 * noise(i / 13, seed: seed) - height / 2)
  end
  # Stretch the rays one after another, so ripples run along the curtain.
  |> pulse(height: 1.4, from: :bottom, every: 4)
  |> one_by_one(gap: 0.09)
  |> blurred(2.5)
  |> blended(:screen)
end

lights = [
  curtain.(3, 14, 100, 150) |> drift(right: 24, every: 14) |> fade(from: 0.9, to: 0.5, every: 7),
  curtain.(8, -10, 80, 180) |> drift(left: 30, every: 18) |> fade(to: 0.3, every: 9),
  curtain.(11, 26, 70, 115) |> drift(right: 18, every: 11)
]

# Two ridges close the bottom of the sky: far mountains and a near hill.
ridge = fn seed, level, rise ->
  tops =
    for x <- -160..160//4 do
      {x, level - rise * noise(x / 45, seed: seed) - 5 * noise(x / 7, seed: seed)}
    end

  path(tops ++ [{160, 90}, {-160, 90}], closed: true, center: false)
end

pines =
  for x <- -160..160//6 do
    height = 6 + 26 * noise(x / 5, seed: 2)
    path([{x - 6, 90}, {x, 78 - height}, {x + 6, 90}], closed: true, center: false)
  end

hills = [
  ridge.(5, 62, 40) |> colored(["#102a40", "#040a14"], angle: 0),
  group([ridge.(9, 80, 10), pines]) |> colored("#010309")
]

[sky, stars, lights, hills]
|> show(size: {320, 180}, background: "#02040f")
