import Floret

# Fireflies that drift toward the pointer. Click to scatter them.
n = 40
flies = for i <- 1..n, do: %{pos: {rem(i * 37, 300) - 150, rem(i * 53, 200) - 100}, speed: rem(i, 7) / 7 + 0.3}

seek = fn flies, %{dt: dt, mouse: mouse, clicks: clicks} ->
  {mx, my} = mouse || {0, 0}

  for %{pos: {x, y}, speed: s} = fly <- flies do
    {x, y} = if clicks != [], do: {x + (x - mx) * 2, y + (y - my) * 2}, else: {x, y}
    %{fly | pos: {x + (mx - x) * dt * s, y + (my - y) * dt * s}}
  end
end

flies
|> simulate(seek, fn flies ->
  for %{pos: {x, y}} <- flies, do: circle(3) |> colored(:gold) |> move(x, y)
end, live: true)
|> show(size: {320, 200})
