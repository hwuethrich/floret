import Floret

# Click the picture, then steer with the arrow keys to catch falling stars.
boat = %{x: 0, stars: [], caught: 0}

sail = fn boat, %{keys: keys, dt: dt, frame: frame} ->
  speed =
    cond do
      "ArrowLeft" in keys -> -110
      "ArrowRight" in keys -> 110
      true -> 0
    end

  x = (boat.x + speed * dt) |> max(-105) |> min(105)

  # A new star every two-thirds of a second, somewhere along the sky.
  stars =
    if rem(frame, 20) == 0,
      do: [{:rand.uniform(200) - 100, -80} | boat.stars],
      else: boat.stars

  stars = for {sx, sy} <- stars, sy < 80, do: {sx, sy + 45 * dt}

  {caught, falling} =
    Enum.split_with(stars, fn {sx, sy} -> abs(sx - x) < 16 and abs(sy - 45) < 6 end)

  %{boat | x: x, stars: falling, caught: boat.caught + length(caught)}
end

paper =
  group([
    path([{-16, 0}, {16, 0}, {10, 8}, {-10, 8}], closed: true) |> colored(:white),
    triangle(14) |> colored(:lavender) |> move(up: 6)
  ])

view = fn boat ->
  [
    wave(240, 3, 8) |> colored(:skyblue) |> move(down: 58),
    paper |> move(boat.x, 46),
    for({sx, sy} <- boat.stars, do: star(5, 5) |> colored(:gold) |> move(sx, sy)),
    text("★ #{boat.caught}", size: 14) |> colored(:gold) |> move(-96, -66)
  ]
end

boat
|> simulate(sail, view)
|> show(size: {240, 160}, background: "#1b2550")
