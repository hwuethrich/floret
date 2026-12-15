defmodule PipetteWeb.GuideLive do
  @moduledoc "Guide chapters selected by the page URL."
  use PipetteWeb, :live_view

  import PipetteWeb.GuideComponents

  alias PipetteWeb.GuideLive.Examples
  alias PipetteWeb.GuideLive.FlowerComponent

  embed_templates "guide_live/chapters/*", suffix: "_chapter"

  @chapters [
    {"start", "Getting started"},
    {"data", "Data to art"},
    {"shapes", "Shapes and layers"},
    {"layout", "Layout and transforms"},
    {"color", "Color and effects"},
    {"motion", "Motion and interaction"},
    {"export", "Canvas and downloads"},
    {"editor", "Editor and runtime"}
  ]

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, chapters: @chapters, layouts: Examples.layouts(), arrangement: :grid)}
  end

  @impl true
  def update(params, socket) do
    index = Enum.find_index(@chapters, fn {id, _} -> id == params[:topic] end) || 0
    {topic, title} = Enum.at(@chapters, index)

    previous = if index > 0, do: Enum.at(@chapters, index - 1)

    {:ok, assign(socket, topic: topic, title: title, previous: previous, next: Enum.at(@chapters, index + 1))}
  end

  @impl true
  def handle_event("arrange", %{"layout" => layout}, socket) do
    case Enum.find(socket.assigns.layouts, fn {key, _} -> Atom.to_string(key) == layout end) do
      {key, _} -> {:noreply, assign(socket, :arrangement, key)}
      nil -> {:noreply, socket}
    end
  end
end
