defmodule PipetteWeb.GuideComponents do
  @moduledoc "Code and its matching preview, with optional controls for a lesson."
  use PipetteWeb, :html

  alias PipetteWeb.GuideLive.Examples

  attr :id, :string, default: nil
  attr :name, :atom, required: true
  attr :alt, :string, required: true
  attr :animated, :boolean, default: false
  slot :controls

  def example(assigns) do
    {source, value} = Examples.get(assigns.name)
    picture = if is_struct(value, Pipette.Export), do: value.picture, else: value
    assigns = assign(assigns, source: source, picture: picture)

    ~H"""
    <.demo id={@id || "example-#{@name}"}>
      <:code><pre><code>{@source}</code></pre></:code>
      <:controls :if={@controls != []}>{render_slot(@controls)}</:controls>
      <:preview>
        <div
          :if={@animated}
          id={"motion-#{@name}"}
          class="guide-motion"
          phx-hook="GuideMotion"
          phx-update="ignore"
          data-reel={JSON.encode!(Pipette.Asobi.to_reel(@picture))}
        >
          <canvas role="img" aria-label={@alt} width="720" height="360"></canvas>
          <button type="button">Play</button>
        </div>
        <img :if={!@animated} alt={@alt} src={svg_url(@picture)} />
      </:preview>
    </.demo>
    """
  end

  # Isolate each SVG's internal references, even when multiple examples use #s0.
  defp svg_url(picture), do: "data:image/svg+xml;base64," <> Base.encode64(Pipette.to_svg(picture))

  attr :id, :string, required: true
  slot :code, required: true
  slot :preview, required: true
  slot :controls

  def demo(assigns) do
    ~H"""
    <figure id={@id} class="guide-example" phx-hook="GuideExample">
      <div class="example-source">
        {render_slot(@code)}
        <button type="button" class="copy-example" title="Copy code" aria-label="Copy code">
          <.icon name={:copy} />
          <span role="status"></span>
        </button>
        <div :if={@controls != []} class="example-controls">{render_slot(@controls)}</div>
      </div>
      <div class="example-preview">{render_slot(@preview)}</div>
    </figure>
    """
  end
end
