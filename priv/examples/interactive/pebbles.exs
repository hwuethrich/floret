import Floret

# Click the pond to drop a pebble. Each ripple spreads, fades and is gone.
{width, height} = pond = {240, 160}

# The state is a list of ripples, each with its center and age.
drop = fn ripples, input ->
  # Now and then a pebble falls by itself.
  falling =
    if rem(input.frame, 40) == 0,
      do: [{(:rand.uniform() - 0.5) * width, (:rand.uniform() - 0.5) * height}],
      else: []

  new = for point <- input.clicks ++ falling, do: {point, 0}
  for {point, age} <- ripples ++ new, age + input.dt < 2, do: {point, age + input.dt}
end

ripple = fn {{x, y}, age} ->
  for wave <- 0..2, 40 * age > 10 * wave do
    ring(40 * age - 10 * wave, 1.2)
    |> colored(:lightcyan)
    |> opacity(1 - age / 2)
    |> move(x, y)
  end
end

[{{0, 0}, 0}]
|> simulate(drop, fn ripples -> Enum.flat_map(ripples, ripple) end)
|> show(size: pond, background: "#14506b")
