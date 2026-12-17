defmodule Floret.Input do
  @moduledoc """
  Live signals that drive motions or post-processing effects in the player.

  Create a signal with `Floret.mouse/1`, `Floret.key/1`, `Floret.toggle/1`
  or one of the audio functions such as `Floret.mic/1`. Use `Floret.by/2`
  to control a motion with the signal. A single input can drive several
  motions. The values change while the drawing plays, so Elixir never sees
  them as numbers.

  A slider is different. `Floret.slider/3` returns an ordinary number, and
  the playground runs the sketch again when you move it.
  """
  alias Floret.Geometry
  alias Floret.Picture

  @enforce_keys [:source]
  defstruct [:source, :bands]

  @type t :: %__MODULE__{source: map(), bands: pos_integer() | nil}

  @doc false
  def mouse(:x), do: %__MODULE__{source: %{from: :mouse_x}}
  def mouse(:y), do: %__MODULE__{source: %{from: :mouse_y}}
  def mouse(_), do: raise(ArgumentError, "Use mouse(:x) or mouse(:y)")

  @doc false
  def key(name), do: %__MODULE__{source: %{key: key_name(name)}}

  @doc false
  def toggle(name), do: %__MODULE__{source: %{key: key_name(name), toggle: true}}

  @doc false
  def key_name(name) when is_atom(name) and not is_nil(name), do: key_name(Atom.to_string(name))

  def key_name(name) when is_binary(name) do
    if Regex.match?(~r/\A(.|[A-Za-z][A-Za-z0-9]+)\z/su, name), do: name, else: invalid_key!()
  end

  def key_name(_), do: invalid_key!()
  defp invalid_key!, do: raise(ArgumentError, "Use a single character or a key name such as ArrowLeft")

  @doc false
  def audio(from, :volume) when from in [:mic, :music], do: %__MODULE__{source: %{from: from}}

  def audio(from, what) when from in [:mic, :music] and what in [:low, :mid, :high, :pitch],
    do: %__MODULE__{source: %{from: from, what: what}}

  def audio(_, _), do: raise(ArgumentError, "Choose :volume, :low, :mid, :high or :pitch")

  @doc false
  def beat(from) when from in [:mic, :music], do: %__MODULE__{source: %{beat: from}}
  def beat(_), do: raise(ArgumentError, "Use beat(:mic) or beat(:music)")

  @doc false
  def bands(from, n) when from in [:mic, :music] do
    Geometry.count!(n, 1..64)
    for i <- 0..(n - 1), do: %__MODULE__{source: %{from: from, band: i}, bands: n}
  end

  def bands(_, _), do: raise(ArgumentError, "Use :mic or :music for frequency bands")

  @doc false
  def drive(pic, %__MODULE__{} = input) do
    Picture.wrap(Picture.coerce(pic), :react, %{
      input
      | source: Map.put(input.source, :turn, :value)
    })
  end

  def drive(_, n) when is_number(n) do
    raise ArgumentError,
          "by/2 needs a live input such as mouse(:x), key(\"x\") or music(:low), not the number #{inspect(n)}. " <>
            "A slider is already a number. Pass it straight to a function, as in rotate(pic, angle)."
  end

  def drive(_, _), do: raise(ArgumentError, "Use by/2 with a live input such as mouse(:x) or key(\"x\")")

  @doc false
  def trigger(pic, source, opts) do
    opts = Keyword.validate!(opts, toggle: false)
    source = if opts[:toggle], do: Map.put(source, :toggle, true), else: source
    Picture.wrap(Picture.coerce(pic), :react, %__MODULE__{source: source})
  end

  @doc false
  def sounding(%Picture{node: {:react, input, child}} = pic, sound) when input.source.turn != :value do
    sound =
      case sound do
        n when n in 0..127 -> %{note: n}
        s when s in [:pop, :kick, :snare, :hat, :clap, :bell] -> %{sound: s}
        _ -> raise ArgumentError, "Choose a percussion sound or MIDI note 0–127"
      end

    %{pic | node: {:react, %{input | source: Map.merge(input.source, sound)}, child}}
  end

  def sounding(_, _), do: raise(ArgumentError, "Use sounding after a click, hover, key or beat trigger")
end
