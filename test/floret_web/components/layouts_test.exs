defmodule FloretWeb.LayoutsTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FloretWeb.Layouts

  test "the masthead shows the release version beside the wordmark" do
    version = Mix.Project.config()[:version]
    assert Layouts.version() == version

    html = render_component(&Layouts.app/1, page: :home, inner_block: [])
    assert html =~ ~s(href="https://github.com/hwuethrich/floret/releases/tag/v#{version}")
    assert html =~ ~r/>\s*v#{Regex.escape(version)}\s*</
  end
end
