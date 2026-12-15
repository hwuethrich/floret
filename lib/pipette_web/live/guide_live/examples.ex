defmodule PipetteWeb.GuideLive.Examples do
  @moduledoc """
  Short, standalone sketches for the guide. Compile each snippet into a
  function so the preview runs the exact Elixir the reader sees. Only the
  literals below become code. Chapter URLs and events select existing keys.
  """

  @values [
    {:discs, "Discs", "draw()"},
    {:labels, "Labels", "Enum.map(&text/1)\n|> in_row(gap: 6)"},
    {:bars, "Bars", "Enum.map(&rect(1, &1))\n|> in_row(align: :bottom, gap: 0.5)"}
  ]
  @layouts [
    {:grid, "Grid", "in_grid(columns: 6, gap: 3)"},
    {:ring, "Ring", "in_ring(radius: 32)"},
    {:spiral, "Spiral", "in_spiral(spacing: 6)"}
  ]
  @paths [{:straight, "Straight", false}, {:smooth, "Smooth", true}]
  @seeds [{:sky_5, "Seed 5", 5}, {:sky_13, "Seed 13", 13}, {:sky_21, "Seed 21", 21}]

  @dots (for {key, _, layout} <- @layouts do
           {key,
            """
            first = colored(circle(3), :gold)
            dots = repeat(circle(3), 23)

            [first | dots]
            |> #{layout}
            |> colored([:turquoise, :orchid])
            """}
         end)

  @lines (for {key, _, smooth} <- @paths do
            {key,
             """
             points = [
               {-40, 12}, {-20, -16}, {0, 8},
               {20, -8}, {40, 16}
             ]

             points
             |> path(smooth: #{smooth})
             |> stroke(:turquoise, width: 3)
             |> show(margin: 5)
             """}
          end)

  @skies (for {key, _, seed} <- @seeds do
            {key,
             """
             star(4, 3)
             |> repeat(28)
             |> scattered(
               over: {100, 60},
               seed: #{seed}
             )
             |> colored([:gold, :turquoise])
             |> show(size: {110, 70})
             """}
          end)

  @numbers (for {key, _, drawing} <- @values do
              {key,
               """
               [1, 2, 3]
               |> #{drawing}
               |> colored([:turquoise, :orchid, :gold])
               """}
            end)

  @sketches [
    types: """
    [8, "8", :eight]
    |> draw()
    |> colored([:turquoise, :orchid, :gold])
    |> show(margin: 6)
    """,
    lettering: """
    word =
      text("Elixir", size: 24, font: "serif")

    ["I", heart(18), word]
    |> draw()
    |> colored([:white, :coral, :gold])
    |> show(margin: 6)
    """,
    jellyfish: """
    defmodule Jelly do
      defstruct color: :cyan, period: 3
    end

    defimpl Pipette.Drawable, for: Jelly do
      def draw(%Jelly{color: ink, period: t}) do
        mask = move(rect(30, 18), up: 6)
        bell =
          circle(15)
          |> clipped_by(mask)
          |> colored(from: :white, to: ink)

        arms =
          wave(24, 3, 2)
          |> rotate(90)
          |> repeat(5)
          |> in_row(gap: 2)
          |> drift(down: 4, every: t)
          |> one_by_one()
          |> move(down: 10)

        eye = colored(circle(1.5), :navy)
        eyes = in_row([eye, eye], gap: 7)

        [arms, bell, eyes]
        |> group()
        |> colored(ink)
        |> pulse(width: 0.8, every: t)
        |> drift(up: 14, every: t)
      end
    end

    [
      %Jelly{},
      %Jelly{color: :hotpink, period: 2},
      %Jelly{color: :gold, period: 4}
    ]
    |> draw()
    |> glowing(2)
    |> show(margin: 1)
    """,
    shapes: """
    [
      circle(10), square(20), star(5, 11),
      heart(22), polygon(6, 11), ring(10, 3)
    ]
    |> in_grid(columns: 3, gap: 8)
    |> colored([:coral, :gold, :turquoise])
    """,
    layers: """
    disc =
      circle(24)
      |> colored(:slateblue)

    badge =
      star(5, 16)
      |> colored(:gold)

    group([disc, badge])
    """,
    rays: """
    rect(4, 14)
    |> move(up: 22)
    |> repeat(16)
    |> in_fan()
    |> colored([:gold, :coral])
    """,
    bolt: """
    corners = [
      {4, 0}, {22, 0}, {12, 15},
      {24, 15}, {2, 42}, {8, 23}, {0, 23}
    ]

    corners
    |> path(closed: true)
    |> colored(:gold)
    """,
    palette: """
    petal(32, 10)
    |> repeat(15)
    |> in_fan()
    |> colored([:gold, :coral, :deeppink])
    """,
    gradient: """
    petal(32, 10)
    |> repeat(15)
    |> in_fan()
    |> colored(
      from: :gold,
      to: :deeppink,
      angle: 45
    )
    |> glowing(2)
    """,
    ripples: """
    rings =
      for i <- 1..10 do
        hue = 175 + 14 * i

        ring(4 * i, 2)
        |> move(right: 1.5 * i)
        |> colored(hsl(hue, 85, 65))
      end

    rings
    |> group()
    |> show(margin: 3)
    """,
    wheel: """
    count = 24

    dots =
      for i <- 0..(count - 1) do
        t = i / count

        circle(4)
        |> scale(0.3 + t)
        |> colored(hsl(360 * t, 85, 65))
      end

    in_ring(dots, radius: 43)
    """,
    stripes: """
    inks = [:gold, :coral, :deeppink]

    rect(72, 5)
    |> repeat(12)
    |> in_column(gap: 1)
    |> colored(inks)
    |> rotate(-25)
    |> clipped_by(heart(54))
    """,
    lights: """
    circle(18)
    |> move(up: 11)
    |> repeat(3)
    |> in_fan()
    |> colored([:red, :lime, :blue])
    |> Enum.map(&blended(&1, :screen))
    |> group()
    """,
    hills: """
    ridge =
      for x <- 0..60 do
        n = noise(x / 10, seed: 5)
        {x, 20 * n}
      end

    base = [{60, 24}, {0, 24}]

    (ridge ++ base)
    |> path(closed: true)
    |> colored(
      from: :cyan,
      to: :slateblue,
      angle: 90
    )
    |> show(margin: 2)
    """,
    bounce: """
    circle(4)
    |> repeat(9)
    |> in_row(gap: 3)
    |> colored([:turquoise, :orchid])
    |> bounce(height: 24, every: 2)
    |> one_by_one()
    |> show(margin: 6)
    """,
    eight: """
    circle(4)
    |> colored(:gold)
    |> animate(4, fn dot, t ->
      a = 2 * :math.pi() * t
      x = 40 * :math.sin(a)
      y = 18 * :math.sin(2 * a)
      move(dot, x, y)
    end)
    |> trail(12)
    |> show(margin: 4)
    """,
    pinwheel: """
    twist = slider(:twist)
    colors = [:turquoise, :orchid, :gold]

    petal(26, 9)
    |> sway(by: 90)
    |> by(twist)
    |> move(up: 12)
    |> repeat(12)
    |> in_fan()
    |> colored(colors)
    |> show(size: {88, 88})
    """,
    eyes: """
    pupil =
      circle(7)
      |> colored(:indigo)
      |> move(left: 6, up: 6)
      |> drift(right: 12)
      |> by(mouse(:x))
      |> drift(down: 12)
      |> by(mouse(:y))

    eye = group([circle(17), pupil])

    [eye, eye]
    |> in_row(gap: 4)
    |> show(size: {88, 52})
    """,
    points: """
    points =
      slider(:points, 3..15, default: 7)

    star(value(points), 32)
    |> shift_color([:gold, :deeppink])
    |> by(points)
    |> show(size: {76, 76})
    """,
    keys: """
    beat = heart(18) |> pulse(to: 1.8)

    [
      by(beat, key("a")),
      by(beat, toggle("s"))
    ]
    |> in_row(gap: 6)
    |> colored([:coral, :turquoise])
    |> show(size: {84, 50})
    """,
    canvas: """
    star(6, 24)
    |> colored(:gold)
    |> move(right: 26)
    |> show(
      size: {140, 90},
      background: "#5132b4"
    )
    """,
    snapshot: """
    dot =
      circle(6)
      |> colored(:coral)
      |> orbit(radius: 24, every: 4)
      |> at(1)

    [ring(24, 1), dot]
    |> group()
    |> save("orbit.svg")
    """
  ]

  @examples @numbers ++ @sketches ++ @dots ++ @lines ++ @skies

  def options(:values), do: labels(@values)
  def options(:layout), do: labels(@layouts)
  def options(:path), do: labels(@paths)
  def options(:seed), do: labels(@seeds)
  defp labels(items), do: Enum.map(items, fn {key, label, _} -> {key, label} end)

  def keys, do: Keyword.keys(@examples)

  for {id, body} <- @examples do
    source = "import Pipette\n\n" <> String.trim_trailing(body)

    if id == :jellyfish do
      # Define the example modules once, under this namespace. Opening the
      # chapter never replaces a reader's own Jelly or protocol implementation.
      picture = Pipette.Script.eval(source, __ENV__)

      # The homepage pool uses individual swimmers from the same implementation.
      def swimmer(color, period), do: Pipette.draw(%__MODULE__.Jelly{color: color, period: period})

      def get(unquote(id)), do: {unquote(source), unquote(Macro.escape(picture))}
    else
      sketch = Code.string_to_quoted!(source, file: "guide/#{id}.exs")

      def get(unquote(id)) do
        value = unquote(sketch)
        {unquote(source), value}
      end
    end
  end
end
