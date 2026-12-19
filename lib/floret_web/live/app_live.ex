defmodule FloretWeb.AppLive do
  @moduledoc "Owns URL patches and keeps visited views mounted across navigation."
  use FloretWeb, :live_view

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, visited: MapSet.new())}
  end

  @impl true
  def handle_params(params, url, socket) do
    # The playground needs to know whether Run on the examples page opened it.
    previous = socket.assigns[:route]
    route = params |> Router.route(url) |> Map.put(:from, previous && previous.page)

    socket =
      socket
      |> assign(:route, route)
      |> update(:visited, &MapSet.put(&1, route.page))

    {:noreply, socket}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div
      id="pages"
      phx-hook="Navigation"
      data-page={@route.page}
      data-mark={Layouts.mark()}
    >
      <div id="home-page" class={page_class()} hidden={@route.page != :home} tabindex="-1">
        <Layouts.local_page
          :if={MapSet.member?(@visited, :home)}
          id="home-view"
          view={FloretWeb.HomeLive}
        />
      </div>
      <div id="examples-page" class={page_class()} hidden={@route.page != :examples} tabindex="-1">
        <Layouts.local_page
          :if={MapSet.member?(@visited, :examples)}
          id="examples-view"
          view={FloretWeb.ExamplesLive}
        />
      </div>
      <div
        id="playground-page"
        class="focus:outline-none"
        hidden={@route.page != :playground}
        tabindex="-1"
      >
        <Layouts.local_page
          :if={MapSet.member?(@visited, :playground)}
          id="editor-view"
          view={FloretWeb.PlaygroundLive}
          params={@route}
        />
      </div>
    </div>
    """
  end

  defp page_class do
    "mx-auto max-w-[1110px] text-forest outline-none [&_:focus-visible]:outline-3 [&_:focus-visible]:outline-offset-4 [&_:focus-visible]:outline-focus"
  end
end
