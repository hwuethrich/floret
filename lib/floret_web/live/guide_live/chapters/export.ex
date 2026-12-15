defmodule FloretWeb.GuideLive.Chapters.Export do
  @moduledoc "Canvas and downloads."
  use FloretWeb, :html

  import FloretWeb.GuideComponents

  def render(assigns) do
    ~H"""
    <p>
      The preview fits your drawing automatically. Use <code>show</code> to choose
      the canvas size, background and framing yourself.
    </p>
    <h3>Frame a picture</h3>
    <p>
      A 140 by 90 canvas has its origin in the middle. Moving the star right leaves
      space on the left without changing the frame.
    </p>
    <.example
      name={:canvas}
      alt="A gold six-pointed star to the right of center on a purple landscape canvas"
    />
    <p>
      Add <code>grain: true</code> for texture or <code>crt: 0.3</code> for a WebGL screen effect.
      These effects appear in the player and HTML exports.
    </p>
    <h3>Save one moment</h3>
    <p>
      The dot starts at the top and takes four seconds to orbit. At one second it has
      traveled a quarter turn clockwise. <code>at(1)</code> freezes it at the right edge.
    </p>
    <.example
      name={:snapshot}
      alt="A coral dot at the three o’clock position on a thin white ring"
    />
    <p>
      Run this code in the playground and click <strong>Download SVG</strong> below the preview.
      SVG saves a still without grain or screen effects. To share a moving picture, keep
      the motion, omit <code>at</code> and finish with <code>save("loop.html")</code>.
      The HTML file includes its own player.
    </p>
    """
  end
end
