defmodule FloretWeb.GuideLive.Chapters.Start do
  @moduledoc "Getting started."
  use FloretWeb, :html

  alias FloretWeb.GuideLive.FlowerComponent

  def render(assigns) do
    ~H"""
    <p>
      A Floret sketch is an Elixir expression that returns a picture. Start with
      <code>import Floret</code>
      so you can call drawing functions by name.
      Each pipe <code>|&gt;</code>
      passes the result on its left into the next function as its first argument.
    </p>
    <h3>Make a flower</h3>
    <p>
      <code>petal(34, 12)</code>
      draws one petal 34 units long and 12 units wide. <code>repeat</code>
      makes a list of copies and <code>in_fan</code>
      turns them around their shared base. Change the count
      and watch the petals spread out or overlap.
    </p>
    <.live_component module={FlowerComponent} id="flower-demo" />
    <p>
      <code>colored</code> alternates between coral and gold. Try an odd number of
      petals. Where the last petal meets the first, two coral petals touch.
    </p>
    <h3>Give it a spin</h3>
    <p>
      Copy the code into the <.link patch={Router.playground_path()}>playground</.link>
      and add <code>|&gt; spin(every: 8)</code>
      on a new line. Press <strong>Run</strong>
      or <kbd>⌘ / Ctrl</kbd>
      + <kbd>Enter</kbd>. The whole flower turns once every eight seconds.
    </p>
    <p>
      Your sketch stays in the editor while you read the guide. Copying an example leaves it untouched.
    </p>
    """
  end
end
