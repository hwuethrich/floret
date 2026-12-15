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
      class="guide-example mx-0 my-5 grid overflow-clip rounded-[14px] bg-[#f8f8fc]"
      phx-hook="CodeExample"
    >
      <div class="example-source relative grid min-w-0 content-center gap-4.5">
        {render_slot(@code)}
        <.copy_code_button />
        <div
          :if={@controls != []}
          class="example-controls flex items-center gap-2.5 text-[14px] font-medium text-[#373347]"
        >
          {render_slot(@controls)}
        </div>
      </div>
      <div class="example-preview grid min-w-0 place-items-center bg-stage">
        {render_slot(@preview)}
      </div>
    </figure>
    """
  end
end
