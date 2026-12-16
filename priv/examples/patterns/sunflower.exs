import Floret

# How much room does each seed need?
spacing = value(slider(:spacing, 3..9, default: 5))

seeds =
  for i <- 1..320 do
    circle(1.4 + i / 115)
    |> colored(hsl(55 - i / 5, 96, 58))
  end

seeds
|> in_spiral(spacing: spacing)
|> pulse(every: 4, to: 1.35)
|> one_by_one()
|> show(margin: 6, background: "#251035")
