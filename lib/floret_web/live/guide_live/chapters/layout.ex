defmodule FloretWeb.GuideLive.Chapters.Layout do
  @moduledoc "Layout and transforms."
  use FloretWeb, :html

  import FloretWeb.GuideComponents

  alias FloretWeb.GuideLive.ComparisonComponent
  alias FloretWeb.GuideLive.Examples

  def render(assigns) do
    ~H"""
    <p>
      A layout chooses where each picture goes. A transform changes a picture’s
      position, size or orientation. The origin is the center of the canvas.
      Positive x goes right and positive y goes down.
    </p>
    <h3>Arrange the same 24 dots</h3>
    <p>
      <code>[first | dots]</code> puts the gold dot at the head of the list.
      Switch layouts and follow it from the top left of the grid to the top of the ring
      and the center of the spiral. Only the layout line changes.
    </p>
    <.live_component
      module={ComparisonComponent}
      id="example-layout"
      options={Examples.options(:layout)}
      label="Dot layout"
      alt="Twenty-four dots starting with a gold dot"
    />
    <p>
      For a single line use <code>in_row(gap: 2)</code> or <code>in_column()</code>.
      For a repeatable random arrangement use <code>scattered(seed: 5)</code>.
    </p>
    <h3>Move before you turn</h3>
    <p>
      Move a bar 22 units above the center, then rotate copies around the origin.
      The offset leaves a hole in the sunburst. Without the move, every bar crosses the center.
    </p>
    <.example name={:rays} alt="Sixteen coral and gold rays around an empty center" />
    <p>
      <code>move(10, -5)</code>
      moves right 10 and up 5. Try <code>rotate(45, around: :bottom)</code>
      to pivot on the lower edge, or <code>scale(2)</code>
      to double both dimensions. <code>mirror()</code>
      reverses left and right. <code>flip()</code> reverses top and bottom.
    </p>
    <p>
      Groups work with <code>Enum</code>
      too. Add <code>|&gt; Enum.take_every(2) |&gt; group()</code>
      after the last line to keep just the eight gold rays in their original positions.
    </p>
    """
  end
end
