defmodule PipetteWeb.Logo do
  @moduledoc "Bundled sketches for bookmarks to the original logo walkthrough."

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
  @shaded @drop <> @gradient
  @flower @shaded <> @fan

  def source("drop"), do: @header <> @drop <> ~s[|> colored("#935fff")]
  def source("shade"), do: @header <> String.trim_trailing(@shaded)
  def source("fan"), do: @header <> String.trim_trailing(@flower)
  def source("spin"), do: @header <> @flower <> String.trim_trailing(@spin)
  def source("interactive"), do: @header <> @controls <> "\n" <> @shaded <> String.trim_trailing(@interactive)
  def source(_), do: nil
end
