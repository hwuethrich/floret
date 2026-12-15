defmodule Pipette.Input do
  @moduledoc "Reusable signals that drive motions or post-processing effects."
  alias Pipette.Geometry
  alias Pipette.Picture

  @enforce_keys [:source]
  defstruct [:source, :bands]

  def value(%__MODULE__{} = input), do: input

  def value(from) when from in [:mouse_x, :mouse_y, :mic, :music], do: %__MODULE__{source: %{from: from}}

  def value({:slider, name}), do: %__MODULE__{source: %{slider: to_string(name)}}
  def value({:key, name}), do: %__MODULE__{source: %{key: to_string(name)}}
  def value({:toggle, name}), do: %__MODULE__{source: %{key: to_string(name), toggle: true}}
  def value({:beat, from}) when from in [:mic, :music], do: %__MODULE__{source: %{beat: from}}

  def value({from, what}) when from in [:mic, :music] and what in [:low, :mid, :high, :pitch],
    do: %__MODULE__{source: %{from: from, what: what}}

  def value(_), do: raise(ArgumentError, "Use a pointer, slider, key or audio signal")

  def bands(from, n) when from in [:mic, :music] do
    Geometry.count!(n, 1..64)
    for i <- 0..(n - 1), do: %__MODULE__{source: %{from: from, band: i}, bands: n}
  end

  def drive(pic, signal) do
    input = value(signal)

    Picture.wrap(Picture.coerce(pic), :react, %{
      input
      | source: Map.put(input.source, :turn, :value)
    })
  end

  def trigger(pic, source, opts) do
    opts = Keyword.validate!(opts, toggle: false)
    source = if opts[:toggle], do: Map.put(source, :toggle, true), else: source
    Picture.wrap(Picture.coerce(pic), :react, %__MODULE__{source: source})
  end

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
