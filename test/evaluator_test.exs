defmodule Pipette.EvaluatorTest do
  use ExUnit.Case

  alias Pipette.Evaluator

  @source """
  import Pipette
  n = Enum.sum([5, 7])
  ellipse(12, 38) |> move(0, -45) |> repeat(n) |> in_fan() |> colored(["#ff5c7d"])
  """

  defp evaluate(source) do
    Evaluator.submit(source)
    assert_receive {:evaluated, result}, 1_000
    result
  end

  test "uses a fresh environment for each evaluation" do
    assert %{"ok" => true, "reel" => %{"scene" => ["group", petals]}} = evaluate(@source)
    assert length(petals) == 12
    assert %{"ok" => false, "message" => message} = evaluate("n")
    assert message =~ "undefined variable"
    assert message =~ "sketch.exs:1"
  end

  test "playback speed is a presentation control outside the Asobi reel" do
    sketch = "import Pipette\nstar() |> spin(every: 4)"
    assert %{"reel" => reel, "speedSlider" => false} = evaluate(sketch)
    assert %{"reel" => ^reel, "speedSlider" => true} = evaluate(sketch <> " |> show(speed: :slider)")
    assert %{"ok" => false} = evaluate(sketch <> " |> show(speed: :unknown)")
    assert %{"speedSlider" => false} = evaluate(sketch <> " |> show(speed: :slider) |> at(1)")
  end

  test "preserves syntax, compilation and runtime locations and recovers" do
    pid = Process.whereis(Evaluator)

    for {source, expected} <- [
          {"42", "Expected a Pipette drawing"},
          {"import Pipette\ncount =", "sketch.exs:2"},
          {"import Pipette\n\nmissing()", "sketch.exs:3"},
          {"\nraise \"oops\"", "sketch.exs:2"},
          {"\n1 / 0", "sketch.exs:2"},
          {"throw(:oops)", "oops"},
          {"exit(:bad)", "bad"}
        ] do
      assert %{"ok" => false, "message" => message} = evaluate(source)
      assert message =~ expected
    end

    assert %{"ok" => true} = evaluate(@source)
    assert Process.whereis(Evaluator) == pid
  end
end
