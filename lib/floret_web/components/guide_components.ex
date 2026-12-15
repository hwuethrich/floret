defmodule FloretWeb.GuideComponents do
  @moduledoc "Code and its matching preview, with optional controls for a lesson."
  use FloretWeb, :html

  alias FloretWeb.GuideLive.Examples

  attr :id, :string, default: nil
  attr :name, :atom, required: true
  attr :alt, :string, required: true
  attr :animated, :boolean, default: false
  attr :height, :integer, default: 360
  slot :controls

  def example(assigns) do
    {source, value} = Examples.get(assigns.name)
    picture = if is_struct(value, Floret.Export), do: value.picture, else: value
    assigns = assign(assigns, source: source, picture: picture)

    ~H"""
    <.demo id={@id || "example-#{@name}"}>
      <:code><pre><code>{@source}</code></pre></:code>
      <:controls :if={@controls != []}>{render_slot(@controls)}</:controls>
      <:preview>
        <.sketch_preview
          id={"motion-#{@name}"}
          picture={@picture}
          alt={@alt}
          animated={@animated}
          height={@height}
        />
      </:preview>
    </.demo>
    """
  end

  attr :id, :string, required: true
  slot :code, required: true
  slot :preview, required: true
  slot :controls

  def demo(assigns) do
    ~H"""
    <figure
      id={@id}
      class="guide-example mx-0 my-5 grid grid-cols-1 overflow-clip rounded-card bg-sample @demo:grid-cols-[minmax(0,1.25fr)_minmax(0,1fr)]"
      phx-hook="CodeExample"
    >
      <div class={[
        "example-source relative grid min-w-0 content-center gap-4.5 rounded-t-card border border-b-0 border-edge px-4 py-5",
        "@demo:rounded-tr-none @demo:rounded-bl-card @demo:border-r-0 @demo:border-b @demo:px-[clamp(16px,3cqi,26px)] @demo:py-6.5",
        "[&_pre]:min-w-0 [&_pre]:whitespace-pre-wrap [&_code]:block [&_code]:text-example [&_code]:leading-[1.75] [&_code]:text-[#242137] [&_code]:[tab-size:2]"
      ]}>
        {render_slot(@code)}
        <.copy_code_button />
        <div
          :if={@controls != []}
          class="example-controls flex flex-wrap items-center gap-2.5 text-[14px] font-medium text-[#373347] @max-demo:justify-center"
        >
          {render_slot(@controls)}
        </div>
      </div>
      <div class="example-preview grid min-w-0 place-items-center bg-stage p-4.5 @demo:p-5.5">
        {render_slot(@preview)}
      </div>
    </figure>
    """
  end
end
