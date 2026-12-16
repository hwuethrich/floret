defmodule FloretWeb.PlayerTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FloretWeb.Player
  alias FloretWeb.Playground.Preview

  test "the parent chooses the event names for render replies and slider changes" do
    slider = %{name: "radius", min: 1, max: 10, step: 1, value: 5}

    html =
      render_component(&Player.player/1,
        id: "preview",
        active: true,
        preview: %Preview{sliders: [slider]},
        on_rendered: "drawing_ready",
        on_error: "drawing_failed",
        on_adjust: "controls_changed"
      )

    assert html =~ ~s(data-on-rendered="drawing_ready")
    assert html =~ ~s(data-on-error="drawing_failed")
    assert html =~ ~s(data-on-change="controls_changed")
  end
end
