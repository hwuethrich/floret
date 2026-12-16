defmodule Floret.Asobi do
  @moduledoc """
  Compile an immutable picture to asobi Canvas v1. The resource tables are
  local to one compilation, so indices are stable in first-use order and
  identical shapes, colors, looks and frame sequences share an entry.
  """
  alias Floret.Geometry
  alias Floret.Input
  alias Floret.Picture
  alias Floret.Scene
  alias Floret.Slider

  @tables [:colors, :shapes, :fonts, :looks, :gradients, :frames]
  @max_frames 7_200
  @default_style %{fill: :auto, stroke: nil, ink: {255, 255, 255, 1}, width: 1, locked: false}

  @spec to_reel(Picture.t() | [Picture.t()] | Scene.t()) :: map()
  def to_reel(value), do: value |> compile() |> elem(0)

  @doc "Compile a validated player payload and its slider settings separately."
  def compile(value) do
    {reel, sliders, _summary} = compile_with_summary(value)
    {reel, sliders}
  end

  @doc false
  def compile_with_summary(%Scene{} = scene) do
    {reel, _, _} = result = compile(scene, true)

    # Different shapes or colors can share a single opacity program. Keep
    # that representation if specializing it would exceed asobi's budget.
    if Enum.sum_by(Map.get(reel, "frames", []), &length/1) > @max_frames,
      do: compile(scene, false),
      else: result
  end

  def compile_with_summary(value), do: value |> Scene.new([]) |> compile_with_summary()

  defp compile(scene, bake_opacity?) do
    state = %{
      tables: Map.new(@tables, &{&1, %{}}),
      values: %{},
      sliders: %{},
      count: 0,
      shapes: 0,
      period: nil,
      interactive: false,
      bake_opacity?: bake_opacity?
    }

    {screen, state} =
      Enum.map_reduce(scene.screen, state, fn {k, value}, state ->
        {strength, state} =
          case value do
            %Input{} -> input(%{value | source: Map.put(value.source, :turn, :value)}, state)
            n -> {n, state}
          end

        {{Atom.to_string(k), strength}, state}
      end)

    {root, state} = encode(scene.picture, @default_style, state)

    reel = %{
      "asobi" => "canvas",
      "v" => 1,
      "fps" => 60,
      "view" => Tuple.to_list(scene.view),
      "background" => Tuple.to_list(scene.background),
      "shared" => [],
      "code" => nil,
      "error" => nil,
      "scene" => root || ["group", []]
    }

    tables =
      for {key, entries} <- state.tables, key != :frames or entries != %{}, into: %{} do
        {Atom.to_string(key), entries |> Enum.sort_by(&elem(&1, 1)) |> Enum.map(&elem(&1, 0))}
      end

    reel =
      reel
      |> Map.merge(tables)
      |> put("values", state.values)
      |> put("screen", Map.new(screen))
      |> put("grain", scene.grain)
      |> put("song", scene.song)

    {reel, state.sliders, Map.take(state, [:shapes, :period, :interactive])}
  end

  defp put(map, _, nil), do: map
  defp put(map, _, empty) when empty == %{}, do: map
  defp put(map, k, v), do: Map.put(map, k, v)

  defp intern(table, value, state) do
    entries = Map.fetch!(state.tables, table)

    case Map.fetch(entries, value) do
      {:ok, i} ->
        {i, state}

      :error ->
        i = map_size(entries)
        {i, put_in(state, [:tables, table, value], i)}
    end
  end

  defp color(rgba, state), do: intern(:colors, Tuple.to_list(rgba), state)

  defp encode(%Picture{node: node, box: box}, style, state) do
    compile_node(node, box, style, count_nodes(state, 1))
  end

  defp count_nodes(state, n) when state.count + n <= 200_000, do: %{state | count: state.count + n}

  defp count_nodes(_, _), do: raise(ArgumentError, "Drawing exceeds 200,000 nodes")

  defp compile_node(:empty, _, _, state), do: {nil, state}
  defp compile_node({:space}, _, _, state), do: {nil, state}

  defp compile_node({:shape, shape}, _, style, state) do
    {shape, state} = shape(shape, state)
    {s, state} = intern(:shapes, shape, state)
    {look, state} = paint(%{}, "fill", style.fill, style.ink, state)
    {look, state} = paint(look, "stroke", style.stroke, style.ink, state)
    look = if style.stroke, do: Map.put(look, "width", style.width), else: look
    {l, state} = intern(:looks, look, state)
    {["draw", s, l], %{state | shapes: state.shapes + 1}}
  end

  defp compile_node({kind, items}, _, style, state) when kind in [:group, :tiles] do
    {nodes, state} = Enum.map_reduce(items, state, &encode(&1, style, &2))

    case Enum.reject(nodes, &is_nil/1) do
      [] -> {nil, state}
      [one] -> {one, state}
      parts -> {[Atom.to_string(kind), parts], state}
    end
  end

  defp compile_node({:paint, paint, pic}, _, style, state) do
    encode(pic, apply_ink(style, paint), state)
  end

  defp compile_node({:style, attrs, pic}, _, style, state) do
    attrs =
      if style.stroke && attrs[:stroke] == :auto,
        do: Map.drop(attrs, [:stroke, :width]),
        else: attrs

    encode(pic, Map.merge(style, attrs), state)
  end

  defp compile_node({:react, signal, pic}, _, style, state) do
    style = Map.put(style, :driven, signal.source.turn == :value)

    case encode(pic, style, state) do
      {nil, state} ->
        {nil, state}

      {child, state} ->
        {head, state} = input(signal, state)
        {["react", head, child], state}
    end
  end

  defp compile_node({:motion, word, pic}, box, style, state) do
    {anchor, word} = Map.pop(word, :anchor, :origin)
    {x, y} = Geometry.anchor(pic.box, anchor)
    {driven, style} = Map.pop(style, :driven, false)
    word = fade_ink(word, pic, style)
    word = if driven, do: with_peak(word), else: word
    {word, state} = word_fields(word, state)
    style = if word["is"] == "shift_color", do: %{style | ink: :shift, locked: true}, else: style
    {child, state} = encode(Picture.move(pic, -x, -y), style, state)
    region = box |> Geometry.translate(-x, -y) |> Tuple.to_list()
    node = child && ["word", word, child, region]
    state = if node, do: period(state, word["every"]), else: state
    if node && (x != 0 or y != 0), do: {["move", x, y, node], state}, else: {node, state}
  end

  # Layouts often repeat one sampled animation with different positions and
  # delays. Those wrappers are outside the track. Reuse the last compilation
  # without hashing the entire list of samples for every copy.
  defp compile_node({:frames, track, frames} = animation, box, style, state) do
    case state do
      %{last_track: {^animation, ^box, ^style, node, cost, shapes}} ->
        {node, count_nodes(%{state | shapes: state.shapes + shapes}, cost)}

      _ ->
        before = state
        {parts, child, state} = compile_frames(track.base, frames, style, state)
        {id, state} = intern(:frames, parts, state)

        node =
          ["frames", id, track.every, 0, Tuple.to_list(box)] ++ if(child, do: [child], else: [])

        cache = {animation, box, style, node, state.count - before.count, state.shapes - before.shapes}
        {node, Map.put(period(state, track.every), :last_track, cache)}
    end
  end

  defp compile_node({kind, param, pic}, box, style, state) do
    case encode(pic, style, state) do
      {nil, state} -> {nil, state}
      {child, state} -> wrap(kind, param, box, child, state)
    end
  end

  defp period(%{period: nil} = state, seconds), do: %{state | period: seconds}
  defp period(state, seconds) when state.period == seconds, do: state
  defp period(state, _), do: %{state | period: :mixed}

  defp apply_ink(%{locked: true} = style, _), do: style
  defp apply_ink(style, {color, lock}), do: %{style | ink: color, locked: lock}

  # asobi uses a layer to fade text. For a single plain glyph a two-color
  # shift follows the same easing curve and draws directly in the target.
  defp fade_ink(%{is: :fade} = word, pic, %{fill: :auto, stroke: nil} = style) do
    case glyph_ink(pic, style) do
      {r, g, b, a} ->
        colors = [{r, g, b, a * word.from}, {r, g, b, a * word.to}]
        word |> Map.drop([:from, :to]) |> Map.merge(%{is: :shift_color, colors: colors})

      _ ->
        word
    end
  end

  defp fade_ink(word, _, _), do: word

  defp glyph_ink(%{node: {kind, _, pic}}, style) when kind in [:move, :place], do: glyph_ink(pic, style)

  defp glyph_ink(%{node: {:paint, paint, pic}}, style), do: glyph_ink(pic, apply_ink(style, paint))

  defp glyph_ink(%{node: {:shape, {:text, string, _, _}}}, style) do
    # Color emoji may ignore the fill. Keep those and text runs on a layer.
    if Regex.match?(~r/\A[\p{L}\p{N}\p{P}\p{Zs}]\z/u, string), do: style.ink
  end

  defp glyph_ink(_, _), do: nil

  # A look around an unbound hole needs an offscreen layer on each draw.
  # For a single solid fill the same opacity can live in its RGBA color.
  # Keep layer compositing for groups, strokes, shifting colors and effects.
  defp compile_frames(
         %Picture{node: {:shape, shape}} = base,
         frames,
         %{fill: :auto, stroke: nil, ink: {r, g, b, a}} = style,
         %{bake_opacity?: true} = state
       )
       when elem(shape, 0) != :text do
    alphas = Enum.map(frames, &sample_alpha(&1, base))

    if nil not in alphas and Enum.any?(alphas, &(&1 > 0 and &1 < 1)) do
      {shape, state} = shape(shape, state)
      {s, state} = intern(:shapes, shape, state)

      {parts, state} =
        Enum.map_reduce(alphas, state, fn
          0, state ->
            {[], state}

          alpha, state ->
            {c, state} = color({r, g, b, a * alpha}, state)
            {l, state} = intern(:looks, %{"fill" => c}, state)
            {[["draw", s, l]], state}
        end)

      {parts, nil, count_nodes(%{state | shapes: state.shapes + 1}, 1)}
    else
      general_frames(base, frames, style, state)
    end
  end

  defp compile_frames(base, frames, style, state), do: general_frames(base, frames, style, state)

  defp sample_alpha(base, base), do: 1
  defp sample_alpha(%{node: {:space}}, _), do: 0
  defp sample_alpha(%{node: {:alpha, alpha, base}}, base), do: alpha
  defp sample_alpha(_, _), do: nil

  # Transform programs share a single child outside the frame table.
  defp general_frames(base, frames, style, state) do
    reusable = base.node != :empty and Enum.all?(frames, &wraps?(&1, base))
    {child, state} = if reusable, do: encode(base, style, state), else: {nil, state}

    if child do
      {parts, state} =
        Enum.map_reduce(frames, state, fn pic, state ->
          {node, state} = frame(pic, base, state)
          {[node], state}
        end)

      {parts, child, state}
    else
      # A full-scene track contributes its first frame to the displayed
      # shape count. Later samples still contribute to the compiler limits.
      [first | rest] = frames
      {first, state} = scene_frame(first, style, state)
      shapes = state.shapes
      {parts, state} = Enum.map_reduce(rest, state, &scene_frame(&1, style, &2))
      {[first | parts], nil, %{state | shapes: shapes}}
    end
  end

  defp scene_frame(pic, style, state) do
    {node, state} = encode(pic, style, state)
    {if(node, do: [node], else: []), state}
  end

  defp wraps?(base, base), do: true

  defp wraps?(%{node: {kind, _, pic}}, base) when kind in [:move, :place, :alpha, :blend], do: wraps?(pic, base)

  defp wraps?(_, _), do: false

  defp frame(base, base, state), do: {["hole"], state}

  defp frame(%{node: {kind, param, pic}, box: box}, base, state) do
    {child, state} = frame(pic, base, state)
    wrap(kind, param, box, child, state)
  end

  defp wrap(:move, {dx, dy}, _, child, state), do: {["move", dx, dy, child], state}
  defp wrap(:place, m, _, child, state), do: {["place", Tuple.to_list(m), child], state}
  defp wrap(:delay, s, _, child, state), do: {["later", s, child], state}
  defp wrap(:alpha, a, _, child, state), do: {["look", %{"alpha" => a}, child], state}

  defp wrap(:blend, mode, _, child, state), do: {["look", %{"blend" => Atom.to_string(mode)}, child], state}

  defp wrap(:effect, fx, box, child, state) do
    case effect(fx, state) do
      {nil, state} ->
        {nil, state}

      {effect, state} ->
        {["look", %{"effects" => [effect], "region" => region(box)}, child], state}
    end
  end

  defp wrap(:gradient, {palette, angle, radial}, box, child, state) do
    colors =
      case palette do
        [from, to] -> for i <- 0..15, do: Floret.Color.mix(from, to, i / 15)
        stops -> stops
      end

    {stops, state} = Enum.map_reduce(colors, state, &color/2)
    {x, y} = Geometry.center(box)
    [_, _, w, h] = area = region(box)

    gradient =
      case radial do
        {cx, cy, radius} ->
          ["radial", cx, cy, radius, stops]

        true ->
          ["radial", x, y, :math.sqrt(w * w + h * h) / 2, stops]

        false ->
          {u, v} = Geometry.polar(1, angle)
          span = (abs(u) * w + abs(v) * h) / 2
          ["linear", x + u * span, y + v * span, x - u * span, y - v * span, stops]
      end

    {id, state} = intern(:gradients, gradient, state)
    {["look", %{"sheet" => [id | area], "region" => area}, child], state}
  end

  defp region({x, y, w, h}), do: [x, y, max(w, 0.001), max(h, 0.001)]
  defp effect({:glow, n, nil}, state), do: {["glow", n], state}

  defp effect({:glow, n, c}, state) do
    {id, state} = color(c, state)
    {["glow", n, id], state}
  end

  defp effect({:blur, n}, state), do: {["blur", n], state}

  defp effect({:shadow, x, y, n, c}, state) do
    {id, state} = color(c, state)
    {["shadow", x, y, n, id], state}
  end

  defp effect({:clip, mask}, state) do
    {node, state} = encode(mask, @default_style, state)
    {node && ["clip", node], state}
  end

  defp shape({:circle, r}, state), do: {["circle", r], state}
  defp shape({:ellipse, x, y}, state), do: {["ellipse", x, y], state}
  defp shape({:rect, box}, state), do: {["rect" | Tuple.to_list(box)], state}

  defp shape({:text, s, size, font}, state) do
    {id, state} = intern(:fonts, font, state)
    {["text", s, size, id, "center", 0, 0], state}
  end

  defp shape({:path, commands, rule}, state) do
    data =
      Enum.flat_map(commands, fn
        {:move, {x, y}} -> [0, x, y]
        {:line, {x, y}} -> [1, x, y]
        {:curve, {a, b}, {c, d}, {x, y}} -> [2, a, b, c, d, x, y]
        :close -> [4]
      end)

    {["path", data, Atom.to_string(rule)], state}
  end

  defp paint(look, _, nil, _, state), do: {look, state}
  defp paint(look, key, :auto, :shift, state), do: {Map.put(look, key <> "_shift", true), state}
  defp paint(look, key, :auto, ink, state), do: paint(look, key, ink, nil, state)

  defp paint(look, key, rgba, _, state) do
    {id, state} = color(rgba, state)
    {Map.put(look, key, id), state}
  end

  defp fields(params) do
    Map.new(params, fn {k, v} ->
      value = if is_atom(v) and not is_boolean(v), do: Atom.to_string(v), else: v
      {Atom.to_string(k), value}
    end)
  end

  defp word_fields(%{colors: colors} = word, state) do
    {[from, to | more], state} = Enum.map_reduce(colors, state, &color/2)
    out = word |> Map.delete(:colors) |> Map.merge(%{from: from, to: to}) |> fields()
    {if(more == [], do: out, else: Map.put(out, "more", more)), state}
  end

  defp word_fields(word, state), do: {fields(word), state}

  # A slider at 100% reaches the far end of a return trip.
  defp with_peak(%{is: :sway} = word), do: Map.put(word, :peak, word.every / 4)

  defp with_peak(%{is: kind} = word) when kind in [:pulse, :bounce, :drift, :fade],
    do: Map.put(word, :peak, word.every / 2)

  defp with_peak(%{colors: [_, _]} = word), do: Map.put(word, :peak, word.every / 2)
  defp with_peak(word), do: word

  defp input(%Input{source: source, bands: bands, slider: slider}, state) do
    key = if source[:toggle], do: source[:key]
    values = state.values |> register("sliders", source[:slider]) |> register("toggles", key)

    if bands && values["bands"] && values["bands"] != bands,
      do: raise(ArgumentError, "Use one band count per drawing")

    values = if bands, do: Map.put(values, "bands", bands), else: values
    sliders = register_slider(state.sliders, slider)
    {fields(source), %{state | values: values, sliders: sliders, interactive: true}}
  end

  defp register_slider(sliders, nil), do: sliders

  defp register_slider(sliders, spec) do
    if other = sliders[spec.name], do: Slider.check!(spec, other)
    Map.put(sliders, spec.name, spec)
  end

  defp register(values, _, nil), do: values
  defp register(values, key, name), do: Map.update(values, key, [name], &Enum.uniq(&1 ++ [name]))
end
