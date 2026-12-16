defmodule FloretWeb.Playground.Document do
  @moduledoc """
  A trusted starting sketch for the editor. Text typed or recovered in the
  browser is only sent to Elixir when the user submits the form.
  """

  alias FloretWeb.Gallery
  alias FloretWeb.HomeLive.Sketch
  alias FloretWeb.Playground.DocExamples
  alias FloretWeb.Playground.Examples

  @enforce_keys [:source]
  defstruct [:source, :example, :load]

  def initial, do: new(Examples.initial_source(), nil)

  def open(load) do
    if source = source(load), do: new(source, load)
  end

  def example(id) when is_binary(id), do: open("example:" <> id)

  defp new(source, load) do
    %__MODULE__{source: source, example: Examples.id_for_source(source), load: load}
  end

  defp source("doc:" <> _ = key), do: DocExamples.source(key)
  defp source("example:" <> id), do: Gallery.source(id)
  defp source("flower:" <> values), do: Sketch.source("flower", values)
  defp source("numbers:" <> values), do: Sketch.source("numbers", values)
  defp source(_), do: nil
end
