defmodule FloretWeb.ExamplesLive do
  @moduledoc """
  Browse the bundled sketches. Search and filter by the features a sketch
  shows off and by difficulty, then run it full screen or open its code.
  """
  use FloretWeb, :live_view

  alias FloretWeb.Playground.Examples

  @features %{
    animation: {"Animation", "tabler-keyframes"},
    interactive: {"Interactive", "tabler-hand-click"},
    sliders: {"Sliders", "tabler-adjustments-horizontal"},
    sound: {"Sound", "tabler-music"},
    simulation: {"Simulation", "tabler-atom"}
  }

  @levels %{1 => "Beginner", 2 => "Intermediate", 3 => "Advanced"}

  @impl true
  def mount(_params, _session, socket) do
    # The playground picker groups the sketches by section. Here they are listed by name.
    examples = Enum.sort_by(Examples.all(), &String.downcase(&1.label))
    {:ok, socket |> assign(examples: examples) |> filter("", [], [])}
  end

  @impl true
  def handle_event("filter", params, socket) do
    features = for feature <- Examples.features(), Atom.to_string(feature) in List.wrap(params["features"]), do: feature
    levels = for level <- 1..3, Integer.to_string(level) in List.wrap(params["levels"]), do: level
    {:noreply, filter(socket, params["q"] || "", features, levels)}
  end

  def handle_event("clear", _params, socket), do: {:noreply, filter(socket, "", [], [])}

  defp filter(socket, query, features, levels) do
    visible = socket.assigns.examples |> Examples.filter(query, features, levels) |> MapSet.new(& &1.id)
    assign(socket, query: query, features: features, levels: levels, visible: visible)
  end

  @impl true
  def render(assigns) do
    assigns = assign(assigns, all_features: Examples.features(), filtered: filtered?(assigns))

    ~H"""
    <Layouts.app page={:examples}>
      <main class="pt-6 pb-[clamp(66px,8vw,112px)] tablet:pt-[clamp(28px,4vw,56px)]">
        <h1 class="display-heading tablet:text-section">
          Run an <em class="text-berry">example.</em>
        </h1>
        <p class="mt-3 mb-0 max-w-[40em] text-[17px] leading-normal">
          {length(@examples)} sketches, from a first spin to a flock of birds. Run one to play with it,
          or open it in the playground to change its code.
        </p>

        <form
          id="example-filters"
          class="mt-7 grid gap-4 tablet:mt-9"
          phx-change="filter"
          phx-submit="filter"
          role="search"
          aria-label="Examples"
        >
          <label class="relative block">
            <span class="sr-only">Search examples</span>
            <.icon
              name="tabler-search"
              class="pointer-events-none absolute top-1/2 left-4 size-5 -translate-y-1/2 text-muted"
            />
            <input
              id="example-search"
              type="search"
              name="q"
              value={@query}
              placeholder="Search by name, idea or function, like orbit"
              autocomplete="off"
              phx-debounce="100"
              class="box-border h-13 w-full rounded-full border border-solid border-rule bg-white pr-4 pl-12 font-sans text-[16px] text-forest shadow-panel placeholder:text-muted focus:border-berry focus:outline-none focus-visible:outline-3 focus-visible:outline-offset-2 focus-visible:outline-focus"
            />
          </label>

          <div class="flex flex-wrap items-center gap-x-6 gap-y-3">
            <fieldset class="m-0 flex flex-wrap items-center gap-2 border-0 p-0">
              <legend class="float-left mr-1 p-0 text-[14px] font-[620]">Features</legend>
              <.chip
                :for={feature <- @all_features}
                name="features[]"
                value={feature}
                checked={feature in @features}
                icon={feature_icon(feature)}
              >
                {feature_label(feature)}
              </.chip>
            </fieldset>
            <fieldset class="m-0 flex flex-wrap items-center gap-2 border-0 p-0">
              <legend class="float-left mr-1 p-0 text-[14px] font-[620]">Level</legend>
              <.chip :for={level <- 1..3} name="levels[]" value={level} checked={level in @levels}>
                <.level_dots level={level} /> {level_label(level)}
              </.chip>
            </fieldset>
          </div>
        </form>

        <div class="mt-6 flex min-h-9 items-center gap-3 text-[15px] text-muted">
          <p id="example-count" class="m-0" role="status">
            {count_label(MapSet.size(@visible), length(@examples), @filtered)}
          </p>
          <button
            :if={@filtered}
            id="clear-filters"
            type="button"
            class="px-3 py-1.5 text-[14px] text-berry-dark hover:bg-blush"
            phx-click="clear"
          >
            <.icon name="tabler-x" class="size-4" /> Clear filters
          </button>
        </div>

        <ul
          id="example-grid"
          class="m-0 mt-4 grid list-none grid-cols-1 gap-x-3.5 gap-y-9 p-0 xs:grid-cols-2 tablet:grid-cols-3 desktop:gap-x-6 desktop:gap-y-11"
        >
          <.card
            :for={example <- @examples}
            example={example}
            hidden={not MapSet.member?(@visible, example.id)}
          />
        </ul>
      </main>
    </Layouts.app>
    """
  end

  attr :name, :string, required: true
  attr :value, :any, required: true
  attr :checked, :boolean, required: true
  attr :icon, :string, default: nil
  slot :inner_block, required: true

  defp chip(assigns) do
    ~H"""
    <label class="cursor-pointer">
      <input
        type="checkbox"
        class="peer sr-only"
        name={@name}
        value={@value}
        checked={@checked}
      />
      <span class={[
        "inline-flex h-9 items-center gap-1.5 rounded-full border border-solid border-rule bg-white px-3.5 text-[14px] font-[560] transition-colors select-none",
        "hover:border-blush-dark hover:bg-blush peer-checked:border-forest peer-checked:bg-forest peer-checked:text-white peer-checked:hover:border-berry peer-checked:hover:bg-berry",
        "peer-focus-visible:outline-3 peer-focus-visible:outline-offset-2 peer-focus-visible:outline-focus"
      ]}>
        <.icon :if={@icon} name={@icon} class="size-4" />
        {render_slot(@inner_block)}
      </span>
    </label>
    """
  end

  attr :example, :map, required: true
  attr :hidden, :boolean, required: true

  defp card(assigns) do
    ~H"""
    <li id={"example-#{@example.id}"} class="flex min-w-0 flex-col" hidden={@hidden}>
      <%!-- The Run button below repeats this link for keyboards and screen readers. --%>
      <.link
        class="group relative block rounded-xl"
        patch={Router.run_path(Atom.to_string(@example.id))}
        tabindex="-1"
        aria-hidden="true"
      >
        <img
          class="block aspect-video h-auto w-full rounded-xl ring-1 ring-[#1f241f14]"
          src={"examples/#{@example.id}.svg"}
          alt=""
          width="640"
          height="360"
          loading="lazy"
        />
        <span class="absolute right-2.5 bottom-2.5 grid size-10 place-content-center rounded-full bg-[#16142dc2] text-white transition-colors group-hover:bg-berry">
          <.icon name="tabler-player-play-filled" class="ml-0.5 size-5" />
        </span>
      </.link>
      <div class="mt-3 flex items-baseline justify-between gap-3">
        <h2 class="m-0 text-[18px] leading-[1.3] font-[620]">{@example.label}</h2>
        <span
          class="flex shrink-0 items-center gap-1.5 text-[13px] text-muted"
          title={level_label(@example.level)}
        >
          <.level_dots level={@example.level} />
          <span class="sr-only">{level_label(@example.level)}</span>
        </span>
      </div>
      <p class="mt-1 mb-0 line-clamp-2 text-[14px] leading-normal text-[#4b504b]">
        {@example.description}
      </p>
      <ul class="m-0 mt-2.5 flex list-none flex-wrap gap-1.5 p-0" aria-label="Features">
        <li
          :for={feature <- @example.features}
          class="inline-flex items-center gap-1 rounded-full bg-[#f1efe6] px-2 py-0.5 text-[12.5px] font-[560] text-[#4b504b]"
        >
          <.icon name={feature_icon(feature)} class="size-3.5" />
          {feature_label(feature)}
        </li>
      </ul>
      <div class="mt-auto flex flex-wrap items-center gap-1 pt-3">
        <.link
          class="run-example inline-flex items-center gap-1.5 rounded-full bg-forest px-4 py-2 text-[14px] font-[560] text-white no-underline hover:bg-berry"
          patch={Router.run_path(Atom.to_string(@example.id))}
          aria-label={"Run #{@example.label}"}
        >
          <.icon name="tabler-player-play-filled" class="size-4" /> Run
        </.link>
        <.link
          class="open-example inline-flex items-center gap-1.5 rounded-full px-3 py-2 text-[14px] font-[560] text-berry-dark no-underline hover:bg-blush"
          patch={Router.example_path(Atom.to_string(@example.id))}
          aria-label={"Open #{@example.label} in the playground"}
        >
          <.icon name="tabler-code" class="size-4" /> Open in playground
        </.link>
      </div>
    </li>
    """
  end

  attr :level, :integer, required: true

  defp level_dots(assigns) do
    ~H"""
    <span class="inline-flex gap-0.75" aria-hidden="true">
      <span
        :for={step <- 1..3}
        class={["size-2 rounded-full", if(step <= @level, do: "bg-current", else: "bg-current/25")]}
      ></span>
    </span>
    """
  end

  defp filtered?(%{query: query, features: features, levels: levels}) do
    String.trim(query) != "" or features != [] or levels != []
  end

  defp count_label(_shown, total, false), do: "All #{total} sketches"
  defp count_label(0, _total, true), do: "No sketches match."
  defp count_label(1, total, true), do: "1 of #{total} sketches"
  defp count_label(shown, total, true), do: "#{shown} of #{total} sketches"

  defp feature_label(feature), do: @features |> Map.fetch!(feature) |> elem(0)
  defp feature_icon(feature), do: @features |> Map.fetch!(feature) |> elem(1)
  defp level_label(level), do: Map.fetch!(@levels, level)
end
