defmodule Floret.Simulation do
  @moduledoc false
  # The value of `Floret.simulate/4`. The playground runs it live with
  # `Floret.Simulation.Runner`. Everywhere else, such as in the docs, in
  # `save/2` or inside another picture, it plays the first `seconds` as
  # pre-rendered frames without any input.
  #
  # Steps use a fixed time step of 1/fps, and `:rand` starts from `seed`, so
  # a run without input matches the pre-rendered frames.
  #
  # `sliders` holds the slider values of the evaluation that made the
  # simulation, so slider/3 inside a step or view returns them in the runner.
  #
  # `play/3` attaches a song to every frame. The player keeps a song with the
  # same id running across frames and reports what it hears in `input.music`.

  alias Floret.Drawable
  alias Floret.Geometry
  alias Floret.Layout
  alias Floret.Motion
  alias Floret.Picture
  alias Floret.Scene

  @enforce_keys [:initial, :step, :view]
  defstruct [:initial, :step, :view, :song, fps: 30, seconds: 10, seed: 0, show: [], sliders: %{}]

  @type t :: %__MODULE__{
          initial: term(),
          step: Floret.step(term()),
          view: Floret.view(term()) | nil,
          song: map() | nil,
          fps: 1..60,
          seconds: number(),
          seed: integer(),
          show: keyword(),
          sliders: %{optional(String.t()) => number()}
        }

  def new(initial, step, opts, []) when is_list(opts), do: new(initial, step, nil, opts)

  def new(initial, step, view, opts) do
    opts = Keyword.validate!(opts, fps: 30, seconds: 10, seed: 0)

    if !is_function(step, 2),
      do: raise(ArgumentError, "Pass a step function that takes the state and the input")

    if !(is_nil(view) or is_function(view, 1)),
      do: raise(ArgumentError, "Pass a view function that takes the state, or leave it out")

    if !is_integer(opts[:seed]), do: raise(ArgumentError, "Use an integer seed")

    fps = Geometry.count!(opts[:fps], 1..60)
    seconds = Geometry.positive!(opts[:seconds], "Seconds")

    if ceil(seconds * fps) > 3600,
      do: raise(ArgumentError, "Pre-render at most 3,600 frames. Lower seconds: or fps:")

    %__MODULE__{initial: initial, step: step, view: view, fps: fps, seconds: seconds, seed: opts[:seed]}
  end

  @doc "The input of `frame` when nobody touches the picture."
  def input(frame, fps) do
    %{
      t: frame / fps,
      dt: 1 / fps,
      frame: frame,
      pointer: nil,
      down: false,
      keys: MapSet.new(),
      pressed: [],
      clicks: [],
      music: silence()
    }
  end

  @doc "What `input.music` holds while no song plays."
  def silence, do: %{volume: 0, low: 0, mid: 0, high: 0, pitch: 0, beat: false}

  @doc "Runs one step. A step returns the next state or `{:halt, state}`."
  def advance(%__MODULE__{step: step}, state, input) do
    case step.(state, input) do
      {:halt, state} -> {:halt, state}
      state -> {:cont, state}
    end
  end

  @doc "Draws a state with the view, or by itself when there is no view."
  def draw(%__MODULE__{view: nil}, state), do: drawing(state)
  def draw(%__MODULE__{view: view}, state), do: drawing(view.(state))

  # A list draws its items on top of each other, like a sketch's result.
  # Anything else draws itself with Floret.Drawable.
  defp drawing(items) when is_list(items), do: items |> Layout.collect() |> Enum.map(&drawing/1) |> Picture.group()
  defp drawing(value), do: Drawable.draw(value)

  @doc """
  Draws one state as a scene. Every frame keeps the view of the starting
  state, so the canvas does not rescale as the drawing moves or grows.
  Pass the view when it is already known.
  """
  def scene(%__MODULE__{} = sim, state, view \\ nil), do: framed(sim, draw(sim, state), view || view(sim))

  defp framed(sim, pic, view), do: %{Scene.new(listening(sim, pic), sim.show) | view: view, song: sim.song}

  # The player measures a song only while the picture follows it, so a
  # simulation with a song carries one invisible part that does.
  defp listening(%{song: nil}, pic), do: pic

  defp listening(_sim, pic) do
    ear = 0.01 |> Floret.circle() |> Floret.opacity(0.001) |> Floret.pulse() |> Floret.by(Floret.music())
    Picture.group([pic, ear])
  end

  @doc "The view of the starting state. An empty one gets a 200 by 200 canvas."
  def view(%__MODULE__{show: show} = sim) do
    pic = draw(sim, sim.initial)
    blank? = pic.node == :empty and is_nil(show[:size]) and is_nil(show[:view])
    Scene.new(pic, if(blank?, do: Keyword.put(show, :size, {200, 200}), else: show)).view
  end

  @doc "The pre-rendered frames as one looping picture."
  def bake(%__MODULE__{} = sim), do: Motion.frames(frames(sim), frame_count(sim) / sim.fps)

  @doc "The pre-rendered frames with the settings from `show/2`, framed like the first state."
  def bake_scene(%__MODULE__{} = sim) do
    %{Scene.new(bake(sim), sim.show) | view: view(sim), song: sim.song}
  end

  @doc """
  The scene at `t` seconds into the pre-rendered loop. It draws the frames
  before it too, so a view that calls :rand matches the loop.
  """
  def scene_at(%__MODULE__{} = sim, t) do
    n = frame_count(sim)
    index = rem(floor(t * sim.fps + 1.0e-6), n)
    index = if index < 0, do: index + n, else: index
    framed(sim, sim |> frames(index + 1) |> List.last(), view(sim))
  end

  defp frame_count(sim), do: ceil(sim.seconds * sim.fps)

  defp frames(sim, count \\ nil) do
    # Draw the first state before seeding, as the playground draws it
    # during evaluation, so both runs consume the same random numbers.
    first = draw(sim, sim.initial)
    [first | seeded(sim.seed, fn -> run(sim, sim.initial, 1, count || frame_count(sim), []) end)]
  end

  defp run(_sim, _state, frame, n, pics) when frame >= n, do: Enum.reverse(pics)

  defp run(sim, state, frame, n, pics) do
    case advance(sim, state, input(frame, sim.fps)) do
      {:cont, state} -> run(sim, state, frame + 1, n, [draw(sim, state) | pics])
      {:halt, state} -> Enum.reverse(pics, List.duplicate(draw(sim, state), n - frame))
    end
  end

  # Steps may call :rand. Seed it for them without changing the caller's state.
  defp seeded(seed, fun) do
    saved = Process.get(:rand_seed)
    :rand.seed(:exsss, seed)

    try do
      fun.()
    after
      if saved, do: Process.put(:rand_seed, saved), else: Process.delete(:rand_seed)
    end
  end
end

defimpl Floret.Drawable, for: Floret.Simulation do
  def draw(sim), do: Floret.Simulation.bake(sim)
end
