defmodule PipetteWeb.HomeLive.Sketch do
  @moduledoc """
  The two editable snippets on the homepage. Only bounded integer choices
  cross the URL boundary. Each edit builds a new picture with Pipette functions.
  """

  import Pipette

  @shapes [:drop, :heart, :triangle, :square]
  @inks [
    ["#d1b6ff", "#935fff", "#5424c2"],
    ["#ffe69c", "#ff9174", "#e92b58"],
    ["#b6ffe9", "#3ad2c3", "#0c609d"],
    ["#fff5ad", "#ffc22f", "#f56716"]
  ]
  @colors ["#7045dc", "#ff7549", "#ffbd10", "#179f88", "#ff8fb2", "#4586e6", "#ed5436", "#8157e0"]

  def flower, do: build("flower", [0, 86, 51, 6, 12, 0])
  def numbers, do: build("numbers", [0, 4, 9, 6, 13, 5, 8])

  def change(sketch, index, value) when is_integer(index) and index >= 0 and is_integer(value) do
    build(sketch.name, List.replace_at(sketch.values, index, value)) || sketch
  end

  def change(sketch, _, _), do: sketch

  def rearrange(%{values: [mode | values]} = sketch, action) do
    case action do
      "add" when length(values) < 8 -> build("numbers", [mode | values ++ [Enum.random(3..14)]])
      "remove" when length(values) > 2 -> build("numbers", [mode | Enum.drop(values, -1)])
      "shuffle" -> build("numbers", [mode | Enum.shuffle(values)])
      _ -> sketch
    end
  end

  def source(%{"demo" => name, "values" => values}) when is_binary(values) and byte_size(values) <= 32 do
    choices = values |> String.split(",") |> Enum.map(&parse/1)
    if sketch = build(name, choices), do: sketch.source
  end

  def source(_), do: nil

  defp parse(value) do
    case Integer.parse(value) do
      {n, ""} -> n
      _ -> nil
    end
  end

  defp build("flower", [shape, size, distance, count, seconds, ink] = values)
       when shape in 0..3 and size in 20..100 and distance in 10..75 and count in 2..24 and seconds in 1..30 and
              ink in 0..3 do
    form = Enum.at(@shapes, shape)
    colors = Enum.at(@inks, ink)
    light = {-9.6, 5, 44}

    picture =
      Pipette
      |> apply(form, [size])
      |> colored(colors, around: light)
      |> move(down: distance)
      |> repeat(count)
      |> in_fan()
      |> spin(every: seconds)

    parts = [
      "import Pipette\n\n",
      %{index: 0, text: Atom.to_string(form), label: "Change shape", max: 3},
      "(",
      number(1, "Size", size, 20..100),
      ")\n|> colored(",
      %{index: 5, text: "#{inspect(colors)}, around: #{inspect(light)}", label: "Change color", max: 3, colors: colors},
      ")\n|> move(down: ",
      number(2, "Distance", distance, 10..75),
      ")\n|> repeat(",
      number(3, "Petals", count, 2..24),
      ")\n|> in_fan()\n|> spin(every: ",
      number(4, "Seconds per turn", seconds, 1..30),
      ")"
    ]

    # Keep the initial logo large while allowing wide shapes to grow outwards.
    edge = max(206, ceil(2 * (distance + size * 0.72)))
    scene = show(picture, background: :transparent, size: {edge, edge})
    snippet("flower", values, parts, scene)
  end

  defp build("numbers", [mode | values] = choices) when mode in 0..2 and length(values) in 2..8 do
    if Enum.all?(values, &(&1 in 1..16)) do
      items = Enum.with_index(values, fn value, i -> number(i + 1, "Number #{i + 1}", value, 1..16) end)

      {picture, code} =
        case mode do
          0 ->
            {draw(values), "draw()"}

          1 ->
            hearts = values |> Enum.map(&heart(2 * &1)) |> in_row(gap: 4)
            {hearts, "Enum.map(&heart(2 * &1))\n|> in_row(gap: 4)"}

          2 ->
            bars = values |> Enum.map(&rect(5, &1)) |> in_row(gap: 1, align: :bottom)
            {bars, "Enum.map(&rect(5, &1))\n|> in_row(gap: 1, align: :bottom)"}
        end

      palette = Enum.take(@colors, length(values))

      parts =
        ["["] ++
          Enum.intersperse(items, ", ") ++ ["]\n|> #{code}\n|> colored(", %{text: inspect(palette), colors: palette}, ")"]

      scene = picture |> colored(palette) |> show(margin: 0.5, background: :transparent)
      snippet("numbers", choices, parts, scene)
    end
  end

  defp build(_, _), do: nil

  defp number(index, label, value, range) do
    %{index: index, label: label, text: to_string(value), range: range}
  end

  defp snippet(name, values, parts, scene) do
    code =
      Enum.map_join(parts, fn
        %{text: text} -> text
        text -> text
      end)

    prefix = if name == "numbers", do: "import Pipette\n\n", else: ""
    %{name: name, values: values, parts: parts, scene: scene, source: prefix <> code}
  end
end
