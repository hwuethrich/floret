defmodule FloretWeb.HomeComponents do
  @moduledoc "The live code samples on the homepage."
  use FloretWeb, :html

  alias Phoenix.LiveView.JS

  attr :class, :string, required: true

  def motion_button(assigns) do
    ~H"""
    <button
      type="button"
      class={[
        "motion-toggle group absolute grid min-h-0 place-content-center gap-0 rounded-full p-0",
        @class
      ]}
    >
      <.icon name="tabler-player-play-filled" class="ml-0.5 size-5 group-data-playing:hidden" />
      <.icon name="tabler-player-pause-filled" class="hidden size-5 group-data-playing:inline-block" />
      <span class="sr-only" data-playback-label>Play</span>
    </button>
    """
  end

  attr :path, :string, required: true
  attr :class, :string, default: "text-berry"
  slot :inner_block, required: true

  def sketch_link(assigns) do
    ~H"""
    <.link
      patch={@path}
      class={[
        "edit-sketch inline-flex items-center gap-[.55em] py-2.5 text-[15px] font-[560] no-underline underline-offset-5 hover:underline",
        @class
      ]}
    >
      {render_slot(@inner_block)} <.icon name="tabler-arrow-up-right" class="size-[1.1em]" />
    </.link>
    """
  end

  attr :sketch, :map, required: true
  attr :on_change, :string, required: true

  def snippet(assigns) do
    ~H"""
    <div
      id={"code-#{@sketch.name}"}
      phx-hook="Snippet"
      class={[
        "snippet @container [--color-keyword:#8b4392] [--color-function:#12635d]",
        @sketch.name == "flower" && "tablet:mt-[clamp(22px,2.6vw,40px)]"
      ]}
      data-demo={@sketch.name}
      data-source={@sketch.source}
      data-on-change={@on_change}
    >
      <pre><code class={[
        "block font-medium text-[#344339]",
        if(@sketch.name == "flower",
          do: "text-[min(4.55cqi,18px)] leading-normal tablet:text-[min(4.2cqi,19px)]",
          else: "min-h-[7em] text-[15px] leading-[1.8] whitespace-pre-wrap xs:text-[min(4.55cqi,17px)] tablet:text-[clamp(15px,3.85cqi,18px)] tablet:leading-[1.75]"
        )
      ]}><.part :for={part <- @sketch.parts} part={part} sketch={@sketch} /></code></pre>
      <div class="mt-4 flex items-center gap-3.5 tablet:mt-6.5">
        <.sketch_link path={Router.demo_path(@sketch)}>Edit in playground</.sketch_link>
        <.copy_code_button />
      </div>
    </div>
    """
  end

  defp part(%{part: text} = assigns) when is_binary(text) do
    ~H"{@part}"
  end

  defp part(%{part: %{range: _}} = assigns) do
    ~H"""
    <span
      class={[
        "scrub relative inline-block min-w-[1.35em] cursor-ew-resize touch-none rounded-[.28em] py-[.02em] text-center leading-[1.32] font-semibold select-none",
        number_class(@sketch.name, @part.index)
      ]}
      id={"#{@sketch.name}-#{@part.index}"}
      data-index={@part.index}
      role="slider"
      tabindex="0"
      aria-label={@part.label}
      aria-valuemin={@part.range.first}
      aria-valuemax={@part.range.last}
      aria-valuenow={@part.text}
      title={@part.label <> " · Drag or use the arrow keys"}
    >{@part.text}</span>
    """
  end

  defp part(%{part: %{index: _}} = assigns) do
    ~H"""
    <button
      type="button"
      class={[
        "relative inline-block min-h-0 bg-blush leading-[1.32] hover:bg-blush-dark",
        if(@part[:colors],
          do: "gradient-choice rounded-[.3em] px-[.24em] py-[.04em] tip-focus:before:color-tip",
          else:
            "shape-name min-w-[1.35em] rounded-[.28em] px-[.22em] py-[.02em] text-center font-semibold text-berry-dark select-none"
        )
      ]}
      data-index={@part.index}
      data-next={rem(Enum.at(@sketch.values, @part.index) + 1, @part.max + 1)}
      title={unless @part[:colors], do: @part.label}
      data-hex={if @part[:colors], do: Enum.map_join(@part.colors, " → ", &hex/1)}
      aria-label={
        if @part[:colors],
          do: "Change gradient, currently #{Enum.map_join(@part.colors, " to ", &color_label/1)}",
          else: @part.label
      }
    ><.palette :if={@part[:colors]} colors={@part.colors} interactive /><.icon
      :if={@part[:colors]}
      name="tabler-refresh"
      class="ml-[.3em] size-[1em] text-berry"
    />{@part[:text]}</button>
    """
  end

  defp part(%{part: %{color: _}} = assigns) do
    ~H"""
    <.ink color={@part.color} index={0} interactive={false} />
    """
  end

  defp part(assigns) do
    ~H"""
    <.palette colors={@part.colors} />
    """
  end

  defp number_class("numbers", _index), do: "bg-[#ffdfa1] px-[.22em] text-[#763905] hover:bg-[#ffc767]"

  # The initial petal count doubles as a hint for all draggable numbers.
  defp number_class("flower", 3) do
    [
      "bg-[#ffdb59] px-[.42em] text-[#4d3312]",
      "before:pointer-events-none before:absolute before:bottom-[.26em] before:left-[calc(100%+.85em)] before:h-[1.65em] before:w-[4em] before:bg-arrow before:bg-contain before:bg-center before:bg-no-repeat",
      "after:pointer-events-none after:absolute after:-top-[1.24em] after:left-[calc(100%+4.55em)] after:-rotate-8 after:font-hand after:text-[1.09em] after:leading-[1.4] after:text-berry after:content-['drag_me!']"
    ]
  end

  defp number_class("flower", _index) do
    "bg-blush px-[.22em] text-berry-dark hover:bg-blush-dark focus-visible:bg-blush-dark"
  end

  attr :colors, :list, required: true
  attr :interactive, :boolean, default: false

  defp palette(assigns) do
    ~H"""
    <span class={[
      "palette inline-block whitespace-nowrap",
      if(@interactive,
        do: "text-[#593a44]",
        else:
          "text-[#663a35] [&_.ink-dot:first-child]:[--tip-x:-25%] [&_.ink-dot:last-child]:[--tip-x:-75%]"
      )
    ]}>[<.ink
      :for={{color, i} <- Enum.with_index(@colors)}
      color={color}
      index={i}
      interactive={@interactive}
    />]</span>
    """
  end

  defp ink(assigns) do
    ~H"""
    {if @index > 0, do: ", "}<span
      class={[
        "ink-dot relative inline-block size-[.9em] rounded-[50%] bg-(--ink) align-[-.08em] shadow-[inset_0_0_0_1px_#30214036]",
        "hover:after:color-tip tip-focus:after:color-tip",
        !@interactive && "cursor-help"
      ]}
      style={"--ink: #{hex(@color)}"}
      data-hex={hex(@color)}
      role="img"
      aria-label={color_label(@color)}
      tabindex={unless @interactive, do: "0"}
    ><span class="sr-only">{inspect(@color)}</span></span>
    """
  end

  defp color_label(color), do: "#{color} #{hex(color)}"

  defp hex(color) do
    {r, g, b, _} = Floret.Color.parse(color)
    "#" <> Base.encode16(<<r, g, b>>)
  end

  defp list_action_class, do: "w-7.5 justify-center p-0 hover:bg-[#ffe4a7] xs:w-9"

  attr :demo, :map, required: true
  attr :on_change, :string, required: true
  attr :on_rearrange, :string, required: true

  def list_controls(assigns) do
    ~H"""
    <div
      class={[
        "mt-4 mb-5.5 flex flex-wrap items-center text-[13px] xs:gap-1 xs:text-[14px] tablet:my-6",
        "*:h-9 *:min-h-0 *:rounded-[24px] *:disabled:cursor-default *:disabled:opacity-32"
      ]}
      role="group"
      aria-label="Change the list"
    >
      <button
        :for={{label, index} <- Enum.with_index(~w(Discs Hearts Bars))}
        class="px-1.75 py-0 aria-pressed:bg-forest aria-pressed:text-white aria-[pressed=false]:hover:bg-[#ffe4a7] desktop:px-2.75"
        type="button"
        phx-click={JS.push(@on_change, value: %{demo: @demo.name, index: 0, value: index})}
        aria-pressed={to_string(hd(@demo.values) == index)}
      >{label}</button>
      <button
        type="button"
        phx-click={@on_rearrange}
        class={[list_action_class(), "ml-1 desktop:ml-2.5"]}
        phx-value-action="remove"
        aria-label="Remove number"
        disabled={length(@demo.values) == 3}
      ><.icon name="tabler-minus" /></button>
      <button
        type="button"
        phx-click={@on_rearrange}
        class={list_action_class()}
        phx-value-action="add"
        aria-label="Add number"
        disabled={length(@demo.values) == 9}
      ><.icon name="tabler-plus" /></button>
      <button
        type="button"
        phx-click={@on_rearrange}
        class={list_action_class()}
        phx-value-action="shuffle"
        title="Shuffle"
        aria-label="Shuffle"
      >
        <.icon name="tabler-arrows-shuffle" />
      </button>
    </div>
    """
  end
end
