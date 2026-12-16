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

  def slider_controls(assigns) do
    assigns = assign(assigns, :trio, length(assigns.sliders) == 3)

    ~H"""
    <div
      :if={@sliders != []}
      id={@id}
      class={[
        "mt-2 grid max-h-[34%] w-[min(92%,700px)] grid-cols-[repeat(auto-fit,minmax(min(235px,100%),1fr))] gap-x-3 gap-y-1.5 self-center overflow-y-auto",
        "can-hover:mb-3 can-hover:max-h-[min(30dvh,10rem)] can-hover:justify-self-center",
        @trio && "xl:grid-cols-3 xl:gap-2"
      ]}
      role="group"
      aria-label="Sketch controls"
      phx-hook="SketchControls"
      data-revision={@revision}
      data-on-change={@on_change}
    >
      <.slider_control :for={slider <- @sliders} control={slider} trio={@trio} />
    </div>
    """
  end

  attr :control, :map, required: true
  attr :trio, :boolean, required: true

  defp slider_control(assigns) do
    assigns = assign(assigns, :label, assigns.control.name |> String.replace("_", " ") |> String.capitalize())

    ~H"""
    <label class={[
      "slider-control flex items-center gap-3.5 self-center bg-white font-[system-ui,sans-serif] text-[14px] leading-[1.35] font-[550] text-[#493d69]",
      "w-[min(100%,350px)] justify-self-center rounded-card px-4 py-1",
      @trio && "xl:gap-1.75 xl:px-2.75"
    ]}>
      <span class="max-w-[38%] truncate" title={@control.name}>{@label}</span>
      <input
        class={[
          "m-0 h-9 min-w-0 flex-1 cursor-pointer appearance-none rounded-[5px] bg-transparent bg-track bg-size-[100%_5px] bg-center bg-no-repeat",
          "focus-visible:outline-3 focus-visible:outline-offset-2 focus-visible:outline-focus",
          "thumb:box-border thumb:size-4.5 thumb:appearance-none thumb:rounded-full thumb:border-2 thumb:border-white thumb:bg-berry thumb:shadow-[0_1px_5px_#8d113d44]"
        ]}
        type="range"
        name={@control.name}
        aria-label={@label}
        min={@control.min}
        max={@control.max}
        step={@control.step}
        value={@control.value}
      />
      <output class="min-w-[4.7ch] text-right text-berry-dark tabular-nums">{@control.value}</output>
    </label>
    """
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
