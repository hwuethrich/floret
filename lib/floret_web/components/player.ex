defmodule FloretWeb.Player do
  @moduledoc "The preview, playback controls and download for a rendered sketch."
  use FloretWeb, :html

  alias Phoenix.LiveView.JS

  attr :id, :string, required: true
  attr :preview, FloretWeb.Playground.Preview, required: true
  attr :active, :boolean, required: true
  attr :on_rendered, :string, required: true
  attr :on_error, :string, required: true
  attr :on_adjust, :string, required: true
  attr :on_toggle, JS, default: %JS{}
  attr :on_collapse, JS, default: %JS{}

  def player(assigns) do
    ~H"""
    <section
      id={@id}
      phx-hook="Player"
      data-active={to_string(@active)}
      data-on-rendered={@on_rendered}
      data-on-error={@on_error}
      class={[
        "flex flex-col overflow-hidden rounded-card shadow-panel md:rounded-panel",
        "preview relative bg-stage text-[#ededfb] max-md:h-[clamp(350px,108vw,64vh)]",
        "can-hover:grid can-hover:grid-cols-1 can-hover:grid-rows-[minmax(0,1fr)_auto]",
        "[&.expanded]:fixed [&.expanded]:inset-0 [&.expanded]:z-3 [&.expanded]:h-dvh [&.expanded]:rounded-none"
      ]}
      aria-labelledby="preview-title"
    >
      <div
        class="preview-bar top-0 flex h-(--bar) shrink-0 items-center justify-between px-3.5"
        id="preview-toolbar"
      >
        <h2 id="preview-title" class="flex items-center gap-2.5 text-[15px] font-[550]">
          <.icon name="tabler-eye" class="size-5 text-hint" /> Preview
        </h2>
        <button
          id="stop-audio"
          type="button"
          class="ml-auto hover:bg-white/10"
          phx-update="ignore"
          hidden
        >
          <.icon name="tabler-player-stop-filled" class="size-4" />
          <span id="audio-label">Stop audio</span>
        </button>
        <%!-- A sketch run from the examples page opens as an overlay. Closing it goes back there. --%>
        <button
          id="edit-code"
          type="button"
          class="group hidden hover:bg-white/10 in-[[data-overlay]]:flex [#stop-audio[hidden]+&]:ml-auto"
          phx-click={
            @on_collapse |> JS.remove_attribute("data-overlay", to: "##{@id}") |> collapse(@id)
          }
        >
          <.icon name="tabler-code" class="size-5 text-hint group-hover:text-white" /> Edit code
        </button>
        <button
          id="close-preview"
          type="button"
          class="group hidden hover:bg-white/10 in-[[data-overlay]]:flex"
          aria-label="Close"
          title="Close"
          phx-click={collapse(@on_collapse, @id)}
        >
          <.icon name="tabler-x" class="size-5 text-hint group-hover:text-white" />
        </button>
        <button
          id="expand"
          type="button"
          class="group hover:bg-white/10 in-[[data-overlay]]:hidden"
          aria-label="Expand preview"
          title="Expand preview"
          phx-click={toggle(@on_toggle, @id)}
          phx-window-keydown={collapse(@on_collapse, @id)}
          phx-key="escape"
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
          aria-labelledby="details"
        >
        </div>
      </div>
      <.slider_controls
        id="sketch-controls"
        sliders={@preview.sliders}
        revision={@preview.revision}
        on_change={@on_adjust}
        class="preview-sliders"
      />
      <footer
        id="preview-footer"
        class="preview-bar bottom-0 flex h-11 shrink-0 items-center px-3.5 text-hint md:h-13.5"
      >
        <a
          id="download"
          class="shrink-0 text-white underline-offset-3"
          hidden={is_nil(@preview.download)}
          download={@preview.download && @preview.download.name}
        >{@preview.download && @preview.download.label}</a>
        <span
          id="sim-stats"
          class="ml-auto shrink-0 font-mono empty:hidden max-sm:hidden"
          title="Frames shown in the last second out of the requested rate, and the average time Elixir needs to compute one"
          phx-update="ignore"
        ></span>
        <span
          id="details"
          class="ml-auto shrink-0 font-mono sm:[#sim-stats:not(:empty)+&]:ml-3"
        >{@preview.details}</span>
      </footer>
    </section>
    """
  end

  defp toggle(js, id) do
    js
    |> JS.toggle_class("expanded", to: "##{id}")
    |> JS.toggle_attribute({"aria-label", "Expand preview", "Exit expanded preview"})
    |> JS.toggle_attribute({"title", "Expand preview", "Exit expanded preview"})
  end

  defp collapse(js, id) do
    js
    |> JS.remove_class("expanded", to: "##{id}")
    |> JS.set_attribute({"aria-label", "Expand preview"}, to: "#expand")
    |> JS.set_attribute({"title", "Expand preview"}, to: "#expand")
  end
end
