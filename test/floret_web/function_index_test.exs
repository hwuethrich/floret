defmodule FloretWeb.Playground.FunctionIndexTest do
  use ExUnit.Case, async: true

  alias FloretWeb.Playground.FunctionIndex

  test "each public Floret signature has a completion and documentation" do
    index = FunctionIndex.build()
    entries = index["Floret"]
    names = for {name, _} <- Floret.__info__(:functions), do: Atom.to_string(name)
    assert Enum.sort(Map.keys(entries)) == names |> Enum.uniq() |> Enum.sort()

    {:docs_v1, _, _, _, _, _, docs} = Code.fetch_docs(Floret)

    for {{:function, name, _}, _, signatures, _, _} <- docs, signature <- signatures do
      overloads = Map.fetch!(entries, Atom.to_string(name))
      assert Enum.any?(overloads, &(&1.signature == signature and &1.doc != ""))
    end

    assert [%{signature: "map(enumerable, fun)"}] = index["Enum"]["map"]
    assert [%{doc: doc}] = index[":math"]["sin"]
    assert doc =~ "sine"
  end
end
