import Floret

# Per-frame cost of a live simulation: step, view, reel compile, JSON encode.
median = fn fun ->
  times = for _ <- 1..7, do: elem(:timer.tc(fun), 0)
  times |> Enum.sort() |> Enum.at(3)
end

bench = fn n ->
  flies = for i <- 1..n, do: %{pos: {rem(i * 37, 300) - 150, rem(i * 53, 200) - 100}, phase: rem(i, 7) / 7 + 0.2}

  step = fn flies, {mx, my}, dt ->
    for %{pos: {x, y}} = f <- flies do
      %{f | pos: {x + (mx - x) * dt * f.phase, y + (my - y) * dt * f.phase}}
    end
  end

  view = fn flies ->
    for %{pos: {x, y}} <- flies, do: circle(3) |> colored(:gold) |> move(x, y)
  end

  stepped = step.(flies, {10, 20}, 1 / 30)
  pic = view.(stepped)
  {reel, _} = Floret.Asobi.compile_with_summary(pic)
  json = JSON.encode!(reel)

  %{
    n: n,
    step_us: median.(fn -> step.(flies, {10, 20}, 1 / 30) end),
    view_us: median.(fn -> view.(stepped) end),
    compile_us: median.(fn -> Floret.Asobi.compile_with_summary(pic) end),
    encode_us: median.(fn -> JSON.encode!(reel) end),
    bytes: byte_size(json)
  }
end

results = for n <- [10, 50, 200, 1000, 3000], do: bench.(n)

if Code.ensure_loaded?(Popcorn.JS) and Popcorn.JS.available?() do
  Popcorn.JS.run("({r}) => { window.bench = r; }", %{r: JSON.encode!(results)})
  text("done")
else
  results
end
