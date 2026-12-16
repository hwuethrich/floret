defmodule Floret.EvaluatorTest do
  use ExUnit.Case

  alias Floret.Evaluator

  @source """
  import Floret
  n = Enum.sum([5, 7])
  ellipse(12, 38) |> move(0, -45) |> repeat(n) |> in_fan() |> colored(["#ff5c7d"])
  """

  defp evaluate(source) do
    Evaluator.submit(source)
    assert_receive {:evaluated, _, result}, 1_000
    result
  end

  test "uses a fresh environment for each evaluation" do
    assert %{"ok" => true, "reel" => %{"scene" => ["group", petals]}} = evaluate(@source)
    assert length(petals) == 12
    assert %{"ok" => false, "message" => message} = evaluate("n")
    assert message =~ "undefined variable"
    assert message =~ "sketch.exs:1"
  end

  test "a new struct works in patterns and literals on the first run and after field changes" do
    source = """
    import Floret
    alias Floret, as: F
    size = value(slider(:size, 1..10, default: 4))

    defmodule SketchDisc do
      defstruct [:radius]
    end

    defimpl Floret.Drawable, for: SketchDisc do
      def draw(%SketchDisc{radius: r}), do: F.circle(r)
    end

    draw(%SketchDisc{radius: size})
    """

    assert %{"reel" => %{"shapes" => [["circle", 4]]}, "sliders" => [%{value: 4}]} = evaluate(source)

    edited = String.replace(source, "radius", "size")
    Evaluator.submit(edited, %{"size" => 7})
    assert_receive {:evaluated, _, %{"reel" => %{"shapes" => [["circle", 7]]}}}, 1_000
  end

  test "unknown struct fields point to the original line in the sketch" do
    source = """
    defmodule SketchDot do
      defstruct [:size]
    end

    %SketchDot{typo: 2}
    """

    assert %{"ok" => false, "message" => message} = evaluate(source)
    assert message =~ "typo"
    assert message =~ "sketch.exs:5"
  end

  test "a syntax error anywhere prevents even the first module from loading" do
    assert %{"ok" => false, "message" => message} =
             evaluate("defmodule SketchIncomplete do\n  defstruct []\nend\n\nvalue =")

    assert message =~ "sketch.exs:5"
    refute Code.ensure_loaded?(SketchIncomplete)
  end

  test "speed is no longer a presentation option" do
    assert %{"ok" => false, "message" => message} = evaluate("import Floret\nstar() |> show(speed: :slider)")
    assert message =~ "speed"
  end

  test "slider values can change a sketch's geometry and timing independently" do
    source = """
    import Floret
    petals = slider(:petals, 3..16, default: 6)
    speed = slider(:speed, 1..20, default: 12)

    droplet(86)
    |> move(down: 51)
    |> repeat(value(petals))
    |> in_fan()
    |> spin(every: value(speed))
    """

    Evaluator.submit(source, %{"petals" => 11, "speed" => 3})
    assert_receive {:evaluated, _, %{"reel" => reel, "sliders" => controls}}, 1_000
    assert ["word", %{"every" => 3}, ["group", copies], _] = reel["scene"]
    assert length(copies) == 11
    assert [%{value: 11}, %{value: 3}] = controls
    assert %{"sliders" => [%{value: 6}, %{value: 12}]} = evaluate(source)
    assert %{"sliders" => []} = evaluate(@source)
  end

  test "a slider used for geometry and motion shares one current value" do
    source = """
    import Floret
    size = slider(:size, 2..10, default: 4)
    circle(value(size)) |> pulse() |> by(size)
    """

    Evaluator.submit(source, %{"size" => 8})
    assert_receive {:evaluated, _, result}, 1_000
    assert [%{name: "size", value: 8}] = result["sliders"]
    assert %{"size" => %{position: 0.75, linked: true, step: 0.125}} == result["knobs"]
    assert result["reel"]["values"] == %{"sliders" => ["size"]}

    assert %{"ok" => false, "message" => message} =
             evaluate(String.replace(source, "by(size)", "by(slider(:size))"))

    assert message =~ "conflicting"
  end

  test "preserves syntax, compilation and runtime locations and recovers" do
    pid = Process.whereis(Evaluator)

    for {source, expected} <- [
          {"42", "Expected a Floret drawing"},
          {"import Floret\ncount =", "sketch.exs:2"},
          {"import Floret\n\nmissing()", "sketch.exs:3"},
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
