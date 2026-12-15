defmodule Pipette do
  @moduledoc """
  Compose shapes, data and animation as Elixir values. Coordinates increase
  to the right and down. Angles are clockwise degrees, periods are seconds.

      import Pipette

      1..12
      |> Enum.map(&star(5, &1))
      |> in_ring(radius: 48)
      |> colored([:gold, :coral])
      |> spin(every: 6)

  A plain list of pictures layers them in order. Use draw/1 for a row
  of values or in_grid/2, in_ring/2 and friends for other layouts.
  """
  alias Pipette.Color
  alias Pipette.Geometry
  alias Pipette.Input
  alias Pipette.Layout
  alias Pipette.Motion
  alias Pipette.Picture
  alias Pipette.Scene
  alias Pipette.Shapes
  alias Pipette.Style

  @doc "Draw numbers as discs, text as labels and enumerables as rows. Try `draw([1, 2, 3])`. Implement `Pipette.Drawable` to draw a struct."
  @spec draw(term()) :: Picture.t()
  defdelegate draw(value), to: Pipette.Drawable

  @doc "Return an empty picture that takes up no room in a layout."
  defdelegate nothing(), to: Picture, as: :empty

  @doc "Reserve a blank rectangle in a layout. Height defaults to the width."
  defdelegate space(width \\ 10, height \\ nil), to: Shapes

  @doc "Draw a filled circle centered at the origin. The radius is half the diameter."
  defdelegate circle(radius \\ 10), to: Shapes

  @doc "Draw an ellipse with horizontal radius `rx` and vertical radius `ry`."
  defdelegate ellipse(rx \\ 15, ry \\ 10), to: Shapes

  @doc "Draw a rectangle centered at the origin with the given width and height."
  defdelegate rect(width \\ 30, height \\ 20), to: Shapes

  @doc "Draw a square centered at the origin with the given side length."
  def square(size \\ 20), do: rect(size, size)

  @doc "Draw an equilateral triangle pointing upward."
  defdelegate triangle(side \\ 20), to: Shapes

  @doc "Draw a regular polygon. The radius runs from the center to a vertex."
  defdelegate polygon(sides \\ 6, radius \\ 10), to: Shapes

  @doc "Draw a star. Use `inner:` to set the radius of the gaps between points."
  defdelegate star(points \\ 5, radius \\ 10, opts \\ []), to: Shapes

  @doc "Draw a heart with the given width."
  defdelegate heart(size \\ 20), to: Shapes

  @doc "Draw an upright drop of the given height with a curved tip and a round base."
  defdelegate drop(height \\ 20), to: Shapes

  @doc "Draw a petal extending upward from the origin. Try `petal() |> repeat(8) |> in_fan()`."
  defdelegate petal(length \\ 20, width \\ 10), to: Shapes

  @doc "Draw a ring with the given outer radius and thickness."
  defdelegate ring(radius \\ 20, thickness \\ 4), to: Shapes

  @doc "Draw a horizontal line. Use `stroke(:gold, width: 2)` to style it."
  defdelegate line(length \\ 20), to: Shapes

  @doc "Draw a wave with the given length, height and number of cycles."
  defdelegate wave(length \\ 100, height \\ 10, waves \\ 3), to: Shapes

  @doc ~s{Draw text in a local font. Try `text("Hello", size: 24, font: "Georgia")`.}
  defdelegate text(value, opts \\ []), to: Shapes

  @doc "Connect a list of `{x, y}` points. Options include `closed:`, `smooth:` and `center:`."
  defdelegate path(points, opts \\ []), to: Shapes

  @doc "Draw an arc from `from:` to `to:` in clockwise degrees from the top. Defaults to 0 through 180."
  def arc(radius \\ 20, opts \\ [])
  def arc(opts, []) when is_list(opts), do: Shapes.arc(20, opts)
  def arc(radius, opts), do: Shapes.arc(radius, opts)

  @doc "Layer an enumerable of pictures from back to front, preserving their positions."
  defdelegate group(items), to: Picture, as: :coerce

  @doc "Return a list of 0 to 10,000 copies. Pipe it into a layout such as `in_ring()`."
  defdelegate repeat(pic, count \\ 2), to: Layout

  @doc "Arrange items horizontally with `gap:` and `align:` set to `:top`, `:center` or `:bottom`."
  def in_row(items, opts \\ []), do: Layout.line(items, :row, opts)

  @doc "Stack items with `gap:` and `align:` set to `:left`, `:center` or `:right`."
  def in_column(items, opts \\ []), do: Layout.line(items, :column, opts)

  @doc "Arrange items in equal cells. Try `in_grid(columns: 4, gap: 2)`."
  defdelegate in_grid(items, opts \\ []), to: Layout

  @doc "Place item centers on a circle. Try `in_ring(radius: 30, facing_out: true)`."
  defdelegate in_ring(items, opts \\ []), to: Layout

  @doc "Rotate each item around the origin, preserving offsets. Set the angular span with `over: 180`."
  defdelegate in_fan(items, opts \\ []), to: Layout

  @doc "Distribute items along a golden-angle spiral. Increase `spacing:` to spread them out."
  defdelegate in_spiral(items, opts \\ []), to: Layout

  @doc "Scatter pieces in a rectangle with a repeatable seed. Try `scattered(over: {120, 80}, seed: 5)`."
  defdelegate scattered(items, opts \\ []), to: Layout

  @doc "Return the layout box as `{x, y, width, height}`, including room for motion."
  def bounds(pic), do: Picture.coerce(pic).box

  @doc "Return the width of the layout box, including room for motion."
  def width(pic), do: Geometry.width(bounds(pic))

  @doc "Return the height of the layout box, including room for motion."
  def height(pic), do: Geometry.height(bounds(pic))

  @doc "Translate a picture with directional offsets. Try `move(right: 10, up: 5)`."
  defdelegate move(pic, offsets), to: Picture

  @doc "Translate by `dx` and `dy`. Positive values move right and down."
  defdelegate move(pic, dx, dy), to: Picture

  @doc "Turn clockwise in degrees. Use `around: :center` to rotate about the picture’s center."
  defdelegate rotate(pic, degrees \\ 45, opts \\ []), to: Picture

  @doc "Resize uniformly or set `width:` and `height:` factors separately. Use `from:` to choose an anchor."
  defdelegate scale(pic, factor \\ 2, opts \\ []), to: Picture

  @doc "Reflect left to right across the vertical axis through the origin."
  def mirror(pic), do: scale(pic, width: -1)

  @doc "Reflect top to bottom across the horizontal axis through the origin."
  def flip(pic), do: scale(pic, height: -1)

  @doc "Make a color from red, green and blue channels (0–255) and optional alpha (0–1)."
  defdelegate rgb(r, g, b, alpha \\ 1), to: Color

  @doc "Make a color from hue in degrees and saturation and lightness in percent."
  defdelegate hsl(hue, saturation \\ 70, lightness \\ 50), to: Color

  @doc """
  Apply a color or cycling palette. Try `colored(from: :gold, to: :coral, angle: 90)`
  for a gradient, or `colored([:gold, :coral, :red], around: {0, 0, 20})`
  for a radial gradient with a center and radius.
  """
  defdelegate colored(pic, colors, opts \\ []), to: Style

  @doc "Remove the fill and draw an outline. Try `outlined(:cyan, width: 2)`."
  defdelegate outlined(pic, color \\ :auto, opts \\ []), to: Style

  @doc "Draw an outline while keeping the fill. Set its thickness with `width:`."
  defdelegate stroke(pic, color \\ :auto, opts \\ []), to: Style

  @doc "Set the opacity of a layer from 0 (invisible) to 1 (opaque)."
  defdelegate opacity(pic, alpha \\ 0.5), to: Style

  @doc "Give a picture a soft halo. Try `glowing(4, color: :cyan)`."
  def glowing(pic, size \\ 4, opts \\ [])

  def glowing(pic, opts, []) when is_list(opts),
    do: Style.glowing(pic, Keyword.get(opts, :size, 4), Keyword.delete(opts, :size))

  def glowing(pic, size, opts), do: Style.glowing(pic, size, opts)

  @doc "Soften the picture with a blur of the given size."
  defdelegate blurred(pic, size \\ 2), to: Style

  @doc "Mix overlapping colors using `:screen`, `:multiply`, `:overlay`, `:lighten`, `:darken` or `:difference`."
  defdelegate blended(pic, mode \\ :screen), to: Style

  @doc "Add a drop shadow. Try `shadowed(right: 2, down: 3, blur: 4, opacity: 0.5)`."
  defdelegate shadowed(pic, opts \\ []), to: Style

  @doc "Keep only the portion inside a mask picture. The default mask is a circle."
  defdelegate clipped_by(pic, mask \\ nil), to: Style

  @doc "Repeat a wedge around the origin. Set `mirror: false` to skip reflections."
  defdelegate kaleidoscope(pic, slices \\ 6, opts \\ []), to: Style

  @doc "Add fading copies of an animation. Set the time between copies with `gap:` in seconds."
  defdelegate trail(pic, count \\ 5, opts \\ []), to: Style

  @doc "Convert a beat count to seconds. Try `beats(4, bpm: 90)`. The default tempo is 120 bpm."
  def beats(count \\ 1, opts \\ []), do: Motion.beats(count, Keyword.validate!(opts, bpm: 120)[:bpm])

  @doc "Rotate continuously around the origin. Set seconds per turn with `every: 4` or reverse with `clockwise: false`."
  def spin(pic, opts \\ []), do: Motion.apply_word(pic, :spin, opts)

  @doc "Grow and shrink in a loop. Try `pulse(to: 1.5, every: 2)` or `pulse(height: 3, from: :bottom)`."
  def pulse(pic, opts \\ []), do: Motion.apply_word(pic, :pulse, opts)

  @doc "Rock back and forth by an angle in degrees. Try `sway(by: 15, every: 2)`."
  def sway(pic, opts \\ []), do: Motion.apply_word(pic, :sway, opts)

  @doc "Move along a circle while keeping the picture upright. Try `orbit(radius: 30, every: 4)`."
  def orbit(pic, opts \\ []), do: Motion.apply_word(pic, :orbit, opts)

  @doc "Cycle between two opacity levels. Try `fade(from: 1, to: 0.2, every: 2)`."
  def fade(pic, opts \\ []), do: Motion.apply_word(pic, :fade, opts)

  @doc "Flash between opacity levels and fade back. Set the period with `every:` in seconds."
  def flash(pic, opts \\ []), do: Motion.apply_word(pic, :flash, opts)

  @doc "Bounce upward and return. Try `bounce(height: 20, every: 1)`."
  def bounce(pic, opts \\ []), do: Motion.apply_word(pic, :bounce, opts)

  @doc "Glide to an offset and back. Try `drift(right: 30, up: 10, every: 4)`."
  def drift(pic, opts \\ []), do: Motion.apply_word(pic, :drift, opts)

  @doc "Cycle through two or more colors. Try `shift_color([:cyan, :gold, :coral], every: 3)`."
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

  @doc "Shift an animation later by the given number of seconds."
  defdelegate delay(pic, seconds), to: Motion

  @doc "Stagger a group's motion across its pieces. Use `gap:` in seconds or spread them over one cycle."
  defdelegate one_by_one(pic, opts \\ []), to: Motion

  @doc "Sample a callback over one loop. Pass a picture and a function or try `animate(3, fn t -> circle(1 + t) end)`."
  def animate(pic_or_opts, fun) do
    if is_number(pic_or_opts) or Keyword.keyword?(pic_or_opts) do
      Motion.animate(nothing(), pic_or_opts, fun)
    else
      Motion.animate(pic_or_opts, [], fun)
    end
  end

  @doc "Animate a picture with a function of the picture and time fraction. Set seconds or `[every: 3, fps: 30]`."
  defdelegate animate(pic, opts, fun), to: Motion

  @doc "Create a slider from zero to one. Use `by(slider(:size))` to control a motion in the player."
  @spec slider(atom() | String.t()) :: Input.t()
  defdelegate slider(name), to: Input

  @doc "Create a slider with a range. Try `slider(:petals, 3..16, default: 6)` and read its number with `value/1`."
  @spec slider(atom() | String.t(), Range.t(), keyword()) :: Input.t()
  defdelegate slider(name, range, opts \\ []), to: Input

  @doc """
  Read a slider's number in Elixir. Use `repeat(value(petals))` to change the number of copies.

  Moving a slider read with `value/1` evaluates the last submitted sketch again.
  Outside the playground the result is the default, initially the start of the range.
  """
  @spec value(Input.t()) :: number()
  defdelegate value(input), to: Input

  @doc "Follow the pointer horizontally with `mouse(:x)` or vertically with `mouse(:y)`."
  defdelegate mouse(axis), to: Input

  @doc "Create a live keyboard input. Try `by(key(\"x\"))` after a motion."
  defdelegate key(name), to: Input

  @doc "Switch a motion between its endpoints on successive presses of a key."
  defdelegate toggle(name), to: Input

  @doc "Follow microphone volume, or select `:low`, `:mid`, `:high` or `:pitch`."
  def mic(feature \\ :volume), do: Input.audio(:mic, feature)

  @doc "Follow a track's volume or select `:low`, `:mid`, `:high` or `:pitch`. Attach the track with `play/3`."
  def music(feature \\ :volume), do: Input.audio(:music, feature)

  @doc "Create an input that follows the beat of `:mic` or `:music`."
  defdelegate beat(source \\ :mic), to: Input

  @doc "Return one input per frequency band. Try `bands(:music, 16)` with `Enum.map/2`. Choose 1 to 64 bands."
  defdelegate bands(source, count), to: Input

  @doc "Drive a motion with a live input. Try `circle() |> pulse() |> by(mouse(:x))`. The player uses the input's position from zero to one."
  defdelegate by(pic, input), to: Input, as: :drive

  @doc "Trigger the motion on a click. Use `toggle: true` to switch it on and off."
  def when_clicked(pic, opts \\ []), do: Input.trigger(pic, %{turn: :click}, opts)

  @doc "Run the motion while the pointer is over the picture."
  def while_hovered(pic), do: Input.trigger(pic, %{turn: :hover}, [])

  @doc "Trigger a motion with a key outside the editor. Try `when_pressed(\"x\", toggle: true)`."
  def when_pressed(pic, key, opts \\ []), do: Input.trigger(pic, %{turn: :key, key: Input.key_name(key)}, opts)

  @doc "Trigger a motion on the beat of `:mic` or `:music`."
  def on_beat(pic, from \\ :mic) when from in [:mic, :music], do: Input.trigger(pic, %{turn: :beat, from: from}, [])

  @doc "Play a sound with a trigger. Use a MIDI note from 0 to 127 or a sound such as `:bell` or `:kick`."
  defdelegate sounding(pic, sound), to: Input

  @doc "Frame the drawing and set display options. Try `show(background: :navy, size: {360, 200})`."
  defdelegate show(pic, opts \\ []), to: Scene, as: :new

  @doc "Attach an audio track. Pass a URL or data URI and optional `volume:` from 0 to 1."
  defdelegate play(pic, src, opts \\ []), to: Scene

  @doc "Freeze a picture at the given time in seconds."
  defdelegate at(pic, seconds \\ 0), to: Pipette.Frame

  @doc "Generate smooth values between 0 and 1. Set `seed:` for reproducible noise and `loop:` for a repeating cycle."
  def noise(x \\ 0, y \\ 0, z \\ 0, opts \\ [])
  def noise(opts, 0, 0, []) when is_list(opts), do: noise(0, 0, 0, opts)
  def noise(x, opts, 0, []) when is_list(opts), do: noise(x, 0, 0, opts)
  def noise(x, y, opts, []) when is_list(opts), do: noise(x, y, 0, opts)
  def noise(x, y, z, opts), do: Pipette.Noise.value(x, y, z, opts)

  @doc "Return an SVG string. Use `at:` to select a frame in seconds."
  defdelegate to_svg(pic, opts \\ []), to: Pipette.SVG, as: :render

  @doc "Return a standalone HTML string with the animation and its player."
  defdelegate to_html(pic), to: Pipette.Export, as: :html

  @doc ~s{Prepare a download. End the sketch with `save("art.svg")` for a still or `save("loop.html")` for an animation.}
  defdelegate save(pic, name), to: Pipette.Export, as: :file
end
