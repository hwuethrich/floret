defmodule Floret do
  @moduledoc """
  Compose drawings and animations with ordinary Elixir values.

  A shape is a picture. Each step returns a new value, leaving the original
  available for reuse. Here the first four steps make
  a flower. The last step turns the entire flower once every eight seconds.

  ```floret
  # Eight petals turning together
  import Floret

  petal(32, 14)
  |> repeat(8)
  |> in_fan()
  |> colored([:coral, :gold])
  |> spin(every: 8)
  ```

  Choose **Open in playground** to edit a visual example in a new tab.
  The playground includes `import Floret` for you. If you copy code by hand,
  run `import Floret` once before the remaining examples. Use `draw/1` to
  turn data into a picture, or start with a shape like `star/3`. A list
  of pictures layers them from back to front. Pipe the list into a layout
  such as `in_row/2` to place the pictures side by side.

  The origin is the canvas center by default. Positive x points right,
  positive y points down and positive angles turn clockwise in degrees.
  Distances use drawing units. The preview fits the drawing to the available
  space. Use `show/2` for a fixed frame or `save/2` to prepare a file.

  The examples run when the documentation builds. Animations play locally
  with [asobi](https://github.com/Hayato1031/asobi). You can pause each loop
  or use your system's reduced motion setting to start them paused.
  """
  @moduledoc groups: [
               "Drawing values",
               "Shapes",
               %{
                 title: "Composition and layout",
                 description:
                   "Layouts accept pictures, lists and streams of up to 10,000 items. Gaps default to zero and rows and columns align at the center."
               },
               "Geometry",
               "Color and effects",
               %{
                 title: "Motion",
                 description:
                   "Set a period in seconds or beats. Most motions loop, and you can stagger the pieces of a group over one cycle."
               },
               %{
                 title: "Inputs and sound",
                 description:
                   "Drag a slider to change a number, or move the pointer and tap a drum to steer the player. For keyboard examples, focus the picture and press the indicated keys, or tap the buttons below it."
               },
               "Canvas and export"
             ]

  alias Floret.Color
  alias Floret.Geometry
  alias Floret.Input
  alias Floret.Layout
  alias Floret.Motion
  alias Floret.Picture
  alias Floret.Scene
  alias Floret.Shapes
  alias Floret.Slider
  alias Floret.Style

  @typedoc "An immutable drawing. See `Floret.Picture`."
  @type picture :: Picture.t()

  @typedoc """
  A value that `draw/1` turns into a picture: a picture, a number, text,
  an atom, a map, an enumerable of drawables or a struct that implements
  `Floret.Drawable`.
  """
  @type drawable :: Floret.Drawable.t()

  @typedoc "A position `{x, y}` in drawing units. Positive y points down."
  @type point :: {number(), number()}

  @typedoc """
  A color: a CSS name such as `:coral` or `"coral"`, a hex string such as
  `"#ff7f50"`, `:transparent`, or a tuple from `rgb/4` or `hsl/3`.
  """
  @type color :: atom() | String.t() | {0..255, 0..255, 0..255} | rgba()

  @typedoc "Red, green and blue from 0 to 255 and alpha from 0 to 1."
  @type rgba :: {0..255, 0..255, 0..255, number()}

  @typedoc "A live input for `by/2`, from the pointer, a key or a sound."
  @type input :: Input.t()

  @typedoc "Sound to follow: the microphone or the track from `play/3`."
  @type source :: :mic | :music

  @typedoc "What part of a sound an input follows."
  @type feature :: :volume | :low | :mid | :high | :pitch

  @typedoc "A synthesized sound for `sounding/2`, or a MIDI note from 0 to 127."
  @type sound :: :pop | :kick | :snare | :hat | :clap | :bell | 0..127

  @typedoc "A picture with display settings from `show/2` or a track from `play/3`."
  @opaque scene :: Scene.t()

  @typedoc "A state that steps from frame to frame. See `simulate/4`."
  @opaque simulation :: Floret.Simulation.t()

  @typedoc "A prepared file from `save/2`. Write `data` to a file called `name`."
  @type export :: %Floret.Export{
          picture: drawable() | scene() | simulation(),
          name: String.t(),
          data: binary(),
          mime: String.t()
        }

  @typedoc """
  What a simulation's step receives each frame. See `simulate/4` for
  the meaning of each field.
  """
  @type frame_input :: %{
          t: float(),
          dt: float(),
          frame: non_neg_integer(),
          pointer: point() | nil,
          down: boolean(),
          clicks: [point()],
          keys: MapSet.t(String.t()),
          pressed: [String.t()],
          music: %{
            volume: number(),
            low: number(),
            mid: number(),
            high: number(),
            pitch: number(),
            beat: boolean()
          }
        }

  @typedoc "Returns the next state, or `{:halt, state}` to stop."
  @type step(state) :: (state, frame_input() -> state | {:halt, state})

  @typedoc "Draws one state."
  @type view(state) :: (state -> drawable())

  @doc group: "Drawing values"
  @doc """
  Draw numbers as discs, text as labels and enumerables as rows. Try `draw([1, 2, 3])`.

  Positive numbers become radii. Zero and `nil` take no space. Strings
  and atoms become text, so `"8"` gives a label and `8` gives a disc.
  Pictures keep their appearance. Each enumerable forms a row with a gap
  of 4. Nested lists make rows within rows. Maps form a two-column grid
  of keys and values sorted by key.

  Use `Enum.map/2` to choose a different picture for each value.
  See `Floret.Drawable` to give your own structs a default drawing.

  ```floret
  # Three discs with increasing radii
  [1, 2, 3]
  |> draw()
  |> colored([:cyan, :orchid, :gold])
  ```

  To give each value a different meaning, draw the labels and build
  the bars yourself. Each inner list forms a row with a text label
  beside a rectangle.

  ```floret
  # Three labeled bars
  [{"A", 36}, {"B", 64}, {"C", 48}]
  |> Enum.map(fn {name, n} ->
    bar = colored(rect(n, 9), :coral)
    draw([name, bar])
  end)
  |> in_column(gap: 4, align: :left)
  |> show(margin: 5)
  ```
  """
  @spec draw(drawable()) :: picture()
  defdelegate draw(value), to: Floret.Drawable

  @doc group: "Shapes"
  @doc """
  Return an empty picture that takes up no room in a layout.

  Use `space/2` to leave a visible gap instead.

  ```floret
  # A row with the even numbers omitted
  for n <- 1..7 do
    if rem(n, 2) == 1 do
      text(n)
    else
      nothing()
    end
  end
  |> in_row(gap: 5)
  ```
  """
  @spec nothing() :: picture()
  defdelegate nothing(), to: Picture, as: :empty

  @doc group: "Shapes"
  @doc """
  Reserve a blank rectangle in a layout. Height defaults to the width.

  ```floret
  # Extra space before the last dot
  dot = circle(6)

  [dot, dot, space(14), dot]
  |> in_row(gap: 3)
  |> colored(:turquoise)
  ```
  """
  @spec space(number(), number() | nil) :: picture()
  defdelegate space(width \\ 10, height \\ nil), to: Shapes

  @doc group: "Shapes"
  @doc """
  Draw a filled circle centered at the origin. The radius is half the diameter.

  ```floret
  # A coral disc
  circle(24)
  |> colored(:coral)
  ```
  """
  @spec circle(number()) :: picture()
  defdelegate circle(radius \\ 10), to: Shapes

  @doc group: "Shapes"
  @doc """
  Draw an ellipse with horizontal radius `rx` and vertical radius `ry`.

  ```floret
  # Two ellipses with swapped radii
  [ellipse(18, 8), ellipse(8, 18)]
  |> in_row(gap: 6)
  |> colored([:orchid, :gold])
  ```
  """
  @spec ellipse(number(), number()) :: picture()
  defdelegate ellipse(rx \\ 15, ry \\ 10), to: Shapes

  @doc group: "Shapes"
  @doc """
  Draw a rectangle centered at the origin with the given width and height.

  ```floret
  # Three bars on a common baseline
  [12, 28, 19]
  |> Enum.map(&rect(8, &1))
  |> in_row(align: :bottom, gap: 3)
  |> colored(:turquoise)
  ```
  """
  @spec rect(number(), number()) :: picture()
  defdelegate rect(width \\ 30, height \\ 20), to: Shapes

  @doc group: "Shapes"
  @doc """
  Draw a square centered at the origin with the given side length.

  ```floret
  # A diamond inside a square
  outer = colored(square(36), :coral)
  inner = rotate(square(20), 45)

  group([outer, inner])
  ```
  """
  @spec square(number()) :: picture()
  def square(size \\ 20), do: rect(size, size)

  @doc group: "Shapes"
  @doc """
  Draw an equilateral triangle pointing upward.

  ```floret
  # Three triangles pointing outward
  triangle(22)
  |> move(up: 13)
  |> repeat(3)
  |> in_fan()
  |> colored([:gold, :coral, :orchid])
  ```
  """
  @spec triangle(number()) :: picture()
  defdelegate triangle(side \\ 20), to: Shapes

  @doc group: "Shapes"
  @doc """
  Draw a regular polygon. The radius runs from the center to a vertex.

  Choose between 3 and 4,096 sides. The first vertex points up.

  ```floret
  # A triangle, hexagon and octagon
  [3, 6, 8]
  |> Enum.map(&polygon(&1, 12))
  |> in_row(gap: 5)
  |> colored(:turquoise)
  ```
  """
  @spec polygon(pos_integer(), number()) :: picture()
  defdelegate polygon(sides \\ 6, radius \\ 10), to: Shapes

  @doc group: "Shapes"
  @doc """
  Draw a star. Use `inner:` to set the radius of the gaps between points.

  The inner radius defaults to 45% of the outer radius. Use between
  2 and 2,048 points.

  ```floret
  # Two stars with different inner radii
  [4, 10]
  |> Enum.map(&star(6, 15, inner: &1))
  |> in_row(gap: 5)
  |> colored(:gold)
  ```
  """
  @spec star(pos_integer(), number(), keyword()) :: picture()
  defdelegate star(points \\ 5, radius \\ 10, opts \\ []), to: Shapes

  @doc group: "Shapes"
  @doc """
  Draw a heart with the given width.

  ```floret
  # A heart shaded from peach to pink
  heart(40)
  |> colored(from: :peachpuff, to: :deeppink)
  ```
  """
  @spec heart(number()) :: picture()
  defdelegate heart(size \\ 20), to: Shapes

  @doc group: "Shapes"
  @doc """
  Draw an upright droplet of the given height with a curved tip and a round base.

  ```floret
  # A droplet with a rounded highlight
  droplet(86)
  |> colored(
    [:white, :orchid, :indigo],
    around: {-8, 4, 42}
  )
  ```
  """
  @spec droplet(number()) :: picture()
  defdelegate droplet(height \\ 20), to: Shapes

  @doc group: "Shapes"
  @doc """
  Draw a petal extending upward from the origin. Try `petal() |> repeat(8) |> in_fan()`.

  ```floret
  # Five petals sharing a base
  petal(32, 14)
  |> repeat(5)
  |> in_fan()
  |> colored(:orchid)
  ```
  """
  @spec petal(number(), number()) :: picture()
  defdelegate petal(length \\ 20, width \\ 10), to: Shapes

  @doc group: "Shapes"
  @doc """
  Draw a ring with the given outer radius and thickness.

  A thickness greater than or equal to the radius fills the entire disc.

  ```floret
  # Three concentric colored rings
  [10, 18, 26]
  |> Enum.map(&ring(&1, 4))
  |> colored([:cyan, :orchid, :coral])
  ```
  """
  @spec ring(number(), number()) :: picture()
  defdelegate ring(radius \\ 20, thickness \\ 4), to: Shapes

  @doc group: "Shapes"
  @doc """
  Draw a horizontal line. Use `stroke(:gold, width: 2)` to style it.

  ```floret
  # Short white ticks around a dial
  line(8)
  |> move(right: 24)
  |> repeat(12)
  |> in_fan()
  |> stroke(:white, width: 2)
  ```
  """
  @spec line(number()) :: picture()
  defdelegate line(length \\ 20), to: Shapes

  @doc group: "Shapes"
  @doc """
  Draw a wave with the given length, height and number of cycles.

  Height is measured from trough to crest. The number of cycles is
  rounded to the nearest half cycle.

  ```floret
  # Three turquoise crests
  wave(90, 14, 3)
  |> stroke(:turquoise, width: 3)
  |> show(margin: 4)
  ```
  """
  @spec wave(number(), number(), number()) :: picture()
  defdelegate wave(length \\ 100, height \\ 10, waves \\ 3), to: Shapes

  @doc group: "Shapes"
  @doc """
  Draw text in a local font. Try `text("Hello", size: 24, font: "Georgia")`.

  The defaults are size 16 and `"sans-serif"`. Supply a list of font
  names to specify fallbacks. Layout uses an estimated width, while the
  browser measures the glyphs when drawing.

  ```floret
  # A gold word in a serif typeface
  text("Floret", size: 24, font: "serif")
  |> colored(:gold)
  |> show(margin: 4)
  ```

  Split a word into graphemes to give each letter its own color and
  timing. The letters rise in reading order.

  ```floret
  # A wave traveling through a word
  "FLORET"
  |> String.graphemes()
  |> Enum.map(&text(&1, size: 18))
  |> in_row(gap: 2)
  |> colored([:gold, :coral, :orchid])
  |> bounce(height: 12, every: 2)
  |> one_by_one(gap: 0.12)
  |> show(margin: 6)
  ```
  """
  @spec text(String.Chars.t(), keyword()) :: picture()
  defdelegate text(value, opts \\ []), to: Shapes

  @doc group: "Shapes"
  @doc """
  Connect a list of `{x, y}` points. Options include `closed:`, `smooth:` and `center:`.

  Use at least two points. Open paths have a stroke. Set `closed: true`
  to join the ends and fill the shape, or `smooth: true` to curve through
  the points. The bounding box is centered by default. Set `center: false`
  to retain the input coordinates.

  ```floret
  # A gold lightning bolt
  corners = [
    {10, 0}, {26, 0}, {14, 16},
    {24, 16}, {2, 42}, {9, 23}, {0, 23}
  ]

  corners
  |> path(closed: true)
  |> colored(:gold)
  ```

  Keep the path open and use `smooth: true` to trace a curve.
  The dots mark the original coordinates. With `center: false`,
  the path and the dots share the same origin.

  ```floret
  # A smooth curve through five dots
  points = [
    {0, 16}, {18, 2}, {38, 28},
    {56, 8}, {80, 20}
  ]

  curve =
    points
    |> path(smooth: true, center: false)
    |> stroke(:turquoise, width: 2)

  dots = for {x, y} <- points do
    circle(3) |> move(x, y)
  end

  [curve | dots]
  |> show(margin: 6)
  ```
  """
  @spec path([point()], keyword()) :: picture()
  defdelegate path(points, opts \\ []), to: Shapes

  @doc group: "Shapes"
  @doc """
  Draw an arc from `from:` to `to:` in clockwise degrees from the top. Defaults to 0 through 180.

  ```floret
  # Three quarters of a circle
  arc(24, from: 0, to: 270)
  |> stroke(:coral, width: 5)
  ```
  """
  @spec arc(number() | keyword(), keyword()) :: picture()
  def arc(radius \\ 20, opts \\ [])
  def arc(opts, []) when is_list(opts), do: Shapes.arc(20, opts)
  def arc(radius, opts), do: Shapes.arc(radius, opts)

  @doc group: "Composition and layout"
  @doc """
  Layer an enumerable of pictures from back to front, preserving their positions.

  An enumerable of pictures also works directly with `show/2`. Call
  `draw/1` first to interpret raw data. Use `Enum.to_list/1` on a group
  to get its placed children or `Enum.map/2` to transform them individually.
  Effects such as blur and opacity keep a composite together as one layer.

  ```floret
  # A gold badge on a violet disc
  disc = colored(circle(24), :slateblue)
  badge = colored(star(5, 16), :gold)

  group([disc, badge])
  ```
  """
  @spec group(drawable()) :: picture()
  defdelegate group(items), to: Picture, as: :coerce

  @doc group: "Composition and layout"
  @doc """
  Return a list of 0 to 10,000 copies. Pipe it into a layout such as `in_ring()`.

  The result is a regular list. Use a comprehension when the copies
  should differ, for example `for r <- 1..8, do: circle(r)`.

  ```floret
  # Six identical hearts
  heart(12)
  |> repeat(6)
  |> in_row(gap: 3)
  |> colored([:coral, :hotpink])
  ```
  """
  @spec repeat(drawable(), non_neg_integer()) :: [picture()]
  defdelegate repeat(pic, count \\ 2), to: Layout

  @doc group: "Composition and layout"
  @doc """
  Arrange items horizontally with `gap:` and `align:` set to `:top`, `:center` or `:bottom`.

  ```floret
  # Discs resting on a shared baseline
  [4, 8, 14, 10]
  |> Enum.map(&circle/1)
  |> in_row(gap: 3, align: :bottom)
  |> colored(:gold)
  ```
  """
  @spec in_row(drawable(), keyword()) :: picture()
  def in_row(items, opts \\ []), do: Layout.line(items, :row, opts)

  @doc group: "Composition and layout"
  @doc """
  Stack items with `gap:` and `align:` set to `:left`, `:center` or `:right`.

  ```floret
  # Three right-aligned lines
  [20, 32, 16]
  |> Enum.map(&rect(&1, 5))
  |> in_column(gap: 4, align: :right)
  |> colored(:coral)
  ```
  """
  @spec in_column(drawable(), keyword()) :: picture()
  def in_column(items, opts \\ []), do: Layout.line(items, :column, opts)

  @doc group: "Composition and layout"
  @doc """
  Arrange items in equal cells. Try `in_grid(columns: 4, gap: 2)`.

  Rows fill from left to right. The default column count is the square
  root of the item count rounded up.

  ```floret
  # A grid of growing discs
  1..12
  |> Enum.map(&circle/1)
  |> in_grid(columns: 4, gap: 2)
  |> colored([:gold, :turquoise])
  ```
  """
  @spec in_grid(drawable(), keyword()) :: picture()
  defdelegate in_grid(items, opts \\ []), to: Layout

  @doc group: "Composition and layout"
  @doc """
  Place item centers on a circle. Try `in_ring(radius: 30, facing_out: true)`.

  By default the items stay upright and the largest item determines
  the radius. Compare with `in_fan/2`, which preserves existing offsets.

  ```floret
  # Eight droplets facing outwards
  droplet(18)
  |> repeat(8)
  |> in_ring(radius: 30, facing_out: true)
  |> colored([:cyan, :slateblue])
  ```
  """
  @spec in_ring(drawable(), keyword()) :: picture()
  defdelegate in_ring(items, opts \\ []), to: Layout

  @doc group: "Composition and layout"
  @doc """
  Rotate each item around the origin, preserving offsets. Set the angular span with `over: 180`.

  A full turn spaces copies evenly without duplicating the first angle.
  A smaller span includes both endpoints and is centered on the original
  orientation. Move a centered shape before repeating it to make rays.

  ```floret
  # A fan of seven gold rays
  rect(4, 18)
  |> move(up: 21)
  |> repeat(7)
  |> in_fan(over: 150)
  |> colored(:gold)
  ```
  """
  @spec in_fan(drawable(), keyword()) :: picture()
  defdelegate in_fan(items, opts \\ []), to: Layout

  @doc group: "Composition and layout"
  @doc """
  Distribute items along a golden-angle spiral. Increase `spacing:` to spread them out.

  The radius at zero-based index `i` is `spacing * :math.sqrt(i)`.

  ```floret
  # Seeds on a golden-angle spiral
  circle(2)
  |> repeat(120)
  |> in_spiral(spacing: 3)
  |> colored([:gold, :coral, :salmon])
  ```
  """
  @spec in_spiral(drawable(), keyword()) :: picture()
  defdelegate in_spiral(items, opts \\ []), to: Layout

  @doc group: "Composition and layout"
  @doc """
  Scatter pieces in a rectangle with a repeatable seed. Try `scattered(over: {120, 80}, seed: 5)`.

  Use a number for a square or a width and height for a rectangle.
  Positions use a local random generator. The same seed reproduces the
  same arrangement without changing the calling process's random state.

  ```floret
  # Stars scattered using seed 5
  star(4, 3)
  |> repeat(28)
  |> scattered(over: {100, 60}, seed: 5)
  |> colored([:gold, :turquoise])
  |> show(size: {110, 70})
  ```
  """
  @spec scattered(drawable(), keyword()) :: picture()
  defdelegate scattered(items, opts \\ []), to: Layout

  @doc group: "Geometry"
  @doc """
  Return the layout box as `{x, y, width, height}`, including room for motion.

  The first two coordinates are the top-left corner. Motion and effects
  can make the bounds larger than the visible ink in any one frame.

  ```elixir
  rect(30, 20)
  |> move(right: 10)
  |> bounds()
  # {-5.0, -10.0, 30, 20}
  ```
  """
  @spec bounds(drawable()) :: Picture.box()
  def bounds(pic), do: Picture.coerce(pic).box

  @doc group: "Geometry"
  @doc """
  Return the width of the layout box, including room for motion.

  ```elixir
  width(circle(8)) # 16
  ```
  """
  @spec width(drawable()) :: number()
  def width(pic), do: Geometry.width(bounds(pic))

  @doc group: "Geometry"
  @doc """
  Return the height of the layout box, including room for motion.

  ```elixir
  height(rect(20, 8)) # 8
  ```
  """
  @spec height(drawable()) :: number()
  def height(pic), do: Geometry.height(bounds(pic))

  @doc group: "Geometry"
  @doc """
  Translate a picture with directional offsets. Try `move(right: 10, up: 5)`.

  Combine `left:`, `right:`, `up:` and `down:`. Opposite offsets cancel.

  ```floret
  # The same dot moved up and right
  dot = circle(5)

  [dot, move(dot, right: 15, up: 9)]
  |> colored([:white, :coral])
  ```
  """
  @spec move(drawable(), keyword()) :: picture()
  defdelegate move(pic, offsets), to: Picture

  @doc group: "Geometry"
  @doc """
  Translate by `dx` and `dy`. Positive values move right and down.

  ```floret
  # A triangle and its offset copy
  tip = triangle(14)

  [tip, move(tip, -18, 8)]
  |> colored([:gold, :turquoise])
  ```
  """
  @spec move(drawable(), number(), number()) :: picture()
  defdelegate move(pic, dx, dy), to: Picture

  @doc group: "Geometry"
  @doc """
  Turn clockwise in degrees. Use `around: :center` to rotate about the picture’s center.

  The default pivot is `:origin`. Other anchors include `:center`,
  `:top`, `:bottom`, `:left`, `:right`, corners such as `:top_left` and
  explicit `{x, y}` coordinates. The same anchors work with `scale/3`.

  ```floret
  # Three hands with a shared pivot
  hand = rect(3, 22)

  [-45, 0, 45]
  |> Enum.map(&rotate(hand, &1, around: :bottom))
  |> colored([:gold, :coral, :turquoise])
  ```
  """
  @spec rotate(drawable(), number(), keyword()) :: picture()
  defdelegate rotate(pic, degrees \\ 45, opts \\ []), to: Picture

  @doc group: "Geometry"
  @doc """
  Resize uniformly or set `width:` and `height:` factors separately. Use `from:` to choose an anchor.

  A factor of 1 preserves size. A negative factor reflects that axis.
  The default anchor is `:origin`. Use `from: :bottom` to keep the base fixed.

  ```floret
  # A circle stretched horizontally
  dot = circle(10)

  [dot, scale(dot, width: 2)]
  |> in_row(gap: 4)
  |> colored(:orchid)
  ```
  """
  @spec scale(drawable(), number() | keyword(), keyword()) :: picture()
  defdelegate scale(pic, factor \\ 2, opts \\ []), to: Picture

  @doc group: "Geometry"
  @doc """
  Reflect left to right across the vertical axis through the origin.

  ```floret
  # Two inward-leaning petals
  leaf = rotate(petal(30, 12), 30)

  [leaf, mirror(leaf)]
  |> in_row(gap: 2)
  |> colored(:mediumseagreen)
  ```
  """
  @spec mirror(drawable()) :: picture()
  def mirror(pic), do: scale(pic, width: -1)

  @doc group: "Geometry"
  @doc """
  Reflect top to bottom across the horizontal axis through the origin.

  ```floret
  # An upright and inverted triangle
  tip = triangle(20)

  [tip, flip(tip)]
  |> in_column(gap: 4)
  |> colored([:coral, :gold])
  ```
  """
  @spec flip(drawable()) :: picture()
  def flip(pic), do: scale(pic, height: -1)

  @doc group: "Color and effects"
  @doc """
  Make a color from red, green and blue channels (0–255) and optional alpha (0–1).

  ```floret
  # Overlapping translucent red discs
  circle(14)
  |> move(up: 8)
  |> repeat(3)
  |> in_fan()
  |> colored(rgb(255, 68, 98, 0.55))
  ```
  """
  @spec rgb(0..255, 0..255, 0..255, number()) :: rgba()
  defdelegate rgb(r, g, b, alpha \\ 1), to: Color

  @doc group: "Color and effects"
  @doc """
  Make a color from hue in degrees and saturation and lightness in percent.

  Hue wraps at 360°. Saturation and lightness default to 70% and 50%.

  ```floret
  # A circle of twelve hues
  for hue <- 0..330//30 do
    circle(5)
    |> colored(hsl(hue, 90, 65))
  end
  |> in_ring(radius: 23)
  ```
  """
  @spec hsl(number(), number(), number()) :: rgba()
  defdelegate hsl(hue, saturation \\ 70, lightness \\ 50), to: Color

  @doc group: "Color and effects"
  @doc """
  Apply a solid color, cycling palette or gradient to a picture.

  Unpainted shapes default to white. Supply a CSS color name, a
  `"#RRGGBB"` or `"#RRGGBBAA"` string, an RGB or RGBA tuple, or the result
  of `rgb/4` or `hsl/3`. A list cycles through the children of a group.
  Set `all: true` to replace existing fills.

  Use `from:` and `to:` or pass up to 16 evenly spaced colors with
  `angle:` for a linear gradient. For a radial highlight, use
  `around: true` or `around: {x, y, radius}` as in `droplet/1`.
  Color before repeating for separate gradients, or after layout
  for a single gradient across the whole composition.

  ```floret
  # A different gradient on each petal
  petal(32, 14)
  |> colored(from: :gold, to: :deeppink)
  |> repeat(9)
  |> in_fan()
  ```

  Move the same gradient to the end of the pipeline and it spans
  all nine petals. The top and bottom edges now have different colors.

  ```floret
  # One gradient across the flower
  petal(32, 14)
  |> repeat(9)
  |> in_fan()
  |> colored(from: :gold, to: :deeppink)
  ```

  For a rounded highlight, move the center of a radial gradient
  toward the upper left. The last number sets its radius.

  ```floret
  # A pearl lit from the upper left
  circle(26)
  |> colored([:white, :skyblue, :indigo],
    around: {-10, -10, 36}
  )
  ```
  """
  @spec colored(drawable(), color() | [color()], keyword()) :: picture()
  defdelegate colored(pic, colors, opts \\ []), to: Style

  @doc group: "Color and effects"
  @doc """
  Remove the fill and draw an outline. Try `outlined(:cyan, width: 2)`.

  ```floret
  # Nested turquoise outlines
  [9, 17, 25]
  |> Enum.map(&polygon(6, &1))
  |> outlined(:turquoise, width: 2)
  ```
  """
  @spec outlined(drawable(), color() | :auto, keyword()) :: picture()
  defdelegate outlined(pic, color \\ :auto, opts \\ []), to: Style

  @doc group: "Color and effects"
  @doc """
  Draw an outline while keeping the fill. Set its thickness with `width:`.

  ```floret
  # A coral heart with a gold border
  heart(36)
  |> colored(:coral)
  |> stroke(:gold, width: 2)
  ```
  """
  @spec stroke(drawable(), color() | :auto, keyword()) :: picture()
  defdelegate stroke(pic, color \\ :auto, opts \\ []), to: Style

  @doc group: "Color and effects"
  @doc """
  Set the opacity of a layer from 0 (invisible) to 1 (opaque).

  Opacity applies to the composed layer. Map over the children first
  to see overlapping areas through each other.

  ```floret
  # Three levels of opacity
  [0.25, 0.5, 1]
  |> Enum.map(&opacity(circle(10), &1))
  |> in_row(gap: 4)
  |> colored(:orchid)
  ```
  """
  @spec opacity(drawable(), number()) :: picture()
  defdelegate opacity(pic, alpha \\ 0.5), to: Style

  @doc group: "Color and effects"
  @doc """
  Give a picture a soft halo. Try `glowing(4, color: :cyan)`.

  Set `color:` to choose a separate color for the halo.

  ```floret
  # A bright halo around a cyan star
  star(7, 24)
  |> colored(:cyan)
  |> glowing(3)
  ```
  """
  @spec glowing(drawable(), number() | keyword(), keyword()) :: picture()
  def glowing(pic, size \\ 4, opts \\ [])

  def glowing(pic, opts, []) when is_list(opts),
    do: Style.glowing(pic, Keyword.get(opts, :size, 4), Keyword.delete(opts, :size))

  def glowing(pic, size, opts), do: Style.glowing(pic, size, opts)

  @doc group: "Color and effects"
  @doc """
  Soften the picture with a blur of the given size.

  ```floret
  # The same disc in and out of focus
  dot = colored(circle(12), :coral)

  [dot, blurred(dot, 3)]
  |> in_row(gap: 3)
  |> show(margin: 2)
  ```
  """
  @spec blurred(drawable(), number()) :: picture()
  defdelegate blurred(pic, size \\ 2), to: Style

  @doc group: "Color and effects"
  @doc """
  Mix overlapping colors using `:screen`, `:multiply`, `:overlay`, `:lighten`, `:darken` or `:difference`.

  The blend mode applies to a layer against what has already been
  drawn. To mix neighbors, apply it to the individual children.

  ```floret
  # Three discs mixing light
  circle(18)
  |> move(up: 11)
  |> repeat(3)
  |> in_fan()
  |> colored([:red, :lime, :blue])
  |> Enum.map(&blended(&1, :screen))
  |> group()
  ```
  """
  @spec blended(drawable(), :screen | :multiply | :overlay | :lighten | :darken | :difference) ::
          picture()
  defdelegate blended(pic, mode \\ :screen), to: Style

  @doc group: "Color and effects"
  @doc """
  Add a drop shadow. Try `shadowed(right: 2, down: 3, blur: 4, opacity: 0.5)`.

  The defaults are `right: 0`, `down: 2`, `blur: 3`, `color: :black` and
  `opacity: 0.4`.

  ```floret
  # A star casting a shadow
  star(5, 25)
  |> colored(:gold)
  |> shadowed(right: 3, down: 4, blur: 2)
  |> show(background: :slateblue)
  ```
  """
  @spec shadowed(drawable(), keyword()) :: picture()
  defdelegate shadowed(pic, opts \\ []), to: Style

  @doc group: "Color and effects"
  @doc """
  Keep only the portion inside a mask picture. The default mask is a circle.

  The mask determines the layout box of the result.

  ```floret
  # Diagonal stripes cut into a heart
  rect(76, 5)
  |> repeat(13)
  |> in_column(gap: 1)
  |> colored([:gold, :coral, :hotpink])
  |> rotate(-25)
  |> clipped_by(heart(52))
  ```
  """
  @spec clipped_by(drawable(), drawable() | nil) :: picture()
  defdelegate clipped_by(pic, mask \\ nil), to: Style

  @doc group: "Color and effects"
  @doc """
  Repeat a wedge around the origin. Set `mirror: false` to skip reflections.

  Choose 2 to 256 slices. By default each slice includes a reflection.

  ```floret
  # A mirrored rosette
  ellipse(9, 16)
  |> rotate(25)
  |> move(up: 18, right: 6)
  |> colored(from: :gold, to: :coral)
  |> kaleidoscope(6)
  ```
  """
  @spec kaleidoscope(drawable(), 2..256, keyword()) :: picture()
  defdelegate kaleidoscope(pic, slices \\ 6, opts \\ []), to: Style

  @doc group: "Color and effects"
  @doc """
  Add fading copies of an animation. Set the time between copies with `gap:` in seconds.

  Use 1 to 256 copies. The default gap is one fifteenth of a second.

  ```floret
  # A comet with fading echoes
  circle(5)
  |> colored(:turquoise)
  |> orbit(radius: 24, every: 3)
  |> trail(9, gap: 0.09)
  ```
  """
  @spec trail(drawable(), non_neg_integer(), keyword()) :: picture()
  defdelegate trail(pic, count \\ 5, opts \\ []), to: Style

  @doc group: "Motion"
  @doc """
  Convert a beat count to seconds. Try `beats(4, bpm: 90)`. The default tempo is 120 bpm.

  Each motion has its own clock. Choose `every:` for seconds or
  `beats:` with an optional `bpm:`. Supplying both periods raises an error.

  ```elixir
  beats(4, bpm: 90) # 2.6666666666666665
  ```

  The heart pulses four times while the dot makes one trip around it.
  This works in silence. Use `beat/1` to follow recorded music.

  ```floret
  # Four heartbeats per orbit
  bar = beats(4, bpm: 90)

  [
    heart(20)
    |> colored(:hotpink)
    |> pulse(beats: 1, bpm: 90),
    circle(3) |> orbit(radius: 24, every: bar)
  ]
  ```
  """
  @spec beats(number(), keyword()) :: float()
  def beats(count \\ 1, opts \\ []), do: Motion.beats(count, Keyword.validate!(opts, bpm: 120)[:bpm])

  @doc group: "Motion"
  @doc """
  Rotate continuously around the origin. Set seconds per turn with `every: 4` or reverse with `clockwise: false`.

  Spin after moving a shape to carry it around the origin. For a
  circular path that keeps the shape upright, use `orbit/2`.
  Named motions also accept `beats:` with optional `bpm:`, a start
  offset in seconds via `delay:`, and `ease:` set to `:linear`,
  `:smooth`, `:snap` or `:bounce`.

  ```floret
  # A spinning windmill
  triangle(16)
  |> move(up: 15)
  |> repeat(4)
  |> in_fan()
  |> colored([:gold, :turquoise])
  |> spin(every: 5)
  ```
  """
  @spec spin(drawable(), keyword()) :: picture()
  def spin(pic, opts \\ []), do: Motion.apply_word(pic, :spin, opts)

  @doc group: "Motion"
  @doc """
  Grow and shrink in a loop. Try `pulse(to: 1.5, every: 2)` or `pulse(height: 3, from: :bottom)`.

  The default scale is 1.2 and the period is one second. Use
  `width:` or `height:` for individual axes, and `from:` for the anchor.

  ```floret
  # A beating heart
  heart(28)
  |> colored(:hotpink)
  |> pulse(to: 1.35, every: 1)
  ```
  """
  @spec pulse(drawable(), keyword()) :: picture()
  def pulse(pic, opts \\ []), do: Motion.apply_word(pic, :pulse, opts)

  @doc group: "Motion"
  @doc """
  Rock back and forth by an angle in degrees. Try `sway(by: 15, every: 2)`.

  The default amplitude is ten degrees on either side. A full
  back-and-forth cycle takes two seconds.

  ```floret
  # A petal swaying about its base
  petal(36, 10)
  |> colored(:turquoise)
  |> sway(by: 32, every: 3)
  |> show(size: {84, 84})
  ```
  """
  @spec sway(drawable(), keyword()) :: picture()
  def sway(pic, opts \\ []), do: Motion.apply_word(pic, :sway, opts)

  @doc group: "Motion"
  @doc """
  Move along a circle while keeping the picture upright. Try `orbit(radius: 30, every: 4)`.

  The default radius is the larger side of the layout box.
  One orbit takes four seconds by default.

  ```floret
  # An upright moon orbiting a star
  sun = colored(star(8, 12), :gold)
  moon = orbit(circle(4), radius: 24)

  group([sun, moon])
  ```
  """
  @spec orbit(drawable(), keyword()) :: picture()
  def orbit(pic, opts \\ []), do: Motion.apply_word(pic, :orbit, opts)

  @doc group: "Motion"
  @doc """
  Cycle between two opacity levels. Try `fade(from: 1, to: 0.2, every: 2)`.

  ```floret
  # A star fading in and out
  star(6, 28)
  |> colored(:gold)
  |> fade(to: 0.12, every: 3)
  ```
  """
  @spec fade(drawable(), keyword()) :: picture()
  def fade(pic, opts \\ []), do: Motion.apply_word(pic, :fade, opts)

  @doc group: "Motion"
  @doc """
  Flash between opacity levels and fade back. Set the period with `every:` in seconds.

  The default period is half a second. Try `fade/2` for a gradual
  transition in both directions.

  ```floret
  # A slow pulse of starlight
  star(4, 20)
  |> colored(:gold)
  |> flash(from: 0.3, every: 3)
  ```
  """
  @spec flash(drawable(), keyword()) :: picture()
  def flash(pic, opts \\ []), do: Motion.apply_word(pic, :flash, opts)

  @doc group: "Motion"
  @doc """
  Bounce upward and return. Try `bounce(height: 20, every: 1)`.

  The default height is 20 units and the period is one second.

  ```floret
  # A ball bouncing above a line
  ball =
    circle(6)
    |> colored(:coral)
    |> bounce(height: 24, ease: :bounce)

  [ball, move(line(36), down: 7)]
  |> show(margin: 5)
  ```
  """
  @spec bounce(drawable(), keyword()) :: picture()
  def bounce(pic, opts \\ []), do: Motion.apply_word(pic, :bounce, opts)

  @doc group: "Motion"
  @doc """
  Glide to an offset and back. Try `drift(right: 30, up: 10, every: 4)`.

  The default excursion is one picture width to the right over
  a four-second cycle. Combine directions as in `move/2`.

  ```floret
  # A cloud sliding left and right
  ellipse(16, 8)
  |> colored(:skyblue)
  |> drift(right: 36, every: 4)
  |> show(margin: 6)
  ```
  """
  @spec drift(drawable(), keyword()) :: picture()
  def drift(pic, opts \\ []), do: Motion.apply_word(pic, :drift, opts)

  @doc group: "Motion"
  @doc """
  Cycle through two or more colors. Try `shift_color([:cyan, :gold, :coral], every: 3)`.

  Use `from:` and `to:` for two colors. The loop returns from the last
  color to the first. The default cycle lasts four seconds.

  ```floret
  # A disc cycling through three colors
  circle(18)
  |> shift_color(
    [:gold, :deeppink, :cyan],
    every: 6
  )
  ```
  """
  @spec shift_color(drawable(), [color()] | keyword(), keyword()) :: picture()
  def shift_color(pic, colors, opts \\ []) do
    {colors, opts} =
      if colors != [] and Keyword.keyword?(colors) do
        colors = Keyword.merge(colors, opts)
        {[colors[:from] || :crimson, colors[:to] || :navy], Keyword.drop(colors, [:from, :to])}
      else
        {colors, opts}
      end

    Motion.apply_word(pic, :shift_color, Keyword.put(opts, :colors, colors))
  end

  @doc group: "Motion"
  @doc """
  Shift an animation later by the given number of seconds.

  Delay offsets the clock of an already looping motion. Use a
  nonnegative number. For a group, see `one_by_one/2`.

  ```floret
  # Two hearts half a cycle apart
  beat = pulse(heart(18), every: 2)

  [beat, delay(beat, 1)]
  |> in_row(gap: 6)
  |> colored(:coral)
  ```
  """
  @spec delay(drawable(), number()) :: picture()
  defdelegate delay(pic, seconds), to: Motion

  @doc group: "Motion"
  @doc """
  Stagger a group's motion across its pieces. Use `gap:` in seconds or spread them over one cycle.

  Call immediately after applying a motion. Each child moves around
  its own center. By default the delays span one period with equal
  spacing. Pass `gap:` to set the time between neighbors in seconds.

  ```floret
  # A traveling wave of bouncing dots
  circle(4)
  |> repeat(9)
  |> in_row(gap: 3)
  |> colored([:turquoise, :orchid])
  |> bounce(height: 22, every: 2)
  |> one_by_one()
  |> show(margin: 5)
  ```
  """
  @spec one_by_one(drawable(), keyword()) :: picture()
  defdelegate one_by_one(pic, opts \\ []), to: Motion

  @doc group: "Motion"
  @doc """
  Sample a callback over one loop. Pass a picture and a function or try `animate(3, fn t -> circle(1 + t) end)`.

  The callback receives a fraction from 0 up to, but excluding, 1.
  It should return a picture or an enumerable of pictures. Floret
  samples it once at build or evaluation time. Use pure functions.

  Use `animate` when you can say where everything is at time `t`.
  Use `simulate/4` when the next frame depends on the previous one
  or on the player's input.

  The default is 30 frames per second. Specify `[every: 3, fps: 12]`
  to change it. Each sampled track allows up to 3,600 frames.
  The player accepts up to 7,200 unique sampled frames across tracks.
  The playground stops an evaluation after five seconds. Use a named
  motion such as `spin/2` for long, continuous loops.

  ```floret
  # A disc expanding as it fades
  animate(3, fn t ->
    circle(3 + 24 * t)
    |> colored(:cyan)
    |> opacity(1 - t)
  end)
  ```

  A lower frame rate makes individual steps visible. Four seconds
  at three frames per second gives the hand twelve positions.

  ```floret
  # A clock that ticks in twelve steps
  ticks =
    circle(2)
    |> repeat(12)
    |> in_ring(radius: 26)

  animate([every: 4, fps: 3], fn t ->
    hand =
      rect(3, 20)
      |> colored(:coral)
      |> move(up: 10)
      |> rotate(360 * t)

    [ticks, hand, circle(3)]
  end)
  ```
  """
  @spec animate(number() | keyword(), (float() -> drawable())) :: picture()
  @spec animate(drawable(), (picture(), float() -> drawable())) :: picture()
  def animate(pic_or_opts, fun) do
    if is_number(pic_or_opts) or Keyword.keyword?(pic_or_opts) do
      Motion.animate(nothing(), pic_or_opts, fun)
    else
      Motion.animate(pic_or_opts, [], fun)
    end
  end

  @doc group: "Motion"
  @doc """
  Animate a picture with a function of the picture and time fraction. Set seconds or `[every: 3, fps: 30]`.

  The function receives the original picture and the fraction of
  the loop. Each frame starts from that same picture. See `animate/2`
  for the sampling options.

  ```floret
  # A dot tracing a figure eight
  circle(4)
  |> colored(:gold)
  |> animate(4, fn dot, t ->
    a = 2 * :math.pi() * t
    x = 40 * :math.sin(a)
    y = 18 * :math.sin(2 * a)
    move(dot, x, y)
  end)
  |> trail(8)
  |> show(margin: 5)
  ```
  """
  @spec animate(drawable(), number() | keyword(), (picture(), float() -> drawable())) :: picture()
  defdelegate animate(pic, opts, fun), to: Motion

  @doc group: "Motion"
  @doc """
  Step a state from frame to frame and draw it. Pass a starting state, a step function and a view.

  Use `animate/2` when you can say where everything is at time `t`.
  Use `simulate` when the next frame depends on the previous one or
  on the player's input.

  The step function receives the state and an input map. It returns
  the next state, or `{:halt, state}` to stop. The view function
  draws one state. A ball needs its height and its speed. Each step
  lets gravity change the speed and the speed change the height.

  ```floret
  # A ball that falls and bounces
  fall = fn {y, speed}, %{dt: dt} ->
    speed = speed + 400 * dt
    y = y + speed * dt
    if y > 40, do: {40, -0.85 * speed}, else: {y, speed}
  end

  {-40, 0}
  |> simulate(fall, fn {y, _} ->
    circle(6) |> colored(:coral) |> move(0, y)
  end)
  |> show(size: {60, 100})
  ```

  The input is a `t:frame_input/0` map with these fields:

    * `t` and `dt`, the time and the time step in seconds. `dt` is
      always `1 / fps`, even when a slow step lowers the frame rate.
    * `frame`, the number of the frame. The starting state is frame 0.
    * `pointer`, the pointer's position as `{x, y}` in drawing units,
      or `nil` when it is outside the picture.
    * `down`, which is `true` while the pointer is pressed.
    * `clicks`, the points clicked that no earlier step has seen.
    * `keys`, a `MapSet` of the keys held down, such as `"a"`,
      `" "` or `"ArrowLeft"`.
    * `pressed`, the keys that went down that no earlier step has
      seen.
    * `music`, what the player hears of the track from `play/3`:
      `volume`, `low`, `mid`, `high` and `pitch` from 0 to 1, and
      `beat`, which is `true` when a beat came that no earlier step
      has seen. Everything is zero until the music starts.

  Each click, key press and beat reaches exactly one step. The player
  shows one frame while the next is computed, so input reaches a step
  a frame or two after it happens.

  Choose **Open in playground** and move the pointer over the picture.
  The fireflies gather around it. Here they gather in the middle.

  ```floret
  # Fireflies that gather around the pointer
  flies = for i <- 1..16, do: {i * 13 - 110, rem(i * 37, 60) - 30}

  seek = fn flies, %{pointer: pointer, dt: dt} ->
    {px, py} = pointer || {0, 0}

    for {x, y} <- flies do
      jitter = fn -> 3 * :rand.uniform() - 1.5 end
      {x + (px - x) * dt + jitter.(), y + (py - y) * dt + jitter.()}
    end
  end

  flies
  |> simulate(seek, fn flies ->
    for {x, y} <- flies, do: circle(2.5) |> colored(:gold) |> move(x, y)
  end, fps: 15, seconds: 4)
  |> show(size: {240, 100})
  ```

  Leave out the view to draw the state itself. A list draws its items
  on top of each other. Other values use `Floret.Drawable`, so a
  struct can describe its own appearance.

  ```floret
  # A flower that grows a petal four times a second
  grow = fn flower, %{frame: n} ->
    petal =
      petal(30, 12)
      |> colored(:orchid)
      |> move(up: 15)
      |> rotate(n * 30)

    if n == 12, do: {:halt, [petal | flower]}, else: [petal | flower]
  end

  [circle(7) |> colored(:gold)]
  |> simulate(grow, fps: 4, seconds: 5)
  |> show(size: {100, 100})
  ```

  In the playground the simulation keeps running while the preview
  shows it. Click the picture before pressing keys. Run starts over.
  Moving a slider keeps the current state unless the starting state
  changed. Read sliders at the top of the sketch or in the view. A
  slider that only the step reads gets no control and keeps its
  default. The preview footer shows the frame rate and how long each
  step takes. When a step needs longer than a frame, the frame rate
  drops while `dt` stays the same.

  Elsewhere, such as in these docs, in `save/2` or inside another
  picture, a simulation plays its first `seconds:` without input. Each pre-rendered frame stores the whole drawing, so keep
  `seconds:` and `fps:` low for large drawings. The picture is framed
  around the starting state, or 200 by 200 when that is empty. Pass
  `show(size: {w, h})` for a drawing that moves or grows.

  Options:

    * `fps:` the steps per second, from 1 to 60. Defaults to 30.
    * `seconds:` how much to pre-render outside the playground.
      Defaults to 10.
    * `seed:` the starting seed for `:rand`. Defaults to 0, so every
      run without input looks the same.
  """
  @spec simulate(state, step(state), view(state) | nil | keyword(), keyword()) :: simulation()
        when state: term()
  def simulate(initial, step, view \\ nil, opts \\ []), do: Floret.Simulation.new(initial, step, view, opts)

  @doc group: "Inputs and sound"
  @doc """
  Return a number from zero to one, set with a slider. Try `opacity(pic, slider(:fade))`.

  This is shorthand for `slider(name, 0..1, step: 0.01)`. The playground
  shows the slider below the picture, starting at zero. Elsewhere the
  sketch uses zero. Choose **Open in playground** and drag **dim** to
  fade the petals.

  ```floret
  # Slide to dim the petals
  dim = slider(:dim)

  petal(20, 8)
  |> move(up: 12)
  |> repeat(9)
  |> in_fan()
  |> colored([:gold, :coral])
  |> opacity(1 - 0.8 * dim)
  ```
  """
  @spec slider(atom() | String.t()) :: float()
  defdelegate slider(name), to: Slider

  @doc group: "Inputs and sound"
  @doc """
  Return a number set with a slider. Try `repeat(pic, slider(:petals, 3..16, default: 6))`.

  A slider is an ordinary number, so use it anywhere a number fits:
  a count, a size, an angle or a color. In the playground, moving the
  slider runs the last submitted code again with the new number,
  including any side effects. Press **Run** to apply edits and reset the
  sliders. Saved files keep the current number and plain Elixir uses the
  default. Documentation previews show a still for each step of a small
  range, and the default otherwise.

  Use an atom or nonempty string as the name, and an increasing
  range. The first value and the range's stride are the default
  starting point and step. Override them with `default:` and `step:`.
  The default must lie on a step inside the range. Use the same range,
  step and default each time you repeat a name.

  Use `slider(:angle, -90..90//15, default: 0)` for integer increments
  or `slider(:alpha, 0..1, step: 0.05, default: 0.8)` for decimals.
  Drag the slider below to change the petal count.

  ```floret
  # A flower with six petals by default
  petals = slider(:petals, 3..16, default: 6)

  droplet(32)
  |> move(up: 20)
  |> repeat(petals)
  |> in_fan()
  |> colored(:orchid)
  ```

  A motion such as `pulse/2` follows its own clock. To control a motion
  with your hand, use a live input such as `mouse/1` with `by/2`.
  """
  @spec slider(atom() | String.t(), Range.t(), keyword()) :: number()
  defdelegate slider(name, range, opts \\ []), to: Slider

  @doc group: "Inputs and sound"
  @doc """
  Follow the pointer horizontally with `mouse(:x)` or vertically with `mouse(:y)`.

  Left to right and top to bottom each run from zero to one.
  Move across the picture, drag a finger over it or focus it and
  use the arrow keys. Each `by/2` controls the motion just before it.

  ```floret
  # Steer a star with both axes
  star(5, 9)
  |> colored(:gold)
  |> move(left: 48, up: 24)
  |> drift(right: 96)
  |> by(mouse(:x))
  |> drift(down: 48)
  |> by(mouse(:y))
  |> show(size: {120, 70})
  ```

  The axes can control any two motions. Move right to turn the petals
  and down to change their color. Every copy reads the same inputs.

  ```floret
  # Twist and tint a pinwheel
  petal(25, 10)
  |> sway(by: 100)
  |> by(mouse(:x))
  |> shift_color([:turquoise, :hotpink])
  |> by(mouse(:y))
  |> move(up: 8)
  |> repeat(12)
  |> in_fan()
  |> show(size: {120, 70})
  ```
  """
  @spec mouse(:x | :y) :: input()
  defdelegate mouse(axis), to: Input

  @doc group: "Inputs and sound"
  @doc """
  Create a live keyboard input. Try `by(key("x"))` after a motion.

  Focus the picture and press **A**, **S** or **D**, or tap the buttons
  below it. Each press sends one star straight to its largest size.
  The input falls from one to zero over half a second, even if you
  hold the key down.

  ```floret
  # Play three stars with A, S and D
  ["a", "s", "d"]
  |> Enum.map(fn letter ->
    star(5, 10)
    |> pulse(to: 1.8)
    |> by(key(letter))
  end)
  |> in_row(gap: 4)
  |> colored([:coral, :gold, :plum])
  |> show(margin: 4)
  ```

  In the playground, click the preview to leave the editor before
  pressing a key. See `toggle/1` to keep a change after a press.
  """
  @spec key(String.t() | atom()) :: input()
  defdelegate key(name), to: Input

  @doc group: "Inputs and sound"
  @doc """
  Switch a motion between its endpoints on successive presses of a key.

  Focus the heart and press **S**, or tap **S** below it. The heart
  grows and turns gold. Press again to return to the smaller orchid
  heart. Both motions share one switch.

  ```floret
  # One switch for color and size
  switch = toggle("s")

  heart(28)
  |> shift_color([:orchid, :gold])
  |> by(switch)
  |> pulse(to: 1.6)
  |> by(switch)
  ```
  """
  @spec toggle(String.t() | atom()) :: input()
  defdelegate toggle(name), to: Input

  @doc group: "Inputs and sound"
  @doc """
  Follow microphone volume, or select `:low`, `:mid`, `:high` or `:pitch`.

  Choose **Use microphone** and allow access. Hum a low note to grow
  the turquoise flower on the left. Try a soft “sss” sound to grow
  the coral flower on the right. Replace `mic(band)` with `mic()`
  to make both flowers respond to the overall volume.

  ```floret
  # Flowers for low and high sounds
  [:low, :high]
  |> Enum.map(fn band ->
    petal(12, 6)
    |> repeat(8)
    |> in_fan()
    |> pulse(to: 2)
    |> by(mic(band))
  end)
  |> in_row(gap: 6)
  |> colored([:turquoise, :coral])
  |> show(margin: 4)
  ```

  This preview processes sound locally without recording or uploading it.
  Choose **Stop microphone**, scroll away or switch tabs to stop listening.
  To try frequency bands without microphone access, see `music/1`.
  """
  @spec mic(feature()) :: input()
  def mic(feature \\ :volume), do: Input.audio(:mic, feature)

  @doc group: "Inputs and sound"
  @doc """
  Follow a track's volume or select `:low`, `:mid`, `:high` or `:pitch`. Attach the track with `play/3`.

  Choose **Play loop**. The gold disc grows with the bass while
  the outer ring responds to higher sounds. Try `music()` for
  the overall volume or `bands/2` for finer control.

  ```floret
  # Bass in the center, treble outside
  [
    circle(8)
    |> colored(:gold)
    |> pulse(to: 2)
    |> by(music(:low)),
    ring(19, 2)
    |> colored(:orchid)
    |> pulse(to: 1.5)
    |> by(music(:high))
  ]
  |> play("assets/groove.mp3")
  ```
  """
  @spec music(feature()) :: input()
  def music(feature \\ :volume), do: Input.audio(:music, feature)

  @doc group: "Inputs and sound"
  @doc """
  Create an input that follows the beat of `:mic` or `:music`.

  Each detected beat sends the input to one, then it falls back to zero.
  The heart jumps to its largest size and shrinks. Compare with
  `on_beat/2`, which starts a motion at the beginning of its cycle.

  ```floret
  # A heart that follows the drums
  heart(24)
  |> colored(:hotpink)
  |> pulse(to: 1.6)
  |> by(beat(:music))
  |> play("assets/groove.mp3")
  ```
  """
  @spec beat(source()) :: input()
  defdelegate beat(source \\ :mic), to: Input

  @doc group: "Inputs and sound"
  @doc """
  Return one input per frequency band. Try `bands(:music, 16)` with `Enum.map/2`. Choose 1 to 64 bands.

  The inputs run from low to high frequencies. Each bar grows upward
  from the same baseline. Use the same band count throughout a picture.

  ```floret
  # A twelve-band spectrum
  bands(:music, 12)
  |> Enum.map(fn band ->
    rect(5, 4)
    |> pulse(height: 10, from: :bottom)
    |> by(band)
  end)
  |> in_row(gap: 2)
  |> colored([:turquoise, :skyblue, :orchid])
  |> show(margin: 4)
  |> play("assets/groove.mp3")
  ```
  """
  @spec bands(source(), 1..64) :: [input()]
  defdelegate bands(source, count), to: Input

  @doc group: "Inputs and sound"
  @doc """
  Drive a motion with a live input. Try `circle() |> pulse() |> by(mouse(:x))`. The player uses the input's position from zero to one.

  Apply `by/2` immediately after the motion. The input can come from
  the pointer, a key or audio, and it keeps working in standalone HTML.
  A slider is an ordinary number, so pass it to a function such as
  `rotate/3` instead. `by/2` raises an error if it receives a number.

  Here the pointer controls the size while the rotation uses its own
  clock. Move across the picture from left to right.

  ```floret
  # Move across to resize the spinning star
  star(7, 12)
  |> colored(:gold)
  |> pulse(to: 2.5)
  |> by(mouse(:x))
  |> spin(every: 8)
  ```
  """
  @spec by(drawable(), input()) :: picture()
  defdelegate by(pic, input), to: Input, as: :drive

  @doc group: "Inputs and sound"
  @doc """
  Trigger the motion on a click. Use `toggle: true` to switch it on and off.

  Tap a ball. Putting the trigger before `repeat/2` lets each ball
  bounce independently. Put it after `in_row/2` to bounce the whole row.

  ```floret
  # Three balls that bounce separately
  circle(10)
  |> bounce(height: 18, every: 0.6)
  |> when_clicked()
  |> repeat(3)
  |> in_row(gap: 8)
  |> colored([:coral, :gold, :turquoise])
  |> show(margin: 5)
  ```
  """
  @spec when_clicked(drawable(), keyword()) :: picture()
  def when_clicked(pic, opts \\ []), do: Input.trigger(pic, %{turn: :click}, opts)

  @doc group: "Inputs and sound"
  @doc """
  Run the motion while the pointer is over the picture.

  Hover over a flower or hold a finger on it. The circle behind the
  petals keeps the flower spinning as the gaps pass under the pointer.
  Move away to return the flower to its starting angle.

  ```floret
  # Two spinning flowers
  petals =
    petal(20, 10)
    |> repeat(6)
    |> in_fan()
    |> colored([:gold, :coral])

  [colored(circle(21), :indigo), petals]
  |> group()
  |> spin(every: 2)
  |> while_hovered()
  |> repeat(2)
  |> in_row(gap: 8)
  |> show(margin: 4)
  ```
  """
  @spec while_hovered(drawable()) :: picture()
  def while_hovered(pic), do: Input.trigger(pic, %{turn: :hover}, [])

  @doc group: "Inputs and sound"
  @doc """
  Trigger a motion with a key outside the editor. Try `when_pressed("x", toggle: true)`.

  Focus the picture or tap the buttons. **Z** starts one turn on the
  left. **X** keeps the right windmill turning until you press it again,
  then it finishes its current turn. Compare with `toggle/1`, which
  switches between two positions.

  ```floret
  # Turn once with Z or loop with X
  fan =
    triangle(14)
    |> move(up: 12)
    |> repeat(4)
    |> in_fan()
    |> colored([:gold, :coral])
    |> spin(every: 1.5)

  [
    when_pressed(fan, "z"),
    when_pressed(fan, "x", toggle: true)
  ]
  |> in_row(gap: 6)
  |> show(margin: 4)
  ```
  """
  @spec when_pressed(drawable(), String.t() | atom(), keyword()) :: picture()
  def when_pressed(pic, key, opts \\ []), do: Input.trigger(pic, %{turn: :key, key: Input.key_name(key)}, opts)

  @doc group: "Inputs and sound"
  @doc """
  Trigger a motion on the beat of `:mic` or `:music`.

  The star makes one short hop per detected beat. The `every:` option
  sets the length of the hop. A new beat restarts it.

  ```floret
  # A star hopping to the beat
  star(5, 12)
  |> colored(:gold)
  |> bounce(height: 18, every: 0.3)
  |> on_beat(:music)
  |> show(margin: 4)
  |> play("assets/groove.mp3")
  ```
  """
  @spec on_beat(drawable(), source()) :: picture()
  def on_beat(pic, from \\ :mic) when from in [:mic, :music], do: Input.trigger(pic, %{turn: :beat, from: from}, [])

  @doc group: "Inputs and sound"
  @doc """
  Play a sound with a trigger. Use a MIDI note from 0 to 127 or a sound such as `:bell` or `:kick`.

  Put `sounding/2` directly after `when_clicked/2`, `while_hovered/1`,
  `when_pressed/3` or `on_beat/2`. The player synthesizes each sound
  in the browser. Tap the pads from left to right to hear a kick,
  a clap and a hi-hat. Other sounds include `:pop`, `:snare` and `:bell`.

  ```floret
  # Play three drum pads
  [:kick, :clap, :hat]
  |> Enum.map(fn sound ->
    circle(12)
    |> pulse(to: 1.2, every: 0.2)
    |> when_clicked()
    |> sounding(sound)
  end)
  |> in_row(gap: 4)
  |> colored([:coral, :gold, :turquoise])
  |> show(margin: 4)
  ```

  Turn the pads into a small instrument by passing note numbers.
  These five bars play C, D, E, G and A. Add 12 to each note to
  move the melody up one octave.

  ```floret
  # Tap a melody on five bars
  [60, 62, 64, 67, 69]
  |> Enum.map(fn note ->
    rect(12, 110 - note)
    |> flash(from: 0.65, every: 0.4)
    |> when_clicked()
    |> sounding(note)
  end)
  |> in_row(gap: 3)
  |> colored([
    :gold, :coral, :hotpink, :orchid, :skyblue
  ])
  |> show(margin: 4)
  ```
  """
  @spec sounding(picture(), sound()) :: picture()
  defdelegate sounding(pic, sound), to: Input

  @doc group: "Canvas and export"
  @doc """
  Frame the drawing and set display options. Try `show(background: :navy, size: {360, 200})`.

  By default, Floret centers the origin in a square large enough for
  the drawing and its motion. Choose a frame with one of these options.

  * `size: {width, height}` keeps the origin centered on a fixed canvas.
  * `margin: 5` fits the drawing's bounds with five units of padding.
  * `view: {x, y, width, height}` sets the top-left corner and dimensions.

  The default background is `"#070812"`. Use `:transparent` for
  a transparent canvas. A fixed size leaves space around the star
  even after it moves away from the origin.

  ```floret
  # A star right of the canvas center
  star(6, 24)
  |> colored(:gold)
  |> move(right: 26)
  |> show(
    size: {140, 90},
    background: "#5132b4"
  )
  ```

  **Crop and texture.** The bottom edge of this view lies at
  `y = 0`, so only the upper half of the sun is visible. Change
  `view:` to `margin: 5` to see the whole disc. Set `grain: true`
  for a light texture or choose a strength from zero to one.

  ```floret
  # A grainy sunrise
  circle(28)
  |> colored(from: :gold, to: :deeppink)
  |> show(
    view: {-36, -42, 72, 42},
    background: "#41205d",
    grain: 0.4
  )
  ```

  ### Screen effects

  The five effects below apply to the entire canvas. Each accepts
  `true` for its default strength, a number from zero to one such as
  `slider(:glitch, 0..1, step: 0.1)`, or a live input such as `mouse/1`.
  They require WebGL. If it is
  unavailable the player draws the original picture with Canvas.

  **CRT.** Scan lines and curved edges give a glowing word the look
  of a tube monitor. Leave some space around the letters for the curve.

  ```floret
  # A green phosphor display
  text("ON AIR", size: 22, font: "monospace")
  |> colored(:palegreen)
  |> glowing(1.5)
  |> show(
    size: {120, 70},
    background: "#082923",
    crt: 0.85
  )
  ```

  **Glitch.** The strength shifts horizontal strips of the picture.
  In the playground, slide it to zero to see the original test pattern.
  With reduced motion enabled, press **Play** to see the pattern change.

  ```floret
  # Distort a TV test pattern
  amount = slider(:glitch, 0..1,
    step: 0.1,
    default: 0.8
  )

  rect(14, 50)
  |> repeat(7)
  |> in_row()
  |> colored([
    :white, :yellow, :cyan, :lime,
    :magenta, :red, :blue
  ])
  |> show(
    size: {120, 70},
    glitch: amount
  )
  ```

  **Chromatic separation.** Move from left to right over the rings
  to pull the red, green and blue channels apart. The color fringes
  are easiest to see against a dark background.

  ```floret
  # Split white rings into colors
  [8, 16, 24]
  |> Enum.map(&ring(&1, 3))
  |> show(
    size: {96, 56},
    chromatic: mouse(:x)
  )
  ```

  **Pixelation.** Move up and down over the heart to change the size
  of the blocks. The underlying heart keeps the same dimensions.

  ```floret
  # A pixel heart
  blocks = mouse(:y)

  heart(42)
  |> colored(:hotpink)
  |> show(
    size: {96, 56},
    pixelated: blocks
  )
  ```

  **Feedback.** Each frame keeps a fading, slightly transformed
  copy of the previous one. Watch the dots leave spiral trails.
  Compare this with `trail/3`, which repeats one picture at earlier
  points in its animation.

  ```floret
  # Three orbiting lights leave trails
  circle(3)
  |> move(up: 15)
  |> repeat(3)
  |> in_fan()
  |> colored([:gold, :coral, :cyan])
  |> spin(every: 3)
  |> show(size: {96, 56}, feedback: 0.88)
  ```
  """
  @spec show(simulation(), keyword()) :: simulation()
  @spec show(drawable() | scene(), keyword()) :: scene()
  defdelegate show(pic, opts \\ []), to: Scene, as: :new

  @doc group: "Inputs and sound"
  @doc """
  Loop an audio track. Pass a path under `assets/` or an audio data URI and optional `volume:` from 0 to 1.

  Choose **Play loop** to start the four-second sample. In the
  playground, click the preview to start audio. Try replacing the path
  with `"assets/afterglow.mp3"` for a 90-second electronic track at 128 BPM.
  For a standalone HTML export, use an audio data URI.

  ```floret
  # The petals grow with the volume
  petal(16, 6)
  |> repeat(10)
  |> in_fan()
  |> colored([:coral, :gold])
  |> pulse(to: 1.8)
  |> by(music())
  |> play("assets/groove.mp3", volume: 0.5)
  ```

  A simulation keeps the track running across its frames, and each
  step hears it in `input.music`. See `simulate/4`.
  """
  @spec play(simulation(), String.t(), keyword()) :: simulation()
  @spec play(drawable() | scene(), String.t(), keyword()) :: scene()
  defdelegate play(pic, src, opts \\ []), to: Scene

  @doc group: "Motion"
  @doc """
  Freeze a picture at the given time in seconds.

  The default time is 0. A four-second orbit starts at the top and
  reaches the right edge after one second.

  ```floret
  # The dot at three o'clock
  dot =
    circle(5)
    |> colored(:coral)
    |> orbit(radius: 24, every: 4)
    |> at(1)

  group([ring(24, 1), dot])
  ```
  """
  @spec at(scene() | simulation(), number()) :: scene()
  @spec at(drawable(), number()) :: picture()
  defdelegate at(pic, seconds \\ 0), to: Floret.Frame

  @doc group: "Geometry"
  @doc """
  Generate smooth values between 0 and 1. Set `seed:` for reproducible noise and `loop:` for a repeating cycle.

  Nearby coordinates yield similar values. The three coordinates and
  seed default to zero. Within `animate/2`, use `noise(x, loop: t, radius: 2)`
  for a continuous loop with matching endpoints. The default radius is 1.

  ```floret
  # A ridge made from nearby samples
  ridge =
    for x <- 0..60 do
      {x, 24 * noise(x / 10, seed: 5)}
    end

  ridge
  |> path(smooth: true)
  |> stroke(:turquoise, width: 2)
  |> show(margin: 4)
  ```
  """
  @spec noise(number() | keyword(), number() | keyword(), number() | keyword(), keyword()) ::
          float()
  def noise(x \\ 0, y \\ 0, z \\ 0, opts \\ [])
  def noise(opts, 0, 0, []) when is_list(opts), do: noise(0, 0, 0, opts)
  def noise(x, opts, 0, []) when is_list(opts), do: noise(x, 0, 0, opts)
  def noise(x, y, opts, []) when is_list(opts), do: noise(x, y, 0, opts)
  def noise(x, y, z, opts), do: Floret.Noise.value(x, y, z, opts)

  @doc group: "Canvas and export"
  @doc """
  Return an SVG string. Use `at:` to select a frame in seconds.

  An SVG captures one frame with live inputs at rest. Grain, audio
  and WebGL effects are omitted. See `save/2` for downloads.

  ```elixir
  heart(28)
  |> pulse()
  |> to_svg(at: 0.5)
  ```
  """
  @spec to_svg(drawable() | scene() | simulation(), keyword()) :: String.t()
  defdelegate to_svg(pic, opts \\ []), to: Floret.SVG, as: :render

  @doc group: "Canvas and export"
  @doc """
  Return a standalone HTML string with the animation and its player.

  The file contains the scene and the asobi player. It runs without
  the editor or the Elixir runtime. Sliders keep the numbers they had
  when the file was saved, with no slider controls. Inputs used with
  `by/2` remain live. Use a data URI for any audio track.

  ```elixir
  petal(20, 8)
  |> repeat(8)
  |> in_fan()
  |> spin()
  |> to_html()
  ```
  """
  @spec to_html(drawable() | scene() | simulation()) :: String.t()
  defdelegate to_html(pic), to: Floret.Export, as: :html

  @doc group: "Canvas and export"
  @doc """
  Prepare a download. End the sketch with `save("art.svg")` for a still or `save("loop.html")` for an animation.

  The playground offers the file for download. A `.svg` file captures
  one frame and a `.html` file preserves playback. In a local Elixir
  program, write the returned value explicitly.

  ```elixir
  file = save(spin(star()), "star.html")
  File.write!(file.name, file.data)
  ```

  ```floret
  # The star saved to a still SVG
  star(6, 24)
  |> colored(:gold)
  |> save("sun.svg")
  ```
  """
  @spec save(drawable() | scene() | simulation(), String.t()) :: export()
  defdelegate save(pic, name), to: Floret.Export, as: :file
end
