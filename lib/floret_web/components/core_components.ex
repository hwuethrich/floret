defmodule FloretWeb.CoreComponents do
  @moduledoc "Shared icons, code controls and sketch previews."
  use Phoenix.Component

  attr :inline, :boolean, default: false

  def copy_code_button(assigns) do
    ~H"""
    <button
      type="button"
      class={[
        "copy-example p-2 text-xs leading-none text-[#686579]",
        if(@inline, do: "relative", else: "absolute top-2 right-2 flex-row-reverse")
      ]}
      title="Copy code"
      aria-label="Copy code"
    >
      <.icon name="tabler-copy" class="size-4" />
      <span class={["empty:hidden", !@inline && "bg-sample"]} role="status"></span>
    </button>
    """
  end

  attr :id, :string, required: true
  attr :sliders, :list, required: true
  attr :revision, :integer, required: true

  def slider_controls(assigns) do
    assigns = assign(assigns, :trio, length(assigns.sliders) == 3)

    ~H"""
    <div
      :if={@sliders != []}
      id={@id}
      class={[
        "mt-2 grid max-h-[34%] w-[min(92%,700px)] grid-cols-[repeat(auto-fit,minmax(min(235px,100%),1fr))] gap-x-3 gap-y-1.5 self-center overflow-y-auto",
        @trio && "xl:grid-cols-3 xl:gap-2"
      ]}
      role="group"
      aria-label="Sketch controls"
      phx-hook="SketchControls"
      data-revision={@revision}
    >
      <.slider_control
        :for={slider <- @sliders}
        control={slider}
        placement={if @trio, do: :trio, else: :preview}
      />
    </div>
    """
  end

  attr :control, :map, required: true
  attr :placement, :atom, values: [:guide, :preview, :trio], default: :guide

  def slider_control(assigns) do
    assigns = assign(assigns, :label, assigns.control.name |> String.replace("_", " ") |> String.capitalize())

    ~H"""
    <label class={[
      "slider-control flex items-center gap-3.5 self-center bg-white font-[system-ui,sans-serif] text-[14px] leading-[1.35] font-[550] text-[#493d69]",
      if(@placement == :guide,
        do: "w-full rounded-control border border-edge px-3 py-0.5",
        else: "w-[min(100%,350px)] justify-self-center rounded-card px-4 py-1"
      ),
      @placement == :trio && "xl:gap-1.75 xl:px-2.75"
    ]}>
      <span class={@placement != :guide && "max-w-[38%] truncate"} title={@control.name}>{@label}</span>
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

  attr :id, :string, required: true
  attr :picture, :any, required: true
  attr :alt, :string, required: true
  attr :animated, :boolean, default: false
  attr :controls, :boolean, default: true
  attr :image_class, :string, default: "block h-[clamp(174px,28cqi,224px)] w-full object-contain"
  attr :width, :integer, default: 720
  attr :height, :integer, default: 360

  def sketch_preview(assigns) do
    ~H"""
    <div
      :if={@animated}
      id={@id}
      class="motion-preview sticky inset-y-[max(12px,50vh-130px)] grid w-full place-items-center gap-3 @max-demo:max-w-[310px]"
      phx-hook={if @controls, do: "MotionPreview"}
      phx-update="ignore"
      data-reel={JSON.encode!(Floret.Asobi.to_reel(@picture))}
    >
      <canvas class="block w-full" role="img" aria-label={@alt} width={@width} height={@height}></canvas>
      <button
        :if={@controls}
        type="button"
        class="bg-[#29253f] px-3.5 py-1.5 text-[13px] text-white hover:bg-[#423967]"
      >Play</button>
    </div>
    <img :if={!@animated} class={@image_class} alt={@alt} src={svg_url(@picture)} />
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
