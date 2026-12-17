defmodule FloretWeb.Browser.PagesTest do
  use FloretWeb.BrowserCase, async: true

  alias FloretWeb.StaticServer

  @moduletag browser: :playground

  test "GitHub Pages boots Popcorn with no host headers under a project path", %{conn: conn, page: page} do
    url = StaticServer.start_supervised!(prefix: "/floret/", isolation: false)
    errors = collector()
    navigations = collector()
    Page.on(page, :page_error, &collect(errors, Exception.message(&1)))

    Page.on(page, :response, fn response ->
      if Response.status(response) >= 400, do: collect(errors, Response.url(response))
      # Directory redirects are independent of the one isolation reload.
      if Request.is_navigation_request(Response.request(response)) and Response.ok(response) do
        collect(navigations, Response.from_service_worker(response))
      end
    end)

    sketch = url <> "playground?load=example:paper_butterfly"

    conn
    |> visit(sketch)
    |> assert_has("#stage.loaded")

    assert Page.url(page) == sketch
    assert Page.input_value!(page, "#examples") == "paper_butterfly"
    assert Page.input_value!(page, "#source") =~ "mirror(wing)"
    assert Page.evaluate!(page, "() => window.crossOriginIsolated") == true
    assert collected(navigations) == [false, true]
    assert_has(conn, ~s|#status[data-state="ready"]|)

    # Reload the clean address with an already active service worker.
    Page.reload!(page)
    assert_has(conn, "#stage.loaded")
    assert Page.url(page) == sketch
    assert Page.input_value!(page, "#examples") == "paper_butterfly"
    assert collected(navigations) == [false, true, true]

    history_length = Page.evaluate!(page, "() => history.length")
    source = Page.locator(page, "#source")
    picker = Page.locator(page, "#examples")
    edited = Locator.input_value!(source) <> "\n# my edit"
    Locator.fill!(source, edited)
    Page.wait_for_url!(page, url <> "playground")
    assert Page.evaluate!(page, "() => history.length") == history_length
    assert Locator.evaluate!(source, "el => document.activeElement === el")
    Page.click!(page, "#masthead .wordmark")
    assert_has(conn, "#home-masthead")
    assert Page.url(page) == url
    Page.go_back!(page)
    Locator.wait_for!(source)
    assert Page.url(page) == url <> "playground"
    assert Locator.input_value!(source) == edited
    Page.go_forward!(page)
    Page.click!(page, "#gallery-paper_butterfly a")
    Page.wait_for_function!(page, ~s|() => document.querySelector("#examples").value === "paper_butterfly"|)
    assert Page.url(page) == sketch
    Locator.select_option!(picker, "restore")
    Page.wait_for_url!(page, url <> "playground")
    assert Locator.input_value!(source) == edited
    Page.click!(page, "#masthead .wordmark")
    Page.click!(page, "#home-masthead .launch-link")
    assert_has(conn, "#stage.loaded")
    assert Page.url(page) == url <> "playground"
    assert collected(navigations) == [false, true, true]

    assert page |> Page.locator("#masthead a[aria-label='API docs']") |> Locator.evaluate!("a => a.href") ==
             url <> "doc/index.html"

    visit(conn, url <> "playground/index.html?load=example:afterglow&ref=homepage#preview")
    assert_has(conn, "#stage.loaded")
    assert Page.url(page) == url <> "playground?load=example:afterglow&ref=homepage#preview"
    assert Page.input_value!(page, "#examples") == "afterglow"
    Locator.select_option!(picker, "sunflower")
    Page.wait_for_url!(page, url <> "playground?ref=homepage&load=example:sunflower#preview")
    Locator.fill!(source, edited)
    Page.wait_for_url!(page, url <> "playground?ref=homepage#preview")
    Locator.select_option!(picker, "fireflies")
    Page.wait_for_url!(page, url <> "playground?ref=homepage&load=example:fireflies#preview")
    Page.reload!(page)
    assert_has(conn, "#stage.loaded")
    assert Locator.input_value!(picker) == "fireflies"

    # Queue several changes before the browser worker can respond.
    Page.evaluate!(
      page,
      """
      code => {
        window.extraRuns = 0;
        window.addEventListener("phx:player:render", () => window.extraRuns++);
        const picker = document.querySelector("#examples");
        for (const id of ["afterglow", "boing", "sunflower"]) {
          picker.value = id;
          picker.dispatchEvent(new Event("change", { bubbles: true }));
        }
        const source = document.querySelector("#source");
        source.value = code;
        source.dispatchEvent(new Event("input", { bubbles: true }));
      }
      """,
      edited
    )

    Page.wait_for_url!(page, url <> "playground?ref=homepage#preview")
    Page.click!(page, "#masthead .wordmark")
    Page.click!(page, "#home-masthead .launch-link")
    Locator.wait_for!(source)
    assert Locator.input_value!(source) == edited
    assert Page.evaluate!(page, "() => window.extraRuns") == 0

    # A fresh homepage and a reset in the editor must share the same draft key.
    visit(conn, url)
    Page.click!(page, "#home-masthead .launch-link")
    assert_has(conn, "#stage.loaded")
    draft = "import Floret\nstar(5, 12)\n# unsaved"
    fill_in(conn, "Elixir code", with: draft)
    Page.expect_event!(page, :load, fn -> Page.click!(page, "#reset") end)
    Page.wait_for_selector!(page, "#source")
    assert Page.url(page) == url <> "playground"
    assert Page.input_value!(page, "#source") == draft
    assert collected(errors) == []
  end
end
