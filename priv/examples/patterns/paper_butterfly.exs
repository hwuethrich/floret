import Floret

# Cut out one wing. Its mirror borrows every mark you make.
outline = [
  {1, 0},
  {24, -46},
  {83, -81},
  {123, -76},
  {113, -24},
  {87, 2},
  {95, 27},
  {68, 67},
  {28, 60},
  {3, 21}
]

paper = path(outline, smooth: true, closed: true, center: false)
ink = "#362345"

spots =
  for {x, y, r} <- [
        {111, -61, 4},
        {106, -46, 3},
        {100, -33, 2},
        {82, 34, 3},
        {73, 45, 4},
        {62, 51, 3}
      ] do
    circle(r) |> colored("#ffefbf") |> move(x, y)
  end

wing =
  [
    colored(paper, ink),
    ellipse(80, 42) |> rotate(-29) |> colored("#ff684f") |> move(32, -25),
    ellipse(47, 35) |> rotate(30) |> colored("#ffb21d") |> move(36, 29),
    petal(94, 23) |> rotate(52) |> colored("#ffbd94") |> move(43, -30),
    petal(62, 14) |> rotate(-53) |> colored("#ff684f") |> move(40, 27),
    circle(17) |> colored(ink) |> move(72, -42),
    circle(10) |> colored("#beadff") |> move(72, -42),
    circle(9) |> colored(ink) |> move(54, 28),
    circle(4) |> colored("#fff1bb") |> move(54, 28),
    spots
  ]
  |> clipped_by(paper)
  |> pulse(width: 0.68, every: 2)

antenna =
  [{0, -26}, {6, -46}, {18, -52}]
  |> path(smooth: true, center: false)
  |> stroke(ink, width: 2)

body = [ellipse(7, 40), move(circle(8), up: 29), antenna, mirror(antenna)]

butterfly =
  [wing, mirror(wing), colored(body, ink)]
  |> shadowed(down: 6, blur: 5, color: ink, opacity: 0.22)
  |> sway(by: 5, every: 6)

dust =
  star(4, 3)
  |> repeat(34)
  |> scattered(over: {344, 180}, seed: 9)
  |> colored(["#ab79dc", "#fff4ef"])

[dust, butterfly]
|> show(size: {352, 198}, background: "#e0cdf9")
