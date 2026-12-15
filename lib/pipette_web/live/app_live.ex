defmodule PipetteWeb.AppLive do
  @moduledoc "Owns URL patches and keeps visited views mounted across navigation."
  use PipetteWeb, :live_view

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, visited: MapSet.new(), topic: "start")}
  end

  @impl true
  def handle_params(params, _url, socket) do
    page = Router.page(params)
    topic = if page == :guide, do: Map.get(params, "topic", "start"), else: socket.assigns.topic

    socket =
      socket
      |> assign(page: page, topic: topic)
      |> update(:visited, &MapSet.put(&1, page))

    {:noreply, socket}
  end
end
