defmodule FloretWeb.GuideLive.Chapters.Masks do
  @moduledoc "Masks and blends."
  use FloretWeb, :html

  import FloretWeb.GuideComponents

  def render(assigns) do
    ~H"""
    <p>
      When pictures overlap, you can use one picture to choose which parts of
      another stay visible, or mix their colors where they meet.
    </p>
    <h3>Cut a shape out of stripes</h3>
    <p>
      Stack twelve bars and tilt the whole stack. The heart acts as a mask. <code>clipped_by</code>
      keeps the stripes inside the heart and leaves
      the gaps between them transparent.
    </p>
    <.example name={:stripes} alt="A heart filled with diagonal gold, coral and pink stripes" />
    <p>
      Move <code>rotate(-25)</code> below <code>clipped_by</code> in the
      pipeline. Now the heart itself tilts along with the stripes.
      Try <code>ring(28, 10)</code> as a mask to leave a hole in the middle.
    </p>
    <h3>Mix three beams of light</h3>
    <p>
      A solid disc normally hides what’s behind it. With <code>:screen</code>,
      overlapping colors get brighter. Look for yellow where red meets green,
      cyan where green meets blue and magenta where blue meets red.
    </p>
    <.example
      name={:lights}
      alt="Overlapping red, green and blue circles with a white center and three secondary colors"
    />
    <p>
      <code>&amp;blended(&amp;1, :screen)</code>
      is short for <code>fn disc -&gt; blended(disc, :screen) end</code>. <code>Enum.map</code>
      applies it to each disc in the fan. <code>group()</code>
      combines the resulting list into one picture, keeping each disc in place.
      A single <code>blended(:screen)</code> after grouping
      would blend the finished group with the background.
    </p>
    """
  end
end
