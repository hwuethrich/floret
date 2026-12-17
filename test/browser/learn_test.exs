defmodule FloretWeb.Browser.LearnTest do
  use FloretWeb.BrowserCase, async: true, reduced_motion: :reduce

  alias FloretWeb.StaticServer

  @moduletag browser: :docs
  @moduletag timeout: 120_000

  @chapters [
    {"your-first-flower", "Your first flower"},
    {"patterns", "Patterns"},
    {"motion", "Motion"},
    {"interaction", "Interaction"},
    {"drawing-with-data", "Drawing with data"}
  ]

  test "Learn keeps the draft open and serves five interactive ExDoc chapters", %{
    conn: conn,
    page: editor,
    context: context
  } do
    url = StaticServer.start_supervised!(prefix: "/floret/")
    errors = collector()
    BrowserContext.on(context, :web_error, &collect(errors, Exception.message(Playwright.WebError.error(&1))))
    BrowserContext.on(context, :response, &if(Response.status(&1) >= 400, do: collect(errors, Response.url(&1))))

    conn
    |> visit(url <> "playground")
    |> assert_has("#stage.loaded")

    draft = "import Floret\n# Unsaved\nstar(5, 12)"
    fill_in(conn, "Elixir code", with: draft)

    page =
      Page.expect_popup!(editor, fn ->
        editor |> Page.get_by_role(:link, name: "Learn", exact: true) |> Locator.click!()
      end)

    index = doc_examples()
    requests = collector()
    Page.on(page, :request, &collect(requests, Request.url(&1)))

    examples =
      for {{slug, title}, i} <- Enum.with_index(@chapters), reduce: [] do
        examples ->
          if i > 0, do: page |> Page.locator(~s|a[rel="next"]|) |> Locator.click!()
          Page.wait_for_url!(page, url <> "doc/" <> slug <> ".html")
          page |> Page.get_by_role(:heading, level: 1, name: title, exact: true) |> Locator.wait_for!()
          assert page |> Page.locator(".floret-example") |> Locator.count!() >= 3
          check_chapter(page, i, slug)
          check_stills(page)
          if slug == "interaction", do: check_interaction(page)

          links =
            page
            |> Page.locator(".floret-example")
            |> Locator.evaluate_all!("""
            figures => figures.map(el => ({
              href: el.querySelector("a.floret-open").href,
              code: el.querySelector("pre code.elixir").textContent.trim()
            }))
            """)

          for %{"href" => href, "code" => code} <- links do
            uri = URI.parse(href)
            assert URI.to_string(%{uri | query: nil}) == url <> "playground/index.html"
            assert [{"load", load}] = uri.query |> URI.query_decoder() |> Enum.to_list()
            assert load =~ ~r/^doc:/
            assert index[load] == code
          end

          Page.set_viewport_size!(page, %{width: 375, height: 812})
          assert_no_overflow(page, title)
          Page.set_viewport_size!(page, %{width: 1280, height: 800})
          examples ++ Enum.map(links, & &1["code"])
      end

    refute Enum.any?(collected(requests), &String.contains?(&1, "/out/"))
    assert Page.input_value!(editor, "#source") == draft
    jelly = page |> Page.locator("figure") |> Locator.filter(has_text: "%Jelly{}")
    Locator.scroll_into_view_if_needed!(jelly)

    sketch =
      Page.expect_popup!(page, fn ->
        jelly |> Locator.get_by_role(:link, name: "Open in playground") |> Locator.click!()
      end)

    Page.wait_for_selector!(sketch, "#stage.loaded")
    assert Page.input_value!(sketch, "#source") =~ "%Jelly{color: :gold, period: 4}"
    assert Page.input_value!(editor, "#source") == draft

    # Each example must work as a standalone sketch in the browser VM.
    Page.bring_to_front!(sketch)
    BrowserContext.set_offline!(context, true)

    Page.evaluate!(sketch, """
    () => {
      window.renders = 0;
      window.addEventListener("phx:player:render", () => window.renders++);
    }
    """)

    for code <- examples do
      count = Page.evaluate!(sketch, "() => window.renders")
      Page.fill!(sketch, "#source", code)
      Page.wait_for_url!(sketch, url <> "playground")
      Page.click!(sketch, "#run")

      Page.wait_for_function!(
        sketch,
        ~s|before => window.renders > before \|\| document.querySelector("#error").textContent|,
        count
      )

      assert Page.text_content!(sketch, "#error") == "", code
    end

    assert collected(errors) == []
  end

  defp check_chapter(page, 0, _slug) do
    tab = Page.locator(page, "#extras-list-tab-button")
    Locator.wait_for!(tab)
    assert Locator.text_content!(tab) == "Guides"
    sidebar = page |> Page.locator("#sidebar") |> Locator.inner_text!()
    assert sidebar =~ ~r/learn/i
    for {_slug, heading} <- @chapters, do: assert(sidebar =~ heading, heading)
    assert stills(page) == 1
  end

  defp check_chapter(page, i, slug) do
    if i == 1, do: assert(stills(page) == 2)
    if slug == "interaction", do: assert(stills(page) == 1)
    {previous, _title} = Enum.at(@chapters, i - 1)
    assert page |> Page.locator(~s|a[rel="prev"]|) |> Locator.get_attribute!("href") == previous <> ".html"
  end

  defp stills(page), do: page |> Page.locator("[data-stills]") |> Locator.count!()

  defp check_stills(page) do
    for figure <- page |> Page.locator("[data-stills]") |> Locator.all!() do
      Locator.scroll_into_view_if_needed!(figure)
      slider = Locator.get_by_role(figure, :slider)
      image = Locator.locator(figure, "img")
      initial = Locator.get_attribute!(image, "src")
      Locator.press!(slider, "ArrowRight")
      assert initial != Locator.get_attribute!(image, "src")
      Locator.evaluate!(image, "img => img.decode()")
      Locator.press!(slider, "ArrowLeft")
      assert initial == Locator.get_attribute!(image, "src")
    end
  end

  defp check_interaction(page) do
    # The pinwheel's slider is a number of degrees with a still per step.
    twist = Page.get_by_role(page, :slider, name: "Twist")
    Locator.press!(twist, "End")
    assert Locator.input_value!(twist) == "90"
    assert twist |> Locator.locator("xpath=following-sibling::output") |> Locator.text_content!() == "90"
    hearts = page |> Page.locator("figure") |> Locator.filter(has_text: "toggle(")
    Locator.scroll_into_view_if_needed!(hearts)
    toggle = Locator.get_by_role(hearts, :button, name: "S", exact: true)
    Locator.click!(toggle)
    assert Locator.get_attribute!(toggle, "aria-pressed") == "true"
    hearts |> Locator.locator("canvas") |> Locator.press!("s")
    assert Locator.get_attribute!(toggle, "aria-pressed") == "false"
    music = page |> Page.locator("figure") |> Locator.filter(has_text: "sounding(")
    Locator.scroll_into_view_if_needed!(music)
    music |> Locator.locator(".asobi-root canvas") |> Locator.first() |> Locator.wait_for!()
  end
end
