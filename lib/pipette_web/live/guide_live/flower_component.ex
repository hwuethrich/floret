defmodule PipetteWeb.GuideLive.FlowerComponent do
  @moduledoc "A self-contained lesson with a live Pipette SVG and matching code."
  use PipetteWeb, :live_component

  import PipetteWeb.GuideComponents

  @impl true
  def mount(socket), do: {:ok, assign(socket, count: 8)}

  @impl true
  def handle_event("less", _, socket), do: {:noreply, update(socket, :count, &max(3, &1 - 1))}
  def handle_event("more", _, socket), do: {:noreply, update(socket, :count, &min(24, &1 + 1))}

  @impl true
  def render(assigns) do
    ~H"""
    <section id={@id} aria-label="Try changing the petal count">
      <.demo id="example-flower">
        <:code>
          <pre><code>import Pipette

    petal(34, 12)
    |> repeat(<mark>{@count}</mark>)
    |> in_fan()
    |> colored([:coral, :gold])</code></pre>
        </:code>
        <:preview>
          <div class="flower-picture" role="img" aria-label={"Flower with #{@count} petals"}>
            {Phoenix.HTML.raw(flower(@count))}
          </div>
        </:preview>
        <:controls>
          <span>Petals</span>
          <button
            type="button"
            phx-target={@myself}
            phx-click="less"
            disabled={@count == 3}
            aria-label="Fewer petals"
          >−</button>
          <output aria-live="polite">{@count}</output>
          <button
            type="button"
            phx-target={@myself}
            phx-click="more"
            disabled={@count == 24}
            aria-label="More petals"
          >+</button>
        </:controls>
      </.demo>
    </section>
    """
  end

  defp flower(count) do
    petal = Pipette.petal(34, 12)

    petal
    |> Pipette.repeat(count)
    |> Pipette.in_fan()
    |> Pipette.colored([:coral, :gold])
    |> Pipette.show(size: {80, 80})
    |> Pipette.to_svg()
  end
end
