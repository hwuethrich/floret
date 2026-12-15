defmodule FloretWeb.PlaygroundLive do
  @moduledoc "The playground running in the browser's Popcorn VM."
  use FloretWeb, :live_view

  import FloretWeb.PlaygroundComponents

  alias Floret.Evaluator
  alias FloretWeb.Gallery
  alias FloretWeb.HomeLive.Sketch
  alias FloretWeb.Logo
  alias FloretWeb.Playground.Examples

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     assign(socket,
       state: :ready,
       error: nil,
       revision: 0,
       sketch: nil,
       sliders: [],
       pending: nil,
       groups: Examples.groups(),
       initial_source: Examples.initial_source()
     )}
  end

  @impl true
  def update(params, socket) do
    source = Sketch.source(params) || Logo.source(params["logo"]) || Gallery.source(params["example"])

    cond do
      !socket.assigns[:initialized] ->
        {:ok, assign(socket, initialized: true, initial_source: source || Examples.initial_source())}

      source ->
        {:ok, push_event(socket, "floret:example", %{source: source})}

      true ->
        {:ok, socket}
    end
  end

  @impl true
  def handle_event("run", _, %{assigns: %{state: :busy}} = socket), do: {:noreply, socket}

  def handle_event("run", %{"source" => source}, socket) do
    # Only a Run can change the code that a slider is allowed to evaluate.
    socket =
      socket
      |> update(:revision, &(&1 + 1))
      |> assign(sketch: source, sliders: [])
      |> evaluate(%{})

    {:noreply, socket}
  end

  def handle_event("adjust", %{"revision" => revision, "values" => values}, socket) when is_map(values) do
    cond do
      revision != socket.assigns.revision or socket.assigns.sliders == [] ->
        {:noreply, socket}

      socket.assigns.state == :busy ->
        # A complete snapshot supersedes any earlier positions during a drag.
        {:noreply, assign(socket, :pending, values)}

      true ->
        {:noreply, evaluate(socket, values)}
    end
  end

  def handle_event("render_error", %{"message" => message}, socket) do
    {:noreply, assign(socket, state: :error, error: message)}
  end

  @impl true
  def handle_info({:evaluated, result}, %{assigns: %{pending: values}} = socket) when is_map(values) do
    # Keep a long drag responsive without replacing a newer slider position
    # with the controls from the previous evaluation.
    socket = if result["ok"], do: render_result(socket, result), else: socket
    {:noreply, evaluate(socket, values)}
  end

  def handle_info({:evaluated, %{"ok" => true} = result}, socket) do
    socket =
      socket
      |> assign(state: :ready, error: nil, sliders: result["sliders"])
      |> render_result(result)

    {:noreply, socket}
  end

  def handle_info({:evaluated, %{"message" => message}}, socket) do
    {:noreply, assign(socket, state: :error, error: message)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app page={:playground}>
      <:actions><.examples groups={@groups} /></:actions>
      <main
        id="playground"
        phx-hook="Playground"
        class={[
          "flex min-h-[530px] flex-col gap-3 [--bar:54px]",
          "md:grid md:h-[calc(100dvh-var(--spacing-header)-var(--margin))] md:grid-cols-2 md:gap-[clamp(16px,1.6vw,28px)] md:[--bar:70px]",
          "lg:grid-cols-[minmax(0,.93fr)_minmax(0,1.07fr)]"
        ]}
      >
        <.editor initial_source={@initial_source} state={@state} error={@error} />
        <.preview sliders={@sliders} revision={@revision} />
      </main>
    </Layouts.app>
    """
  end

  defp evaluate(socket, values) do
    Evaluator.submit(socket.assigns.sketch, values)
    assign(socket, state: :busy, error: nil, pending: nil)
  end

  # Keep the rendered animation out of assigns on subsequent DOM updates.
  defp render_result(socket, result) do
    payload =
      result
      |> Map.take(["reel", "file", "knobs"])
      |> Map.put("revision", socket.assigns.revision)
      |> Map.put("interactive", result["sliders"] != [])

    push_event(socket, "floret:render", payload)
  end
end
