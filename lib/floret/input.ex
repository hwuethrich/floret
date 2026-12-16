defmodule Floret.Input do
  @moduledoc """
  Reusable signals that drive motions or post-processing effects.

  Create a signal with `Floret.slider/1`, `Floret.mouse/1`, `Floret.key/1`
  or one of the audio functions such as `Floret.mic/1`. Use `Floret.by/2`
  to control a motion with the signal. A single input can drive several
  motions. Only sliders have a number you can read with `Floret.value/1`.
  """
  alias Floret.Geometry
  alias Floret.Picture
  alias Floret.Slider

  @enforce_keys [:source]
  defstruct [:source, :bands, :slider]

  @type t :: %__MODULE__{source: map(), bands: pos_integer() | nil, slider: map() | nil}

  @doc false
  def slider(name), do: slider(name, 0..1, step: 0.01)

  @doc false
  def slider(name, range, opts) do
    spec = Slider.new(name, range, opts)
    %__MODULE__{source: %{slider: spec.name}, slider: spec}
  end

  @doc false
  def value(%__MODULE__{slider: %{} = spec}), do: Slider.read(spec)

  def value(_) do
    raise ArgumentError, "Only sliders have an Elixir value. Use by/2 for live inputs."
  end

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

  def drive(_, _), do: raise(ArgumentError, "Use by/2 with an input such as mouse(:x) or slider(:size)")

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
