defmodule PipetteTest do
  use ExUnit.Case, async: true

  import Pipette

  alias Pipette.Asobi

  defp fan(count) do
    12 |> ellipse(38) |> move(0, -45) |> repeat(count) |> in_fan()
  end

  defp flower(count) do
    count |> fan() |> colored(["#ff5c7d", "#44D5ff"])
  end

  test "a static fan shares the shape and cycles zero-based looks" do
    reel = Asobi.to_reel(flower(5))
    assert ["group", petals] = reel["scene"]

    assert reel == %{
             "asobi" => "canvas",
             "v" => 1,
             "fps" => 60,
             "view" => [-100, -100, 200, 200],
             "background" => [7, 8, 18, 1],
             "colors" => [[255, 92, 125, 1], [68, 213, 255, 1]],
             "gradients" => [],
             "looks" => [%{"fill" => 0}, %{"fill" => 1}],
             "shapes" => [["ellipse", 12, 38]],
             "fonts" => [],
             "shared" => [],
             "code" => nil,
             "error" => nil,
             "scene" => ["group", petals]
           }

    looks = Enum.map(petals, fn ["place", _, ["move", 0, -45, ["draw", 0, i]]] -> i end)
    assert looks == [0, 1, 0, 1, 0]
  end

  test "the placement rotates the translated petal, clockwise in canvas coordinates" do
    drawing = 1.5 |> ellipse(2) |> move(5, -8) |> repeat(4) |> in_fan() |> colored(["#abcdef"])
    assert ["group", [_, right, _, _]] = Asobi.to_reel(drawing)["scene"]
    assert ["place", [a, b, c, d, 0, 0], ["move", 5, -8, ["draw", 0, 0]]] = right
    assert_in_delta a, 0, 1.0e-12
    assert_in_delta b, 1, 1.0e-12
    assert_in_delta c, -1, 1.0e-12
    assert_in_delta d, 0, 1.0e-12
  end

  test "a spin wraps the whole group exactly once" do
    for {count, period} <- [{2, 0.5}, {8, 8}, {12, 2}, {256, 4}] do
      drawing = flower(count)
      static = Asobi.to_reel(drawing)
      assert ["group", petals] = static["scene"]
      assert length(petals) == count

      scene = [
        "word",
        %{"is" => "spin", "every" => period},
        static["scene"],
        [-84, -84, 168, 168]
      ]

      assert Asobi.to_reel(spin(drawing, every: period)) == %{static | "scene" => scene}
    end
  end

  test "rejects invalid geometry, periods, counts and palettes before expansion" do
    for value <- [0, -1, nil, "2"] do
      assert_raise ArgumentError, ~r/radii/, fn -> ellipse(value, 1) end
      assert_raise ArgumentError, ~r/radii/, fn -> ellipse(1, value) end
      assert_raise ArgumentError, ~r/period/, fn -> spin(flower(8), every: value) end
    end

    for count <- [0, 1, 2.5, 10_001, 1_000_000_000, "8"] do
      assert_raise ArgumentError, ~r/count/, fn -> fan(count) end
    end

    for palette <- [[], nil, ["#fff"], ["123456"], ["#ffffff", "#gg0000"], [1]] do
      assert_raise ArgumentError, ~r/color/, fn -> colored(fan(3), palette) end
    end
  end

  test "transforms and styles are optional and independent" do
    assert ["draw", 0, 0] = Asobi.to_reel(circle())["scene"]
    assert ["group", [_, _]] = Asobi.to_reel(repeat(ellipse(1, 2), 2))["scene"]
    assert ["word", _, ["group", _], _] = Asobi.to_reel(spin(fan(4), every: 2))["scene"]
    assert_raise ArgumentError, ~r/Expected a Pipette drawing/, fn -> Asobi.to_reel(42) end
  end
end
