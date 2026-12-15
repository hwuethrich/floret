# Pipette drawing reference

Use `import Pipette` in the editor. Return a picture, a list of pictures layered back to front, a scene or a file prepared with `save/2`. Each call produces a new value. The origin is the canvas center by default, x increases rightward, y increases downward and positive angles turn clockwise in degrees.

## Data and composition

| Call | Result |
| --- | --- |
| `draw([1, 2, 3])` | A row of discs with radii 1, 2 and 3, separated by a gap of 4. Radii must be nonnegative. Zero and nil draw nothing. |
| `draw([:hello, "world"])` | A row of labels. Existing pictures retain their appearance. Nested lists draw rows within rows. |
| `draw(%{a: 2, b: 3})` | A two-column grid of keys and values, sorted by key. |
| `Enum.map(data, &rect(4, &1))` | Make bars of different heights. Pipe into `in_row(align: :bottom, gap: 2)` to give them a common baseline. |
| `group([a, b])` | Place b in front of a. `show/2` also layers enumerables of pictures. Use `draw/1` first for raw data. |
| `in_row([a, b], gap: 3)`, `in_column([a, b])` | Arrange two pictures horizontally or vertically. |
| `repeat(pic, 8)` | A list of copies. Counts from 0 through 10,000 are allowed. |
| `Enum.to_list(pic)` | Get the placed children of a group. Composite effects such as opacity and blur stay together as one layer. |
| `Enum.map(pic, &blended(&1, :screen))` | Apply a function to each part. Pass the resulting list to `group/1` to preserve positions or to a layout to rearrange it. |
| `Enum.with_index(pic, fn part, i -> delay(part, i / 10) end)` | Delay each successive part by another tenth of a second. The index starts at zero. |

Use a comprehension to create different shapes from scratch. For example, `for r <- 1..8, do: circle(r)` builds eight discs. [LED wall](priv/examples/showcase/led_wall.exs) uses two generators to set a delay for each row and column. [Spiral galaxy](priv/examples/showcase/galaxy.exs) uses `i / count` to compute each star’s position in the sequence after layout.

Define your struct in a top-level `defmodule`, then implement `Pipette.Drawable.draw/1` for it. In the same sketch you can use `%Jelly{}` for the defaults or `%Jelly{color: :gold, period: 4}` to override them. Elixir checks the field names as it compiles the sketch. See [Planetary orbits](priv/examples/showcase/orbits.exs) for a complete example.

## Shapes

| Call | Units and defaults |
| --- | --- |
| `circle(10)`, `ellipse(15, 10)` | Radius or two **radii**. |
| `square(20)`, `rect(30, 20)`, `triangle(20)` | Side length, width and height, or equilateral side. |
| `polygon(6, 10)`, `star(5, 10, inner: 4.5)` | Sides or points, then outer radius. |
| `heart(20)`, `petal(20, 10)` | Heart width or upward petal length and width. |
| `drop(20)` | Height of a centered, upright drop with a curved tip. |
| `ring(20, 4)`, `arc(20, from: 0, to: 180)` | Outer radius and thickness, or radius and angles measured from the top. |
| `line(20)`, `wave(100, 10, 3)` | Length, or length, height and cycles. |
| `path([{0, 0}, {8, 4}, {10, 1}], closed: false, smooth: true)` | Open paths are stroked. Closed paths are filled. Use `center: false` to keep the original coordinates. |
| `text("Hello", size: 16, font: "sans-serif")` | Text in a local font. Pass a list of font names for fallbacks. Layout estimates the width, the browser measures glyphs. |
| `space(10, 10)`, `nothing()` | An invisible spacer or an empty picture. |

## Layout and geometry

Pipe lists, streams or groups into `in_row(gap: 4, align: :bottom)`, `in_column(gap: 4, align: :right)`, `in_grid(columns: 4, gap: 2)`, `in_ring(radius: 30, facing_out: true)`, `in_fan(over: 180)`, `in_spiral(spacing: 6)` or `scattered(over: {120, 80}, seed: 5)`. Rows align top, center or bottom. Columns align left, center or right. A ring moves centers onto a circle. A fan rotates existing offsets about the origin. Scatter uses a local seeded RNG.

Use `move(10, -5)` or `move(right: 10, up: 5)`, `rotate(30, around: :bottom)`, `scale(2)`, `scale(width: 2, height: 3, from: :top_left)`, `mirror()` and `flip()`. Anchors include `:origin`, `:center`, sides, corners and explicit `{x, y}` points. `bounds(pic)` returns `{x, y, width, height}`. Use `width(pic)` or `height(pic)` for one dimension. Bounds include room for motion and can be conservative.

## Color and effects

- `colored(:crimson)` accepts CSS color names, "#RRGGBB", "#RRGGBBAA", RGB/RGBA tuples, `rgb(255, 80, 60, 0.8)` or `hsl(200, 70, 50)`. HSL uses degrees and percentages. Unpainted shapes default to white.
- `colored([:cyan, :gold], all: true)` cycles the palette and overrides existing fills. `colored(from: :gold, to: :coral, angle: 90)` paints a continuous gradient. Use `around: true` for radial.
- `colored([:white, :violet, :indigo], around: {-2, 1, 10})` places a radial highlight at x = −2, y = 1 with a radius of 10. Give a gradient up to 16 evenly spaced colors. Apply it before repeating a shape to give each copy its own highlight.
- `outlined(:cyan, width: 2)` removes the fill. `stroke(:cyan, width: 2)` keeps it. `opacity(0.5)` fades the entire layer.
- `glowing(4, color: :red)`, `blurred(2)`, `shadowed(right: 2, down: 2, blur: 3, opacity: 0.4)`, `clipped_by(heart())`, `kaleidoscope(6, mirror: true)` and `trail(4, gap: 0.1)` compose in pipeline order.
- `blended(:screen)` also accepts `:multiply`, `:overlay`, `:lighten`, `:darken` or `:difference`.

## Motion

```elixir
import Pipette

petal(30, 12)
|> repeat(12)
|> in_fan()
|> colored([:purple, :cyan])
|> spin(every: 8)
|> show()
```

Named motions take `every:` in seconds or `beats:` with optional `bpm:` (default 120). `beats(4, bpm: 90)` computes seconds without setting global tempo. Optional easing is `:smooth`, `:linear`, `:snap` or `:bounce`.

- `spin(clockwise: false)`, `sway(by: 15)`, `pulse(to: 1.5)`, `pulse(height: 4, from: :bottom)`, `orbit(radius: 30)`, `bounce(height: 20)`, `drift(right: 30, up: 10)`
- `fade(from: 1, to: 0.2)`, `flash(from: 0, to: 1)`, `shift_color([:cyan, :gold, :coral])`
- `one_by_one()` staggers the most recent motion over the children of a group. It defaults to one evenly distributed cycle. Set `gap:` in seconds. `delay(0.3)` shifts a clock. `at(1.5)` samples a still.
- `animate(3, fn p, t -> rotate(p, 360*t) end)` in a pipeline samples the callback at 30 fps. Use `animate([every: 3, fps: 12], fn p, t -> ... end)` for a different rate, or `animate(3, fn t -> circle(1 + t) end)` to build frames from scratch. Use pure functions. The fraction runs from 0 up to, but excluding, 1.
- `noise(x, y, z, seed: 7)` returns smooth values from 0 to 1. Coordinates default to zero. Use `noise(x, loop: t, radius: 2)` for a closed cycle.

## Input, sound and display

`mouse(:x)`, `mouse(:y)`, `key("a")`, `toggle("space")` and `slider(:twist)` each describe an input. Use `by/2` after a motion to control its position live, or pass an input to a screen effect. Here one slider controls two things.

```elixir
import Pipette

twist = slider(:twist)

star(6, 30)
|> sway(by: 90)
|> by(twist)
|> show(chromatic: twist)
```

Hover over the preview to see the player slider. The player uses its position from zero to one. These motions run directly in the browser, including in exported HTML. To start a motion on an event, use `when_clicked()`, `while_hovered()`, `when_pressed("x", toggle: true)` or `on_beat(:music)`. Keys apply outside the editor.

### Numeric sliders

Use `value/1` when you need a number in Elixir. Only sliders have a numeric value during evaluation. The pointer, keyboard and audio inputs update during playback.

```elixir
import Pipette

petals = slider(:petals, 3..16, default: 6)
hue = slider(:hue, 0..360, default: 265)
rpm = slider(:speed, 1..15, default: 5)

drop(86)
|> colored(hsl(value(hue)))
|> move(down: 51)
|> repeat(value(petals))
|> in_fan()
|> spin(every: 60 / value(rpm))
```

- Use an atom or string name and an increasing range. The default is its first value. With just a name, `slider(:twist)` runs from 0 to 1 in steps of 0.01.
- Reuse a slider for both `value/1` and `by/2` to share one control. For example, a slider at 6 in the range 2 to 10 gives Elixir the number 6 and the player a position of 0.5.
- Use `slider(:angle, -90..90//15, default: 0)` for integer increments or `slider(:opacity, 0..1, step: 0.05, default: 0.8)` for decimals. The default must fall on a step.
- Each adjustment reruns the last submitted sketch with the current values. This also repeats any side effects in the code. Press **Run** to apply edits and reset to defaults.
- Plain Elixir uses the defaults. Downloaded SVG and HTML files use the selected numbers. HTML retains animations and renderer inputs like `by(slider(:size))`. Numeric controls need the playground's Elixir runtime.

### Sound and display

Pipe a triggered animation into `sounding(:bell)` for a sound or pass a MIDI note from 0 to 127. Sounds include pop, kick, snare, hat, clap and bell. Try `by(mic(:low))`, `by(music(:pitch))` or map over `bands(:music, 16)`. Use `mic()` or `music()` for volume and `beat(:music)` for the beat. Audio needs a user gesture in the player. Microphone input requires permission. To add a track, finish with `play("assets/song.wav", volume: 0.5)` after placing your own file in `public/assets/`, or use an audio data URI. A newly requested asset needs a connection.

`show(background: :navy, size: {360, 200})` sets the page. Use `view: {x, y, width, height}` or `margin: 5` for custom framing. Options include grain and WebGL screen effects `crt:`, `chromatic:`, `glitch:`, `pixelated:` and `feedback:`. Set a screen effect to true, a strength in 0–1 or a signal. Screen effects require WebGL and fall back to plain Canvas when unavailable.

## Export and limits

End with `save("drawing.svg")` or `save("animation.html")` and click the download link. SVG is a still, with interactions at rest and no screen effects or grain. HTML includes the player and reel, omits the editor and VM, and requires embedded audio for portability. `to_svg(pic, at: 1)` and `to_html(pic)` return strings. In native Elixir, `file = save(pic, "art.svg")` prepares a value for `File.write!(file.name, file.data)`.

Layout collections are limited to 10,000 items. Repeat accepts 2–10,000 copies. Sampled tracks support up to 3,600 frames each and the checker allows 7,200 total unique frames. Expensive callbacks can still exhaust the VM or exceed the five-second timeout. Use named motions for long loops.

## Updating older sketches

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

For custom structs, change the protocol from `Pipette.ToArt` to `Pipette.Drawable` and implement `draw(value)`. To turn a nested list into a grid, flatten one level with `Enum.concat/1` and choose the column count with `in_grid/2`.
