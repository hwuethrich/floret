defmodule FloretWeb.GuideLive do
  @moduledoc "Guide chapters selected by the page URL."
  use FloretWeb, :live_view

  alias FloretWeb.GuideLive.Chapters

  @chapters [
    {"start", "Getting started"},
    {"data", "Drawing values"},
    {"shapes", "Shapes and layers"},
    {"layout", "Layout and transforms"},
    {"paths", "Paths and curves"},
    {"color", "Color and effects"},
    {"patterns", "Patterns with Elixir"},
    {"masks", "Masks and blends"},
    {"noise", "Seeds and noise"},
    {"motion", "Motion and timing"},
    {"inputs", "Interactive inputs"},
    {"export", "Canvas and downloads"},
    {"editor", "Editor and runtime"}
  ]

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, chapters: @chapters)}
  end

  @impl true
  def update(params, socket) do
    index = Enum.find_index(@chapters, fn {id, _} -> id == params[:topic] end) || 0
    {topic, title} = Enum.at(@chapters, index)

    previous = if index > 0, do: Enum.at(@chapters, index - 1)

    {:ok, assign(socket, topic: topic, title: title, previous: previous, next: Enum.at(@chapters, index + 1))}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app page={:guide}>
      <main
        id="guide-content"
        class="mx-auto my-2.5 grid max-w-[1140px] grid-cols-1 items-start gap-[clamp(20px,4vw,64px)] lg:grid-cols-[232px_minmax(0,1fr)]"
        aria-labelledby="chapter-title"
      >
        <nav
          class="chapters grid grid-cols-2 gap-0.75 compact:flex compact:flex-wrap lg:sticky lg:top-6 lg:grid lg:grid-cols-1 lg:[@media(max-height:650px)]:static"
          aria-label="Guide chapters"
        >
          <h2 class="col-span-full mb-2 w-full text-[20px] tracking-[-.5px] lg:mx-3.25 lg:my-4.5 lg:w-auto">
            Floret guide
          </h2>
          <.link
            :for={{slug, title} <- @chapters}
            class={[
              "rounded-control p-2 text-[13px] no-underline compact:px-2.5 compact:text-[14px] lg:px-3.5 lg:py-2.75 lg:text-[15px]",
              if(slug == @topic,
                do: "bg-blush font-semibold text-berry-dark",
                else: "text-[#515064] hover:bg-[#f4edeb]"
              )
            ]}
            patch={Router.guide_path(slug)}
            aria-current={if slug == @topic, do: "page"}
          >
            {title}
          </.link>
        </nav>

        <article class={[
          "lesson @container rounded-panel border border-[#e5e3ed] bg-white px-4 py-5 text-[15px] leading-[1.68] wrap-anywhere text-[#434154] shadow-[0_6px_20px_#23204206]",
          "compact:p-[clamp(24px,3.5vw,54px)] compact:text-[16px]"
        ]}>
          <h2
            id="chapter-title"
            class="text-[clamp(26px,2.5vw,36px)] leading-[1.2] tracking-[-.85px] text-forest"
          >
            {@title}
          </h2>
          <Chapters.Start.render :if={@topic == "start"} />
          <Chapters.Data.render :if={@topic == "data"} />
          <Chapters.Shapes.render :if={@topic == "shapes"} />
          <Chapters.Layout.render :if={@topic == "layout"} />
          <Chapters.Paths.render :if={@topic == "paths"} />
          <Chapters.Color.render :if={@topic == "color"} />
          <Chapters.Patterns.render :if={@topic == "patterns"} />
          <Chapters.Masks.render :if={@topic == "masks"} />
          <Chapters.Noise.render :if={@topic == "noise"} />
          <Chapters.Motion.render :if={@topic == "motion"} />
          <Chapters.Inputs.render :if={@topic == "inputs"} />
          <Chapters.Export.render :if={@topic == "export"} />
          <Chapters.Editor.render :if={@topic == "editor"} />

          <nav
            class={[
              "mt-8 flex flex-wrap items-center justify-between gap-3 border-t border-rule pt-5 text-[14px] font-semibold compact:text-[15px]",
              "*:flex *:items-center *:gap-1.75 *:no-underline"
            ]}
            aria-label="Adjacent chapters"
          >
            <.link
              :if={@previous}
              class="previous-chapter"
              patch={Router.guide_path(elem(@previous, 0))}
            >
              <.icon name="tabler-arrow-left" /> {elem(@previous, 1)}
            </.link>
            <.link :if={@next} class="next-chapter ml-auto" patch={Router.guide_path(elem(@next, 0))}>
              {elem(@next, 1)} <.icon name="tabler-arrow-right" />
            </.link>
            <.link :if={!@next} class="next-chapter ml-auto" patch={Router.playground_path()}>
              Playground <.icon name="tabler-arrow-right" />
            </.link>
          </nav>
        </article>
      </main>
    </Layouts.app>
    """
  end
end
