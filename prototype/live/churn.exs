import Floret
flies = for i <- 1..10_000, do: {rem(i * 37, 300) - 150, rem(i * 53, 200) - 100}
peak =
  Enum.reduce(1..60, 0, fn k, peak ->
    pic = for {x, y} <- flies, do: circle(3) |> colored(:gold) |> move(x + k, y)
    reel = Floret.Asobi.to_reel(Floret.Scene.new(pic, size: {320, 200}))
    _json = JSON.encode!(reel)
    max(peak, :erlang.memory(:total))
  end)
Popcorn.JS.run("({r}) => { window.bench = r; }", %{r: "ok peak_mb=#{div(peak, 1_048_576)}"})
text("ok")
