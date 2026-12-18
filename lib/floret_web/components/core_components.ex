defmodule FloretWeb.CoreComponents do
  @moduledoc "Shared icons, code controls and sketch previews."
  use Phoenix.Component

  def copy_code_button(assigns) do
    ~H"""
    <button
      type="button"
      class="copy-example relative p-2 text-xs leading-none text-[#686579]"
      title="Copy code"
      aria-label="Copy code"
    >
      <.icon name="tabler-copy" class="size-4" />
      <span class="empty:hidden" role="status"></span>
    </button>
    """
  end

  attr :id, :string, required: true
  attr :sliders, :list, required: true
  attr :revision, :integer, required: true
  attr :on_change, :string, required: true
  attr :class, :any, default: nil

  def slider_controls(assigns) do
    ~H"""
    <div
      :if={@sliders != []}
      id={@id}
      class={[
        "mt-2 grid max-h-[34%] w-[min(92%,700px)] grid-cols-[repeat(auto-fit,minmax(min(235px,100%),1fr))] gap-x-6 gap-y-0.5 self-center overflow-y-auto",
        "can-hover:max-h-[min(30dvh,10rem)]",
        length(@sliders) == 1 && "can-hover:w-[min(92%,380px)]",
        length(@sliders) == 3 &&
          "xl:grid-cols-3 xl:gap-x-7 xl:[--slider-gap:8px] xl:[--slider-padding:0px]",
        @class
      ]}
      role="group"
      aria-label="Sketch controls"
      phx-hook="SketchControls"
      data-revision={@revision}
      data-on-change={@on_change}
    >
      <.slider_control :for={slider <- @sliders} control={slider} />
    </div>
    """
  end

  @doc """
  Renders a sketch slider. The documentation previews build the same markup
  in `assets/js/slider.js`, and `assets/css/slider.css` styles both.
  """
  attr :control, :map, required: true

  def slider_control(assigns) do
    assigns = assign(assigns, :label, slider_label(assigns.control.name))

    ~H"""
    <label class="floret-slider">
      <span class="floret-slider-name" title={@control.name}>{@label}</span>
      <input
        class="floret-slider-track"
        type="range"
        name={@control.name}
        aria-label={@label}
        min={@control.min}
        max={@control.max}
        step={@control.step}
        value={@control.value}
        style={"--fill: #{fill(@control)}%"}
      />
      <output class="floret-slider-value">{format_slider_value(@control.value, @control.step)}</output>
    </label>
    """
  end

  defp slider_label(name), do: name |> String.replace("_", " ") |> String.capitalize()

  defp fill(%{min: low, max: high, value: value}), do: (value - low) / (high - low) * 100

  @doc "Formats a slider value in its own units, with as many decimals as its step."
  def format_slider_value(value, step) when is_integer(step), do: to_string(round(value))

  def format_slider_value(value, step) do
    decimals =
      case String.split(Float.to_string(step), ".") do
        [_, digits] -> if String.contains?(digits, "e"), do: 2, else: String.length(digits)
        _ -> 2
      end

    :erlang.float_to_binary(value * 1.0, decimals: decimals)
  end

  attr :picture, :any, required: true
  attr :alt, :string, required: true
  attr :class, :string, required: true

  def sketch_preview(assigns) do
    ~H"""
    <img class={@class} alt={@alt} src={svg_url(@picture)} />
    """
  end

  # Isolate each SVG's internal references, even when multiple examples use #s0.
  defp svg_url(picture), do: "data:image/svg+xml;base64," <> Base.encode64(Floret.to_svg(picture))

  @doc """
  Renders a decorative Tabler icon. Use a literal name so Tailwind can
  include the SVG in the stylesheet, for example `<.icon name="tabler-copy" />`.
  """
  attr :name, :string, required: true
  attr :class, :any, default: nil

  def icon(%{name: "tabler-" <> _} = assigns) do
    ~H"""
    <span class={[@name, @class]} aria-hidden="true"></span>
    """
  end
end
