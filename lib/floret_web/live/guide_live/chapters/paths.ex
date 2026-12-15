defmodule FloretWeb.GuideLive.Chapters.Paths do
  @moduledoc "Paths and curves."
  use FloretWeb, :html

  import FloretWeb.GuideComponents

  alias FloretWeb.GuideLive.ComparisonComponent
  alias FloretWeb.GuideLive.Examples

  def render(assigns) do
    ~H"""
    <p phx-no-curly-interpolation>
      A path connects a list of <code>{x, y}</code> points in order. Measure
      each point from the same origin. Positive x goes right and positive y goes down.
    </p>
    <h3>Round the turns</h3>
    <p>
      Follow the line from left to right. It climbs to the second point, dips at
      the third and climbs again. Switch to <strong>Smooth</strong> to draw a curve
      through the same five points.
    </p>
    <.live_component
      module={ComparisonComponent}
      id="example-path"
      options={Examples.options(:path)}
      label="Line style"
      alt="A turquoise line with a high peak on the left and a lower peak on the right"
    />
    <p>
      Try changing the middle point from <code phx-no-curly-interpolation>{0, 8}</code>
      to <code phx-no-curly-interpolation>{0, 24}</code> in the playground.
      The dip gets deeper. A smooth curve can also reach a little beyond the points on either side.
    </p>
    <h3>Close the outline</h3>
    <p>
      Trace the edges of a lightning bolt. <code>closed: true</code> connects
      the last corner back to the first and fills the inside. There’s no need
      to repeat the starting point.
    </p>
    <.example name={:bolt} alt="A solid gold lightning bolt with seven corners" />
    <p>
      All seven corners use positive or zero coordinates. The bolt still sits in the
      middle because <code>path</code> centers the bounding box of the points.
      Use <code>center: false</code> when several paths share a coordinate system,
      such as roads on a map.
    </p>
    """
  end
end
