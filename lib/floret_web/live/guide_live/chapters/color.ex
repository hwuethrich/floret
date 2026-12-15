defmodule FloretWeb.GuideLive.Chapters.Color do
  @moduledoc "Color and effects."
  use FloretWeb, :html

  import FloretWeb.GuideComponents

  def render(assigns) do
    ~H"""
    <p>
      <code>colored</code>
      accepts names like <code>:gold</code>, hex strings, <code>rgb(255, 80, 60)</code>
      and <code>hsl(180)</code>.
      An unpainted shape starts out white.
    </p>
    <h3>Repeat a palette</h3>
    <p>
      Pass a list to paint the pieces in order. The fourth petal returns to gold.
      With 15 petals, each of the three colors appears five times.
    </p>
    <.example
      name={:palette}
      alt="A fifteen-petal flower with a repeating gold, coral and pink pattern"
    />
    <h3>Paint across the whole flower</h3>
    <p>
      With <code>from:</code>
      and <code>to:</code>, one gradient spans the entire group. <code>angle:</code>
      sets its direction in degrees. The glow follows the colors beneath it.
    </p>
    <.example
      name={:gradient}
      alt="The same flower glowing with a continuous diagonal gradient from gold to deep pink"
    />
    <p>
      Swap <code>angle: 45</code>
      for <code>around: true</code>
      to spread color from the center outward.
      Apply <code>opacity(0.5)</code> after the glow to fade the whole result.
    </p>
    <h3>Keep or remove the fill</h3>
    <p>
      <code>stroke(:cyan, width: 2)</code>
      adds a border around a filled shape. <code>outlined(:cyan, width: 2)</code>
      leaves only the border. Try <code>blurred(2)</code>
      to soften an edge or <code>clipped_by(heart())</code> to cut out a silhouette.
    </p>
    <p>
      Give a layer depth with <code>shadowed()</code>
      or brighten overlaps with <code>blended(:screen)</code>. Open <strong>Kaleidoscope</strong>
      in the playground
      to see how <code>kaleidoscope(6)</code> reflects a single shape around the center.
    </p>
    """
  end
end
