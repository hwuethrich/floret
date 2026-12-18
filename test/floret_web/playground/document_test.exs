defmodule FloretWeb.Playground.DocumentTest do
  use ExUnit.Case, async: true

  alias FloretWeb.Playground.Document
  alias FloretWeb.Playground.Examples

  test "unrecognized loads and invalid choices never become source code" do
    for load <- [nil, "", "afterglow", "other:afterglow", "example:../afterglow", "flower:1,2", "numbers:0,4,exit()"] do
      assert is_nil(Document.open(load))
    end
  end

  test "each example has a unique menu entry and matches its Elixir source" do
    groups = Examples.groups()
    examples = for section <- groups, entry <- section.examples, do: entry
    ids = Enum.map(examples, & &1.id)
    assert Enum.map(groups, &length(&1.examples)) == [10, 11, 12, 16]
    assert Enum.uniq(ids) == ids
    assert Document.initial().source == hd(examples).source

    sources =
      for section <- groups, entry <- section.examples do
        document = Document.example(Atom.to_string(entry.id))
        assert document.example == entry.id
        assert document.source == entry.source
        path = "priv/examples/#{section.id}/#{entry.id}.exs"
        assert entry.source == String.trim_trailing(File.read!(path))
        path
      end

    assert Enum.sort(["priv/examples/home/garden.exs" | sources]) == Path.wildcard("priv/examples/**/*.exs")
  end
end
