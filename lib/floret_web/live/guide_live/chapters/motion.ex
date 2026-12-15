defmodule FloretWeb.GuideLive.Chapters.Motion do
  @moduledoc "Motion and timing."
  use FloretWeb, :html

  import FloretWeb.GuideComponents

  def render(assigns) do
    ~H"""
    <p>
      A motion describes how a picture changes over time. <code>every:</code> is the
      duration of one loop in seconds. A smaller number makes it faster.
    </p>
    <h3>Turn a bounce into a wave</h3>
    <p>
      Each dot bounces 24 units in a two-second loop. <code>one_by_one()</code>
      spreads the start times evenly across that loop. Pause to compare neighboring dots.
    </p>
    <.example name={:bounce} animated alt="Nine dots taking turns bouncing to form a traveling wave" />
    <p>
      Remove <code>one_by_one()</code> in the playground and the row bounces as one.
      Try <code>pulse(to: 2)</code> to change size, <code>sway(by: 30)</code> to rock
      back and forth, or <code>trail(4)</code> to leave echoes.
    </p>
    <h3>Trigger a motion</h3>
    <p>
      For a trigger, add <code>when_clicked()</code>, <code>while_hovered()</code>
      or <code>when_pressed("x")</code>
      after the motion. For instance, <code>star() |&gt; flash(from: 0.3) |&gt; when_clicked()</code>
      lights up when clicked.
      Audio starts on interaction.
      Microphone sketches need browser permission.
    </p>
    <h3>Write a custom loop</h3>
    <p>
      Make a dot trace a figure eight. <code>animate</code> gives your function
      the original dot and a fraction <code>t</code> that goes from zero toward
      one over four seconds. Multiplying by <code>2 * :math.pi()</code> turns
      that fraction into one full turn in radians.
    </p>
    <.example
      name={:eight}
      animated
      alt="A gold dot trailing fading echoes along a sideways figure eight"
    />
    <p>
      The dot travels up and down twice for every trip from side to side and back.
      Change <code>2 * a</code> to <code>4 * a</code> and follow the trail through
      the two extra crossings.
    </p>
    <p>
      Floret samples the function before playback. The last sample falls just
      before the loop starts again. For a less regular path, try <code>y = 36 * noise(loop: t) - 18</code>. The noise returns smoothly to
      its starting value.
    </p>
    <p>
      For a color loop, try <code>circle() |&gt; shift_color([:gold, :coral])</code>.
      Add <code>|&gt; fade(to: 0.2)</code> to cycle between full and partial opacity.
    </p>

    <p>
      In <.link patch={Router.guide_path("inputs")}>Interactive inputs</.link>,
      try moving through a motion with your mouse, a slider or a key.
    </p>
    """
  end
end
