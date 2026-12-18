defmodule FloretWeb.HomeLive do
  @moduledoc "Play with a Floret sketch before opening the full editor."
  use FloretWeb, :live_view

  import FloretWeb.HomeComponents

  alias FloretWeb.Gallery
  alias FloretWeb.HomeLive.Sketch

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     assign(socket,
       flower: Sketch.flower(),
       numbers: Sketch.numbers(),
       garden: Gallery.garden(),
       gallery: Gallery.sketches()
     )}
  end

  @impl true
  def handle_event("change", %{"demo" => name, "index" => index, "value" => value}, socket)
      when name in ["flower", "numbers"] do
    key = if name == "flower", do: :flower, else: :numbers
    {:noreply, update(socket, key, &Sketch.change(&1, index, value))}
  end

  def handle_event("list", %{"action" => action}, socket) do
    {:noreply, update(socket, :numbers, &Sketch.rearrange(&1, action))}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app page={:home}>
      <main>
        <.flower flower={@flower} on_change="change" />
        <.draw_list numbers={@numbers} on_change="change" on_rearrange="list" />
        <.garden garden={@garden} />
        <.gallery gallery={@gallery} />
        <.about />
        <.tribute />
      </main>
    </Layouts.app>
    """
  end

  attr :flower, :map, required: true
  attr :on_change, :string, required: true

  defp flower(assigns) do
    ~H"""
    <section
      id="flower"
      class={[
        "relative grid grid-cols-1 justify-items-center gap-y-5.75 pt-8 pb-15.5",
        "tablet:grid-cols-[minmax(0,1fr)_minmax(0,1.05fr)] tablet:justify-items-stretch tablet:gap-x-[2%] tablet:gap-y-0 tablet:pt-[clamp(52px,6.3vw,94px)] tablet:pb-[clamp(76px,8vw,124px)] desktop:gap-x-[5%]"
      ]}
      aria-labelledby="flower-title"
    >
      <h1
        id="flower-title"
        class="self-end display-heading tablet:text-[clamp(48px,6.2vw,80px)]"
      >
        Hello, <em class="text-berry">Floret.</em>
      </h1>
      <div class="row-start-3 min-w-0 max-tablet:w-[min(100%,424px)] tablet:row-start-2">
        <.snippet sketch={@flower} on_change={@on_change} />
      </div>
      <div class="relative row-start-2 self-center max-tablet:w-[min(82%,330px,36svh)] tablet:col-start-2 tablet:row-span-2 tablet:row-start-1">
        <svg
          viewBox="0 0 500 480"
          class="pointer-events-none absolute -inset-x-[3%] -inset-y-[2%] h-[104%] w-[106%] fill-none overflow-visible"
          aria-hidden="true"
        >
          <defs>
            <path id="hero-leaf" d="M0 22C-17 14-15-10 3-26 12-10 15 12 0 22Z" />
          </defs>
          <g class="stroke-none">
            <use
              href="#hero-leaf"
              class="fill-[#44875b]"
              transform="translate(50 104) rotate(-40) scale(1.25)"
            />
            <use
              href="#hero-leaf"
              class="fill-[#9bcb86]"
              transform="translate(26 50) rotate(-15) scale(.7)"
            />
            <use
              href="#hero-leaf"
              class="fill-[#44875b]"
              transform="translate(440 392) rotate(140) scale(1.1)"
            />
            <use
              href="#hero-leaf"
              class="fill-[#9bcb86]"
              transform="translate(470 344) rotate(165) scale(.7)"
            />
          </g>
          <path
            class="stroke-[#44875b] stroke-[3.5]"
            d="M380 21q41 19 67 54m-38-51q18 9 31 24M94 436q-30-15-49-47m28 51q-18-10-25-24"
          />
        </svg>
        <div
          id="bloom"
          phx-update="ignore"
          phx-hook="Bloom"
          data-reel={JSON.encode!(Floret.Asobi.to_reel(@flower.scene))}
        >
          <canvas
            class="block w-full"
            role="img"
            aria-label="The Floret logo drawn by the editable sketch"
            width="960"
            height="960"
          ></canvas>
          <.motion_button class="right-[-5%] bottom-0 size-8 bg-[#f6e9e7] text-berry-dark hover:bg-blush-dark hover:text-berry tablet:right-0 tablet:size-9.5" />
        </div>
      </div>
    </section>
    """
  end

  attr :numbers, :map, required: true
  attr :on_change, :string, required: true
  attr :on_rearrange, :string, required: true

  defp draw_list(assigns) do
    ~H"""
    <section
      id="draw-list"
      class={[
        "bleed grid grid-cols-1 justify-items-center gap-y-5.75 py-13 before:bg-[#fff2d5]",
        "tablet:grid-cols-2 tablet:justify-items-stretch tablet:gap-x-[5%] tablet:gap-y-0 tablet:py-[clamp(60px,8vw,115px)] desktop:gap-x-[9%]"
      ]}
      aria-labelledby="list-title"
    >
      <h2
        id="list-title"
        class="self-end display-heading tablet:col-start-2 tablet:text-section"
      >
        Draw a <em class="text-[#c8421c]">list.</em>
      </h2>
      <div class="row-start-3 min-w-0 max-tablet:w-[min(100%,424px)] tablet:row-start-2">
        <p class="m-0 leading-normal tablet:mt-3 tablet:text-[17px]">
          {case hd(@numbers.values) do
            0 -> "Each number sets the radius of a disc."
            1 -> "Each heart is twice as wide as its number."
            2 -> "Each number sets the height of a bar."
          end}
        </p>
        <.list_controls demo={@numbers} on_change={@on_change} on_rearrange={@on_rearrange} />
        <.snippet sketch={@numbers} on_change={@on_change} />
      </div>
      <div class="relative row-start-2 self-center max-tablet:grid max-tablet:h-36 max-tablet:w-[min(100%,450px)] max-tablet:items-center tablet:col-start-1 tablet:row-span-2 tablet:row-start-1">
        <.sketch_preview
          class="block max-h-36 w-full object-contain tablet:max-h-[305px]"
          picture={@numbers.scene}
          alt={"A row drawn from #{Enum.join(tl(@numbers.values), ", ")}"}
        />
      </div>
    </section>
    """
  end

  attr :garden, :map, required: true

  defp garden(assigns) do
    ~H"""
    <section
      id="garden"
      class="bleed pt-[clamp(36px,5vw,70px)] text-center text-paper before:bg-[#113d31]"
      aria-labelledby="garden-title"
    >
      <h2
        id="garden-title"
        class="display-heading tablet:text-section"
      >
        Plant a <em class="text-[#ffadba]">garden.</em>
      </h2>
      <p class="mt-3 mb-0 text-[17px] leading-normal text-[#e1f3da]">
        Tap below to grow a flower.
      </p>
      <.sketch_link class="mt-1 text-[#ffdc77]" path={Router.example_path("garden")}>
        See how they grow
      </.sketch_link>
      <div
        id="meadow"
        class="relative max-tablet:mx-[calc(50%-50vw)]"
        phx-hook="Garden"
        phx-update="ignore"
        data-reel={@garden.reel}
        data-count={@garden.count}
      >
        <button
          type="button"
          class="soil relative mt-3 h-[clamp(150px,47vw,270px)] w-full cursor-crosshair bg-transparent p-0 focus-visible:-outline-offset-4! focus-visible:outline-[#ffdc77]! tablet:h-[clamp(198px,36vw,390px)]"
          aria-label="Plant a flower"
        >
          <canvas class="absolute inset-0 size-full" aria-hidden="true"></canvas>
        </button>
        <span class="sr-only" role="status"></span>
        <.motion_button class="right-2 bottom-2 size-8 border border-[#ffffff61] bg-[#113d31e6] text-white hover:bg-[#2b654d] tablet:right-0 tablet:bottom-4 tablet:size-9.5" />
      </div>
    </section>
    """
  end

  attr :gallery, :list, required: true

  defp gallery(assigns) do
    ~H"""
    <section class="py-[clamp(66px,8vw,112px)]" aria-labelledby="gallery-title">
      <h2
        id="gallery-title"
        class="display-heading max-tablet:text-center tablet:text-section"
      >
        Keep <em class="text-berry">playing.</em>
      </h2>
      <p class="mt-3 mb-0 text-[17px] leading-normal max-tablet:text-center">
        Open a sketch to change its code.
      </p>
      <div class="sketches mt-7.5 grid grid-cols-2 gap-x-3 gap-y-6 tablet:mt-9.5 tablet:grid-cols-3 tablet:gap-x-3.5 tablet:gap-y-8 desktop:gap-6">
        <article
          :for={sketch <- @gallery}
          id={"gallery-#{sketch.id}"}
          class="relative"
          phx-hook="MotionPreview"
          phx-update="ignore"
          data-reel={sketch.reel}
        >
          <.link
            class="block text-inherit no-underline hover:text-berry"
            patch={Router.example_path(sketch.id)}
          >
            <canvas
              class="block w-full rounded-xl ring-1 ring-[#1f241f14]"
              width="640"
              height="360"
              aria-hidden="true"
            ></canvas>
            <span class="mt-3 flex items-center gap-1.5 font-[550]">
              {sketch.label} <.icon name="tabler-arrow-up-right" class="size-[1.1em]" />
              <.icon
                :if={sketch.music}
                name="tabler-music"
                class="ml-auto size-[1.1em]"
              />
            </span>
          </.link>
          <.motion_button class="right-1.5 bottom-[42px] size-7 bg-[#16142dc2] text-white hover:bg-[#5035a8] tablet:right-2.5 tablet:bottom-12.5 tablet:size-8.25" />
        </article>
      </div>
      <div class="mt-11 flex justify-center tablet:mt-14">
        <.link
          id="gallery-cta"
          class="inline-flex items-center gap-[.55em] rounded-full bg-forest px-6 py-3.5 text-[17px] font-[560] text-white no-underline hover:bg-berry"
          patch={Router.playground_path()}
        >
          Try all {Gallery.count()} in the playground <.icon name="tabler-arrow-right" />
        </.link>
      </div>
    </section>
    """
  end

  defp about(assigns) do
    ~H"""
    <section
      class="bleed py-[clamp(48px,6vw,84px)] before:bg-[#fce7e5]"
      id="about"
      aria-labelledby="about-title"
    >
      <h2
        id="about-title"
        class="font-[system-ui,sans-serif] text-[17px] leading-[1.4] font-[620] tracking-tight text-balance"
      >
        About Floret
      </h2>
      <p class={[
        "about-headline mt-4.5 mb-[clamp(34px,4.5vw,60px)] font-serif leading-[1.08] font-medium tracking-[-.05em] text-balance",
        "text-[clamp(34px,8.6vw,48px)] tablet:text-[clamp(42px,5vw,68px)]"
      ]}>
        Elixir and
        <a
          class="text-inherit no-underline hover:underline hover:decoration-2 hover:underline-offset-[.11em]"
          href="https://hexdocs.pm/phoenix_live_view/"
          target="_blank"
          rel="noopener"
        >Phoenix LiveView</a>
        <em class="block text-berry">running in your browser.</em>
      </p>

      <div class={[
        "[&_p]:leading-[1.6] [&_p]:text-[#3d423d] tablet:[&_p]:text-[17px]",
        "[&_a]:text-berry-dark [&_a]:underline-offset-3"
      ]}>
        <h3 class="mt-0 mb-4.5 font-serif text-[clamp(29px,2.6vw,37px)] leading-[1.2] font-semibold tracking-[-.04em]">
          How it works
        </h3>
        <p class="m-0 max-w-[46em]">
          Floret has no server. Your browser downloads a few static files once, and everything
          else happens in this tab. It is the real Erlang VM, so your sketches can define modules
          and protocols, pattern match and pipe like any other Elixir code.
        </p>
        <.how_diagram />
        <ol class="mt-[clamp(32px,4vw,48px)] mb-0 grid list-none grid-cols-1 gap-x-[clamp(24px,3vw,40px)] gap-y-7 p-0 tablet:grid-cols-2 desktop:grid-cols-4">
          <.how_step step={1} title="The BEAM in your tab.">
            <a href="https://popcorn.swmansion.com/" target="_blank" rel="noopener">Popcorn</a>
            by Software Mansion runs the Erlang VM as WebAssembly in a web worker. Elixir,
            LiveView and Floret load into it as ordinary bytecode.
          </.how_step>
          <.how_step step={2} title="LiveView, no socket.">
            Pressing <strong>Run</strong>, moving a slider or dragging a number sends a LiveView
            event.
            <a href="https://local-live-view.hexdocs.pm/" target="_blank" rel="noopener">LocalLiveView</a>
            delivers it to the worker instead of a server.
          </.how_step>
          <.how_step step={3} title="Your sketch, in Elixir.">
            LiveView handles the event, Elixir runs your sketch, and Floret turns the picture into
            a compact animation reel.
          </.how_step>
          <.how_step step={4} title="Drawn by asobi.">
            asobi’s player animates the reel on a canvas, frame by frame, without calling the VM
            again until something changes.
          </.how_step>
        </ol>
      </div>
    </section>
    """
  end

  attr :step, :integer, required: true
  attr :title, :string, required: true
  slot :inner_block, required: true

  defp how_step(assigns) do
    ~H"""
    <li class="min-w-0">
      <div class="flex items-center gap-2.5">
        <.step_badge step={@step} />
        <strong class="font-[620] text-[#1f241f] tablet:text-[17px]">{@title}</strong>
      </div>
      <p class="mt-2 mb-0">{render_slot(@inner_block)}</p>
    </li>
    """
  end

  attr :step, :integer, required: true
  attr :class, :any, default: nil
  attr :dark, :boolean, default: false

  defp step_badge(assigns) do
    ~H"""
    <span
      class={[
        "inline-grid size-6.5 shrink-0 place-items-center rounded-full font-system text-[13px] leading-none font-bold",
        if(@dark, do: "bg-[#ffadba] text-forest", else: "bg-berry text-white"),
        @class
      ]}
      aria-hidden="true"
    >
      {@step}
    </span>
    """
  end

  # A picture of the browser tab, numbered like the steps below it. Its labels
  # repeat the steps, so screen readers hear a short summary instead. Wide
  # screens show the flow from left to right, narrow ones from top to bottom.
  defp how_diagram(assigns) do
    ~H"""
    <figure class="m-0 mt-[clamp(28px,3.5vw,44px)] font-system text-[14px] leading-[1.35]">
      <figcaption class="sr-only">
        Inside the browser tab, the page sends events to a web worker running the Erlang VM,
        and gets back reels for asobi’s player. The tab only downloads static files.
      </figcaption>
      <div
        id="how-diagram"
        class="overflow-hidden rounded-2xl border border-[#ecc6c3] bg-paper shadow-[0_24px_48px_-28px_#8d113d66]"
        aria-hidden="true"
      >
        <div class="flex items-center gap-1.5 border-x-0 border-t-0 border-b border-solid border-[#f3d8d5] bg-[#fff5f3] px-4 py-2.5">
          <span class="size-2.5 rounded-full bg-[#f4a9a3]"></span>
          <span class="size-2.5 rounded-full bg-[#f6d08a]"></span>
          <span class="size-2.5 rounded-full bg-[#a9d59a]"></span>
          <span class="mx-auto w-[min(100%-40px,340px)] truncate rounded-full bg-white px-3 py-1 text-center text-[12.5px] text-[#727672]">
            This tab
          </span>
        </div>
        <div class="grid grid-cols-1 items-center gap-2 px-4 pt-6 pb-5 tablet:px-7 desktop:grid-cols-[minmax(0,1fr)_auto_minmax(0,2.6fr)_auto_minmax(0,1fr)] desktop:gap-3 desktop:pt-8 desktop:pb-7">
          <.page_box icon="tabler-adjustments-horizontal" title="Editor and sliders" step={2}>
            you change something
          </.page_box>
          <.flow_arrow label="event" />
          <div class="relative rounded-xl bg-forest p-3.5 text-white tablet:p-4">
            <.step_badge step={1} dark class="absolute -top-2.5 -left-2" />
            <div class="text-center">
              <div class="font-semibold">Web worker</div>
              <div class="text-[12.5px] text-[#bfe0cf]">Popcorn: the Erlang VM in WebAssembly</div>
            </div>
            <div class="relative mt-3.5 grid grid-cols-[minmax(0,1fr)_auto_minmax(0,1fr)_auto_minmax(0,1fr)] items-stretch gap-1.5">
              <.step_badge step={3} dark class="absolute -top-2.5 -right-2 z-1" />
              <.worker_box title="LiveView" note="handles the event" />
              <.icon name="tabler-chevron-right" class="size-4 self-center text-[#ffadba]" />
              <.worker_box title="Elixir" note="runs your sketch" />
              <.icon name="tabler-chevron-right" class="size-4 self-center text-[#ffadba]" />
              <.worker_box title="Floret" note="builds the reel" />
            </div>
          </div>
          <.flow_arrow label="reel" />
          <.page_box icon="tabler-player-play" title="asobi player" step={4}>
            draws the canvas
          </.page_box>
        </div>
        <div class="flex items-center justify-center gap-2.5 border-x-0 border-t border-b-0 border-dashed border-[#ecc6c3] bg-[#fffaf8] px-4 py-3 text-[13px] text-[#5d625d] tablet:px-7">
          <.icon name="tabler-server-off" class="size-5 shrink-0 text-berry" />
          <span>
            <strong class="font-semibold text-[#1f241f]">No app server.</strong>
            HTML, JavaScript, WebAssembly and BEAM files, downloaded once.
          </span>
        </div>
      </div>
    </figure>
    """
  end

  attr :label, :string, required: true

  defp flow_arrow(assigns) do
    ~H"""
    <div class="flex items-center justify-center gap-1 text-[13px] font-medium text-berry-dark desktop:flex-col desktop:gap-0.5">
      <.icon name="tabler-arrow-right" class="size-4 max-desktop:rotate-90" />
      <span>{@label}</span>
    </div>
    """
  end

  attr :icon, :string, required: true
  attr :title, :string, required: true
  attr :step, :integer, required: true
  slot :inner_block, required: true

  defp page_box(assigns) do
    ~H"""
    <div class="relative rounded-xl border border-[#ecdcda] bg-white px-3.5 py-3 max-desktop:mx-auto max-desktop:w-full max-desktop:max-w-[300px]">
      <.step_badge step={@step} class="absolute -top-2.5 -right-2" />
      <div class="text-[11px] font-semibold tracking-[.08em] text-[#8d8f8a] uppercase">Page</div>
      <div class="mt-1.5 flex items-center gap-2">
        <.icon name={@icon} class="size-5 shrink-0 text-berry" />
        <div class="font-semibold text-[#1f241f]">{@title}</div>
      </div>
      <div class="mt-0.5 text-[12.5px] text-[#6b706b]">{render_slot(@inner_block)}</div>
    </div>
    """
  end

  attr :title, :string, required: true
  attr :note, :string, required: true

  defp worker_box(assigns) do
    ~H"""
    <div class="rounded-lg bg-[#ffffff14] px-2 py-2 text-center ring-1 ring-[#ffffff26]">
      <div class="font-semibold">{@title}</div>
      <div class="text-[12px] text-[#bfe0cf]">{@note}</div>
    </div>
    """
  end

  defp tribute(assigns) do
    ~H"""
    <section
      id="asobi"
      class="py-[clamp(52px,6.5vw,92px)] text-center"
      aria-labelledby="asobi-title"
    >
      <h2
        id="asobi-title"
        class="m-0 font-serif text-[clamp(29px,3vw,40px)] leading-[1.2] font-semibold tracking-[-.04em]"
      >
        Thank you, asobi
        <.icon name="tabler-heart-filled" class="size-[1em] rotate-12 text-[#ef5351]" />
      </h2>
      <p class="mx-auto mt-4 mb-0 max-w-[36em] leading-[1.6] text-balance text-[#3d423d] tablet:text-[17px] [&_a]:text-berry-dark [&_a]:underline-offset-3">
        Floret is a tribute to <a href="https://asobi.myura.me/" target="_blank" rel="noopener">asobi</a>, <a
          href="https://github.com/Hayato1031"
          target="_blank"
          rel="noopener"
        >Hayato1031</a>’s
        creative coding library for Ruby, where a few small steps turn a single shape into an
        animation. In Floret, Elixir’s pipe operator connects the steps, and asobi’s player draws
        every animation on this site.
      </p>
      <a
        class="mt-5 inline-flex items-center gap-[.45em] font-[560] text-berry-dark underline-offset-3 hover:underline"
        href="https://github.com/Hayato1031/asobi/tree/5e56244b51f1d242efc4e7007d73fcd65a5108d2/examples/showcase"
        target="_blank"
        rel="noopener"
      >
        Explore the original asobi examples
        <.icon name="tabler-arrow-up-right" class="size-[1.1em]" />
      </a>
    </section>
    """
  end
end
