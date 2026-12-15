defmodule FloretWeb.GuideLive.InputComponent do
  @moduledoc "Run a guide sketch again only when a slider read by Elixir changes."
  use FloretWeb, :live_component

  import FloretWeb.GuideComponents

  alias Floret.Asobi
  alias Floret.Slider
  alias FloretWeb.GuideLive.Examples

  @impl true
  def update(assigns, socket) do
    socket = socket |> assign(pointer: false, keys: []) |> assign(assigns)
    {:ok, if(socket.assigns[:source], do: socket, else: preview(socket, %{}))}
  end

  @impl true
  def handle_event("adjust", %{"values" => values}, socket) when is_map(values) do
    {:noreply, preview(socket, values)}
  end

  defp preview(socket, values) do
    {{source, picture}, controls} = Slider.collect(values, fn -> Examples.get(socket.assigns.name) end)
    {reel, specs} = Asobi.compile(picture)

    # Live inputs also get a visible slider, even on devices without hover.
    live =
      for {name, spec} <- specs, not Enum.any?(controls, &(&1.name == name)) do
        Map.put(spec, :value, spec.default)
      end

    assign(socket, source: source, reel: reel, controls: controls, live: live)
  end

  @impl true
  def render(assigns) do
    ~H"""
    <section id={@id} phx-hook="InputPreview" data-reel={JSON.encode!(@reel)}>
      <.demo id={"#{@id}-demo"}>
        <:code><pre><code>{@source}</code></pre></:code>
        <:controls :if={@controls != [] or @live != []}>
          <div :if={@controls != []} class="w-full" data-rebuild>
            <.slider_control :for={control <- @controls} control={control} />
          </div>
          <.slider_control :for={control <- @live} control={control} />
        </:controls>
        <:controls :if={@keys != []}>
          <button
            :for={{key, label} <- @keys}
            type="button"
            class={[
              "input-key group justify-center bg-blush py-1.75 pr-3 pl-2 text-[14px] text-berry-dark hover:bg-blush-dark",
              "aria-pressed:bg-berry aria-pressed:text-white aria-pressed:hover:bg-berry"
            ]}
            data-key={key}
            aria-keyshortcuts={String.upcase(key)}
            aria-pressed={if key in (@reel["values"]["toggles"] || []), do: "false"}
          >
            <kbd class="rounded-sm bg-[#ffffffbd] px-1.75 py-1 font-mono font-semibold group-aria-pressed:text-berry-dark">{String.upcase(
              key
            )}</kbd> {label}
          </button>
        </:controls>
        <:preview>
          <canvas
            class={[
              "input-canvas block w-full max-w-[330px]",
              @pointer &&
                "pointer-canvas cursor-crosshair touch-none focus-visible:rounded-lg focus-visible:outline-2 focus-visible:outline-focus"
            ]}
            width="720"
            height="520"
            role="img"
            aria-label={@alt}
            tabindex={if @pointer, do: "0"}
          />
        </:preview>
      </.demo>
    </section>
    """
  end
end
