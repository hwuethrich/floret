import Floret

# One week of sleep and coffee, drawn from a list of maps.
# Change a number below, or sort the week with
# |> Enum.sort_by(& &1.sleep), and every part follows.
week = [
  %{day: "Mon", sleep: 6.5, coffee: 3},
  %{day: "Tue", sleep: 5.5, coffee: 4},
  %{day: "Wed", sleep: 7.0, coffee: 2},
  %{day: "Thu", sleep: 4.5, coffee: 5},
  %{day: "Fri", sleep: 6.0, coffee: 3},
  %{day: "Sat", sleep: 9.0, coffee: 1},
  %{day: "Sun", sleep: 8.5, coffee: 1}
]

total = week |> Enum.map(& &1.sleep) |> Enum.sum()
average = total / length(week)
goal = 8 * length(week)

{cream, muted, shade} = {"#f6ecd9", "#8b87b8", "#26244f"}
# Each hour of sleep is 10 units tall. The bars stand on y = 55.
{ground, unit} = {55, 10}
x = fn i -> i * 28 - 132 end
# Short nights glow orange, long ones drift toward violet.
tint = fn hours ->
  hours = hours |> max(4) |> min(9)
  hsl(476 - 24 * hours, 85, 68)
end

label = fn words, size, color -> text(words, size: size) |> colored(color) end

# A bar is a rectangle with a round cap at each end.
capsule = fn h ->
  cap = circle(8)
  group([rect(16, h - 16), move(cap, up: h / 2 - 8), move(cap, down: h / 2 - 8)])
end

bars =
  for {%{sleep: hours}, i} <- Enum.with_index(week) do
    # Even a very short night gets a whole pill.
    h = max(hours * unit, 20)
    value = label.(hours, 7, "#16143a") |> move(up: h / 2 - 10)
    [capsule.(h) |> colored(tint.(hours)), value] |> group() |> move(x.(i), ground - h / 2)
  end

tracks = for i <- 0..6, do: capsule.(9 * unit) |> colored(shade) |> move(x.(i), ground - 45)

days =
  for {%{day: day, coffee: cups}, i} <- Enum.with_index(week) do
    beans = circle(1.6) |> repeat(cups) |> in_row(gap: 1.6) |> colored("#e0a96d")
    in_column([label.(day, 7, muted), beans], gap: 3) |> move(x.(i), ground + 13)
  end

# A dashed line marks the average night.
average_line =
  [
    line(4) |> repeat(33) |> in_row(gap: 1.4) |> stroke(cream, width: 0.8) |> move(-48, 0),
    label.("avg #{Float.round(average, 1)}", 6, cream) |> move(56, 0)
  ]
  |> group()
  |> opacity(0.55)
  |> move(0, ground - average * unit)

# Each bar rises, holds, then sinks before the next round.
rise = fn t ->
  cond do
    t < 0.15 -> 1 - (1 - t / 0.15) ** 3
    t < 0.8 -> 1
    t < 0.88 -> 1 - (t - 0.8) / 0.08
    true -> 0
  end
end

# A shorter capsule on the same floor uncovers the bar, round top first.
reveal = fn bar, t ->
  h = height(bar) * rise.(t)

  if h > 16,
    do: clipped_by(bar, capsule.(h) |> move(down: (height(bar) - h) / 2)),
    else: nothing()
end

# The ring fills toward eight hours a night, just after the bars.
ring =
  animate(8, fn t ->
    sweep = 360 * total / goal * rise.(max(0, t - 0.12))

    if sweep > 0,
      do: arc(30, from: 0, to: sweep) |> stroke(tint.(average), width: 7),
      else: nothing()
  end)

badge = [
  ring(33.5, 7) |> colored(shade),
  ring,
  in_column(
    [
      text("#{round(total)} h", size: 15, font: "serif") |> colored(cream),
      label.("of #{goal} h", 7, muted)
    ],
    gap: 1
  ),
  label.("goal: 8 h a night", 7, muted) |> move(down: 46)
]

title = [
  text("A week of sleep", size: 16, font: "serif") |> colored(cream) |> move(-89, -72),
  label.("hours a night, and the coffee it took", 7, muted) |> move(-85, -58)
]

[
  title,
  tracks,
  bars |> animate(8, reveal) |> one_by_one(gap: 0.15),
  average_line,
  days,
  group(badge) |> move(112, 5)
]
|> show(size: {320, 180}, background: "#16143a")
