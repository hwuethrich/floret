defmodule FloretWeb.Router do
  @moduledoc """
  Static routes for the main LocalLiveView. Relative query strings work
  at any deployment prefix and need no server-side URL rewriting.
  """

  def page(%{"page" => "playground"}), do: :playground
  def page(_params), do: :home

  def home_path, do: "?page=home"
  def playground_path, do: "?page=playground"
  def learn_path, do: "doc/your-first-flower.html"
  def docs_path, do: "doc/index.html"

  def demo_path(sketch) do
    playground_path() <> "&" <> URI.encode_query(demo: sketch.name, values: Enum.join(sketch.values, ","))
  end

  def example_path(id), do: playground_path() <> "&example=" <> URI.encode_www_form(id)
end
