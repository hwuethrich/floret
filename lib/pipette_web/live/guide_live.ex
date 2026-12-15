defmodule PipetteWeb.GuideLive do
  @moduledoc "Guide chapters selected by the page URL."
  use PipetteWeb, :live_view

  import PipetteWeb.GuideComponents

  alias PipetteWeb.GuideLive.ComparisonComponent
  alias PipetteWeb.GuideLive.Examples
  alias PipetteWeb.GuideLive.FlowerComponent
  alias PipetteWeb.GuideLive.InputComponent

  embed_templates "guide_live/chapters/*", suffix: "_chapter"

  @chapters [
    {"start", "Getting started"},
    {"data", "Drawing values"},
    {"shapes", "Shapes and layers"},
    {"layout", "Layout and transforms"},
    {"paths", "Paths and curves"},
    {"color", "Color and effects"},
    {"patterns", "Patterns with Elixir"},
    {"masks", "Masks and blends"},
    {"noise", "Seeds and noise"},
    {"motion", "Motion and timing"},
    {"inputs", "Interactive inputs"},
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

    previous = if index > 0, do: Enum.at(@chapters, index - 1)

    {:ok, assign(socket, topic: topic, title: title, previous: previous, next: Enum.at(@chapters, index + 1))}
  end
end
