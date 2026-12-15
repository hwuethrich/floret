defmodule PipetteWeb.Playground.FunctionIndex do
  @moduledoc """
  Builds the editor index on the host, while BEAM documentation is available.
  Group overloads by name so each function has one completion.
  """

  @modules [
    Pipette,
    Kernel,
    Enum,
    Stream,
    Range,
    List,
    Tuple,
    Map,
    MapSet,
    Keyword,
    String,
    Integer,
    Float,
    IO,
    :math
  ]

  def build do
    Map.new(@modules, fn module -> {inspect(module), functions(module)} end)
  end

  defp functions(module) do
    {:docs_v1, _, _, _, _, _, entries} = Code.fetch_docs(module)

    completions =
      for {{:function, name, _}, _, signatures, %{"en" => doc}, meta} <- entries,
          not Map.has_key?(meta, :deprecated),
          function = Atom.to_string(name),
          String.match?(function, ~r/^[a-z]\w*[!?]?$/),
          signature <- signatures do
        {function, %{signature: signature, doc: summary(doc)}}
      end

    Enum.group_by(completions, &elem(&1, 0), &elem(&1, 1))
  end

  defp summary(doc) do
    doc
    |> String.split("\n\n", parts: 2)
    |> hd()
    |> String.replace(~r/\[([^\]]+)\]\([^)]+\)/, "\\1")
    |> String.replace(~r/\s+/, " ")
    |> String.trim()
  end
end
