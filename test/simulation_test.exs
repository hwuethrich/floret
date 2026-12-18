defmodule Floret.SimulationTest do
  use ExUnit.Case, async: true

  import Floret

  alias Floret.Simulation
  alias Floret.Simulation.Runner

  defmodule Dot do
    @moduledoc false
    defstruct size: 2
  end

  defimpl Floret.Drawable, for: Dot do
    def draw(%Dot{size: size}), do: Floret.square(size)
  end

  defp counter(opts), do: simulate(0, fn n, _ -> n + 1 end, &circle(1 + &1), opts)
  defp radius(%Floret.Scene{picture: %{node: {:shape, {:circle, r}}}}), do: r

  describe "outside the playground" do
    test "pre-renders seconds of frames and loops them" do
      sim = counter(fps: 10, seconds: 2)
      assert [frames] = Floret.Asobi.to_reel(sim)["frames"]
      assert length(frames) == 20
      assert radius(Floret.at(sim, 0)) == 1
      assert radius(Floret.at(sim, 0.55)) == 6
      assert radius(Floret.at(sim, 2.55)) == 6
    end

    test "steps with a fixed time step and no input" do
      test = self()

      record = fn n, input ->
        send(test, input)
        n + 1
      end

      0 |> simulate(record, &circle(1 + &1), fps: 4, seconds: 1) |> Simulation.bake()

      for frame <- 1..3 do
        assert_received %{frame: ^frame, t: t, dt: 0.25, pointer: nil, down: false, clicks: [], pressed: []} = input
        assert t == frame / 4
        assert input.keys == MapSet.new()
      end

      refute_received %{frame: 4}
    end

    test "a halted step holds its last frame" do
      sim = simulate(0, fn n, _ -> if n == 2, do: {:halt, n + 1}, else: n + 1 end, &circle(1 + &1), fps: 10, seconds: 1)
      assert radius(Floret.at(sim, 0.25)) == 3
      assert radius(Floret.at(sim, 0.35)) == 4
      assert radius(Floret.at(sim, 0.95)) == 4
      assert %Floret.Picture{node: {:frames, _, frames}} = Simulation.bake(sim)
      assert frames |> Enum.drop(3) |> Enum.uniq() |> length() == 1
    end

    test "seeds :rand for the steps and leaves the caller's random state alone" do
      wander = fn x, _ -> x + :rand.uniform(10) end
      :rand.seed(:exsss, 42)
      expected = :rand.uniform()
      :rand.seed(:exsss, 42)

      a = 0 |> simulate(wander, &circle(1 + &1), seconds: 1) |> Simulation.bake()
      b = 0 |> simulate(wander, &circle(1 + &1), seconds: 1) |> Simulation.bake()
      c = 0 |> simulate(wander, &circle(1 + &1), seconds: 1, seed: 7) |> Simulation.bake()

      assert a == b
      assert a != c
      assert :rand.uniform() == expected
    end

    test "at/2 shows the pre-rendered frame even when the view calls :rand" do
      sim = simulate(0, fn n, _ -> n + 1 end, fn n -> circle(n + :rand.uniform(9)) end, fps: 4, seconds: 2)
      loop = Simulation.bake_scene(sim)

      # The first frame is drawn before seeding, as in the playground.
      for t <- [0.25, 1, 1.75, 2.5] do
        assert Floret.at(sim, t).picture == Floret.at(loop, t).picture
      end
    end

    test "without a view a list draws its items on top of each other and other values draw themselves" do
      list = simulate([circle(2), %Dot{}], fn state, _ -> state end)

      assert %{node: {:group, [%{node: {:shape, {:circle, 2}}}, %{node: {:shape, {:rect, _}}}]}} =
               list |> draw() |> first()

      dot = simulate(%Dot{size: 4}, fn dot, _ -> %{dot | size: dot.size + 1} end, fps: 2, seconds: 1)
      assert %{node: {:frames, _, [%{node: {:shape, _}}, %{node: {:shape, _}}]}} = draw(dot)
    end

    test "works inside other pictures, with show/2 and in exports" do
      sim = [seconds: 1] |> counter() |> show(size: {80, 60}, background: :navy)
      assert %Simulation{show: [size: {80, 60}, background: :navy]} = sim
      assert Floret.Asobi.to_reel(sim)["view"] == [-40.0, -30.0, 80, 60]
      assert %{"frames" => [_]} = Floret.Asobi.to_reel([counter(seconds: 1), square(4)])
      assert %{"frames" => [_]} = Floret.Asobi.to_reel(in_row([counter(seconds: 1), counter(seconds: 1)]))
      assert save(sim, "ball.svg").data =~ "<svg"
      assert save(sim, "ball.html").data =~ "AsobiPlayer"
    end

    test "play/3 attaches a song to every frame" do
      sim = [seconds: 1] |> counter() |> play("song.mp3", volume: 0.5) |> show(size: {80, 60})
      assert %Simulation{song: %{"src" => "song.mp3", "volume" => 0.5}, show: [size: {80, 60}]} = sim
      assert Floret.Asobi.to_reel(sim)["song"]["src"] == "song.mp3"

      # The live frames follow the song so the player measures it for input.music.
      live = sim |> Simulation.scene(3) |> Floret.Asobi.to_reel()
      assert live["song"]["src"] == "song.mp3"
      assert inspect(live["scene"]) =~ ~s("from" => "music")
      refute [] |> counter() |> Simulation.scene(3) |> Floret.Asobi.to_reel() |> inspect() =~ "music"
      assert Simulation.input(0, 30).music == %{volume: 0, low: 0, mid: 0, high: 0, pitch: 0, beat: false}
    end

    test "an empty starting state gets a canvas" do
      assert Floret.Asobi.to_reel(simulate([], fn s, _ -> [circle(3) | s] end, seconds: 1))["view"] ==
               [-100.0, -100.0, 200, 200]
    end

    test "checks its arguments" do
      assert_raise ArgumentError, ~r/step function/, fn -> simulate(0, fn n -> n end) end
      assert_raise ArgumentError, ~r/view function/, fn -> simulate(0, fn n, _ -> n end, fn a, b -> {a, b} end) end
      assert_raise ArgumentError, ~r/1\.\.60/, fn -> counter(fps: 0) end
      assert_raise ArgumentError, ~r/3,600 frames/, fn -> counter(fps: 60, seconds: 61) end
      assert_raise ArgumentError, ~r/positive/, fn -> counter(seconds: 0) end
      assert_raise ArgumentError, ~r/seed/, fn -> counter(seed: 1.5) end
      assert_raise ArgumentError, fn -> counter(live: true) end
    end
  end

  describe "the runner" do
    defp start(step, opts \\ []) do
      test = self()

      step = fn n, input ->
        send(test, {:step, input})
        step.(n, input)
      end

      {:ok, pid} = Runner.start(simulate(0, step, &circle(1 + &1), Keyword.put_new(opts, :fps, 60)), test)
      Process.monitor(pid)
      pid
    end

    test "sends one frame at a time and passes the acknowledged input to a later step" do
      pid = start(fn n, _ -> n + 1 end)
      assert_receive {:sim_frame, ^pid, 1, %{"scene" => _}, %{ms: ms, fps: 60}}, 500
      assert ms >= 0
      assert_receive {:step, %{frame: 2}}, 500
      refute_receive {:sim_frame, ^pid, 2, _, _}, 100

      music = %{"volume" => 0.5, "low" => 2, "mid" => -1, "high" => 0.25, "pitch" => "x", "beat" => true}

      events = %{
        "pointer" => [3, 4],
        "down" => true,
        "keys" => ["a"],
        "pressed" => ["a"],
        "clicks" => [[1, 2]],
        "music" => music
      }

      Runner.ack(pid, 1, events)
      assert_receive {:sim_frame, ^pid, 2, _, _}, 500
      assert_receive {:step, %{frame: 3, pointer: {3, 4}, down: true, pressed: ["a"], clicks: [{1, 2}]} = input}, 500
      assert input.keys == MapSet.new(["a"])
      assert input.music == %{volume: 0.5, low: 1, mid: 0, high: 0.25, pitch: 0, beat: true}

      Runner.ack(pid, 2, %{"pointer" => [3, 4], "down" => false, "keys" => [], "pressed" => [], "clicks" => []})
      assert_receive {:step, %{frame: 4, pointer: {3, 4}, down: false, pressed: [], clicks: []} = input}, 500
      # A beat counts once. Without a song the music is silent.
      assert input.music == Simulation.silence()
      Runner.stop(pid)
    end

    test "stops when its owner exits" do
      owner = spawn(fn -> receive do: (:exit -> :ok) end)
      {:ok, pid} = Runner.start(simulate(0, fn n, _ -> n + 1 end, &circle(1 + &1)), owner)
      ref = Process.monitor(pid)
      send(owner, :exit)
      assert_receive {:DOWN, ^ref, :process, ^pid, :normal}, 1_000
    end

    test "a stale acknowledgement adds its input but does not release the next frame" do
      pid = start(fn n, _ -> n + 1 end)
      assert_receive {:sim_frame, ^pid, 1, _, _}, 500
      Runner.ack(pid, 0, %{"pointer" => nil, "pressed" => ["x"]})
      refute_receive {:sim_frame, ^pid, 2, _, _}, 100
      Runner.ack(pid, 1, %{"pointer" => nil})
      assert_receive {:step, %{frame: 3, pressed: ["x"]}}, 500
      Runner.stop(pid)
    end

    test "a step that halts ends the runner after its last frame" do
      pid = start(fn n, _ -> if n == 1, do: {:halt, 2}, else: n + 1 end)
      assert_receive {:sim_frame, ^pid, 1, _, _}, 500
      Runner.ack(pid, 1, %{})
      assert_receive {:sim_frame, ^pid, 2, _, _}, 500
      assert_receive {:DOWN, _, :process, ^pid, :normal}, 500
    end

    test "an exception reports the sketch error and ends the runner" do
      pid = start(fn n, _ -> if n == 1, do: raise("boom"), else: n + 1 end)
      assert_receive {:sim_frame, ^pid, 1, _, _}, 500
      assert_receive {:sim_error, ^pid, message}, 500
      assert message =~ "boom"
      assert_receive {:DOWN, _, :process, ^pid, :normal}, 500
    end

    test "a swap keeps the state and continues with the new code" do
      pid = start(fn n, _ -> n + 1 end)
      assert_receive {:sim_frame, ^pid, 1, _, _}, 500
      assert_receive {:step, %{frame: 2}}, 500
      send(pid, :unrelated)
      Runner.swap(pid, simulate(0, fn n, _ -> n + 10 end, &square(1 + &1)))
      Runner.ack(pid, 1, %{})
      assert_receive {:sim_frame, ^pid, 2, %{"shapes" => [shape]}, _}, 500
      # Frame 2 was drawn before the swap. Frame 3 uses the new view.
      assert hd(shape) == "circle"
      Runner.ack(pid, 2, %{})
      assert_receive {:sim_frame, ^pid, 3, %{"shapes" => [["rect" | _]]}, _}, 500
      Runner.stop(pid)
    end
  end

  defp first(%Floret.Picture{node: {:frames, _, [first | _]}}), do: first
end
