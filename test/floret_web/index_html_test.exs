defmodule FloretWeb.IndexHtmlTest do
  use ExUnit.Case, async: true

  # release-please bumps these with the version in mix.exs, so a new release
  # never pairs the new page with a stylesheet or script cached from the last one.
  test "the page asks for the stylesheet and script of the current release" do
    html = File.read!("public/index.html")
    version = Mix.Project.config()[:version]

    assert html =~ ~s(href="./assets/app.css?v=#{version}"><!-- x-release-please-version -->)
    assert html =~ ~s(src="./assets/app.js?v=#{version}"></script><!-- x-release-please-version -->)
  end
end
