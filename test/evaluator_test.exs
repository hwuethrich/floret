defmodule Floret.EvaluatorTest do
  use ExUnit.Case

  alias Floret.Evaluator
  alias Floret.Simulation.Runner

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
    size = slider(:size, 1..10, default: 4)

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

  test "a slider read in a simulation's view gets a control and keeps its value in the runner" do
    source = """
    import Floret
    simulate(0, fn n, _ -> n + 1 end, fn n -> circle(slider(:size, 1..20, default: 3) + n) end)
    """

    assert %{"reel" => %{"shapes" => [["circle", 3]]}, "sliders" => [%{name: "size", value: 3}]} = evaluate(source)

    Evaluator.submit(source, %{"size" => 7})
    assert_receive {:evaluated, _, %{"reel" => %{"shapes" => [["circle", 7]]}, "live" => sim}}, 1_000
    assert sim.sliders == %{"size" => 7}

    {:ok, pid} = Runner.start(sim, self())
    assert_receive {:sim_frame, ^pid, 1, %{"shapes" => [["circle", 8]]}, _}, 1_000
    Runner.stop(pid)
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
    |> repeat(petals)
    |> in_fan()
    |> spin(every: speed)
    """

    Evaluator.submit(source, %{"petals" => 11, "speed" => 3})
    assert_receive {:evaluated, _, %{"reel" => reel, "sliders" => controls}}, 1_000
    assert ["word", %{"every" => 3}, ["group", copies], _] = reel["scene"]
    assert length(copies) == 11
    assert [%{value: 11}, %{value: 3}] = controls
    assert %{"sliders" => [%{value: 6}, %{value: 12}]} = evaluate(source)
    assert %{"sliders" => []} = evaluate(@source)
  end

  test "a slider is a number that can size a shape and a screen effect" do
    source = """
    import Floret
    size = slider(:size, 2..10, default: 4)
    echo = slider(:echo, 0..1, step: 0.1, default: 0.5)
    circle(size) |> pulse() |> by(mouse(:x)) |> show(feedback: echo)
    """

    Evaluator.submit(source, %{"size" => 8, "echo" => 0.2})
    assert_receive {:evaluated, _, result}, 1_000
    assert [%{name: "size", value: 8}, %{name: "echo", value: 0.2}] = result["sliders"]
    refute Map.has_key?(result, "knobs")
    refute Map.has_key?(result["reel"], "values")
    assert result["reel"]["shapes"] == [["circle", 8]]
    assert result["reel"]["screen"] == %{"feedback" => 0.2}

    assert %{"ok" => false, "message" => message} =
             evaluate(String.replace(source, "by(mouse(:x))", "by(size)"))

    assert message =~ "by/2 needs a live input"
    assert message =~ "sketch.exs:4"
  end

  test "slider reruns call the compiled sketch without defining its modules again" do
    Process.register(self(), :floret_evaluator_test)

    source = """
    import Floret

    defmodule SketchCounter do
      send(:floret_evaluator_test, :defined)
      def radius(n), do: n * 2
    end

    n = slider(:n, 1..5)
    send(:floret_evaluator_test, {:ran, n})
    circle(SketchCounter.radius(n)) |> spin() |> by(if n == 4, do: n, else: mouse(:x))
    """

    assert {:ok, module} = Floret.Script.compile(source, file: "sketch.exs")
    assert_received :defined
    Floret.Script.discard(module)

    Evaluator.submit(source, %{}, :run, :run)
    assert_receive {:evaluated, :run, %{"reel" => %{"shapes" => [["circle", 2]]}}}, 1_000
    assert_received :defined
    assert_received {:ran, 1}

    Evaluator.submit(source, %{"n" => 3}, :rerun, :rerun)
    assert_receive {:evaluated, :rerun, %{"reel" => %{"shapes" => [["circle", 6]]}}}, 1_000
    assert_received {:ran, 3}
    refute_received :defined

    Evaluator.submit(source, %{"n" => 4}, :failed, :rerun)
    assert_receive {:evaluated, :failed, %{"ok" => false, "message" => message}}, 1_000
    # The failing call is the sketch's last one, not just its last line.
    assert message =~ "sketch.exs:10"
    assert message =~ "by/2 needs a live input"
    refute_received :defined
  end

  test "sketches that cannot become a function still run through eval" do
    assert :error = Floret.Script.compile("import Floret
binding()
circle()")
    assert :error = Floret.Script.compile("defmodule SketchOnly do
end")
    assert :error = Floret.Script.compile("x =")
    assert %{"ok" => true} = evaluate("import Floret
if binding() == [], do: circle(3)")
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
