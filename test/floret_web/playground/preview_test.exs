defmodule FloretWeb.Playground.PreviewTest do
  use ExUnit.Case, async: true

  import Floret

  alias FloretWeb.Playground.Preview

  defp details(picture) do
    {_, _, summary} = Floret.Asobi.compile_with_summary(picture)
    Preview.new("source", 1, %{"summary" => summary, "sliders" => []}).details
  end

  test "reports drawing instances, distinct periods and direct inputs" do
    assert details(nothing()) == "Still"
    assert details(circle()) == "1 shape · Still"
    assert details([spin(circle(), every: 2), spin(circle(), every: 2.0)]) == "2 shapes · 2s loop"
    assert details([spin(square(), every: 2), pulse(circle(), every: 3)]) == "2 shapes · Animated"
    assert details(by(pulse(circle()), mouse(:x))) == "1 shape · Interactive"
  end

  test "counts a frame once per instance for sampled scenes, shared tracks and baked opacity" do
    scene = animate([every: 1, fps: 3], fn t -> [circle(1 + t), square()] end)
    track = animate(circle(), [every: 1, fps: 3], fn pic, t -> move(pic, t, 0) end)
    fade = animate(circle(), [every: 1, fps: 4], fn pic, t -> opacity(pic, 1 - t) end)
    assert details([scene, scene]) == "4 shapes · 1s loop"
    assert details([track, track, fade, fade]) == "4 shapes · 1s loop"
  end
end
