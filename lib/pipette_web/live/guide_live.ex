defmodule PipetteWeb.GuideLive do
  @moduledoc "Guide chapters selected by the page URL."
  use PipetteWeb, :live_view

  alias PipetteWeb.GuideLive.FlowerComponent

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
    {:ok, assign(socket, chapters: @chapters)}
  end

  @impl true
  def update(params, socket) do
    index = Enum.find_index(@chapters, fn {id, _} -> id == params[:topic] end) || 0
    {topic, title} = Enum.at(@chapters, index)

    {:ok, assign(socket, topic: topic, title: title, next: Enum.at(@chapters, index + 1))}
  end
end
