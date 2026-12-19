defmodule FloretWeb.Browser.ExamplesTest do
  use FloretWeb.BrowserCase, async: true

  alias FloretWeb.Playground.Examples

  @moduletag browser: :playground

  defp shown(page) do
    Page.evaluate!(page, ~s|() => [...document.querySelectorAll("#example-grid > li:not([hidden])")].map(li => li.id)|)
  end

  defp visible?(page, selector), do: page |> Page.locator(selector) |> Locator.is_visible!()

  defp expanded?(page),
    do: Page.evaluate!(page, ~s|() => document.querySelector("#preview").classList.contains("expanded")|)

  test "search, filter, run and open the bundled examples", %{conn: conn, page: page} do
    url = Application.fetch_env!(:phoenix_test, :base_url)
    errors = collector()
    Page.on(page, :page_error, &collect(errors, Exception.message(&1)))

    # A direct visit lands on the directory index and keeps relative links.
    conn |> visit(url <> "examples/") |> assert_has("#example-grid")
    Page.wait_for_url!(page, url <> "examples")
    assert Page.evaluate!(page, "() => document.title") == "Floret · Examples"
    assert shown(page) == Examples.all() |> Enum.sort_by(&String.downcase(&1.label)) |> Enum.map(&"example-#{&1.id}")
    assert_has(conn, "#example-count", text: "All 40 sketches")
    assert_has(conn, "#examples-masthead .examples-link[aria-current=page]")
    assert_no_overflow(page)

    # The thumbnails load lazily, so request each one directly.
    statuses =
      Page.evaluate!(
        page,
        ~s|() => Promise.all([...document.querySelectorAll("#example-grid img")].map(img => fetch(img.src).then(r => r.ok && r.headers.get("content-type").includes("svg"))))|
      )

    assert Enum.all?(statuses) and length(statuses) == 40

    Page.fill!(page, "#example-search", "orbit")
    Page.wait_for_function!(page, ~s|() => document.querySelector("#example-count").textContent.includes("2 of 40")|)
    assert shown(page) == ["example-comet_tails", "example-orrery"]

    Page.fill!(page, "#example-search", "")
    page |> Page.locator("#example-filters label") |> Locator.filter(has_text: "Sound") |> Locator.click!()
    page |> Page.locator("#example-filters label") |> Locator.filter(has_text: "Advanced") |> Locator.click!()
    Page.wait_for_function!(page, ~s|() => document.querySelector("#example-count").textContent.includes("2 of 40")|)
    assert shown(page) == ["example-afterglow", "example-event_horizon"]

    Page.click!(page, "#clear-filters")
    Page.wait_for_function!(page, ~s|() => document.querySelector("#example-count").textContent.includes("All 40")|)
    refute Page.evaluate!(page, ~s|() => document.querySelector("input[value=sound]").checked|)

    # Run opens the preview as an overlay. Escape goes back to the same place in the grid.
    page |> Page.locator("#example-kaleidoscope") |> Locator.scroll_into_view_if_needed!()
    scroll = Page.evaluate!(page, "() => scrollY")
    assert scroll > 500
    Page.click!(page, "#example-kaleidoscope .run-example")
    assert_has(conn, "#stage.loaded")
    Page.wait_for_url!(page, url <> "playground?load=example:kaleidoscope")
    assert Page.input_value!(page, "#examples") == "kaleidoscope"
    Page.wait_for_function!(page, ~s|() => document.querySelector("#preview").matches(".expanded[data-overlay]")|)
    assert Page.evaluate!(page, ~s|() => document.querySelector("#editor").inert|)
    assert visible?(page, "#close-preview") and visible?(page, "#edit-code")
    refute visible?(page, "#expand")
    page |> Page.keyboard() |> Keyboard.press!("Escape")
    Page.wait_for_url!(page, url <> "examples")
    assert_has(conn, "#example-grid")
    Page.wait_for_function!(page, "scroll => Math.abs(scrollY - scroll) < 2", scroll)
    refute expanded?(page)

    # So does the close button.
    page |> Page.locator("#example-pebbles .run-example") |> Locator.scroll_into_view_if_needed!()
    scroll = Page.evaluate!(page, "() => scrollY")
    Page.click!(page, "#example-pebbles .run-example")
    Page.wait_for_url!(page, url <> "playground?load=example:pebbles")
    Page.wait_for_function!(page, ~s|() => document.querySelector("#preview").matches(".expanded[data-overlay]")|)
    Page.hover!(page, "#stage")
    Page.click!(page, "#close-preview")
    Page.wait_for_url!(page, url <> "examples")
    Page.wait_for_function!(page, "scroll => Math.abs(scrollY - scroll) < 2", scroll)

    # Edit code stays in the playground and shows the editor.
    Page.click!(page, "#example-orrery .run-example")
    Page.wait_for_url!(page, url <> "playground?load=example:orrery")
    Page.wait_for_function!(page, ~s|() => document.querySelector("#preview").matches(".expanded[data-overlay]")|)
    Page.hover!(page, "#stage")
    Page.click!(page, "#edit-code")
    Page.wait_for_function!(page, ~s|() => !document.querySelector("#preview").matches(".expanded, [data-overlay]")|)
    assert Page.url(page) == url <> "playground?load=example:orrery"
    refute Page.evaluate!(page, ~s|() => document.querySelector("#editor").inert|)
    assert visible?(page, "#expand")
    Page.go_back!(page)
    Page.wait_for_url!(page, url <> "examples")

    # Leaving a full-screen run with the browser's Back button restores the editor for the next visit.
    Page.click!(page, "#example-flock .run-example")
    Page.wait_for_url!(page, url <> "playground?load=example:flock")
    Page.wait_for_function!(page, ~s|() => document.querySelector("#preview").classList.contains("expanded")|)
    Page.go_back!(page)
    Page.wait_for_url!(page, url <> "examples")
    Page.click!(page, "#example-orrery .open-example")
    Page.wait_for_url!(page, url <> "playground?load=example:orrery")
    Page.wait_for_function!(page, ~s|() => document.querySelector("#examples").value === "orrery"|)
    refute expanded?(page)

    refute Page.evaluate!(
             page,
             ~s{() => document.querySelector("#editor").inert || document.querySelector("#masthead").inert}
           )

    assert collected(errors) == []
  end
end
