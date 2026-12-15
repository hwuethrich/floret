defmodule FloretWeb.HomeComponents do
  @moduledoc "The live code samples on the homepage."
  use FloretWeb, :html

  alias Phoenix.LiveView.JS

  attr :sketch, :map, required: true

  def snippet(assigns) do
    ~H"""
    <div
      id={"code-#{@sketch.name}"}
      phx-hook="Snippet"
      class="snippet"
      data-demo={@sketch.name}
      data-source={@sketch.source}
    >
      <pre><code><.part :for={part <- @sketch.parts} part={part} sketch={@sketch} /></code></pre>
      <div class="code-actions flex items-center gap-3.5">
        <.link patch={Router.demo_path(@sketch)} class="edit-sketch">
          Edit in playground <.icon name={:arrow} />
        </.link>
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
      class="scrub"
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
      class={if @part[:colors], do: "gradient-choice", else: "shape-name"}
      data-index={@part.index}
      data-next={rem(Enum.at(@sketch.values, @part.index) + 1, @part.max + 1)}
      title={unless @part[:colors], do: @part.label}
      data-hex={if @part[:colors], do: Enum.map_join(@part.colors, " → ", &hex/1)}
      aria-label={
        if @part[:colors],
          do: "Change gradient, currently #{Enum.map_join(@part.colors, " to ", &color_label/1)}",
          else: @part.label
      }
    ><.palette :if={@part[:colors]} colors={@part.colors} interactive />{@part[:text]}</button>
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

  attr :colors, :list, required: true
  attr :interactive, :boolean, default: false

  defp palette(assigns) do
    ~H"""
    <span class="palette">[<.ink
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
      class="ink-dot"
      style={"--ink: #{hex(@color)}"}
      data-hex={hex(@color)}
      role="img"
      aria-label={color_label(@color)}
      tabindex={unless @interactive, do: "0"}
    ><span class="ink-source">{inspect(@color)}</span></span>
    """
  end

  defp color_label(color), do: "#{color} #{hex(color)}"

  defp hex(color) do
    {r, g, b, _} = Floret.Color.parse(color)
    "#" <> Base.encode16(<<r, g, b>>)
  end

  attr :demo, :map, required: true

  def list_controls(assigns) do
    ~H"""
    <div class="list-controls flex flex-wrap items-center" role="group" aria-label="Change the list">
      <button
        :for={{label, index} <- Enum.with_index(~w(Discs Hearts Bars))}
        type="button"
        phx-click={JS.push("change", value: %{demo: "numbers", index: 0, value: index})}
        aria-pressed={to_string(hd(@demo.values) == index)}
      >{label}</button>
      <button
        type="button"
        phx-click="list"
        phx-value-action="remove"
        aria-label="Remove number"
        disabled={length(@demo.values) == 3}
      >−</button>
      <button
        type="button"
        phx-click="list"
        phx-value-action="add"
        aria-label="Add number"
        disabled={length(@demo.values) == 9}
      >+</button>
      <button
        type="button"
        phx-click="list"
        phx-value-action="shuffle"
        title="Shuffle"
        aria-label="Shuffle"
      >
        <svg viewBox="0 0 24 24" aria-hidden="true">
          <path d="M3 6h2c6 0 8 12 14 12h2m-3-3 3 3-3 3M3 18h2c2 0 3.5-1.5 5-3.5M14 9c2-2.5 3-3 5-3h2m-3-3 3 3-3 3" />
        </svg>
      </button>
    </div>
    """
  end
end
