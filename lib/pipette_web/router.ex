defmodule PipetteWeb.Router do
  @moduledoc """
  Static routes for the main LocalLiveView. Relative query strings work
  at any deployment prefix and need no server-side URL rewriting.
  """

  def page(%{"page" => "guide"}), do: :guide
  def page(_params), do: :playground

  def playground_path, do: "?page=playground"
  def guide_path(topic \\ "start")
  def guide_path("start"), do: "?page=guide"
  def guide_path(topic), do: "?page=guide&topic=" <> URI.encode_www_form(topic)
end
