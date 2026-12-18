defmodule Floret.Live do
  @moduledoc """
  PROTOTYPE. A simulation that keeps running on the BEAM while the preview
  plays. `Floret.simulate/4` returns this value instead of a picture. The
  playground draws the first state, then hands the value to `Floret.Sim`.

  The step function receives the state and an input map:

      %{t: seconds, dt: seconds, frame: n, mouse: {x, y} | nil,
        keys: MapSet of held keys, pressed: [new keys], clicks: [{x, y}]}

  Coordinates are drawing units, like `move/3`. Key names are the browser's
  `KeyboardEvent.key` values, such as `"ArrowLeft"`, `"a"` or `" "`.
  """
  alias Floret.Geometry
  alias Floret.Picture
  alias Floret.Scene

  @enforce_keys [:initial, :step, :view]
  defstruct [:initial, :step, :view, fps: 30, transport: :live_view, memory: :default, show: []]

  @type t :: %__MODULE__{}

  def new(initial, step, view, opts) do
    opts = Keyword.validate!(opts, live: false, fps: 30, transport: :live_view, memory: :default)

    if opts[:live] != true,
      do: raise(ArgumentError, "This prototype only runs simulate(state, step, view, live: true)")

    if not is_function(step, 2), do: raise(ArgumentError, "The step function takes the state and the input")
    if not is_function(view, 1), do: raise(ArgumentError, "The view function takes the state")

    # PROTOTYPE: transport: :direct sends frames through Popcorn.JS instead of LiveView.
    if opts[:transport] not in [:live_view, :direct, :none],
      do: raise(ArgumentError, "Use transport: :live_view or :direct")

    %__MODULE__{
      initial: initial,
      step: step,
      view: view,
      fps: Geometry.count!(opts[:fps], 1..60),
      transport: opts[:transport],
      # PROTOTYPE: :default, :hibernate or :task. See Floret.Sim.
      memory: opts[:memory]
    }
  end

  @doc "The input of the first frame and of a sketch without any events yet."
  def input do
    %{t: 0.0, dt: 0.0, frame: 0, mouse: nil, keys: MapSet.new(), pressed: [], clicks: []}
  end

  @doc """
  Draws one state. Pass the view of the first frame to keep the canvas
  from rescaling as the drawing grows and shrinks.
  """
  def scene(%__MODULE__{} = live, state, view \\ nil) do
    scene = state |> live.view.() |> Picture.coerce() |> Scene.new(live.show)
    if view, do: %{scene | view: view}, else: scene
  end
end
