defmodule PipetteWeb.HomeLive do
  @moduledoc "The Pipette flower walkthrough and gallery of editable sketches."
  use PipetteWeb, :live_view

  alias PipetteWeb.Gallery
  alias PipetteWeb.Logo

  @impl true
  def mount(_params, _session, socket) do
    socket =
      socket
      |> assign(steps: Logo.steps(), fan: Logo.fan_layout(), revision: 0, gallery: Gallery.sketches())
      |> show_step("drop")

    {:ok, socket}
  end

  @impl true
  def handle_event("step", %{"id" => id}, socket) do
    if Logo.source(id) do
      {:noreply, show_step(socket, id)}
    else
      {:noreply, socket}
    end
  end

  def handle_event("adjust", %{"revision" => revision, "values" => values}, socket) do
    if revision == socket.assigns.revision and socket.assigns.sliders != [] and is_map(values) do
      {:noreply, preview(socket, values)}
    else
      {:noreply, socket}
    end
  end

  defp show_step(socket, id) do
    socket
    |> update(:revision, &(&1 + 1))
    |> assign(:step, Logo.step(id))
    |> preview(%{})
  end

  defp preview(socket, values) do
    {scene, sliders} = Logo.preview(socket.assigns.step.id, values)
    assign(socket, scene: scene, sliders: sliders)
  end
end
