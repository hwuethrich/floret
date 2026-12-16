defmodule FloretWeb.Playground.DocExamples do
  @moduledoc """
  Index of runnable examples from Learn and the public API, built on the host.
  Links select a bundled sketch by content ID. No Elixir comes from the URL.
  """

  def modules, do: [Floret, Floret.Drawable, Floret.Picture, Floret.Input]

  def guides do
    ~w(docs/learn/your-first-flower.md docs/learn/patterns.md docs/learn/motion.md
       docs/learn/interaction.md docs/learn/drawing-with-data.md)
  end

  def build do
    api = for module <- modules(), %{"en" => markdown} <- docs(module), do: markdown
    chapters = Enum.map(guides(), &File.read!/1)
    for markdown <- chapters ++ api, source <- scripts(markdown), into: %{}, do: {id(source), source}
  end

  def scripts(markdown) do
    for [block] <- Regex.scan(~r/^```floret\n(.*?)^```/ms, markdown, capture: :all_but_first), do: script(block)
  end

  def script(block) do
    source = String.trim(block)
    if Regex.match?(~r/^import Floret$/m, source), do: source, else: "import Floret\n\n" <> source
  end

  def id(source), do: source |> :erlang.md5() |> Base.url_encode64(padding: false)

  defp docs(module) do
    {:docs_v1, _, _, _, doc, _, entries} = Code.fetch_docs(module)
    [doc | Enum.map(entries, &elem(&1, 3))]
  end
end
