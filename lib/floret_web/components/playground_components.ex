defmodule FloretWeb.PlaygroundComponents do
  @moduledoc "The example picker, sketch editor and canvas preview."
  use FloretWeb, :html

  attr :groups, :list, required: true

  def examples(assigns) do
    ~H"""
    <div class="examples">
      <button id="examples" aria-expanded="false" aria-controls="choices">
        <.icon name={:examples} /> Examples <.icon name={:chevron} />
      </button>
      <div id="choices" hidden>
        <button id="restore" class="col-span-full text-berry" hidden>Restore my sketch</button>
        <section :for={group <- @groups} aria-labelledby={"#{group.id}-title"}>
          <h2 id={"#{group.id}-title"} class="p-2.5 text-[12px] text-muted">{group.title}</h2>
          <button
            :for={example <- group.examples}
            data-example={example.id}
            data-source={example.source}
          >
            {example.label}
          </button>
        </section>
      </div>
    </div>
    """
  end

  attr :initial_source, :string, required: true
  attr :state, :atom, required: true, values: [:ready, :busy, :error]
  attr :error, :string, default: nil

  def editor(assigns) do
    ~H"""
    <form
      id="editor"
      phx-submit="run"
      class="editor panel bg-white focus-within:border-blush-dark"
      aria-labelledby="file"
    >
      <div class="toolbar">
        <label id="file" for="source">
          <svg class="h-6 w-5.5 stroke-none" viewBox="0 0 24 24" stroke="none">
            <path fill="#6040b1" d="M14 1C10 4 4 12 5 17a7.4 7.4 0 0 0 14-1C20 11 13 9 14 1Z" />
            <path fill="#9270db" d="M14 1C12 9 8 12 10 18q2 4 7 2C11 26 5 18 7 13Z" />
            <path fill="#bd9ff2" d="M14 1C8 11 13 13 17 19q-5 2-7-4C9 11 12 5 14 1Z" />
          </svg>
          sketch.exs
        </label>
        <button
          id="run"
          type="submit"
          disabled={@state == :busy}
          aria-keyshortcuts="Control+Enter Meta+Enter"
        >
          <.icon name={:run} /> Run <kbd aria-hidden="true">⌘ ↵</kbd>
        </button>
      </div>
      <div id="code" class="code relative min-h-0 flex-1" phx-update="ignore">
        <pre id="numbers" aria-hidden="true"></pre>
        <pre id="highlight" aria-hidden="true"></pre>
        <textarea
          id="source"
          name="source"
          wrap="off"
          spellcheck="false"
          autocomplete="off"
          autocapitalize="off"
          autocorrect="off"
          aria-autocomplete="list"
          aria-controls="functions"
          aria-keyshortcuts="Control+Space Control+Shift+Space"
          aria-describedby="error"
        >{@initial_source}</textarea>
        <div id="assist" hidden>
          <div id="functions" role="listbox" aria-label="Functions" hidden></div>
          <div id="function-doc" role="tooltip" aria-live="polite"></div>
        </div>
      </div>
      <pre id="error" role="alert" hidden={is_nil(@error)}>{@error}</pre>
      <footer class="border-t border-rule">
        <span
          id="status"
          class="flex items-center gap-2.25 font-medium text-[#424354]"
          role="status"
          data-state={@state}
        >{label(@state)}</span>
        <span id="position" class="border-l border-rule pl-4.5 tabular-nums">Ln 1, Col 1</span>
        <button id="reset" type="button" class="ml-auto -mr-2.25 hover:bg-[#f5f5fa]">
          <.icon name={:reset} /> Reset runtime
        </button>
      </footer>
    </form>
    """
  end

  attr :sliders, :list, required: true
  attr :revision, :integer, required: true

  def preview(assigns) do
    ~H"""
    <section
      id="preview"
      class="preview panel bg-stage text-[#ededfb]"
      aria-labelledby="preview-title"
    >
      <div class="toolbar" id="preview-toolbar" phx-update="ignore">
        <h2 id="preview-title">
          <.icon name={:preview} /> Preview
        </h2>
        <button id="expand" aria-label="Expand preview" title="Expand preview">
          <.icon name={:expand} />
        </button>
      </div>
      <div id="player" class="contents" phx-update="ignore">
        <div id="stage" class="size-full min-h-0 flex-1" role="img" aria-label="Sketch preview"></div>
      </div>
      <.slider_controls id="sketch-controls" sliders={@sliders} revision={@revision} />
      <footer id="preview-footer" phx-update="ignore">
        <span id="swatches" class="flex items-center gap-1.5 overflow-hidden"></span>
        <a id="download" class="shrink-0 text-white underline-offset-3" hidden>Download</a>
        <span id="details" class="shrink-0 font-mono"></span>
      </footer>
    </section>
    """
  end

  defp label(:ready), do: "Ready"
  defp label(:busy), do: "Running…"
  defp label(:error), do: "Error"
end
