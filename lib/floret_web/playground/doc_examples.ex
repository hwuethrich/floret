defmodule FloretWeb.Playground.DocExamples do
  @moduledoc """
  Index of runnable examples from Learn and the public API, built on the host.
  Links select a bundled sketch by content ID. No Elixir comes from the URL.
  """

  def modules, do: [Floret, Floret.Drawable, Floret.Picture, Floret.Input]

  @chapters ~w(your-first-flower patterns motion interaction drawing-with-data)
  def guides, do: Enum.map(@chapters, &"docs/learn/#{&1}.md")

  # Popcorn strips documentation from the BEAM files. Bundle just the runnable
  # snippets in the application so opening a docs link also works offline.
  def write_index! do
    path = index_path()
    json = JSON.encode!(build())
    if File.read(path) != {:ok, json}, do: File.write!(path, json)
  end

  def source(key) do
    case File.read(index_path()) do
      {:ok, json} -> Map.get(JSON.decode!(json), key)
      {:error, :enoent} -> nil
    end
  end

  defp index_path, do: Application.app_dir(:floret, "priv/doc_examples.json")

  def build do
    api = for module <- modules(), %{"en" => markdown} <- docs(module), do: markdown
    chapters = Enum.map(guides(), &File.read!/1)
    for markdown <- chapters ++ api, source <- scripts(markdown), into: %{}, do: {load_key(source), source}
  end

  def scripts(markdown) do
    for [block] <- Regex.scan(~r/^```floret\n(.*?)^```/ms, markdown, capture: :all_but_first), do: script(block)
  end

  def script(block) do
    source = String.trim(block)
    if Regex.match?(~r/^import Floret$/m, source), do: source, else: "import Floret\n\n" <> source
  end

  def load_key(source), do: "doc:" <> Base.url_encode64(:erlang.md5(source), padding: false)

  defp docs(module) do
    {:docs_v1, _, _, _, doc, _, entries} = Code.fetch_docs(module)
    [doc | Enum.map(entries, &elem(&1, 3))]
  end
end
