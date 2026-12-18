defmodule Floret.Motion do
  @moduledoc """
  Declarative motion stays in the player. Arbitrary Elixir callbacks run
  once at evaluation time to make a finite sequence of pictures.
  """
  alias Floret.Color
  alias Floret.Geometry, as: G
  alias Floret.Picture

  @periods %{
    spin: 4,
    pulse: 1,
    sway: 2,
    orbit: 4,
    fade: 2,
    flash: 0.5,
    bounce: 1,
    drift: 4,
    shift_color: 4,
    animate: 4
  }
  @options %{
    spin: [:clockwise],
    pulse: [:to, :width, :height, :from],
    sway: [:by],
    orbit: [:radius],
    fade: [:from, :to],
    flash: [:from, :to],
    bounce: [:height],
    drift: [:left, :right, :up, :down],
    shift_color: [:colors]
  }

  def beats(count, tempo) do
    G.positive!(count, "Beats") * 60 / G.positive!(tempo, "Tempo")
  end

  defp period(kind, opts) do
    case {Keyword.fetch(opts, :every), opts[:beats]} do
      {:error, nil} -> Map.fetch!(@periods, kind)
      {:error, n} -> beats(n, Keyword.get(opts, :bpm, 120))
      {{:ok, n}, nil} -> G.positive!(n, "Motion period")
      _ -> raise ArgumentError, "Choose either every: or beats:"
    end
  end

  def apply_word(pic, kind, opts) do
    opts =
      Keyword.validate!(opts, [:every, :beats, :bpm, :ease, :delay | Map.fetch!(@options, kind)])

    pic = Picture.coerce(pic)
    ease = opts[:ease]

    if ease not in [nil, :linear, :smooth, :snap, :bounce],
      do: raise(ArgumentError, "Unknown easing")

    seconds = period(kind, opts)
    word = kind |> params(pic, opts) |> Map.merge(%{is: kind, every: seconds})
    word = if ease, do: Map.put(word, :ease, ease), else: word

    word =
      if kind == :pulse, do: Map.put(word, :anchor, Keyword.get(opts, :from, :origin)), else: word

    pic
    |> motion(word)
    |> delay(Keyword.get(opts, :delay, 0))
  end

  defp params(:spin, _, opts), do: if(Keyword.get(opts, :clockwise, true), do: %{}, else: %{clockwise: false})

  defp params(:pulse, _, opts) do
    factor = opts[:to] || if(opts[:width] || opts[:height], do: 1, else: 1.2)
    w = G.nonnegative!(opts[:width] || factor, "Pulse width")
    h = G.nonnegative!(opts[:height] || factor, "Pulse height")
    if w == h, do: %{to: w}, else: %{to: w, height: h}
  end

  defp params(:sway, _, opts), do: %{by: Keyword.get(opts, :by, 10)}

  defp params(:orbit, pic, opts), do: %{radius: G.nonnegative!(opts[:radius] || G.size(pic.box), "Orbit radius")}

  defp params(:fade, _, opts), do: %{from: G.fraction!(opts[:from] || 1), to: G.fraction!(opts[:to] || 0.2)}

  defp params(:flash, _, opts), do: %{from: G.fraction!(opts[:from] || 0), to: G.fraction!(opts[:to] || 1)}

  defp params(:bounce, _, opts), do: %{height: Keyword.get(opts, :height, 20)}

  defp params(:drift, pic, opts) do
    dirs = Keyword.take(opts, [:right, :left, :down, :up])
    {dx, dy} = if dirs == [], do: {G.width(pic.box), 0}, else: G.offset(dirs)
    %{dx: dx, dy: dy}
  end

  defp params(:shift_color, _, opts) do
    case Color.palette(opts[:colors]) do
      [_, _ | _] = colors -> %{colors: colors}
      _ -> raise ArgumentError, "shift_color needs at least two colors"
    end
  end

  @doc false
  def motion(pic, word) do
    box =
      case word do
        %{is: kind} when kind in [:spin, :sway] ->
          d = 2 * ceil(pic.radius)
          G.centered(d, d)

        %{is: :pulse, to: w, anchor: anchor} ->
          scaled = Picture.scale(pic, w, height: Map.get(word, :height, w), from: anchor)
          G.union(pic.box, scaled.box)

        %{is: :orbit, radius: r} ->
          G.grow(pic.box, r)

        %{is: :bounce, height: h} ->
          G.union(pic.box, G.translate(pic.box, 0, -h))

        %{is: :drift, dx: x, dy: y} ->
          G.union(pic.box, G.translate(pic.box, x, y))

        _ ->
          pic.box
      end

    Picture.new({:motion, word, pic}, box, if(word.is in [:spin, :sway], do: pic.radius))
  end

  def delay(pic, n) do
    pic = Picture.coerce(pic)
    G.nonnegative!(n, "Delay")
    if n == 0, do: pic, else: Picture.wrap(pic, :delay, n)
  end

  def one_by_one(%Picture{node: {:motion, word, %{node: {:group, items}}}}, opts) do
    stagger(items, word.every, opts, &motion(&1, word))
  end

  def one_by_one(%Picture{node: {:frames, %{base: %{node: {:group, items}}} = track, _}}, opts) do
    stagger(items, track.every, opts, &sample(&1, track))
  end

  def one_by_one(%Picture{node: {kind, _, _}} = pic, _) when kind in [:frames, :motion], do: pic

  def one_by_one(_, _), do: raise(ArgumentError, "Use one_by_one after applying a motion to a group")

  defp stagger(items, every, opts, fun) do
    gap = Keyword.validate!(opts, gap: every / max(1, length(items)))[:gap]

    items
    |> Enum.with_index(fn pic, i ->
      {x, y} = G.center(pic.box)
      pic |> Picture.move(-x, -y) |> fun.() |> delay(i * gap) |> Picture.move(x, y)
    end)
    |> Picture.group()
  end

  def animate(pic, seconds, fun) when is_number(seconds), do: animate(pic, [every: seconds], fun)

  def animate(pic, opts, fun) do
    opts = Keyword.validate!(opts, [:every, :beats, :bpm, fps: 30])
    seconds = period(:animate, opts)
    n = G.count!(ceil(seconds * G.positive!(opts[:fps], "Frame rate")), 1..3600)
    sample(Picture.coerce(pic), %{every: seconds, n: n, fun: fun})
  end

  defp sample(pic, %{n: n, fun: fun} = track) do
    frames =
      for i <- 0..(n - 1) do
        frame = if is_function(fun, 1), do: fun.(i / n), else: fun.(pic, i / n)
        Picture.coerce(frame)
      end

    frames(Map.put(track, :base, pic), frames)
  end

  @doc false
  # Pictures shown one after another, evenly spread over `seconds`.
  def frames(pics, seconds) when is_number(seconds) do
    frames(%{every: seconds, n: length(pics), base: Picture.empty()}, pics)
  end

  def frames(track, pics) do
    box = pics |> Enum.map(& &1.box) |> Enum.reduce(&G.union/2)
    Picture.new({:frames, track, pics}, box)
  end
end
