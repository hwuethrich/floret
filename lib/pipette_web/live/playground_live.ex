defmodule PipetteWeb.PlaygroundLive do
  @moduledoc "The playground running in the browser's Popcorn VM."
  use PipetteWeb, :live_view

  import PipetteWeb.PlaygroundComponents

  alias Pipette.Evaluator
  alias PipetteWeb.Logo
  alias PipetteWeb.Playground.Examples

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     assign(socket,
       state: :ready,
       error: nil,
       groups: Examples.groups(),
       initial_source: Examples.initial_source()
     )}
  end

  @impl true
  def update(params, socket) do
    source = Logo.source(params[:logo])

    cond do
      !socket.assigns[:initialized] ->
        {:ok, assign(socket, initialized: true, initial_source: source || Examples.initial_source())}

      source ->
        {:ok, push_event(socket, "pipette:example", %{source: source})}

      true ->
        {:ok, socket}
    end
  end

  @impl true
  def handle_event("run", _, %{assigns: %{state: :busy}} = socket), do: {:noreply, socket}

  def handle_event("run", %{"source" => source}, socket) do
    Evaluator.submit(source)
    {:noreply, assign(socket, state: :busy, error: nil)}
  end

  def handle_event("render_error", %{"message" => message}, socket) do
    {:noreply, assign(socket, state: :error, error: message)}
  end

  @impl true
  def handle_info({:evaluated, %{"ok" => true} = result}, socket) do
    # Send the reel once. Keeping it out of assigns avoids copying an entire
    # animation on subsequent DOM updates.
    socket =
      socket
      |> assign(state: :ready, error: nil)
      |> push_event("pipette:render", Map.take(result, ["reel", "file", "speedSlider"]))

    {:noreply, socket}
  end

  def handle_info({:evaluated, %{"message" => message}}, socket) do
    {:noreply, assign(socket, state: :error, error: message)}
  end
end
