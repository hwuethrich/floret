defmodule FloretWeb.SliderControlTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FloretWeb.CoreComponents

  test "renders the shared slider markup with the value in the slider's units" do
    control = %{name: "echo_level", min: 0, max: 1, step: 0.05, value: 0.8, default: 0.8}
    html = render_component(&CoreComponents.slider_control/1, control: control)

    assert html =~ ~s(<label class="floret-slider">)
    assert html =~ ~s(<span class="floret-slider-name" title="echo_level">Echo level</span>)
    assert html =~ ~s(class="floret-slider-track")
    assert html =~ ~s(aria-label="Echo level")
    assert html =~ ~s(step="0.05")
    assert html =~ ~s(style="--fill: 80.0%")
    assert html =~ ~s(<output class="floret-slider-value">0.80</output>)
  end

  test "formats whole and decimal steps" do
    assert CoreComponents.format_slider_value(6, 1) == "6"
    assert CoreComponents.format_slider_value(-45, 15) == "-45"
    assert CoreComponents.format_slider_value(0.0, 0.01) == "0.00"
    assert CoreComponents.format_slider_value(0.3, 0.1) == "0.3"
    assert CoreComponents.format_slider_value(1, 0.25) == "1.00"
  end
end
