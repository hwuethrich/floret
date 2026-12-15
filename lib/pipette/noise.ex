defmodule Pipette.Noise do
  @moduledoc "Smooth, deterministic value noise. Sampling has no effect on the process RNG."

  def value(x, y, z, opts) do
    opts = Keyword.validate!(opts, [:loop, radius: 1, seed: 0])

    coords =
      case opts[:loop] do
        nil ->
          [x, y, z]

        t ->
          angle = (t - floor(t)) * 2 * :math.pi()
          [x, y, z, opts[:radius] * :math.cos(angle), opts[:radius] * :math.sin(angle)]
      end

    interpolate(coords, opts[:seed])
  end

  # Blend the adjacent lattice values with a smoothstep on each axis.
  defp interpolate([], key), do: :erlang.phash2(key, 1_000_001) / 1_000_000

  defp interpolate([v | dims], key) do
    lo = floor(v)
    t = v - lo
    a = interpolate(dims, {key, lo})

    if t == 0 do
      a
    else
      b = interpolate(dims, {key, lo + 1})
      a + (b - a) * t * t * (3 - 2 * t)
    end
  end
end
