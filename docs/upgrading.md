# Updating older sketches

These changes apply to sketches written before `Floret.draw/1` became
the entry point for drawing data. Use the current form after `import Floret`.

| Earlier code | Current code |
| --- | --- |
| `to_art(data)` | `draw(data)` |
| `to_art(data, as: &square/1, gap: 3)` | `data \|> Enum.map(&square/1) \|> in_row(gap: 3)` |
| `to_art(-5)` | `circle(5) \|> outlined()` |
| `show([1, 2, 3])` | `[1, 2, 3] \|> draw() \|> show()` |
| `parts(pic)` or `parts(data)` | `Enum.to_list(pic)` or `Enum.map(data, &draw/1)` |
| `on(front, back)` or `under(back, front)` | `group([back, front])` |
| `beside(a, b)` or `above(a, b)` | `in_row([a, b])` or `in_column([a, b])` |
| `in_grid(items, 4, gap: 2)` | `in_grid(items, columns: 4, gap: 2)` |
| `in_ring(items, 30)`, `in_fan(items, 180)`, `in_spiral(items, 6)` | Name the option with `radius: 30`, `over: 180` or `spacing: 6`. |
| `show(pic, on: :navy, paper: [360, 200])` | `show(pic, background: :navy, size: {360, 200})` |
| `by(:mouse_x)` or `by(:slider, :size)` after a motion | `by(mouse(:x))` or `by(slider(:size))` |
| `repeat(pic, slider(:count, 1..10))` | `count = slider(:count, 1..10)` then `repeat(pic, value(count))` |

For custom structs, implement `Floret.Drawable` with `draw(value)`. To turn a nested list into a grid, flatten one level with `Enum.concat/1` and choose the column count with `in_grid/2`.
