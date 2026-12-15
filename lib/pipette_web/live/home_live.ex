defmodule PipetteWeb.HomeLive do
  @moduledoc "An interactive walkthrough of the Pipette flower."
  use PipetteWeb, :live_view

  alias PipetteWeb.Logo

  @impl true
  def mount(_params, _session, socket) do
    {:ok, socket |> assign(:steps, Logo.steps()) |> show_step("drop")}
  end

  @impl true
  def handle_event("step", %{"id" => id}, socket) do
    if Logo.source(id) do
      {:noreply, show_step(socket, id)}
    else
      {:noreply, socket}
    end
  end

  defp show_step(socket, id) do
    size = if id in ["drop", "shade"], do: 114, else: 206
    scene = id |> Logo.draw() |> Pipette.show(background: :transparent, size: {size, size})

    assign(socket, step: Logo.step(id), scene: scene)
  end
end
