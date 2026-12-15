defmodule Pipette.Asobi do
  @moduledoc """
  Compile an immutable picture to Asobi Canvas v1. The resource tables are
  local to one compilation, so indices are stable in first-use order and
  identical shapes, colors, looks and frame sequences share an entry.
  """
  alias Pipette.{Geometry, Input, Picture, Scene}

  @tables [:colors, :shapes, :fonts, :looks, :gradients, :frames]
  @default_style %{fill: :auto, stroke: nil, ink: {255, 255, 255, 1}, width: 1, locked: false}

  @spec to_reel(Picture.t() | [Picture.t()] | Scene.t()) :: map()
  def to_reel(%Scene{} = scene) do
    state = %{tables: Map.new(@tables, &{&1, %{}}), values: %{}, count: 0}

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

    reel
    |> Map.merge(tables)
    |> put("values", state.values)
    |> put("screen", Map.new(screen))
    |> put("grain", scene.grain)
    |> put("song", scene.song)
  end

  def to_reel(value), do: value |> Scene.new([]) |> to_reel()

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

  defp encode(_, _, %{count: n}) when n >= 200_000,
    do: raise(ArgumentError, "Drawing exceeds 200,000 nodes")

  defp encode(%Picture{node: node, box: box}, style, state) do
    compile_node(node, box, style, %{state | count: state.count + 1})
  end

  defp compile_node(:empty, _, _, state), do: {nil, state}
  defp compile_node({:space}, _, _, state), do: {nil, state}

  defp compile_node({:shape, shape}, _, style, state) do
    {shape, state} = shape(shape, state)
    {s, state} = intern(:shapes, shape, state)
    {look, state} = paint(%{}, "fill", style.fill, style.ink, state)
    {look, state} = paint(look, "stroke", style.stroke, style.ink, state)
    look = if style.stroke, do: Map.put(look, "width", style.width), else: look
    {l, state} = intern(:looks, look, state)
    {["draw", s, l], state}
  end

  defp compile_node({kind, items}, _, style, state) when kind in [:group, :tiles] do
    {nodes, state} = Enum.map_reduce(items, state, &encode(&1, style, &2))

    case Enum.reject(nodes, &is_nil/1) do
      [] -> {nil, state}
      [one] -> {one, state}
      parts -> {[Atom.to_string(kind), parts], state}
    end
  end

  defp compile_node({:paint, {color, lock}, pic}, _, style, state) do
    style = if style.locked, do: style, else: %{style | ink: color, locked: lock}
    encode(pic, style, state)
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
    word = if driven, do: with_peak(word), else: word
    {word, state} = word_fields(word, state)
    style = if word["is"] == "shift_color", do: %{style | ink: :shift, locked: true}, else: style
    {child, state} = encode(Picture.move(pic, -x, -y), style, state)
    region = box |> Geometry.translate(-x, -y) |> Tuple.to_list()
    node = child && ["word", word, child, region]
    if node && (x != 0 or y != 0), do: {["move", x, y, node], state}, else: {node, state}
  end

  # A sequence of transforms around the same picture shares a single
  # child. Only the small transform programs go in the frame table.
  defp compile_node({:frames, track, frames}, box, style, state) do
    base = track.base
    reusable = base.node != :empty and Enum.all?(frames, &wraps?(&1, base))
    {child, state} = if reusable, do: encode(base, style, state), else: {nil, state}

    {parts, state} =
      Enum.map_reduce(frames, state, fn pic, state ->
        {node, state} = if child, do: frame(pic, base, state), else: encode(pic, style, state)
        {if(node, do: [node], else: []), state}
      end)

    {id, state} = intern(:frames, parts, state)

    {["frames", id, track.every, 0, Tuple.to_list(box)] ++ if(child, do: [child], else: []),
     state}
  end

  defp compile_node({kind, param, pic}, box, style, state) do
    case encode(pic, style, state) do
      {nil, state} -> {nil, state}
      {child, state} -> wrap(kind, param, box, child, state)
    end
  end

  defp wraps?(base, base), do: true

  defp wraps?(%{node: {kind, _, pic}}, base) when kind in [:move, :place, :alpha, :blend],
    do: wraps?(pic, base)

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

  defp wrap(:blend, mode, _, child, state),
    do: {["look", %{"blend" => Atom.to_string(mode)}, child], state}

  defp wrap(:effect, fx, box, child, state) do
    case effect(fx, state) do
      {nil, state} ->
        {nil, state}

      {effect, state} ->
        {["look", %{"effects" => [effect], "region" => region(box)}, child], state}
    end
  end

  defp wrap(:gradient, {[from, to], angle, radial}, box, child, state) do
    colors = for i <- 0..15, do: Pipette.Color.mix(from, to, i / 15)
    {stops, state} = Enum.map_reduce(colors, state, &color/2)
    {x, y} = Geometry.center(box)
    [_, _, w, h] = area = region(box)

    gradient =
      if radial do
        ["radial", x, y, :math.sqrt(w * w + h * h) / 2, stops]
      else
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
    out = Map.drop(word, [:colors]) |> Map.merge(%{from: from, to: to}) |> fields()
    {if(more == [], do: out, else: Map.put(out, "more", more)), state}
  end

  defp word_fields(word, state), do: {fields(word), state}

  # A slider at 100% reaches the far end of a return trip.
  defp with_peak(%{is: :sway} = word), do: Map.put(word, :peak, word.every / 4)

  defp with_peak(%{is: kind} = word) when kind in [:pulse, :bounce, :drift, :fade],
    do: Map.put(word, :peak, word.every / 2)

  defp with_peak(%{colors: [_, _]} = word), do: Map.put(word, :peak, word.every / 2)
  defp with_peak(word), do: word

  defp input(%Input{source: source, bands: bands}, state) do
    key = if source[:toggle], do: source[:key]
    values = state.values |> register("sliders", source[:slider]) |> register("toggles", key)

    if bands && values["bands"] && values["bands"] != bands,
      do: raise(ArgumentError, "Use one band count per drawing")

    values = if bands, do: Map.put(values, "bands", bands), else: values
    {fields(source), %{state | values: values}}
  end

  defp register(values, _, nil), do: values
  defp register(values, key, name), do: Map.update(values, key, [name], &Enum.uniq(&1 ++ [name]))
end
