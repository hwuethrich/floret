defmodule Pipette.SliderTest do
  use ExUnit.Case, async: true

  import Pipette

  alias Pipette.Slider

  test "outside an evaluation a slider reads its default" do
    assert value(slider(:petals, 3..16)) === 3
    assert value(slider("petals", 3..16, default: 6)) === 6
    assert value(slider(:alpha, 0..1, default: 0.3, step: 0.05)) === 0.3
    assert value(slider(:angle, -90..90//15, default: 0)) === 0
  end

  test "constructing an input is pure and each evaluation supplies its own value" do
    input = slider(:fade)
    assert %Pipette.Input{} = input
    assert {^input, []} = Slider.collect(%{}, fn -> slider("fade") end)
    assert {0.25, [%{step: 0.01}]} = Slider.collect(%{"fade" => 0.25}, fn -> value(input) end)
    assert value(input) == 0
    assert_raise ArgumentError, ~r/Only sliders/, fn -> value(mouse(:x)) end
  end

  test "identical names share a control, in order of first use" do
    {values, controls} =
      Slider.collect(%{"petals" => 10.0, "hue" => 180}, fn ->
        count = slider(:petals, 3..16, default: 6)
        hue = slider("hue", 0..360//15)
        {value(count), value(hue), value(slider("petals", 3..16, default: 6))}
      end)

    assert values === {10, 180, 10}

    assert [
             %{name: "petals", min: 3, max: 16, step: 1, value: 10, default: 6},
             %{name: "hue", step: 15, value: 180}
           ] = controls
  end

  test "out-of-range, stale or off-grid browser values use the declared default" do
    for invalid <- [-1, 34, "10", 3.5, 2, nil] do
      assert {5, _} = Slider.collect(%{"size" => invalid}, fn -> value(slider(:size, 1..15//2, default: 5)) end)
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
        value(slider(:size, 1..4))
        value(slider(:size, 1..10))
      end)
    end

    assert value(slider(:size, 1..4)) === 1
  end
end
