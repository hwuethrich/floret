defmodule Floret.SliderTest do
  use ExUnit.Case, async: true

  import Floret

  alias Floret.Slider

  test "outside an evaluation a slider returns its default" do
    assert slider(:petals, 3..16) === 3
    assert slider("petals", 3..16, default: 6) === 6
    assert slider(:alpha, 0..1, default: 0.3, step: 0.05) === 0.3
    assert slider(:angle, -90..90//15, default: 0) === 0
    assert slider(:fade) === 0.0
  end

  test "each evaluation supplies its own value" do
    assert {+0.0, [%{name: "fade", step: 0.01, value: +0.0}]} = Slider.collect(%{}, fn -> slider("fade") end)
    assert {0.25, [%{step: 0.01}]} = Slider.collect(%{"fade" => 0.25}, fn -> slider(:fade) end)
    assert slider(:fade) === 0.0
  end

  test "identical names share a control, in order of first use" do
    {values, controls} =
      Slider.collect(%{"petals" => 10.0, "hue" => 180}, fn ->
        count = slider(:petals, 3..16, default: 6)
        hue = slider("hue", 0..360//15)
        {count, hue, slider("petals", 3..16, default: 6)}
      end)

    assert values === {10, 180, 10}

    assert [
             %{name: "petals", min: 3, max: 16, step: 1, value: 10, default: 6},
             %{name: "hue", step: 15, value: 180}
           ] = controls
  end

  test "out-of-range, stale or off-grid browser values use the declared default" do
    for invalid <- [-1, 34, "10", 3.5, 2, nil] do
      assert {5, _} = Slider.collect(%{"size" => invalid}, fn -> slider(:size, 1..15//2, default: 5) end)
    end
  end

  test "reject invalid declarations and clean up after errors" do
    assert_raise ArgumentError, fn -> slider("", 1..2) end
    assert_raise ArgumentError, fn -> slider(:size, 3..3) end
    assert_raise ArgumentError, fn -> slider(:size, 1..5, step: 0) end
    assert_raise ArgumentError, fn -> slider(:size, 1..5, default: 6) end
    assert_raise ArgumentError, fn -> slider(:size, 1..5//2, default: 2) end

    assert_raise ArgumentError, ~r/conflicting/, fn ->
      Slider.collect(%{"size" => 3}, fn ->
        slider(:size, 1..4)
        slider(:size, 1..10)
      end)
    end

    assert slider(:size, 1..4) === 1
  end

  test "live inputs reject slider numbers with a hint" do
    error = assert_raise ArgumentError, fn -> circle() |> pulse() |> by(slider(:size, 1..9, default: 5)) end
    assert error.message =~ "by/2 needs a live input"
    assert error.message =~ "number 5"
    assert_raise ArgumentError, ~r/live input/, fn -> circle() |> pulse() |> by(:mouse) end
  end

  test "screen effects take a slider number from 0 to 1" do
    assert show(circle(), glitch: slider(:glitch, 0..1, step: 0.1, default: 0.6)).screen == %{glitch: 0.6}
    assert_raise ArgumentError, ~r/from 0 to 1/, fn -> show(circle(), glitch: slider(:glitch, 0..10, default: 6)) end
  end
end
