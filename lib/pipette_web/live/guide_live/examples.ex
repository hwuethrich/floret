defmodule PipetteWeb.GuideLive.Examples do
  @moduledoc """
  Short, standalone sketches for the guide. Compile each snippet into a
  function so the preview runs the exact Elixir the reader sees. Only the
  literals below become code. Chapter URLs and events select existing keys.
  """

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
             4
             |> star(3)
             |> repeat(28)
             |> scattered(
               over: {100, 60},
               seed: #{seed}
             )
             |> colored([:gold, :turquoise])
             |> show(size: {110, 70})
             """}
          end)

  @sketches [
    discs: """
    [1, 2, 3]
    |> to_art()
    |> colored([:turquoise, :orchid, :gold])
    """,
    bars: """
    heights = [12, 30, 18, 42, 26, 16]

    heights
    |> to_art(
      as: &rect(7, &1),
      align: :bottom,
      gap: 3
    )
    |> colored([:coral, :gold])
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
      24
      |> circle()
      |> colored(:slateblue)

    badge =
      5
      |> star(16)
      |> colored(:gold)

    group([disc, badge])
    """,
    rays: """
    4
    |> rect(14)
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
    32
    |> petal(10)
    |> repeat(15)
    |> in_fan()
    |> colored([:gold, :coral, :deeppink])
    """,
    gradient: """
    32
    |> petal(10)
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

        (4 * i)
        |> ring(2)
        |> move(right: 1.5 * i)
        |> colored(hsl(hue, 85, 65))
      end

    rings
    |> group()
    |> show(margin: 3)
    """,
    wheel: """
    4
    |> circle()
    |> repeat(24)
    |> change_each(fn dot, t ->
      dot
      |> scale(0.3 + t)
      |> colored(hsl(360 * t, 85, 65))
    end)
    |> in_ring(radius: 43)
    """,
    stripes: """
    inks = [:gold, :coral, :deeppink]

    72
    |> rect(5)
    |> repeat(12)
    |> in_column(gap: 1)
    |> colored(inks)
    |> rotate(-25)
    |> clipped_by(heart(54))
    """,
    lights: """
    18
    |> circle()
    |> move(up: 11)
    |> repeat(3)
    |> in_fan()
    |> colored([:red, :lime, :blue])
    |> change_each(&blended(&1, :screen))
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
    4
    |> circle()
    |> repeat(9)
    |> in_row(gap: 3)
    |> colored([:turquoise, :orchid])
    |> bounce(height: 24, every: 2)
    |> one_by_one()
    |> show(margin: 6)
    """,
    eight: """
    4
    |> circle()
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
    canvas: """
    6
    |> star(24)
    |> colored(:gold)
    |> move(right: 26)
    |> show(
      size: {140, 90},
      background: "#5132b4"
    )
    """,
    snapshot: """
    6
    |> circle()
    |> colored(:coral)
    |> orbit(radius: 24, every: 4)
    |> at(1)
    |> on(ring(24, 1))
    |> save("orbit.svg")
    """
  ]

  @examples @sketches ++ @dots ++ @lines ++ @skies

  def options(:layout), do: labels(@layouts)
  def options(:path), do: labels(@paths)
  def options(:seed), do: labels(@seeds)
  defp labels(items), do: Enum.map(items, fn {key, label, _} -> {key, label} end)

  def keys, do: Keyword.keys(@examples)

  for {id, body} <- @examples do
    source = "import Pipette\n\n" <> String.trim_trailing(body)
    sketch = Code.string_to_quoted!(source, file: "guide/#{id}.exs")

    def get(unquote(id)) do
      value = unquote(sketch)
      {unquote(source), value}
    end
  end
end
