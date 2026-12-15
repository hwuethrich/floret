defmodule FloretWeb.AppLive do
  @moduledoc "Owns URL patches and keeps visited views mounted across navigation."
  use FloretWeb, :live_view

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, visited: MapSet.new(), topic: "start", playground: %{})}
  end

  @impl true
  def handle_params(params, _url, socket) do
    page = Router.page(params)
    topic = if page == :guide, do: Map.get(params, "topic", "start"), else: socket.assigns.topic
    # Keep the selected sketch on other pages so Back preserves any edits.
    playground =
      if page == :playground, do: Map.take(params, ~w(logo example demo values)), else: socket.assigns.playground

    socket =
      socket
      |> assign(page: page, topic: topic, playground: playground)
      |> update(:visited, &MapSet.put(&1, page))

    {:noreply, socket}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div
      id="pages"
      phx-hook="Navigation"
      data-page={@page}
      data-topic={@topic}
      data-mark={Layouts.mark()}
    >
      <div
        id="home-page"
        class="mx-auto max-w-[1110px] text-forest outline-none [&_:focus-visible]:outline-3 [&_:focus-visible]:outline-offset-4 [&_:focus-visible]:outline-focus"
        hidden={@page != :home}
        tabindex="-1"
      >
        <Layouts.local_page
          :if={MapSet.member?(@visited, :home)}
          id="home-view"
          view={FloretWeb.HomeLive}
        />
      </div>
      <div id="playground-page" class="focus:outline-none" hidden={@page != :playground} tabindex="-1">
        <Layouts.local_page
          :if={MapSet.member?(@visited, :playground)}
          id="editor-view"
          view={FloretWeb.PlaygroundLive}
          params={@playground}
        />
      </div>
      <div id="guide-page" class="focus:outline-none" hidden={@page != :guide} tabindex="-1">
        <Layouts.local_page
          :if={MapSet.member?(@visited, :guide)}
          id="guide-view"
          view={FloretWeb.GuideLive}
          params={%{topic: @topic}}
        />
      </div>
    </div>
    """
  end
end
