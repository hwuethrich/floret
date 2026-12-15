defmodule PipetteWeb.HomeLive do
  @moduledoc "Play with a Pipette sketch before opening the full editor."
  use PipetteWeb, :live_view

  import PipetteWeb.HomeComponents

  alias PipetteWeb.Gallery
  alias PipetteWeb.GuideLive.Examples
  alias PipetteWeb.HomeLive.Sketch

  # Only the artwork crosses the bridge. Swimming and pointer movement are local.
  @swimmers (for {ink, seconds} <- [cyan: 3, hotpink: 2, gold: 4, violet: 3, aquamarine: 5] do
               ink
               |> Examples.swimmer(seconds)
               |> Pipette.show(background: :transparent, view: {-21, -35, 42, 72})
               |> Pipette.Asobi.to_reel()
             end)

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     assign(socket,
       flower: Sketch.flower(),
       numbers: Sketch.numbers(),
       swimmers: JSON.encode!(@swimmers),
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
