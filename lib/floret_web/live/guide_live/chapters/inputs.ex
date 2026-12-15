defmodule FloretWeb.GuideLive.Chapters.Inputs do
  @moduledoc "Interactive inputs."
  use FloretWeb, :html

  alias FloretWeb.GuideLive.InputComponent

  def render(assigns) do
    ~H"""
    <p>
      A motion usually plays on a loop. Add <code>by(input)</code>
      and you choose how far it moves. Try the controls here or copy a sketch into the <.link patch={
        Router.playground_path()
      }>playground</.link>.
    </p>
    <h3>Twist a pinwheel</h3>
    <p>
      Drag <strong>Twist</strong> from 0 to 1. Each petal pivots around its base,
      turning through 90 degrees. Stop anywhere along the way to hold that shape.
    </p>
    <.live_component
      module={InputComponent}
      id="input-pinwheel"
      name={:pinwheel}
      alt="Twelve turquoise, violet and gold petals turning together"
    />
    <p>
      The slider controls one petal before <code>repeat(12)</code> makes copies.
      All twelve share the same input. In the playground, hover over the preview to see the slider.
    </p>
    <h3>Make the eyes follow you</h3>
    <p>
      Move across the eyes or drag a finger over them. You can also focus the picture
      and use the arrow keys. Each pupil starts a little above and left of center.
      <code>mouse(:x)</code>
      moves it right and <code>mouse(:y)</code> moves it down.
    </p>
    <.live_component
      module={InputComponent}
      id="input-eyes"
      name={:eyes}
      pointer
      alt="Two eyes that follow your pointer. Use the arrow keys to move the pupils."
    />
    <p>
      Each <code>by</code> controls the motion just before it. Both eyes use the
      same two inputs, so they look in the same direction.
    </p>
    <h3>Read a number in Elixir</h3>
    <p>
      Slide <strong>Points</strong> to 9. The star has nine points and its color sits
      halfway between gold and pink. One slider does both jobs.
    </p>
    <.live_component
      module={InputComponent}
      id="input-points"
      name={:points}
      alt="A gold star gaining points and turning pink as the slider increases"
    />
    <p>
      <code>value(points)</code>
      gives Elixir the integer 9 to build the star. <code>by(points)</code>
      gives the player the slider’s position, 0.5.
      Only sliders have a value you can read in Elixir.
    </p>
    <p>
      Moving a slider read with <code>value/1</code> runs your sketch again.
      In a downloaded HTML file, the point count stays fixed at the number you chose.
      You can still change the color because <code>by/2</code> runs in the player.
    </p>
    <h3>Tap a key or flip a switch</h3>
    <p>
      Press the buttons below, or focus either button and use <kbd>A</kbd> and <kbd>S</kbd>.
      The coral heart beats once. The turquoise heart stays large until you press again.
    </p>
    <.live_component
      module={InputComponent}
      id="input-keys"
      name={:keys}
      keys={[{"a", "Pulse"}, {"s", "Toggle"}]}
      alt="A coral heart that pulses once and a turquoise heart that toggles between two sizes"
    />
    <p>
      <code>key("a")</code>
      briefly goes to 1 and falls back to 0. <code>toggle("s")</code>
      remembers which end of the motion you chose.
      When you copy this sketch into the playground, click the preview to leave the editor
      before using the keys.
    </p>
    """
  end
end
