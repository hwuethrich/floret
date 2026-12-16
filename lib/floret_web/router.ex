defmodule FloretWeb.Router do
  @moduledoc """
  Static routes for the main LocalLiveView. Both pages share the same
  parent directory, so links also work under a GitHub project prefix.
  """

  def page(url) do
    case Path.basename(URI.parse(url).path || "/") do
      "playground" -> :playground
      _ -> :home
    end
  end

  def home_path, do: "./"
  def playground_path, do: "playground"
  def playground_path(params), do: playground_path() <> "?" <> URI.encode_query(params)
  def learn_path, do: "doc/your-first-flower.html"
  def docs_path, do: "doc/index.html"

  def demo_path(sketch) do
    playground_path(demo: sketch.name, values: Enum.join(sketch.values, ","))
  end

  def example_path(id), do: playground_path(example: id)
end
