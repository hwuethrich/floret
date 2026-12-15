defmodule FloretWeb.HomeLive do
  @moduledoc "Play with a Floret sketch before opening the full editor."
  use FloretWeb, :live_view

  import FloretWeb.HomeComponents

  alias FloretWeb.Gallery
  alias FloretWeb.HomeLive.Sketch

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     assign(socket,
       flower: Sketch.flower(),
       numbers: Sketch.numbers(),
       garden: Gallery.garden(),
       gallery: Gallery.sketches()
     )}
  end

  @impl true
  def handle_event("change", %{"demo" => name, "index" => index, "value" => value}, socket)
      when name in ["flower", "numbers"] do
    key = if name == "flower", do: :flower, else: :numbers
    {:noreply, update(socket, key, &Sketch.change(&1, index, value))}
  end

  def handle_event("list", %{"action" => action}, socket) do
    {:noreply, update(socket, :numbers, &Sketch.rearrange(&1, action))}
  end
end
