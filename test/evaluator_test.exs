defmodule Sketch.EvaluatorTest do
  use ExUnit.Case

  @source """
  import Sketch
  n = Enum.sum([5, 7])
  ellipse(12, 38) |> move(0, -45) |> repeat(n) |> in_fan() |> colored(["#ff5c7d"])
  """

  defp evaluate(source), do: GenServer.call(:evaluator, ["eval", source])

  test "uses a fresh environment for each evaluation" do
    assert %{"ok" => true, "reel" => %{"scene" => ["group", petals]}} = evaluate(@source)
    assert length(petals) == 12
    assert %{"ok" => false, "message" => message} = evaluate("n")
    assert message =~ "undefined variable"
    assert message =~ "sketch.exs:1"
  end

  test "preserves syntax, compilation and runtime locations and recovers" do
    pid = Process.whereis(:evaluator)

    for {source, expected} <- [
          {"42", "Expected a Sketch drawing"},
          {"import Sketch\ncount =", "sketch.exs:2"},
          {"import Sketch\n\nmissing()", "sketch.exs:3"},
          {"\nraise \"oops\"", "sketch.exs:2"},
          {"\n1 / 0", "sketch.exs:2"},
          {"throw(:oops)", "oops"},
          {"exit(:bad)", "bad"}
        ] do
      assert %{"ok" => false, "message" => message} = evaluate(source)
      assert message =~ expected
    end

    assert %{"ok" => true} = evaluate(@source)
    assert Process.whereis(:evaluator) == pid
  end
end
