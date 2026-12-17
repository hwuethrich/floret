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
        <.about petals={Enum.at(@flower.values, 3)} />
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
      <div class="sketches mx-auto mt-7.5 grid max-w-[440px] grid-cols-1 gap-8 tablet:mt-9.5 tablet:max-w-none tablet:grid-cols-3 tablet:gap-3.5 desktop:gap-6">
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
            <canvas class="block w-full rounded-xl" width="640" height="360" aria-hidden="true"></canvas>
            <span class="mt-3 flex items-center gap-1.5 font-[550]">
              {sketch.label} <.icon name="tabler-arrow-up-right" class="size-[1.1em]" />
              <.icon
                :if={sketch.music}
                name="tabler-music"
                class="ml-auto size-[1.1em]"
              />
            </span>
          </.link>
          <.motion_button class="right-2.5 bottom-12.5 size-8.25 bg-[#16142dc2] text-white hover:bg-[#5035a8]" />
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

  attr :petals, :integer, required: true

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
        "grid grid-cols-1 gap-x-[8%] gap-y-[34px] tablet:grid-cols-2",
        "[&_p]:mt-3 [&_p]:mb-0 [&_p]:leading-[1.6] [&_p]:text-[#3d423d] tablet:[&_p]:text-[17px]",
        "[&_code]:text-[.93em] [&_code]:font-medium [&_code]:whitespace-nowrap [&_a]:text-berry-dark [&_a]:underline-offset-3"
      ]}>
        <div class="tribute">
          <h3 class="mt-0 mb-4.5 font-serif text-[clamp(29px,2.6vw,37px)] leading-[1.2] font-semibold tracking-[-.04em]">
            Thank you, asobi
            <.icon name="tabler-heart-filled" class="size-[1em] rotate-12 text-[#ef5351]" />
          </h3>
          <p>
            Floret is a tribute to <a
              href="https://asobi.myura.me/"
              target="_blank"
              rel="noopener"
            >asobi</a>, <a href="https://github.com/Hayato1031" target="_blank" rel="noopener">Hayato1031</a>’s
            creative coding library for Ruby. What we love about asobi is how a few small steps
            can turn a single shape into an animation. In this playground, Elixir’s pipe operator
            (<code>|&gt;</code>) connects those steps.
          </p>
          <p>
            asobi’s animation player draws the spinning flower, the swaying wildflowers and the
            sketches above. The
            <a
              href="https://github.com/Hayato1031/asobi/tree/5e56244b51f1d242efc4e7007d73fcd65a5108d2/examples/showcase"
              target="_blank"
              rel="noopener"
            >original asobi examples</a> are worth exploring too.
          </p>
        </div>
        <div>
          <h3 class="mt-0 mb-4.5 font-serif text-[clamp(29px,2.6vw,37px)] leading-[1.2] font-semibold tracking-[-.04em]">
            How it works
          </h3>
          <p>
            Drag the number in <a href="#flower"><code>repeat({@petals})</code></a>.
            Phoenix LiveView handles the change
            and Elixir redraws the logo. Both run in this tab, without a round trip to a server.
          </p>
          <p>
            <a href="https://popcorn.swmansion.com/" target="_blank" rel="noopener">Popcorn</a>
            by Software Mansion runs the Erlang virtual machine in WebAssembly.
            That’s how the entire playground, your own code included, runs from a static page.
          </p>
        </div>
      </div>
    </section>
    """
  end
end
