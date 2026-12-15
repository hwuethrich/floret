defmodule FloretWeb.GuideLive.Chapters.Patterns do
  @moduledoc "Patterns with Elixir."
  use FloretWeb, :html

  import FloretWeb.GuideComponents

  def render(assigns) do
    ~H"""
    <p>
      When the pieces of a pattern differ, use an Elixir expression to describe
      what changes. A single number can control several features at once.
    </p>
    <h3>Draw a series with <code>for</code></h3>
    <p>
      The comprehension builds a list of ten rings. Each new ring grows four units
      in radius and shifts its center 1.5 units to the right. Look at the gaps
      on the left and right edges of the drawing.
    </p>
    <.example
      name={:ripples}
      alt="Ten rings shifting from turquoise to pink, packed closer together on the left"
    />
    <p>
      The right edge travels 5.5 units per ring. The left edge travels just 2.5.
      Try replacing <code>1.5 * i</code> with <code>4 * i</code> so all the left edges
      meet at one point. Remove the move entirely for concentric rings.
    </p>
    <h3>Use the same fraction for size and color</h3>
    <p>
      Start counting at zero and divide each index by the number of dots.
      The first dot gets <code>t = 0</code>, the next gets <code>1 / 24</code>
      and the last gets <code>23 / 24</code>. Pass the list to <code>in_ring</code>
      to space the dots evenly around a circle.
    </p>
    <.example
      name={:wheel}
      alt="A ring of dots that grow clockwise and travel through the color wheel"
    />
    <p>
      Multiplying by 360 turns the fraction into a hue. The last dot reaches
      345 degrees, one step short of repeating the first red dot.
      Change <code>count</code> to <code>12</code> and the colors
      still cover the whole wheel.
    </p>
    <p>
      To change an existing picture, use <code>Enum.with_index/2</code>.
      Its callback receives each part and its zero-based index. Open <strong>Spiral galaxy</strong>
      in the playground to see how the index makes the inner stars twist more than the outer ones.
    </p>
    """
  end
end
