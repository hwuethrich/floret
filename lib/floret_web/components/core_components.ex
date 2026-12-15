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
      <.icon name={:copy} class="size-4" />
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

  attr :class, :string, default: nil

  attr(:name, :atom,
    required: true,
    values: [:book, :back, :arrow, :copy, :examples, :chevron, :run, :reset, :preview, :expand]
  )

  def icon(assigns) do
    ~H"""
    <svg class={["icon-#{@name}", @class]} viewBox="0 0 24 24" aria-hidden="true">
      <path :if={@name == :book} d="M12 6Q8 3 2 4v15q6-1 10 2 4-3 10-2V4q-6-1-10 2v15" />
      <path :if={@name == :back} d="M20 12H4m7-7-7 7 7 7" />
      <path :if={@name == :arrow} d="M4 12h16m-7-7 7 7-7 7" />
      <path :if={@name == :copy} d="M8 8h12v13H8zM15 5V3H3v13h2" />
      <path :if={@name == :chevron} d="m6 9 6 6 6-6" />
      <path :if={@name == :examples} d="M3 3h7v7H3zM14 3h7v7h-7zM3 14h7v7H3zM14 14h7v7h-7z" />
      <path
        :if={@name == :run}
        fill="currentColor"
        stroke="none"
        d="M4 4q0-3 3-1.5l14 8q2.5 1.5 0 3l-14 8Q4 23 4 20Z"
      />
      <path :if={@name == :reset} d="M3.5 10a8.6 8.6 0 1 1 1.4 7M3.5 4v6h6" />
      <path
        :if={@name == :preview}
        d="M2 12q10-16 20 0-10 16-20 0Z M15.5 12a3.5 3.5 0 1 1-7 0 3.5 3.5 0 1 1 7 0"
      />
      <path :if={@name == :expand} d="M4 9V4h5m6 0h5v5m0 6v5h-5M9 20H4v-5" />
    </svg>
    """
  end
end
