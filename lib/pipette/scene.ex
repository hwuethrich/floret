defmodule Pipette.Scene do
  @moduledoc "Presentation settings for one drawing. Settings belong to the value, never to the VM."
  alias Pipette.Color
  alias Pipette.Geometry
  alias Pipette.Picture

  @effects [feedback: 0.5, pixelated: 0.4, glitch: 0.5, chromatic: 0.5, crt: 0.5]
  defstruct [:picture, :view, :background, :grain, :song, :speed, screen: %{}]
  @type t :: %__MODULE__{picture: Picture.t(), view: Geometry.box()}

  def new(value, opts) do
    pic = Picture.coerce(value)

    opts =
      Keyword.validate!(opts, [
        :size,
        :background,
        :paper,
        :grain,
        :speed,
        :margin,
        :view,
        :on | Keyword.keys(@effects)
      ])

    if opts[:speed] not in [nil, :slider], do: raise(ArgumentError, "Use speed: :slider for playback control")

    screen =
      for {key, default} <- @effects, strength = opts[key], strength, into: %{} do
        case strength do
          true -> {key, default}
          n when is_number(n) -> {key, Geometry.fraction!(n)}
          input -> {key, Pipette.Input.value(input)}
        end
      end

    grain =
      case opts[:grain] do
        true -> 0.15
        v when v in [false, nil] -> nil
        v -> Geometry.fraction!(v)
      end

    %__MODULE__{
      picture: pic,
      view: view(pic.box, opts),
      background: Color.parse(opts[:background] || opts[:on] || "#070812"),
      grain: grain,
      speed: opts[:speed],
      screen: screen
    }
  end

  def play(value, src, opts) do
    scene = if is_struct(value, __MODULE__), do: value, else: new(value, [])
    volume = Geometry.fraction!(Keyword.validate!(opts, volume: 1)[:volume])

    id =
      src
      |> :erlang.phash2()
      |> Integer.to_string(16)
      |> String.downcase()
      |> String.pad_leading(12, "0")

    %{scene | song: %{"src" => src, "volume" => volume, "id" => id}}
  end

  defp view({x, y, w, h} = box, opts) do
    case {opts[:view], opts[:size] || opts[:paper], opts[:margin]} do
      {{a, b, c, d}, _, _} ->
        {a, b, Geometry.positive!(c, "View width"), Geometry.positive!(d, "View height")}

      {nil, [w, h], _} ->
        paper(w, h)

      {nil, {w, h}, _} ->
        paper(w, h)

      {nil, nil, nil} ->
        # Keep the origin fixed so that moves stay visible. Round the
        # padded extent up to a stable scale as geometry changes.
        edge = Enum.max([abs(x), abs(y), abs(x + w), abs(y + h), 0.001]) * 1.1
        step = :math.pow(10, round(:math.log10(edge)) - 1)
        r = ceil(edge / step) * step
        Geometry.centered(2 * r, 2 * r)

      {nil, nil, margin} ->
        Geometry.grow(box, Geometry.nonnegative!(margin, "Margin"))

      _ ->
        raise ArgumentError, "Use paper: {width, height} or view: {x, y, width, height}"
    end
  end

  defp paper(w, h), do: Geometry.centered(Geometry.positive!(w, "Paper width"), Geometry.positive!(h, "Paper height"))
end
