defmodule FloretWeb.GuideLive.Chapters.Editor do
  @moduledoc "Editor and runtime."
  use FloretWeb, :html

  def render(assigns) do
    ~H"""
    <p>
      Open a sketch under <strong>Examples</strong> or write your own.
      Begin with <code>import Floret</code> and leave the picture as the last expression.
      Each run starts with fresh variables.
    </p>
    <h3>Find a function</h3>
    <p>
      Type <code>spi</code>
      after a pipe to find <code>spin</code>. Type <code>Enum.</code>
      to explore functions in a module. Hover over a name to read its documentation.
    </p>
    <dl class="text-[15px] *:flex *:flex-wrap *:justify-between *:gap-2 *:border-b *:border-rule *:py-2.5 [&_dd]:m-0">
      <div>
        <dt>Run the sketch</dt><dd><kbd>⌘ / Ctrl</kbd> + <kbd>Enter</kbd></dd>
      </div>
      <div>
        <dt>Show suggestions</dt><dd><kbd>Ctrl</kbd> + <kbd>Space</kbd></dd>
      </div>
      <div>
        <dt>Browse suggestions</dt><dd><kbd>↑</kbd> <kbd>↓</kbd></dd>
      </div>
      <div>
        <dt>Insert a suggestion</dt><dd><kbd>Tab</kbd> or <kbd>Enter</kbd></dd>
      </div>
      <div>
        <dt>Close suggestions</dt><dd><kbd>Esc</kbd></dd>
      </div>
      <div>
        <dt>Show docs inside a call</dt><dd>
          <kbd>Ctrl</kbd> + <kbd>Shift</kbd> + <kbd>Space</kbd>
        </dd>
      </div>
    </dl>
    <h3>Keep your work</h3>
    <p>
      Opening an example puts your current code aside. Choose <strong>Restore my sketch</strong>
      in the examples menu to get it back. You can visit the guide and return without losing edits.
    </p>
    <p>
      Popcorn runs Elixir in your browser and Asobi draws the result. Only run code you trust,
      since a sketch can access this page’s JavaScript.
    </p>
    <p>
      If a sketch gets stuck, <strong>Reset runtime</strong> stops it and reloads the editor
      with your text, ready to edit. A normal page reload discards edits.
    </p>
    """
  end
end
