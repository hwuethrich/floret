defmodule FloretWeb.GuideLive.FlowerComponent do
  @moduledoc "A self-contained lesson with a live Floret SVG and matching code."
  use FloretWeb, :live_component

  import FloretWeb.GuideComponents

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
          <pre><code>import Floret

    petal(34, 12)
    |> repeat(<mark class="rounded-[3px] bg-blush-dark px-0.5 py-px font-bold text-berry-dark">{@count}</mark>)
    |> in_fan()
    |> colored([:coral, :gold])</code></pre>
        </:code>
        <:preview>
          <div
            class="flower-picture w-full [&_svg]:block [&_svg]:h-[clamp(174px,28cqi,224px)] [&_svg]:w-full [&_svg]:stroke-none [&_svg]:object-contain"
            role="img"
            aria-label={"Flower with #{@count} petals"}
          >
            {Phoenix.HTML.raw(flower(@count))}
          </div>
        </:preview>
        <:controls>
          <span class="mr-1.25">Petals</span>
          <button
            class={step_class()}
            type="button"
            phx-target={@myself}
            phx-click="less"
            disabled={@count == 3}
            aria-label="Fewer petals"
          ><.icon name="tabler-minus" /></button>
          <output class="w-[2ch] text-center tabular-nums" aria-live="polite">{@count}</output>
          <button
            class={step_class()}
            type="button"
            phx-target={@myself}
            phx-click="more"
            disabled={@count == 24}
            aria-label="More petals"
          ><.icon name="tabler-plus" /></button>
        </:controls>
      </.demo>
    </section>
    """
  end

  defp step_class do
    "size-8.5 justify-center bg-blush p-0 text-[20px] text-berry-dark hover:bg-blush-dark disabled:cursor-default disabled:opacity-45"
  end

  defp flower(count) do
    petal = Floret.petal(34, 12)

    petal
    |> Floret.repeat(count)
    |> Floret.in_fan()
    |> Floret.colored([:coral, :gold])
    |> Floret.show(size: {80, 80})
    |> Floret.to_svg()
  end
end
