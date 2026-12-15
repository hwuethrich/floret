defmodule FloretWeb.GuideLive.ComparisonComponent do
  @moduledoc "Switch between versions of a sketch that differ in one expression."
  use FloretWeb, :live_component

  import FloretWeb.GuideComponents

  @impl true
  def update(%{options: [{first, _} | _]} = assigns, socket) do
    {:ok, socket |> assign(assigns) |> assign_new(:selected, fn -> first end)}
  end

  @impl true
  def handle_event("choose", %{"example" => name}, socket) do
    case Enum.find(socket.assigns.options, fn {key, _} -> Atom.to_string(key) == name end) do
      {key, _} -> {:noreply, assign(socket, :selected, key)}
      nil -> {:noreply, socket}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <section id={@id} aria-label={@label}>
      <.example
        id={"#{@id}-demo"}
        name={@selected}
        alt={"#{@alt} (#{@options[@selected]})"}
      >
        <:controls>
          <div
            class="example-options flex rounded-[10px] bg-[#f4edeb] p-0.75"
            role="group"
            aria-label={@label}
          >
            <button
              :for={{key, label} <- @options}
              type="button"
              class={[
                "rounded-[7px] px-2.75 py-1.5 compact:px-3.5",
                if(@selected == key,
                  do: "bg-white text-berry-dark shadow-[0_1px_4px_#2a20451a]",
                  else: "text-[#535064] hover:bg-blush-dark"
                )
              ]}
              phx-target={@myself}
              phx-click="choose"
              phx-value-example={key}
              aria-pressed={to_string(@selected == key)}
            >
              {label}
            </button>
          </div>
        </:controls>
      </.example>
    </section>
    """
  end
end
