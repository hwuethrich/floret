defmodule PipetteWeb.HomeComponents do
  @moduledoc "The live code samples on the homepage."
  use PipetteWeb, :html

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
      <div class="code-actions">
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
      title={@part.label}
      aria-label={
        if @part[:colors],
          do: "Change gradient, currently #{Enum.join(@part.colors, " to ")}",
          else: @part.label
      }
    ><.palette :if={@part[:colors]} colors={@part.colors} />{@part[:text]}</button>
    """
  end

  defp part(assigns) do
    ~H"""
    <.palette colors={@part.colors} />
    """
  end

  defp palette(assigns) do
    ~H"""
    <span class="palette">[<span class="palette-inks"><.ink :for={{color, i} <- Enum.with_index(@colors)} color={color} index={i} /></span>]</span>
    """
  end

  defp ink(assigns) do
    ~H"""
    {if @index > 0, do: ", "}<span class="named-ink" style={"--ink: #{@color}"}>{inspect(@color)}</span>
    """
  end

  attr :demo, :map, required: true

  def list_controls(assigns) do
    ~H"""
    <div class="list-controls" role="group" aria-label="Change the list">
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
