defmodule PipetteWeb.Router do
  @moduledoc """
  Static routes for the main LocalLiveView. Relative query strings work
  at any deployment prefix and need no server-side URL rewriting.
  """

  def page(%{"page" => "guide"}), do: :guide
  def page(%{"page" => "playground"}), do: :playground
  def page(_params), do: :home

  def home_path, do: "?page=home"
  def playground_path, do: "?page=playground"
  def logo_path(step), do: playground_path() <> "&logo=" <> URI.encode_www_form(step)
  def example_path(id), do: playground_path() <> "&example=" <> URI.encode_www_form(id)
  def guide_path(topic \\ "start")
  def guide_path("start"), do: "?page=guide"
  def guide_path(topic), do: "?page=guide&topic=" <> URI.encode_www_form(topic)
end
