defmodule FloretWeb.GuideLive.Chapters.Data do
  @moduledoc "Drawing values."
  use FloretWeb, :html

  import FloretWeb.GuideComponents

  alias FloretWeb.GuideLive.ComparisonComponent
  alias FloretWeb.GuideLive.Examples

  def render(assigns) do
    ~H"""
    <p>
      What should <code>8</code> look like? <code>draw(8)</code> makes a circle with
      radius 8. Put quotes around it and <code>draw("8")</code> gives you the digit.
      The type of the value tells <code>draw/1</code> which picture to make.
    </p>
    <h3>Mix numbers and text</h3>
    <p>
      Give <code>draw/1</code> a list and it draws each item in a row.
      Here the number becomes a turquoise disc, the string becomes a violet digit
      and the atom <code>:eight</code> becomes a gold word.
    </p>
    <.example name={:types} alt="A turquoise disc, the violet digit 8 and the word eight in gold" />
    <p>
      A string stays together as one label. The atom loses its leading colon.
      Floret skips <code>0</code> and <code>nil</code>. Use <code>"0"</code> to show the digit.
    </p>
    <h3>Choose the lettering</h3>
    <p>
      Use <code>text/2</code> to set the size and font. The first letter below
      uses the default typeface. The last word uses a larger serif font.
    </p>
    <.example name={:lettering} alt="A white I, a coral heart and the word Elixir in gold serif type" />
    <p>
      The heart and the word are already pictures, so <code>draw/1</code> places
      them alongside the first letter. Try <code>font: "monospace"</code> or
      change <code>size: 24</code> in the playground.
    </p>
    <h3>Draw the same list three ways</h3>
    <p>
      Switch between <strong>Discs</strong>, <strong>Labels</strong> and <strong>Bars</strong>.
      Watch the gold 3 change from a radius to a digit to a height.
    </p>
    <.live_component
      module={ComparisonComponent}
      id="example-values"
      options={Examples.options(:values)}
      label="How to draw the numbers"
      alt="One, two and three in turquoise, violet and gold"
    />
    <p>
      <code>Enum.map/2</code>
      applies the same function to each item. <code>&amp;text/1</code>
      writes the numbers as labels. <code>&amp;rect(1, &amp;1)</code>
      makes each bar one unit wide and takes its height
      from the list. <code>in_row/2</code> sets the spacing and alignment.
    </p>
    <h3>Make a jellyfish swim</h3>
    <p>
      Watch the pink jellyfish. By the time the gold one finishes a single swim cycle,
      the pink one has finished two. They share the same drawing code.
      Each <code>Jelly</code> struct carries its own color and period in seconds.
    </p>
    <.example
      name={:jellyfish}
      animated
      height={450}
      alt="Three glowing jellyfish with wavy tentacles. The pink one swims fastest, the gold one slowest."
    />
    <p>
      The <code>Floret.Drawable</code>
      protocol tells <code>draw/1</code>
      how to
      draw each item. For a <code>Jelly</code>, it calls the function inside <code>defimpl</code>. Pattern matching binds the color to
      <code>ink</code>
      and the period to <code>t</code>.
    </p>
    <p>
      <code>pulse</code>
      squeezes the jellyfish as <code>drift</code>
      lifts it.
      Both use <code>every: t</code>
      to keep the movements together.
      The five tentacles follow the same rhythm, but <code>one_by_one()</code>
      starts each one a little later. Pause to see the ripple.
    </p>
    <p phx-no-curly-interpolation>
      The first <code>%Jelly{}</code>
      uses the defaults from <code>defstruct</code>.
      The other two set their own colors and periods. Try setting all three periods to <code>3</code>
      in the playground to make them swim in sync. Then add
      <code>%Jelly{color: :violet, period: 5}</code> to the list for a fourth swimmer.
    </p>
    """
  end
end
