defmodule FloretWeb.HomeComponentsTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FloretWeb.HomeComponents
  alias FloretWeb.HomeLive.Sketch

  test "both editable snippets use the change event chosen by the parent" do
    for sketch <- [Sketch.flower(), Sketch.numbers()] do
      html = render_component(&HomeComponents.snippet/1, sketch: sketch, on_change: "edit_sketch")
      assert html =~ ~s(data-on-change="edit_sketch")
    end
  end

  test "the parent chooses separate events for the drawing mode and list actions" do
    html =
      render_component(&HomeComponents.list_controls/1,
        demo: Sketch.numbers(),
        on_change: "select_mode",
        on_rearrange: "update_numbers"
      )

    assert length(:binary.matches(html, "select_mode")) == 3
    assert length(:binary.matches(html, ~s(phx-click="update_numbers"))) == 3
  end
end
