defmodule PipetteWeb.GuideLive.ComparisonComponent do
  @moduledoc "Switch between versions of a sketch that differ in one expression."
  use PipetteWeb, :live_component

  import PipetteWeb.GuideComponents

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
          <div class="example-options" role="group" aria-label={@label}>
            <button
              :for={{key, label} <- @options}
              type="button"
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
