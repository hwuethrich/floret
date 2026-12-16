defmodule FloretWeb.EditorTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FloretWeb.Editor
  alias FloretWeb.Playground.Document

  test "the parent chooses the event names for the form, picker and editor hook" do
    html =
      render_component(&Editor.editor/1,
        id: "editor",
        active: true,
        document: Document.initial(),
        status: :ready,
        on_ready: "mounted",
        on_edit: "draft_changed",
        on_select_example: "open_file",
        on_run: "evaluate"
      )

    assert html =~ ~s(phx-submit="evaluate")
    assert html =~ ~s(phx-change="open_file")
    assert html =~ ~s(data-on-edit="draft_changed")
    assert html =~ ~s(data-on-ready="mounted")
  end
end
