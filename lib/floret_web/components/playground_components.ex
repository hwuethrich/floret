defmodule FloretWeb.PlaygroundComponents do
  @moduledoc "The example picker, sketch editor and canvas preview."
  use FloretWeb, :html

  attr :groups, :list, required: true

  defp example_picker(assigns) do
    ~H"""
    <div id="file" class="relative -ml-2 flex min-w-0 items-center" phx-update="ignore">
      <.icon
        name="tabler-droplet-filled"
        class="pointer-events-none absolute left-2 size-5 text-[#6040b1] @max-[325px]:hidden md:size-5.5"
      />
      <select
        id="examples"
        title="Choose an example"
        aria-label="Examples"
        class={[
          "example-picker peer field-sizing-content h-9 min-w-0 cursor-pointer rounded-control border border-solid border-rule bg-white pr-7 pl-2 font-mono text-[13px] font-semibold text-ellipsis text-inherit @min-[325px]:pl-9 @min-[350px]:text-[15px] md:h-10",
          "hover:border-blush-dark hover:bg-paper focus-visible:outline-3 focus-visible:outline-offset-2 focus-visible:outline-focus"
        ]}
      >
        <option value="" hidden disabled>sketch.exs</option>
        <option id="restore" value="restore" hidden disabled>Restore my sketch</option>
        <optgroup :for={group <- @groups} label={group.title}>
          <option
            :for={example <- group.examples}
            value={example.id}
            data-source={example.source}
          >
            {example.id}.exs
          </option>
        </optgroup>
      </select>
      <.icon
        name="tabler-chevron-down"
        class="pointer-events-none absolute right-2 size-4 text-muted peer-open:rotate-180"
      />
    </div>
    """
  end

  defp panel_class, do: "flex flex-col overflow-hidden rounded-card shadow-panel md:rounded-panel"
  defp toolbar_class, do: "flex h-(--bar) shrink-0 items-center justify-between pr-2.5 pl-3.75 md:pl-5.5"
  defp footer_class, do: "flex h-11 shrink-0 items-center justify-between gap-4.5 px-3.75 text-[13px] md:px-5.5"

  attr :groups, :list, required: true
  attr :initial_source, :string, required: true
  attr :state, :atom, required: true, values: [:ready, :busy, :error]
  attr :error, :string, default: nil

  def editor(assigns) do
    ~H"""
    <form
      id="editor"
      phx-submit="run"
      class={[
        panel_class(),
        "h-[375px] border border-[#e1e1ea] bg-white focus-within:border-blush-dark sm:h-[400px] md:h-auto max-md:has-[#error:not([hidden])]:h-[510px]"
      ]}
      aria-label="Sketch editor"
    >
      <div class={[toolbar_class(), "@container gap-2 border-b border-rule md:pr-4"]}>
        <.example_picker groups={@groups} />
        <button
          id="run"
          class={[
            "h-8.75 shrink-0 bg-berry px-3.25 py-0 text-[15px] font-semibold text-white shadow-[inset_0_1px_0_#ffffff2b,0_2px_4px_#4a2aa321] md:h-10 md:pr-2.75 md:pl-4",
            "enabled:hover:bg-berry-dark enabled:active:translate-y-px"
          ]}
          type="submit"
          disabled={@state == :busy}
          aria-keyshortcuts="Control+Enter Meta+Enter"
        >
          <.icon name="tabler-player-play-filled" class="size-4.5 @max-[290px]:hidden" /> Run
          <kbd class="ml-1.5 bg-[#ffffff29] @max-[410px]:hidden" aria-hidden="true">⌘ ↵</kbd>
        </button>
      </div>
      <div
        id="code"
        class="relative min-h-0 flex-1 [--gutter:38px] [--inset:12px] md:[--gutter:clamp(48px,4.5vw,80px)] md:[--inset:23px]"
        phx-update="ignore"
      >
        <pre
          id="numbers"
          class="editor-layer pointer-events-none w-(--gutter) overflow-hidden pr-3 text-right text-[#a3a3b4] md:pr-5"
          aria-hidden="true"
        ></pre>
        <pre
          id="highlight"
          class="editor-layer pointer-events-none left-(--gutter) w-[calc(100%-var(--gutter))] overflow-hidden pr-4.5 forced-colors:opacity-0"
          aria-hidden="true"
        ></pre>
        <textarea
          id="source"
          class={[
            "editor-layer left-(--gutter) w-[calc(100%-var(--gutter))] resize-none overflow-auto bg-transparent pr-4.5 pl-0 text-transparent caret-[#242038] outline-none",
            "selection:bg-focus/20 forced-colors:text-[CanvasText]"
          ]}
          name="source"
          aria-label="Elixir code"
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
        <div
          id="assist"
          class="fixed z-2 flex w-[min(380px,100vw-20px)] flex-col overflow-hidden rounded-xl border border-[#dad7e8] bg-white shadow-popover"
          hidden
        >
          <div
            id="functions"
            class="peer max-h-[168px] min-h-[42px] flex-auto overflow-auto overscroll-contain p-1"
            role="listbox"
            aria-label="Functions"
            hidden
          >
          </div>
          <div
            id="function-doc"
            class={[
              "max-h-[175px] overflow-auto overscroll-contain px-3.5 py-3 text-[13px] leading-normal wrap-anywhere text-[#49465d]",
              "peer-not-[[hidden]]:border-t peer-not-[[hidden]]:border-rule peer-not-[[hidden]]:bg-[#faf9fe]"
            ]}
            role="tooltip"
            aria-live="polite"
          >
          </div>
        </div>
      </div>
      <pre
        id="error"
        class="max-h-[32%] overflow-auto border-t border-[#ffdae0] bg-[#fff2f4] px-5.5 py-4 font-mono text-[14px] leading-normal wrap-anywhere whitespace-pre-wrap text-[#9c2344]"
        role="alert"
        hidden={is_nil(@error)}
      >{@error}</pre>
      <footer class={[footer_class(), "border-t border-rule text-muted md:h-13.5"]}>
        <span
          id="status"
          class={[
            "flex items-center gap-2.25 font-medium text-[#424354] before:size-2 before:rounded-full before:bg-[#21b581] before:shadow-[0_0_0_4px_#21b58114]",
            "data-[state=busy]:before:bg-[#9071f8] data-[state=busy]:before:shadow-[0_0_0_4px_#9071f815]",
            "data-[state=error]:before:bg-[#e53c60] data-[state=error]:before:shadow-[0_0_0_4px_#e53c6015]"
          ]}
          role="status"
          data-state={@state}
        >{label(@state)}</span>
        <span id="position" class="border-l border-rule pl-4.5 tabular-nums max-lg:hidden">Ln 1, Col 1</span>
        <button id="reset" type="button" class="ml-auto -mr-2.25 hover:bg-[#f5f5fa]">
          <.icon name="tabler-refresh" class="size-4" /> Reset runtime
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
      class={[
        panel_class(),
        "preview relative bg-stage text-[#ededfb] max-md:h-[clamp(350px,108vw,64vh)]",
        "can-hover:grid can-hover:grid-cols-1 can-hover:grid-rows-[minmax(0,1fr)_auto]",
        "[&.expanded]:fixed [&.expanded]:inset-0 [&.expanded]:z-3 [&.expanded]:h-dvh [&.expanded]:rounded-none"
      ]}
      aria-labelledby="preview-title"
    >
      <div
        class="preview-bar top-0 flex h-(--bar) shrink-0 items-center justify-between px-3.5"
        id="preview-toolbar"
        phx-update="ignore"
      >
        <h2 id="preview-title" class="flex items-center gap-2.5 text-[15px] font-[550]">
          <.icon name="tabler-eye" class="size-5 text-hint" /> Preview
        </h2>
        <button id="stop-audio" type="button" class="ml-auto hover:bg-white/10" hidden>
          <.icon name="tabler-player-stop-filled" class="size-4" />
          <span id="audio-label">Stop audio</span>
        </button>
        <button
          id="expand"
          class="group hover:bg-white/10"
          aria-label="Expand preview"
          title="Expand preview"
        >
          <.icon
            name="tabler-maximize"
            class="size-5 text-hint group-hover:text-white in-[.expanded]:hidden"
          />
          <.icon
            name="tabler-minimize"
            class="hidden size-5 text-hint group-hover:text-white in-[.expanded]:inline-block"
          />
        </button>
      </div>
      <div id="player" class="contents [&_svg]:text-hint" phx-update="ignore">
        <div
          id="stage"
          class="invisible size-full min-h-0 flex-1 [&.loaded]:visible can-hover:[&_.asobi-corner]:bottom-13! can-hover:[&_.asobi-listen]:bottom-14!"
          role="img"
          aria-label="Sketch preview"
        >
        </div>
      </div>
      <.slider_controls id="sketch-controls" sliders={@sliders} revision={@revision} />
      <footer
        class="preview-bar bottom-0 flex h-11 shrink-0 items-center px-3.5 text-hint md:h-13.5"
        id="preview-footer"
        phx-update="ignore"
      >
        <a id="download" class="shrink-0 text-white underline-offset-3" hidden>Download</a>
        <span id="details" class="ml-auto shrink-0 font-mono"></span>
      </footer>
    </section>
    """
  end

  defp label(:ready), do: "Ready"
  defp label(:busy), do: "Running…"
  defp label(:error), do: "Error"
end
