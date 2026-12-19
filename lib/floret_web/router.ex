defmodule FloretWeb.Router do
  @moduledoc """
  Static routes for the main LocalLiveView. All pages share the same
  parent directory, so links also work under a GitHub project prefix.
  """

  def route(params, url) do
    uri = URI.parse(url)

    # LocalLiveView includes the fragment in the last parameter of a URL.
    # Decode only the query so links such as ?load=example:fireflies#preview work.
    params = if uri.fragment, do: URI.decode_query(uri.query || ""), else: params
    %{page: page(uri.path), params: params, fragment: uri.fragment}
  end

  defp page(path) do
    case Path.basename(path || "/") do
      "playground" -> :playground
      "examples" -> :examples
      _ -> :home
    end
  end

  def home_path, do: "./"
  def playground_path, do: "playground"
  def examples_path, do: "examples"

  def playground_path(route, load) do
    params = Map.delete(route.params, "load")
    uri = %URI{path: playground_path(), fragment: route[:fragment]}
    uri = if map_size(params) == 0, do: uri, else: URI.append_query(uri, URI.encode_query(params))
    uri = if load, do: URI.append_query(uri, "load=" <> load), else: uri
    URI.to_string(uri)
  end

  def learn_path, do: "doc/your-first-flower.html"
  def docs_path, do: "doc/index.html"

  def example_path(id), do: playground_path() <> "?load=example:" <> URI.encode_www_form(id)

  @doc "Opens a bundled example with the preview expanded to fill the window."
  def run_path(id), do: example_path(id) <> "&expand=1"

  def demo_path(%{name: name, values: values}) do
    playground_path() <> "?load=#{name}:#{Enum.join(values, ",")}"
  end

  # ExDoc checks extensionless links as references to other guides.
  def doc_example_path(key), do: playground_path() <> "/index.html?load=" <> key
end
