defmodule PipetteWeb.Logo do
  @moduledoc """
  The landing page builds the Pipette mark from four runnable sketches.
  Only these literal steps can be opened from a playground link.
  """

  @header "import Pipette\n\n"
  @drop "drop(86)\n"
  @gradient """
  |> colored(
    ["#d1b6ff", "#935fff", "#5424c2"],
    around: {-9.6, 5, 44}
  )
  """
  @fan """
  |> move(down: 51)
  |> repeat(6)
  |> in_fan()
  """
  @spin_seconds 12
  @steps [
    {"drop", "Draw a drop", "Start with a violet drop 86 units tall.", "", @drop <> ~s[|> colored("#935fff")]},
    {"shade", "Add a gradient", "Shift the highlight left to give the drop depth.", @drop, @gradient},
    {"fan", "Form a flower", "Move the drop off center and fan out six copies.", @drop <> @gradient, @fan},
    {"spin", "Make it spin", "Turn the flower once every #{@spin_seconds} seconds.", @drop <> @gradient <> @fan,
     "|> spin(every: #{@spin_seconds})"}
  ]

  def steps, do: for({id, title, _, _, _} <- @steps, do: {id, title})

  for {{id, _title, tip, prefix, change}, index} <- Enum.with_index(@steps) do
    next = @steps |> Enum.at(rem(index + 1, length(@steps))) |> elem(0)
    source = String.trim_trailing(@header <> prefix <> change)
    lines = length(String.split(source, "\n"))
    added = change |> String.trim_trailing() |> String.split("\n") |> length()
    sketch = Code.string_to_quoted!(source, file: "logo.exs")

    def source(unquote(id)), do: unquote(source)
    def draw(unquote(id)), do: unquote(sketch)

    def step(unquote(id)) do
      %{
        id: unquote(id),
        next: unquote(next),
        seconds: unquote(if(id == "spin", do: @spin_seconds, else: 4)),
        tip: unquote(tip),
        source: unquote(source),
        numbers: unquote(Enum.join(1..lines, "\n")),
        added: unquote(added),
        offset: unquote(lines - added)
      }
    end
  end

  def source(_), do: nil
end
