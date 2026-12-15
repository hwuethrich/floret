defmodule FloretWeb.GuideLive.Chapters.Shapes do
  @moduledoc "Shapes and layers."
  use FloretWeb, :html

  import FloretWeb.GuideComponents

  def render(assigns) do
    ~H"""
    <p>
      A shape is a value. You can put it in a list, give it a name or reuse it
      in several drawings. Each operation returns a new picture.
    </p>
    <h3>Compare sizes</h3>
    <p>
      A circle takes a radius and a square takes a side length.
      The first two shapes below are both 20 units wide.
      The ring takes an outer radius and a thickness.
    </p>
    <.example name={:shapes} alt="A circle, square and star above a heart, hexagon and ring" />
    <p>
      <code>ellipse(12, 20)</code>
      takes two radii. <code>rect(12, 20)</code>
      takes a width and a height. Try <code>triangle()</code>, <code>petal()</code>
      or <code>text("Hello")</code> in the same grid.
    </p>
    <h3>Stack a badge</h3>
    <p>
      <code>group</code> draws the list from back to front. Both shapes start at
      the center, so the gold star sits on the disc. Reverse the list and the disc hides the star.
    </p>
    <.example name={:layers} alt="A gold star centered on a violet disc" />
    <p>
      Keep the list and change the layout. Try <code>in_row([disc, badge], gap: 4)</code>
      to put the star on the right, or <code>in_column([disc, badge])</code> to put it below the disc.
    </p>
    <h3>Draw your own path</h3>
    <p phx-no-curly-interpolation>
      <code>line()</code>, <code>wave()</code> and <code>arc()</code> draw strokes.
      For a custom curve, pass points to <code>path([{0, 0}, {20, 8}, {40, 0}], smooth: true)</code>.
      Add <code>closed: true</code> to fill it.
    </p>
    """
  end
end
