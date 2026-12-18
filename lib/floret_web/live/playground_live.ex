defmodule FloretWeb.PlaygroundLive do
  @moduledoc "Coordinates document navigation, evaluation and the two playground panels."
  use FloretWeb, :live_view

  import Phoenix.LiveView, only: [push_event: 3, put_private: 3]

  alias Floret.Evaluator
  alias FloretWeb.Editor
  alias FloretWeb.Player
  alias FloretWeb.Playground.Document
  alias FloretWeb.Playground.Session
  alias Phoenix.LiveView.JS

  # PROTOTYPE: the longest a live simulation may take for one frame.
  @sim_limit 1_000

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     assign(socket,
       document: Document.initial(),
       session: %Session{},
       route: nil,
       initialized: false,
       live: nil
     )}
  end

  @impl true
  def update(%{page: :playground} = route, socket) do
    # Only entering the playground opens a link. A patch while editing
    # acknowledges a local change and may arrive after the next edit.
    load = route.params["load"]
    %{route: previous, document: document} = socket.assigns
    socket = assign(socket, :route, route)

    if is_nil(previous) and load != document.load do
      {:ok, open_link(socket, Document.open(load))}
    else
      {:ok, socket}
    end
  end

  def update(%{page: _}, socket), do: {:ok, socket |> stop_sim() |> assign(:route, nil)}

  defp open_link(socket, nil), do: socket
  defp open_link(%{assigns: %{initialized: false}} = socket, document), do: assign(socket, :document, document)

  defp open_link(socket, document) do
    socket
    |> load_document(document, :link)
    |> transition(Session.open(socket.assigns.session, document.source))
  end

  defp load_document(socket, document, origin) do
    socket
    |> assign(:document, document)
    |> push_event("editor:load", %{source: document.source, example: document.example, origin: origin})
  end

  defp replace_load(%{assigns: %{route: nil}} = socket, _load), do: socket
  defp replace_load(%{assigns: %{document: %{load: load}}} = socket, load), do: socket

  defp replace_load(socket, load) do
    socket
    |> update(:document, &%{&1 | load: load})
    |> push_patch(to: Router.playground_path(socket.assigns.route, load), replace: true)
  end

  @impl true
  def handle_event("editor:ready", %{"restored" => restored}, %{assigns: %{initialized: false}} = socket) do
    socket = assign(socket, :initialized, true)

    # A recovered draft can contain the very code that caused a reset.
    if restored do
      {:noreply, socket}
    else
      {:noreply, transition(socket, Session.run(socket.assigns.session, socket.assigns.document.source))}
    end
  end

  def handle_event("editor:ready", _, socket), do: {:noreply, socket}
  def handle_event("edited", _, socket), do: {:noreply, replace_load(socket, nil)}

  def handle_event("select_example", %{"example" => "restore"}, socket) do
    {:noreply, socket |> replace_load(nil) |> push_event("editor:restore", %{})}
  end

  def handle_event("select_example", %{"example" => id}, socket) do
    case Document.example(id) do
      nil -> {:noreply, socket}
      document -> {:noreply, socket |> replace_load(document.load) |> load_document(document, :picker)}
    end
  end

  def handle_event("run", %{"source" => source}, socket) do
    {:noreply, transition(socket, Session.run(socket.assigns.session, source))}
  end

  def handle_event("adjust", %{"revision" => revision, "values" => values}, socket) when is_map(values) do
    {:noreply, transition(socket, Session.adjust(socket.assigns.session, revision, values))}
  end

  def handle_event("player:rendered", %{"request_id" => id}, socket) do
    socket = transition(socket, Session.rendered(socket.assigns.session, id))
    {:noreply, start_sim(socket, id)}
  end

  # PROTOTYPE: each acknowledgement carries the input since the last one.
  def handle_event("sim:ack", %{"frame" => frame} = params, %{private: %{sim: %{pid: pid}}} = socket) do
    Floret.Sim.ack(pid, frame, params)
    Process.send_after(self(), {:sim_watchdog, pid, frame}, @sim_limit)
    {:noreply, socket}
  end

  def handle_event("sim:ack", _, socket), do: {:noreply, socket}

  def handle_event("player:error", %{"request_id" => id, "message" => message}, socket) do
    {:noreply, transition(socket, Session.render_failed(socket.assigns.session, id, message))}
  end

  @impl true
  def handle_info({:evaluated, id, result}, socket) do
    socket = if live = result["live"], do: assign(socket, :live, {id, live}), else: socket
    {:noreply, transition(socket, Session.evaluated(socket.assigns.session, id, result))}
  end

  def handle_info({:sim_frame, pid, frame, reel, stats}, %{private: %{sim: %{pid: pid}}} = socket) do
    {:noreply,
     socket
     |> put_private(:sim, %{pid: pid, frame: frame})
     |> push_event("player:frame", %{frame: frame, reel: reel, stats: stats})}
  end

  def handle_info({:sim_alive, pid, frame}, %{private: %{sim: %{pid: pid}}} = socket) do
    Process.send_after(self(), {:sim_watchdog, pid, frame}, @sim_limit)
    {:noreply, put_private(socket, :sim, %{pid: pid, frame: frame})}
  end

  def handle_info({:sim_error, pid, message}, %{private: %{sim: %{pid: pid}}} = socket) do
    {:noreply, sim_failed(socket, message)}
  end

  # A frame that never arrived means step or view is still running.
  def handle_info({:sim_watchdog, pid, frame}, %{private: %{sim: %{pid: pid, frame: frame}}} = socket) do
    Floret.Sim.stop(pid)
    {:noreply, sim_failed(socket, "The simulation stopped: one frame took longer than #{@sim_limit} ms.")}
  end

  def handle_info({:DOWN, _, :process, pid, reason}, %{private: %{sim: %{pid: pid}}} = socket) do
    {:noreply, sim_failed(socket, "The simulation exited: #{inspect(reason)}")}
  end

  def handle_info(_stale, socket), do: {:noreply, socket}

  # The running simulation lives in private so its frames never re-render the page.
  defp start_sim(%{assigns: %{live: {id, live}}} = socket, id) do
    socket = stop_sim(socket)
    {:ok, pid} = Floret.Sim.start(live, self())
    Process.monitor(pid)
    socket |> assign(:live, nil) |> put_private(:sim, %{pid: pid, frame: 0})
  end

  defp start_sim(socket, _id), do: socket

  defp stop_sim(%{private: %{sim: %{pid: pid}}} = socket) do
    Floret.Sim.stop(pid)
    socket |> put_private(:sim, nil) |> push_event("player:frame", %{stop: true})
  end

  defp stop_sim(socket), do: socket

  defp sim_failed(socket, message) do
    socket
    |> put_private(:sim, nil)
    |> assign(:session, Session.sim_failed(socket.assigns.session, message))
    |> push_event("player:frame", %{stop: true})
  end

  defp transition(socket, {session, action}) do
    socket = assign(socket, :session, session)

    case action do
      :none ->
        socket

      {:evaluate, id, source, values, mode} ->
        Evaluator.submit(source, values, id, mode)
        socket |> assign(:live, nil) |> stop_sim()

      {:render, payload} ->
        push_event(socket, "player:render", payload)
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app page={:playground}>
      <main
        id="playground"
        class={[
          "flex min-h-[530px] flex-col gap-3 [--bar:54px]",
          "md:grid md:h-[calc(100dvh-var(--spacing-header)-var(--margin))] md:grid-cols-2 md:gap-[clamp(16px,1.6vw,28px)] md:[--bar:70px]",
          "lg:grid-cols-[minmax(0,.93fr)_minmax(0,1.07fr)]"
        ]}
      >
        <Editor.editor
          id="editor"
          document={@document}
          status={@session.status}
          error={@session.error}
          active={not is_nil(@route)}
          on_ready="editor:ready"
          on_edit="edited"
          on_select_example="select_example"
          on_run="run"
        />
        <Player.player
          id="preview"
          preview={@session.preview}
          active={not is_nil(@route)}
          on_rendered="player:rendered"
          on_error="player:error"
          on_adjust="adjust"
          on_toggle={JS.toggle_attribute({"inert", ""}, to: "#editor, #masthead")}
          on_collapse={JS.remove_attribute("inert", to: "#editor, #masthead")}
        />
      </main>
    </Layouts.app>
    """
  end
end
