defmodule FloretWeb.Playground.DocExamples do
  @moduledoc """
  Index of runnable examples from the public API, built on the host.
  Links select a bundled sketch by content ID. No Elixir comes from the URL.
  """

  def modules, do: [Floret, Floret.Drawable, Floret.Picture, Floret.Input]

  def build do
    for module <- modules(),
        %{"en" => markdown} <- docs(module),
        [block] <- Regex.scan(~r/^```floret\n(.*?)^```/ms, markdown, capture: :all_but_first),
        into: %{} do
      source = script(block)
      {id(source), source}
    end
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
