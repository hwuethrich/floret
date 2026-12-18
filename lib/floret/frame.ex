defmodule Floret.Frame do
  @moduledoc "Resolve the scene clock to an immutable still for inspection or export."
  alias Floret.Picture
  alias Floret.Scene
  alias Floret.Style

  def at(%Scene{} = scene, t), do: %{scene | picture: at(scene.picture, t), song: nil, screen: %{}}
  def at(%Floret.Simulation{} = sim, t), do: sim |> Floret.Simulation.scene_at(t) |> at(t)

  def at(%Picture{node: {:delay, lag, pic}}, t), do: at(pic, t - lag)
  def at(%Picture{node: {:react, _, pic}}, _), do: at(pic, 0)

  def at(%Picture{node: {:motion, word, pic}}, t) do
    u = phase(t, word.every)
    ease = word[:ease]
    progress = if ease, do: ease(ease, u), else: u
    trip = if u < 0.5, do: ease(ease, 2 * u), else: 1 - ease(ease, 2 * u - 1)
    pic = at(pic, t)

    case word.is do
      :spin ->
        Picture.rotate(pic, progress * if(word[:clockwise] == false, do: -360, else: 360))

      :pulse ->
        Picture.scale(pic,
          from: word.anchor,
          width: mix(1, word.to, trip),
          height: mix(1, word[:height] || word.to, trip)
        )

      :sway ->
        Picture.rotate(
          pic,
          word.by * if(ease, do: 2 * trip - 1, else: :math.sin(2 * :math.pi() * u))
        )

      :orbit ->
        {x, y} = Floret.Geometry.polar(word.radius, 360 * progress)
        Picture.move(pic, x, y)

      :bounce ->
        Picture.move(pic, 0, -word.height * if(ease, do: trip, else: 4 * u * (1 - u)))

      :drift ->
        Picture.move(pic, word.dx * trip, word.dy * trip)

      :fade ->
        Style.opacity(pic, mix(word.from, word.to, trip))

      :flash ->
        alpha =
          cond do
            u == 0 -> 0
            ease -> 1 - progress
            true -> (1 - u) ** 2
          end

        Style.opacity(pic, mix(word.from, word.to, alpha))

      :shift_color ->
        pos = length(word.colors) * u
        a = Enum.at(word.colors, floor(pos))
        b = Enum.at(word.colors, rem(floor(pos) + 1, length(word.colors)))
        color = Floret.Color.mix(a, b, ease(ease, pos - floor(pos)))
        Style.colored(pic, color, all: true)
    end
  end

  def at(%Picture{node: {:frames, track, frames}}, t) do
    i = min(track.n - 1, floor(phase(t, track.every) * track.n + 1.0e-6))
    frames |> Enum.at(i) |> at(t)
  end

  def at(%Picture{node: {:group, pics}}, t), do: Picture.group(Enum.map(pics, &at(&1, t)))

  def at(%Picture{node: {:tiles, pics}} = pic, t), do: %{pic | node: {:tiles, Enum.map(pics, &at(&1, t))}}

  def at(%Picture{node: {:effect, {:clip, mask}, child}} = pic, t),
    do: %{pic | node: {:effect, {:clip, at(mask, t)}, at(child, t)}}

  def at(%Picture{node: {kind, param, child}} = pic, t), do: %{pic | node: {kind, param, at(child, t)}}

  def at(%Picture{} = pic, _), do: pic
  def at(pics, t), do: pics |> Picture.coerce() |> at(t)

  defp phase(t, seconds), do: t / seconds - floor(t / seconds)
  defp mix(a, b, t), do: a + (b - a) * t
  defp ease(:linear, t), do: t
  defp ease(:snap, t), do: 1 - (1 - min(1, 4 * t)) ** 3

  defp ease(:bounce, t) do
    u = 2.75 * t

    cond do
      u < 1 -> u * u
      u < 2 -> (u - 1.5) ** 2 + 0.75
      u < 2.5 -> (u - 2.25) ** 2 + 0.9375
      true -> (u - 2.625) ** 2 + 0.984375
    end
  end

  defp ease(_, t), do: (1 - :math.cos(:math.pi() * t)) / 2
end
