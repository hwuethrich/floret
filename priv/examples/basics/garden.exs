import Floret

# Each seed sets the stem height, petal shape, count and color.
seeds = [
  {76, ellipse(5, 11), 11, :orange},
  {52, circle(9), 6, :plum},
  {94, heart(18), 8, :salmon},
  {60, ellipse(4, 11), 14, :ivory},
  {83, ellipse(9, 11), 5, :hotpink}
]

spacing = 64
width = spacing * length(seeds)

flowers =
  Enum.with_index(seeds, fn {height, shape, count, ink}, i ->
    stem =
      [{0, 0}, {-4, -height / 2}, {0, -height}]
      |> path(smooth: true, center: false)
      |> stroke("#92d582", width: 1.8)

    leaf = colored(petal(height / 3, height / 8), "#89cb79")

    left =
      leaf
      |> rotate(-45)
      |> move(-3, -height * 0.25)

    right =
      leaf
      |> rotate(55)
      |> move(-4, -height * 0.4)

    petals =
      shape
      |> move(up: 12)
      |> repeat(count)
      |> in_fan()
      |> colored(ink)

    center = colored(circle(7), :gold)
    head = move([petals, center], up: height)

    [stem, left, right, head]
    |> sway(by: 4, every: 4 + i)
    |> move((i + 0.5) * spacing, 0)
  end)

show(flowers, view: {0, -124, width, 124}, background: "#113d31")
