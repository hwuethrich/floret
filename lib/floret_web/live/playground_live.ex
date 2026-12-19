defmodule FloretWeb.PlaygroundLive do
  @moduledoc "Coordinates document navigation, evaluation and the two playground panels."
  use FloretWeb, :live_view

  import Phoenix.LiveView, only: [push_event: 3, put_private: 3]

  alias Floret.Evaluator
  alias Floret.Simulation.Runner
  alias FloretWeb.Editor
  alias FloretWeb.Player
  alias FloretWeb.Playground.Document
  alias FloretWeb.Playground.Session
  alias Phoenix.LiveView.JS

  # The longest a simulation may take for one frame, on top of the time
  # between frames.
  @sim_limit 1_000

  # A running simulation and the evaluation in progress live in private,
  # so frames never re-render the page.
  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(document: Document.initial(), session: %Session{}, route: nil, initialized: false)
     |> put_private(:sim, nil)
     |> put_private(:pending, nil)
     |> put_private(:evaluation, nil)}
  end

  @impl true
  def update(%{page: :playground} = route, socket) do
    # Only entering the playground opens a link. A patch while editing
    # acknowledges a local change and may arrive after the next edit.
    load = route.params["load"]
    %{route: previous, document: document} = socket.assigns
    socket = socket |> assign(:route, route) |> resume_sim()

    socket = if is_nil(previous), do: expand(socket, route), else: socket

    if is_nil(previous) and load != document.load do
      {:ok, open_link(socket, Document.open(load))}
    else
      {:ok, socket}
    end
  end

  # Leaving the playground pauses a simulation: its acknowledgements wait
  # until the playground is back.
  # It also leaves full screen, so only Run on the examples page opens it.
  def update(%{page: _}, %{assigns: %{route: nil}} = socket), do: {:ok, socket}

  def update(%{page: _}, socket) do
    {:ok, socket |> assign(:route, nil) |> push_event("player:collapse", %{})}
  end

  # Run on the examples page fills the window with the preview. Closing it
  # there goes back to the examples. The parameter is dropped so that a
  # reload or a later edit shows the editor again.
  defp expand(socket, %{params: %{"expand" => _} = params} = route) do
    route = %{route | params: Map.delete(params, "expand")}

    socket
    |> assign(:route, route)
    |> push_event("player:expand", %{overlay: route[:from] == :examples})
    |> push_patch(to: Router.playground_path(route, params["load"]), replace: true)
  end

  defp expand(socket, _route), do: socket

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
    socket = start_sim(socket, id)
    {:noreply, transition(socket, Session.rendered(socket.assigns.session, id))}
  end

  # Each acknowledgement carries the input since the previous one.
  def handle_event("sim:ack", params, %{private: %{sim: %{} = sim}, assigns: %{route: nil}} = socket) do
    {:noreply, put_private(socket, :sim, %{sim | held: params})}
  end

  def handle_event("sim:ack", %{"frame" => frame} = params, %{private: %{sim: %{} = sim}} = socket) do
    Runner.ack(sim.pid, frame, params)
    watch(sim, frame)
    {:noreply, socket}
  end

  def handle_event("sim:ack", _, socket), do: {:noreply, socket}

  # The player could not show a frame, for example one that asobi rejects.
  def handle_event(
        "sim:error",
        %{"frame" => frame, "message" => message},
        %{private: %{sim: %{pid: pid, frame: frame}}} = socket
      ) do
    Runner.stop(pid)
    {:noreply, sim_failed(socket, "The player could not show frame #{frame}: #{message}")}
  end

  def handle_event("sim:error", _, socket), do: {:noreply, socket}

  def handle_event("player:error", %{"request_id" => id, "message" => message}, socket) do
    {:noreply, transition(socket, Session.render_failed(socket.assigns.session, id, message))}
  end

  @impl true
  def handle_info({:evaluated, id, result}, socket) do
    {socket, result} = take_result(socket, id, result)
    {:noreply, transition(socket, Session.evaluated(socket.assigns.session, id, result))}
  end

  def handle_info({:sim_frame, pid, frame, reel, stats}, %{private: %{sim: %{pid: pid} = sim}} = socket) do
    {:noreply,
     socket
     |> put_private(:sim, %{sim | frame: frame})
     |> push_event("player:frame", %{frame: frame, reel: reel, stats: stats})}
  end

  def handle_info({:sim_error, pid, message}, %{private: %{sim: %{pid: pid}}} = socket) do
    {:noreply, sim_failed(socket, message)}
  end

  # A frame that never arrived means step or view is still running.
  def handle_info({:sim_watchdog, pid, frame}, %{private: %{sim: %{pid: pid, frame: frame}}} = socket) do
    Runner.stop(pid)
    {:noreply, sim_failed(socket, "The simulation stopped: one frame took longer than #{@sim_limit} ms.")}
  end

  # A step returned {:halt, state}. Its last frame stays on screen.
  def handle_info({:DOWN, _, :process, pid, :normal}, %{private: %{sim: %{pid: pid}}} = socket) do
    {:noreply, socket |> put_private(:sim, nil) |> push_event("player:frame", %{stop: true})}
  end

  def handle_info({:DOWN, _, :process, pid, reason}, %{private: %{sim: %{pid: pid}}} = socket) do
    {:noreply, sim_failed(socket, "The simulation exited: #{inspect(reason)}")}
  end

  def handle_info(_stale, socket), do: {:noreply, socket}

  # A new drawing replaces the running simulation before the player shows
  # it. A slider that leaves the starting state alone continues the current
  # state with the new code instead, and the player keeps the current frame.
  # A failed evaluation leaves the simulation running behind its error.
  defp take_result(%{private: %{evaluation: {id, mode}}} = socket, id, %{"ok" => true} = result) do
    socket = put_private(socket, :evaluation, nil)
    sim = result["live"]

    case socket.private.sim do
      %{pid: pid, initial: initial} = running when mode == :rerun and not is_nil(sim) and initial == sim.initial ->
        Runner.swap(pid, sim)
        socket = put_private(socket, :sim, %{running | interval: interval(sim)})
        {socket, Map.put(result, "continue", true)}

      _ ->
        socket = stop_sim(socket)
        {if(sim, do: put_private(socket, :pending, {id, sim}), else: socket), result}
    end
  end

  defp take_result(socket, _id, result), do: {socket, result}

  defp start_sim(%{private: %{pending: {id, sim}}} = socket, id) do
    socket = socket |> stop_sim() |> put_private(:pending, nil)
    {:ok, pid} = Runner.start(sim, self())
    Process.monitor(pid)
    running = %{pid: pid, frame: 0, initial: sim.initial, interval: interval(sim), held: nil}
    watch(running, 0)
    put_private(socket, :sim, running)
  end

  defp start_sim(socket, _id), do: socket

  # The runner sends a frame on its next tick, so a healthy step at a low
  # frame rate may take a whole interval before the limit starts.
  defp interval(sim), do: div(1000, sim.fps)
  defp watch(sim, frame), do: Process.send_after(self(), {:sim_watchdog, sim.pid, frame}, sim.interval + @sim_limit)

  defp resume_sim(%{private: %{sim: %{held: %{"frame" => frame} = params} = sim}} = socket) do
    Runner.ack(sim.pid, frame, params)
    watch(sim, frame)
    put_private(socket, :sim, %{sim | held: nil})
  end

  defp resume_sim(socket), do: socket

  defp stop_sim(%{private: %{sim: %{pid: pid}}} = socket) do
    Runner.stop(pid)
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
        socket = socket |> put_private(:evaluation, {id, mode}) |> put_private(:pending, nil)
        # Run starts over. A slider decides once the result arrives.
        if mode == :run, do: stop_sim(socket), else: socket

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
