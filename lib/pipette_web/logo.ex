defmodule PipetteWeb.Logo do
  @moduledoc """
  The landing page builds the Pipette mark from five runnable sketches.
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
  @distance 51
  @petals 6
  @fan """
  |> move(down: #{@distance})
  |> repeat(#{@petals})
  |> in_fan()
  """
  @spin_seconds 12
  @spin "|> spin(every: #{@spin_seconds})\n"
  @controls """
  petals = slider(:petals, 3..16, default: #{@petals})
  rpm = slider(:speed, 1..15, default: #{div(60, @spin_seconds)})
  """
  @interactive """
  |> move(down: #{@distance})
  |> repeat(value(petals))
  |> in_fan()
  |> spin(every: 60 / value(rpm))
  """
  @step_seconds 4
  @steps [
    {"drop", "Draw a drop", "Start with a violet drop 86 units tall.", "", @drop <> ~s[|> colored("#935fff")]},
    {"shade", "Add a gradient", "Shift the highlight left to give the drop depth.", @drop, @gradient},
    {"fan", "Form a flower", "Move the drop off center and fan out six copies.", @drop <> @gradient, @fan},
    {"spin", "Make it spin", "Turn the flower once every #{@spin_seconds} seconds.", @drop <> @gradient <> @fan, @spin},
    {"interactive", "Make it interactive", "Adjust the petal count and turns per minute.", "", @controls}
  ]

  def steps, do: for({id, title, _, _, _} <- @steps, do: {id, title})

  for {{id, _title, tip, prefix, change}, index} <- Enum.with_index(@steps) do
    next = @steps |> Enum.at(rem(index + 1, length(@steps))) |> elem(0)
    suffix = if id == "interactive", do: "\n" <> @drop <> @gradient <> @interactive, else: ""
    source = String.trim_trailing(@header <> prefix <> change <> suffix)
    lines = length(String.split(source, "\n"))
    added = change |> String.trim_trailing() |> String.split("\n") |> length()
    sketch = Code.string_to_quoted!(source, file: "logo.exs")

    def source(unquote(id)), do: unquote(source)
    def draw(unquote(id)), do: unquote(sketch)

    def step(unquote(id)) do
      %{
        id: unquote(id),
        next: unquote(next),
        seconds: unquote(if(id == "interactive", do: @spin_seconds - @step_seconds, else: @step_seconds)),
        tip: unquote(tip),
        source: unquote(source),
        numbers: unquote(Enum.join(1..lines, "\n")),
        added: unquote(added),
        offset: unquote(length(String.split(@header <> prefix, "\n")) - 1)
      }
    end
  end

  def source(_), do: nil

  @drop_size 114
  @flower_size 206

  def preview(id, values \\ %{}) do
    size = if id in ["drop", "shade"], do: @drop_size, else: @flower_size

    Pipette.Slider.collect(values, fn ->
      id |> draw() |> Pipette.show(background: :transparent, size: {size, size})
    end)
  end

  def fan_layout do
    %{count: @petals, distance: @distance / @flower_size, scale: @drop_size / @flower_size}
  end
end
