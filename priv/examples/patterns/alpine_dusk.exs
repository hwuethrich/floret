import Floret

# Move the sun along the ridge, or change the seeds for a new valley.
sun_x = value(slider(:sun, 60..410, default: 337))

sky =
  rect(480, 270)
  |> colored(["#634880", "#fc8473", "#ffda86"], angle: 0)
  |> move(240, 135)

sun = circle(47) |> colored("#ffeb9e") |> move(sun_x, 84)

# A ridge is a line of noisy points closed along the bottom of the poster.
ridges =
  for {seed, level, ink} <- [
        {5, 106, "#d46269"},
        {9, 146, "#913e63"},
        {12, 192, "#4b2856"},
        {1, 241, "#211c40"}
      ] do
    peaks =
      for x <- 0..480//4 do
        rock = 48 * noise(x / 75, seed: seed) + 9 * noise(x / 9, seed: seed)
        valley = abs(x - 280) / 4
        {x, level + 37 - rock - valley}
      end

    (peaks ++ [{480, 270}, {0, 270}])
    |> path(closed: true, center: false)
    |> colored(ink)
  end

# A peak in two inks, with snow catching the last light.
face = fn points, ink ->
  points |> path(closed: true, center: false) |> colored(ink)
end

peak = [
  face.([{0, 193}, {85, 118}, {115, 65}, {156, 28}, {226, 124}, {310, 175}], "#703659"),
  face.([{156, 28}, {166, 90}, {148, 108}, {240, 173}, {310, 175}, {226, 124}], "#ff996f"),
  face.(
    [
      {104, 85},
      {115, 65},
      {156, 28},
      {193, 79},
      {167, 63},
      {171, 81},
      {145, 55},
      {132, 85},
      {132, 66}
    ],
    "#fff1c6"
  )
]

bird = path([{-7, -2}, {0, 1}, {7, -2}], smooth: true) |> stroke("#49234d", width: 1.5)
flock = [move(bird, 244, 65), move(bird, 261, 55), move(bird, 274, 77)]

pines =
  for x <- 0..480//6 do
    height = 12 + 36 * noise(x, seed: 2)
    y = 266 - abs(x - 255) / 4

    [{x - 10, 278}, {x, y - height}, {x + 10, 278}]
    |> path(closed: true, center: false)
    |> colored("#151633")
  end

[far | near] = ridges

[sky, sun, far, peak, near, pines, drift(flock, right: 34, up: 12, every: 10)]
|> show(view: {0, 0, 480, 270}, grain: 0.065)
