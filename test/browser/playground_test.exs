defmodule FloretWeb.Browser.PlaygroundTest do
  use FloretWeb.BrowserCase, async: true

  alias FloretWeb.Playground.Examples

  @moduletag browser: :playground
  @moduletag timeout: 180_000

  # Keep the independent reference reel separate from the changing catalogue.
  @original """
  import Floret
  count = 4 * 2
  ellipse(12, 38)
  |> move(0, -45)
  |> repeat(count)
  |> in_fan()
  |> colored(["#ff5c7d", "#44d5ff"])
  |> spin(every: 8)\
  """

  @animations ~w(hello_floret inchworm boing fireflies comet_tails sunflower paper_butterfly kaleidoscope orrery
                 fireworks disco_garden afterglow event_horizon pebbles paper_boat game_of_life suminagashi)
  @composited ~w(comet_tails sunflower chladni_plates cellular_automata paper_butterfly fireworks afterglow
                 event_horizon lit_cube)

  test "Floret static build", %{conn: conn, page: page, context: context, playwright_browser: browser} do
    url = Application.fetch_env!(:phoenix_test, :base_url)
    errors = collector()
    requests = collector()
    sockets = collector()
    Page.on(page, :web_socket, &collect(sockets, Playwright.WebSocket.url(&1)))
    Page.on(page, :page_error, &collect(errors, Exception.message(&1)))

    BrowserContext.on(context, :response, fn response ->
      if Response.status(response) >= 400, do: collect(errors, "#{Response.status(response)} #{Response.url(response)}")
    end)

    BrowserContext.on(context, :request, fn request ->
      if !String.starts_with?(Request.url(request), "blob:"),
        do: collect(requests, {Request.method(request), Request.url(request)})
    end)

    # Observe the actual form submissions and LiveView pushes, including after
    # a reset. Neither the evaluator nor the renderer is mocked.
    Page.add_init_script!(page, """
    window.submissions = 0;
    window.renders = 0;
    document.addEventListener("submit", e => {
      if (e.target.id === "editor") window.submissions++;
    }, true);
    window.addEventListener("phx:player:render", event => {
      window.renders++;
      window.reel = event.detail.reel;
      if (window.rejectNextReel) {
        window.rejectNextReel = false;
        window.reel.error = "broken";
      }
    });
    """)

    source = Page.get_by_role(page, :textbox, name: "Elixir code")
    picker = Page.get_by_role(page, :combobox, name: "Examples")
    run = Page.locator(page, "#run")
    reset = Page.locator(page, "#reset")

    conn
    |> visit("/playground")
    |> assert_has("#stage.loaded")

    check_ready(page)
    assert Page.get_attribute!(page, "[data-pop-main]", "data-pop-view") == "FloretWeb.AppLive"
    assert Page.get_attribute!(page, "#editor-view-host", "data-pop-view") == "FloretWeb.PlaygroundLive"
    assert Page.get_attribute!(page, "#editor", "phx-submit") == "run"
    assert Page.get_attribute!(page, "#editor", "phx-hook") == "Editor"
    assert Page.get_attribute!(page, "#preview", "phx-hook") == "Player"
    assert Page.get_attribute!(page, "#playground", "phx-hook") == nil
    assert submissions(page) == 0
    assert renders(page) == 1
    assert Locator.input_value!(source) =~ "heart(72)"
    assert filename(picker) == "hello_floret.exs"
    assert page |> Page.locator("#editor #examples") |> Locator.count!() == 1
    assert Locator.get_attribute!(picker, "phx-change") == "select_example"
    assert picker |> Locator.locator("[data-source]") |> Locator.count!() == 0
    assert page |> Page.locator("#masthead #examples") |> Locator.count!() == 0
    check_preview_bars(page)

    if Locator.evaluate!(picker, ~s|el => getComputedStyle(el).appearance === "base-select"|) do
      Locator.click!(picker)
      picker |> Locator.locator(~s|option[value="sunflower"]|) |> Locator.wait_for!()
      press(page, "Escape")
      assert filename(picker) == "hello_floret.exs"
    end

    variant =
      @original
      |> String.replace("4 * 2", "Enum.sum([5, 7])", global: false)
      |> String.replace("every: 8", "every: 2", global: false)

    has_colors(page, [0xFFD700, 0xFFF8EB])
    animates(page)
    assert inner_text(page, "#details") == "9 shapes · 12s loop"
    assert Enum.all?(collected(requests), fn {method, path} -> method == "GET" and String.starts_with?(path, url) end)
    # The source tree is absent from a deployment. Only runtime modules live outside the bundles.
    bundles =
      for {_method, path} <- collected(requests),
          path = String.replace_prefix(path, url, ""),
          not String.starts_with?(path, "out/") and path =~ ~r/\.(css|js)(\?|$)/,
          do: path

    version = Mix.Project.config()[:version]
    assert Enum.sort(bundles) == ["assets/app.css?v=#{version}", "assets/app.js?v=#{version}"]
    clear(requests)

    # The player must animate without asking the local VM for every frame.
    Page.evaluate!(page, """
    async () => {
      window.canvas = document.querySelector("#stage canvas");
      window.calls = 0;
      const { Popcorn } = await import("./out/index.mjs");
      const call = Popcorn.prototype.tryCall;
      Popcorn.prototype.tryCall = function (...args) {
        window.calls++;
        return call.apply(this, args);
      };
    }
    """)

    BrowserContext.set_offline!(context, true)
    Locator.fill!(source, @original)
    check_editor(page)

    for {code, expected, shortcut} <- [{@original, flower(), "Control+Enter"}, {variant, flower(12, 2), "Meta+Enter"}] do
      Locator.fill!(source, code)
      Locator.press!(source, shortcut)
      check_ready(page)

      [actual, checked, reference] =
        Page.evaluate!(page, "fixture => [window.reel, AsobiCheck.reel(window.reel), AsobiCheck.reel(fixture)]", expected)

      assert_close(actual, expected)
      assert_close(checked, reference)
    end

    edited =
      variant
      |> String.replace("#ff5c7d", "#aabb11", global: false)
      |> String.replace("#44d5ff", "#1554bb", global: false)

    Locator.fill!(source, edited)
    Locator.click!(run)
    check_ready(page)
    assert inner_text(page, "#details") == "12 shapes · 2s loop"
    has_colors(page, [0xAABB11, 0x1554BB])
    before_frame = Page.evaluate!(page, "() => window.calls")
    assert before_frame >= 3
    animates(page)
    assert Page.evaluate!(page, "() => window.calls") == before_frame

    for {code, message} <- [
          {"import Floret\ncount =", ~r/sketch.exs:2/},
          {String.replace(edited, "#aabb11", "#xxx", global: false), ~r/six-digit hex/},
          {"42", ~r/Expected a Floret drawing/},
          {~s|raise "<em>oops</em>"|, ~r|<em>oops</em>|}
        ] do
      Locator.fill!(source, code)
      Locator.click!(run)
      wait_idle(page)
      assert Page.text_content!(page, "#error") =~ message
      assert page |> Page.locator("#error *") |> Locator.count!() == 0
      assert Locator.input_value!(source) == code
      has_colors(page, [0xAABB11, 0x1554BB])
      animates(page)
    end

    Locator.fill!(source, @original |> String.split("|> spin") |> hd())
    Locator.click!(run)
    check_ready(page)
    has_colors(page, [0xFF5C7D, 0x44D5FF])
    assert inner_text(page, "#details") == "8 shapes · Still"
    assert collected(requests) == []
    BrowserContext.set_offline!(context, false)

    delayed = "Process.sleep(6500)\n" <> @original
    Locator.fill!(source, delayed)
    Locator.click!(run)
    Page.wait_for_selector!(page, ~s|#status[data-state="busy"]|)
    assert Locator.is_disabled!(run)
    Locator.press!(source, "Control+Enter")
    wait_idle(page)
    assert Page.text_content!(page, "#error") =~ "Timed out"
    assert submissions(page) == 9
    assert collected(requests) == []
    assert Page.evaluate!(page, ~s|() => window.canvas === document.querySelector("#stage canvas")|)

    # A timeout stops the task, so another run works even before a reset.
    Locator.fill!(source, edited)
    Locator.click!(run)
    check_ready(page)
    has_colors(page, [0xAABB11, 0x1554BB])
    Locator.fill!(source, delayed)
    Page.expect_event!(page, :load, fn -> Locator.click!(reset) end)
    check_ready(page)
    assert Locator.input_value!(source) == delayed
    assert submissions(page) == 0
    assert renders(page) == 0

    # Also reset with a request in flight. Restoring code must never execute it.
    Locator.click!(run)
    Page.wait_for_selector!(page, ~s|#status[data-state="busy"]|)
    Page.expect_event!(page, :load, fn -> Locator.click!(reset) end)
    check_ready(page)
    assert Locator.input_value!(source) == delayed
    assert submissions(page) == 0
    assert renders(page) == 0
    Locator.fill!(source, edited)
    Locator.click!(run)
    check_ready(page)
    has_colors(page, [0xAABB11, 0x1554BB])
    assert page |> Page.locator("#stage .asobi-root") |> Locator.count!() == 1

    Page.set_viewport_size!(page, %{width: 390, height: 844})
    assert_no_overflow(page)
    assert page |> Page.locator("#expand .tabler-maximize") |> Locator.is_visible!()
    Page.click!(page, "#expand")
    Page.wait_for_selector!(page, ".preview.expanded")
    assert page |> Page.locator("#expand .tabler-minimize") |> Locator.is_visible!()
    assert page |> Page.locator("#expand .tabler-maximize") |> Locator.is_hidden!()
    press(page, "Escape")
    BrowserContext.set_offline!(context, true)
    clear(requests)
    assert filename(picker) == "sketch.exs"
    groups = Locator.locator(picker, "optgroup")

    assert Locator.evaluate_all!(groups, "groups => groups.map(group => group.label)") ==
             ["Getting started", "Generative art", "Play with it", "Going further"]

    examples = groups |> Locator.locator("option") |> Locator.evaluate_all!("options => options.map(o => o.value)")
    assert examples == for(group <- Examples.groups(), entry <- group.examples, do: Atom.to_string(entry.id))
    Locator.select_option!(picker, "cellular_automata")
    Page.wait_for_url!(page, url <> "playground?load=example:cellular_automata")
    assert Locator.input_value!(source) =~ "Stream.iterate"
    assert filename(picker) == "cellular_automata.exs"

    for width <- [320, 390, 801, 1001] do
      Page.set_viewport_size!(page, %{width: width, height: 844})

      assert Locator.evaluate!(picker, """
             select => {
               const run = document.querySelector("#run").getBoundingClientRect();
               return select.getBoundingClientRect().right < run.left && run.right <= innerWidth
                 && document.body.scrollWidth <= innerWidth;
             }
             """)
    end

    Locator.select_option!(picker, "boing")
    Page.wait_for_url!(page, url <> "playground?load=example:boing")
    assert submissions(page) == 1
    Locator.click!(run)
    check_ready(page)
    has_colors(page, [0xFFD700, 0xFF7F50])
    assert filename(picker) == "boing.exs"
    # Native select type-ahead keeps focus in the picker.
    Locator.press!(picker, "f")
    Page.wait_for_url!(page, url <> "playground?load=example:fireflies")
    assert filename(picker) == "fireflies.exs"
    assert Locator.evaluate!(picker, "select => select === document.activeElement")
    Locator.select_option!(picker, %{label: "Restore my sketch"})
    Page.wait_for_url!(page, url <> "playground")
    assert filename(picker) == "sketch.exs"
    assert Locator.input_value!(source) == edited
    Page.set_viewport_size!(page, %{width: 1280, height: 800})
    assert Enum.all?(collected(requests), fn {method, path} -> method == "GET" and String.starts_with?(path, url) end)
    clear(requests)
    BrowserContext.set_offline!(context, true)

    for id <- examples do
      Locator.select_option!(picker, id)
      Page.wait_for_url!(page, url <> "playground?load=example:" <> id)
      assert filename(picker) == id <> ".exs"
      Locator.click!(run)
      wait_idle(page)
      error = Page.text_content!(page, "#error")
      assert error == "", "#{id}: #{error}"
      if id in @animations, do: animates(page)
      if id == "fireworks", do: assert(Page.evaluate!(page, "() => window.reel.frames.length") == 1)

      if id in @composited do
        copies = canvas_copies(page)
        assert copies < 20, "#{id} used #{copies} canvas copies in one frame"
      end

      check_example(page, id)
    end

    assert page |> Page.locator("#preview-footer #swatches") |> Locator.count!() == 0
    assert collected(requests) == []

    sketch = fn code ->
      Locator.fill!(source, "import Floret\n\n" <> code)
      Locator.click!(run)
      check_ready(page)
      Page.evaluate!(page, "() => window.reel")
    end

    reading = """
    defmodule Reading do
      defstruct [:level]
    end
    defimpl Floret.Drawable, for: Reading do
      def draw(%Reading{level: level}), do: Floret.square(level)
    end
    draw(%Reading{level: 12})
    """

    assert sketch.(reading)["shapes"] == [["rect", -6, -6, 12, 12]]
    edited_reading = reading |> String.replace("level", "size") |> String.replace("12", "16", global: false)
    assert sketch.(edited_reading)["shapes"] == [["rect", -8, -8, 16, 16]]

    sketch.("""
    [circle(), square(), triangle(), polygon(), star(), heart(), petal(),
     ring(), line(), wave(), arc(), text(:ok), path([{0, 0}, {5, 10}, {10, 2}], smooth: true)]
    |> in_grid(columns: 4, gap: 3)
    |> colored([:salmon, :gold, hsl(190)])
    """)

    has_colors(page, [0xFA8072, 0xFFD700])

    sketch.("""
    [pulse(square()), sway(star()), orbit(circle()), fade(heart()), flash(rect()),
     bounce(triangle()), drift(ring()), shift_color(petal(), [:red, :green, :blue])]
    |> in_grid(columns: 4) |> shadowed() |> blended(:screen)
    """)

    animates(page)

    sketch.("""
    [star() |> spin() |> when_clicked() |> sounding(:bell),
     heart() |> pulse() |> while_hovered(),
     square() |> drift() |> when_pressed("x", toggle: true),
     circle() |> bounce() |> by(mouse(:x))]
    |> in_row(gap: 4)
    |> show(grain: true, crt: slider(:crt))
    """)

    # Real pointer, click and key events reach a simulation's step. Each
    # square stays lit once its kind of input has arrived.
    sketch.("""
    simulate(%{click: false, pressed: false, held: false, pointer: false}, fn seen, input ->
      %{seen | click: seen.click or input.clicks != [],
               pressed: seen.pressed or "k" in input.pressed,
               held: seen.held or MapSet.member?(input.keys, "h"),
               pointer: seen.pointer or match?({x, _} when x > 5, input.pointer)}
    end, fn seen ->
      [{seen.click, "#ffd700"}, {seen.pressed, "#fa8072"}, {seen.held, "#40e0d0"}, {seen.pointer, "#da70d6"}]
      |> Enum.map(fn {lit, color} -> square(30) |> colored(if lit, do: color, else: "#808080") end)
      |> in_row(gap: 4)
    end)
    """)

    has_colors(page, [0x808080])
    stage = stage_canvas(page)
    Locator.click!(stage)
    has_colors(page, [0xFFD700])
    press(page, "k")
    has_colors(page, [0xFA8072])
    page |> Page.keyboard() |> Keyboard.down!("h")
    has_colors(page, [0x40E0D0])
    page |> Page.keyboard() |> Keyboard.up!("h")
    %{x: x, y: y, width: width, height: height} = Locator.bounding_box!(stage)
    page |> Page.mouse() |> Mouse.move!(x + width * 0.65, y + height / 2, steps: 4)
    has_colors(page, [0xDA70D6])
    page |> Page.mouse() |> Mouse.move!(0, 0)

    sketch.(~s|text("<Floret & you>") \|> save("type.svg")|)
    svg = download_text(page)
    assert svg =~ "&lt;Floret &amp; you&gt;"

    assert Page.evaluate!(
             page,
             ~s|s => new DOMParser().parseFromString(s, "image/svg+xml").documentElement.localName|,
             svg
           ) ==
             "svg"

    sketch.(~s|text("Second export") \|> save("type.svg")|)
    assert download_text(page) =~ "Second export"

    # Numbers only depend on the last submitted source. Draft edits must
    # never be run when the user changes a slider.
    sketch.("""
    petals = slider(:petals, 3..16, default: 6)
    rpm = slider(:speed, 1..15, default: 5)
    droplet(86)
    |> move(down: 51)
    |> repeat(petals)
    |> in_fan()
    |> spin(every: 60 / rpm)
    """)

    draft = ~s|raise "unsubmitted draft"|
    Locator.fill!(source, draft)
    controls = Page.locator(page, "#sketch-controls")
    count = Locator.get_by_role(controls, :slider, name: "Petals")
    speed = Locator.get_by_role(controls, :slider, name: "Speed")
    assert Locator.input_value!(count) == "6"
    # With a mouse, the sliders float over the drawing and appear only while the pointer is on the preview.
    opacity = ~s|want => getComputedStyle(document.querySelector("#sketch-controls")).opacity === want|
    Page.wait_for_function!(page, opacity, "0")
    Page.hover!(page, "#stage")
    Page.wait_for_function!(page, opacity, "1")
    Page.click!(page, "#expand")
    Page.wait_for_selector!(page, ".preview.expanded")
    Locator.press!(count, "End")
    Page.wait_for_function!(page, "() => window.reel.scene[2][1].length === 16")
    assert page |> Page.locator(".preview.expanded") |> Locator.count!() == 1
    assert page |> Page.locator("#editor") |> Locator.evaluate!("el => el.inert")
    Locator.press!(speed, "End")
    Page.wait_for_function!(page, "() => window.reel.scene[1].every === 4")
    assert Locator.input_value!(count) == "16"
    assert inner_text(page, "#details") == "16 shapes · Interactive"
    press(page, "Escape")
    Page.wait_for_selector!(page, ".preview.expanded", state: :detached)
    check_ready(page)
    assert Locator.input_value!(source) == draft
    animates(page)

    # Keep the last good preview, including its slider bindings, after a failure.
    Locator.click!(run)
    wait_idle(page)
    assert Page.text_content!(page, "#error") =~ "unsubmitted draft"
    assert Locator.input_value!(count) == "16"
    Locator.press!(count, "Home")
    Page.wait_for_function!(page, "() => window.reel.scene[2][1].length === 3")
    check_ready(page)
    assert Locator.input_value!(source) == draft
    assert inner_text(page, "#details") == "3 shapes · Interactive"

    # Corrupt one incoming reel so the real asobi validator rejects it.
    Page.evaluate!(page, "() => { window.rejectNextReel = true; }")
    Locator.fill!(source, "Floret.circle(7)")
    Locator.click!(run)
    wait_idle(page)
    assert Page.text_content!(page, "#error") =~ "an error reel"
    assert inner_text(page, "#details") == "3 shapes · Interactive"
    animates(page)
    Locator.press!(count, "End")
    Page.wait_for_function!(page, "() => window.reel.scene[2]?.[1]?.length === 16")
    check_ready(page)
    assert Locator.input_value!(source) == "Floret.circle(7)"

    # The browser BEAM compiles each run once. A slider rerun calls that code
    # without evaluating the module body again.
    counted =
      sketch.("""
      defmodule RunCount do
        :persistent_term.put(:floret_runs, :persistent_term.get(:floret_runs, 0) + 1)
      end

      size = slider(:size, 1..5)
      circle(10 * :persistent_term.get(:floret_runs) + size)
      """)

    first_radius = counted["shapes"] |> hd() |> Enum.at(1)
    controls |> Locator.get_by_role(:slider, name: "Size") |> Locator.press!("ArrowRight")
    Page.wait_for_function!(page, "r => window.reel.shapes[0][1] !== r", first_radius)
    check_ready(page)
    assert Page.evaluate!(page, "() => window.reel.shapes[0][1]") == first_radius + 1

    # Feedback trails carry on when a slider reruns the sketch.
    sketch.("""
    size = slider(:size, 2..4)
    circle(size) |> move(up: 30) |> repeat(3) |> in_fan() |> colored(:white)
    |> spin(every: 2) |> show(size: {96, 96}, feedback: 0.9)
    """)

    if Page.evaluate!(page, "() => window.AsobiScreen.ok") do
      # Until the player paints this sketch, the canvas still holds the previous
      # one on its light background, which would count as trails.
      next_frames(page)
      trails = wait_for_trails(page, 20_000)
      controls |> Locator.get_by_role(:slider, name: "Size") |> Locator.press!("ArrowRight")
      Page.wait_for_function!(page, "() => window.reel.shapes[0][1] === 3")
      check_ready(page)
      next_frames(page)
      assert lit(page) > trails / 2, "feedback trails restarted after a slider rerun"
    end

    # A slider is a number. by/2 only takes live inputs and says so.
    Locator.fill!(
      source,
      "import Floret\n\namount = slider(:amount, 2..10, default: 4)\ncircle(5) |> pulse() |> by(amount)"
    )

    Locator.click!(run)
    wait_idle(page)
    assert Page.text_content!(page, "#error") =~ ~r|sketch\.exs:4 — by/2 needs a live input|

    sketch.("""
    amount = slider(:amount, 2..10, default: 4)
    circle(amount) |> pulse() |> by(mouse(:x)) |> save("pulse.html")
    """)

    assert page |> Page.locator("#preview") |> Locator.get_by_role(:slider) |> Locator.count!() == 1
    assert page |> Page.locator("#stage .asobi-knobs input") |> Locator.count!() == 0
    controls |> Locator.get_by_role(:slider, name: "Amount") |> Locator.press!("End")
    Page.wait_for_function!(page, "() => window.reel.shapes[0][1] === 10")
    check_ready(page)
    pulse = download_text(page)
    assert pulse |> exported_reel() |> Map.fetch!("shapes") |> hd() |> Enum.at(1) == 10
    pulse_page = BrowserContext.new_page!(context)
    Page.set_content!(pulse_page, pulse)
    assert pulse_page |> Page.get_by_role(:slider) |> Locator.count!() == 0
    Page.close!(pulse_page)

    sketch.("circle(slider(:radius, 1..5, step: 0.25))")
    radius = Locator.get_by_role(controls, :slider, name: "Radius")
    radius_output = Locator.locator(radius, "xpath=following-sibling::output")
    assert Locator.text_content!(radius_output) == "1.00"
    Locator.press!(radius, "ArrowRight")
    Page.wait_for_function!(page, "() => window.reel.shapes[0][1] === 1.25")
    assert Locator.text_content!(radius_output) == "1.25"

    sketch.("""
    n = slider(:points, 3..9, default: 5)
    star(n) |> colored(:gold) |> spin() |> save("star.html")
    """)

    controls |> Locator.get_by_role(:slider, name: "Points") |> Locator.press!("End")

    Page.wait_for_function!(
      page,
      ~s|() => document.querySelector("#sketch-controls input").getAttribute("value") === "9"|
    )

    check_ready(page)
    html = download_text(page)
    standalone = BrowserContext.new_page!(context)
    Page.set_content!(standalone, html)
    assert standalone |> Page.get_by_role(:slider) |> Locator.count!() == 0
    assert_close(exported_reel(html)["shapes"], Page.evaluate!(page, "() => window.reel.shapes"))
    has_colors(standalone, [0xFFD700])
    animates(standalone)
    Page.close!(standalone)
    sketch.("circle()")
    assert Locator.count!(controls) == 0
    BrowserContext.set_offline!(context, false)
    check_home(page, url)
    assert collected(sockets) == []
    assert collected(errors) == []

    touch = Browser.new_page!(browser, has_touch: true, is_mobile: true, viewport: %{width: 375, height: 812})
    Page.goto!(touch, url <> "playground")
    Page.wait_for_selector!(touch, "#stage.loaded")

    for bar <- ["#preview-toolbar", "#preview-footer"] do
      assert touch |> Page.locator(bar) |> Locator.evaluate!("el => getComputedStyle(el).opacity") == "1"
    end

    touch |> Page.locator("#expand") |> Locator.tap!()
    Page.wait_for_selector!(touch, ".preview.expanded")
    Page.close!(touch)
  end

  # Checks that only apply to some bundled examples, right after they run.
  defp check_example(page, "truchet_tiles") do
    assert Page.get_attribute!(page, "#download", "download") == "tiles.svg"
  end

  defp check_example(page, "chladni_plates") do
    count = Page.text_content!(page, "#details")
    assert page |> Page.locator("#sketch-controls") |> Locator.evaluate!("el => el.scrollHeight <= el.clientHeight")
    page |> Page.get_by_role(:slider, name: "Mode") |> Locator.press!("Home")
    Page.wait_for_function!(page, ~s|before => document.querySelector("#details").textContent !== before|, count)
    check_ready(page)
  end

  defp check_example(page, "kaleidoscope") do
    assert page |> Page.locator("#preview input[type=range]") |> Locator.count!() == 3
  end

  defp check_example(page, "whos_there") do
    canvas = stage_canvas(page)
    Locator.hover!(canvas, position: %{x: 30, y: 30})
    left = Locator.evaluate!(canvas, "c => c.toDataURL()")
    Locator.hover!(canvas, position: %{x: 200, y: 60})
    wait_for_new_frame(page, left)
  end

  defp check_example(page, "lit_cube") do
    # The pointer picks a precomputed view: across turns the cube, down
    # lowers the eye. Views a quarter turn apart look the same, so avoid
    # positions 25 frames apart.
    canvas = stage_canvas(page)
    %{width: width, height: height} = Locator.bounding_box!(canvas)
    Locator.hover!(canvas, position: %{x: width * 0.3, y: height * 0.3})
    before = Locator.evaluate!(canvas, "c => c.toDataURL()")
    Locator.hover!(canvas, position: %{x: width * 0.6, y: height * 0.3})
    wait_for_new_frame(page, before)
    turned = Locator.evaluate!(canvas, "c => c.toDataURL()")
    Locator.hover!(canvas, position: %{x: width * 0.6, y: height * 0.6})
    wait_for_new_frame(page, turned)
  end

  defp check_example(page, "lights_out") do
    canvas = stage_canvas(page)
    %{width: width, height: height} = Locator.bounding_box!(canvas)
    scale = min(width / 240, height / 174)
    # Middle window on the top floor of the tallest building.
    Locator.click!(canvas, position: %{x: width / 2 - 28 * scale, y: height / 2 - 11 * scale})
    animates(page)
    press(page, "l")
    has_colors(page, [0xFFE78B])
  end

  defp check_example(page, "pocket_drums") do
    canvas = stage_canvas(page)
    %{width: width, height: height} = Locator.bounding_box!(canvas)
    Locator.click!(canvas, position: %{x: width * 0.15, y: height * 0.45})
    press(page, "s")

    assert Page.evaluate!(page, "() => AsobiPlayer._internals.sound().played.map(p => p.sound)") ==
             ["kick", "snare"]
  end

  defp check_example(page, "sing_to_me"), do: check_singing(page)

  defp check_example(page, "glass_harp") do
    canvas = stage_canvas(page)
    %{width: width, height: height} = Locator.bounding_box!(canvas)
    scale = min(width / 242.2, height / 198)
    # Tap the lowest bead and brush across the next string.
    Locator.click!(canvas, position: %{x: width / 2 - 101 * scale, y: height / 2 - 73 * scale})
    Page.wait_for_function!(page, "() => AsobiPlayer._internals.sound().played.at(-1)?.note === 60")
    Locator.hover!(canvas, position: %{x: width / 2 - 81 * scale, y: height / 2})
    Page.wait_for_function!(page, "() => AsobiPlayer._internals.sound().played.at(-1)?.note === 62")
  end

  defp check_example(page, id) when id in ["disco_garden", "afterglow"] do
    assert Page.evaluate!(page, "() => AsobiPlayer._internals.sound().song.playing") == false
    page |> stage_canvas() |> Locator.click!()
    Page.wait_for_function!(page, "() => window.AsobiPlayer._internals.sound().song?.time > 0")
    Page.wait_for_function!(page, "() => AsobiPlayer._internals.sound().music.volume > 0")

    if id == "afterglow" do
      assert Page.evaluate!(page, "() => window.reel.song.src") == "assets/afterglow.mp3"
      assert Page.evaluate!(page, "() => window.reel.values.bands") == 64
      # Both sliders rerun the sketch. The track keeps playing.
      echoes = Page.get_by_role(page, :slider, name: "Echoes")
      Locator.press!(echoes, "End")
      Page.wait_for_function!(page, "() => window.reel.screen.feedback === 1")
      check_ready(page)

      before =
        Page.evaluate!(page, """
        () => {
          window.previousReel = window.reel;
          return AsobiPlayer._internals.sound().song.time;
        }
        """)

      page |> Page.get_by_role(:slider, name: "Lobes") |> Locator.press!("End")
      Page.wait_for_function!(page, "() => window.previousReel !== window.reel")
      assert Page.evaluate!(page, "() => AsobiPlayer._internals.sound().song.time") > before
      assert Locator.input_value!(echoes) == "1"
      assert Page.evaluate!(page, "() => window.reel.screen.feedback") == 1
      assert page |> Page.locator("#stage .asobi-knobs input") |> Locator.count!() == 0
    end

    page |> Page.get_by_role(:button, name: "Stop music", exact: true) |> Locator.click!()
    assert Page.evaluate!(page, "() => AsobiPlayer._internals.sound().song.playing") == false
  end

  defp check_example(_page, _id), do: :ok

  defp check_preview_bars(page) do
    bars = fn opacity ->
      Page.wait_for_function!(
        page,
        """
        expected => ["preview-toolbar", "preview-footer"].every(id =>
          getComputedStyle(document.getElementById(id)).opacity === expected
        )
        """,
        opacity
      )
    end

    stage = Page.locator(page, "#stage")
    bounds = Locator.bounding_box!(stage)
    page |> Page.mouse() |> Mouse.move!(0, 0)
    bars.("0")
    Locator.hover!(stage)
    bars.("1")
    assert Locator.bounding_box!(stage) == bounds
    page |> Page.mouse() |> Mouse.move!(0, 0)
    bars.("0")
    page |> Page.locator("#reset") |> Locator.press!("Tab")
    assert Page.evaluate!(page, "() => document.activeElement.id") == "expand"
    bars.("1")
    press(page, "Shift+Tab")
    bars.("0")
  end

  defp check_singing(page) do
    # Feed a generated tone to the real analyser without using the device mic.
    Page.evaluate!(page, """
    () => {
      navigator.mediaDevices.getUserMedia = async () => {
        const context = new AudioContext();
        const sound = context.createOscillator();
        const output = context.createMediaStreamDestination();
        sound.connect(output);
        sound.start();
        window.tone = sound;
        window.track = output.stream.getAudioTracks()[0];
        return output.stream;
      };
    }
    """)

    page |> stage_canvas() |> Locator.click!()
    Page.wait_for_function!(page, "() => AsobiPlayer._internals.sound().mic.volume > 0")
    page |> Page.get_by_role(:button, name: "Stop mic", exact: true) |> Locator.click!()
    Page.wait_for_function!(page, ~s|() => window.track.readyState === "ended"|)
    Page.evaluate!(page, "() => window.tone.context.close()")
  end

  # Count copies on the stage and its offscreen layers during one real frame.
  # This catches per-dot or per-letter compositing independently of frame rate.
  defp canvas_copies(page) do
    Page.evaluate!(page, """
    () => {
      const picture = window.AsobiPaint.prepare(window.AsobiCheck.reel(window.reel));
      const canvas = document.createElement("canvas");
      canvas.width = 480;
      canvas.height = 270;
      const proto = CanvasRenderingContext2D.prototype;
      const drawImage = proto.drawImage;
      let copies = 0;
      proto.drawImage = function (...args) {
        copies++;
        return drawImage.apply(this, args);
      };
      try {
        picture.draw(canvas.getContext("2d"), canvas.width, canvas.height, { t: 0.358 });
        return copies;
      } finally {
        proto.drawImage = drawImage;
      }
    }
    """)
  end

  # Run on the already loaded playground, with the browser offline.
  defp check_editor(page) do
    source = Page.locator(page, "#source")
    popup = Page.locator(page, "#assist")
    list = Page.locator(page, "#functions")
    docs = Page.locator(page, "#function-doc")
    selected = Locator.locator(list, ~s|[aria-selected="true"]|)
    header = "import Floret\n\n"
    type = &Locator.press_sequentially!(source, &1)

    [textarea, highlight] =
      page
      |> Page.locator("#source, #highlight")
      |> Locator.evaluate_all!("""
      layers => layers.map(layer => {
        const { fontFamily, fontSize, lineHeight, tabSize, paddingTop } = getComputedStyle(layer);
        return [layer.offsetLeft, layer.offsetWidth, fontFamily, fontSize, lineHeight, tabSize, paddingTop];
      })
      """)

    assert textarea == highlight, "The syntax layer must line up with the textarea"

    ellipse = page |> Page.locator("#highlight .function") |> Locator.first() |> Locator.bounding_box!()
    page |> Page.mouse() |> Mouse.move!(ellipse.x + 6, ellipse.y + 5)
    Locator.wait_for!(docs)
    assert Locator.inner_text!(docs) =~ ~r/Floret\.ellipse.*\nDraw an ellipse/
    page |> Page.mouse() |> Mouse.move!(0, 0)

    Locator.fill!(source, header)
    type.("dro")
    assert Locator.inner_text!(docs) =~ ~r/Floret\.droplet\(height.*20\)/
    Locator.press!(source, "Tab")
    assert Locator.input_value!(source) == header <> "droplet()"

    Locator.fill!(source, header)
    type.("cir")
    assert Locator.inner_text!(selected) =~ ~r/^circle/
    assert Locator.inner_text!(docs) =~ ~r/Floret\.circle\(radius.*10\)/
    assert Locator.get_attribute!(source, "aria-activedescendant") == Locator.get_attribute!(selected, "id")
    Locator.press!(source, "Tab")
    assert Locator.input_value!(source) == header <> "circle()"
    refute Locator.is_visible!(list)
    assert Locator.is_visible!(docs)
    Locator.press!(source, "ControlOrMeta+z")
    assert Locator.input_value!(source) == header <> "cir"

    Locator.fill!(source, header <> "circle(10) |> ")
    type.("sp")
    assert Locator.inner_text!(selected) =~ ~r/^spin/
    assert Locator.inner_text!(docs) =~ "clockwise: false"
    Locator.press!(source, "ArrowDown")
    assert Locator.inner_text!(docs) =~ "Floret.space"
    Locator.press!(source, "ArrowUp")
    Locator.press!(source, "Enter")
    type.("every: 3)")
    assert Locator.input_value!(source) == header <> "circle(10) |> spin(every: 3)"
    refute Locator.is_visible!(popup)
    Locator.press!(source, "ArrowLeft")
    Locator.press!(source, "Control+Shift+Space")
    assert Locator.inner_text!(docs) =~ "Floret.spin"
    Locator.press!(source, "Escape")
    refute Locator.is_visible!(popup)

    Locator.fill!(source, header <> "1..4 |> Enum")
    type.(".")
    assert Locator.is_visible!(list)
    type.("ma")
    assert Locator.inner_text!(docs) =~ "Enum.map(enumerable, fun)"
    list |> Locator.locator(~s|[role="option"]|) |> Locator.first() |> Locator.click!()
    type.("&cir")
    Locator.press!(source, "Tab")
    type.("&1))")
    assert Locator.input_value!(source) == header <> "1..4 |> Enum.map(&circle(&1))"

    Locator.fill!(source, "Floret.cir(25)")
    Locator.evaluate!(source, "(el, cursor) => el.setSelectionRange(cursor, cursor)", String.length("Floret.cir"))
    Locator.press!(source, "Control+Space")
    Locator.press!(source, "Enter")
    assert Locator.input_value!(source) == "Floret.circle(25)"
    assert Locator.evaluate!(source, "el => el.selectionStart") == String.length("Floret.circle(")

    for literal <- [~s|# cir|, ~s|"cir|, ~s|:cir|, ~s|unknown.cir|] do
      Locator.fill!(source, header <> literal)
      Locator.press!(source, "Control+Space")
      refute Locator.is_visible!(popup), literal
    end

    Locator.fill!(source, header)
    assert page |> Page.locator("#suggest") |> Locator.count!() == 0
    Locator.press!(source, "Control+Space")
    Locator.wait_for!(list)
    type.("dra")
    assert Locator.inner_text!(docs) =~ "draw([1, 2, 3]"
    Locator.press!(source, "Escape")
    assert Locator.input_value!(source) == header <> "dra"

    Page.set_viewport_size!(page, %{width: 390, height: 844})
    Locator.fill!(source, ":math")
    type.(".si")
    Locator.wait_for!(list)
    assert Locator.inner_text!(docs) =~ ":math.sin"
    rect = Locator.bounding_box!(popup)
    assert rect.x >= 0 and rect.x + rect.width <= 390 and rect.y >= 0 and rect.y + rect.height <= 844
    Locator.press!(source, "Escape")
    Page.set_viewport_size!(page, %{width: 1280, height: 800})
    assert submissions(page) == 0
    assert Page.evaluate!(page, "() => window.calls") == 1, "Only the first edit should notify LiveView"
  end

  defp check_home(page, url) do
    context = Page.context(page)
    Page.set_viewport_size!(page, %{width: 1280, height: 760})
    Page.emulate_media!(page, reduced_motion: :no_preference)
    Page.goto!(page, url)
    home = Page.locator(page, "#flower")
    source = Page.locator(page, "#source")
    picker = Page.get_by_role(page, :combobox, name: "Examples")
    Locator.wait_for!(home)
    assert Page.title!(page) == "Floret"
    assert home |> Locator.locator("h1") |> Locator.inner_text!() == "Hello, Floret."
    assert home |> Locator.locator("code") |> Locator.text_content!() =~ "heart(72)"
    assert Locator.count!(source) == 0
    assert submissions(page) == 0
    BrowserContext.set_offline!(context, true)
    # The favicon and wordmark are the opening sketch before its first turn.
    mark = Page.locator(page, "#home-masthead .wordmark img")
    assert Locator.get_attribute!(mark, "src") == Page.get_attribute!(page, "link[rel=icon]", "href")

    difference =
      Locator.evaluate!(mark, """
      async image => {
        await image.decode();
        const reel = JSON.parse(document.querySelector("#bloom").dataset.reel);
        const size = 128;
        const canvas = document.createElement("canvas");
        canvas.width = canvas.height = size;
        const ctx = canvas.getContext("2d", { willReadFrequently: true });
        ctx.drawImage(image, 0, 0, size, size);
        const logo = ctx.getImageData(0, 0, size, size).data;
        ctx.clearRect(0, 0, size, size);
        window.AsobiPaint.prepare(window.AsobiCheck.reel(reel)).draw(ctx, size, size, { t: 0 });
        const sketch = ctx.getImageData(0, 0, size, size).data;
        // SVG masks and canvas paths antialias edges differently.
        return logo.reduce((sum, channel, i) => sum + Math.abs(channel - sketch[i]), 0) / logo.length;
      }
      """)

    assert difference < 6, "The logo no longer matches the flower (mean difference #{difference})"
    about = Page.get_by_role(page, :region, name: "About Floret")

    assert about |> Locator.locator(".about-headline") |> Locator.inner_text!() =~
             ~r/Elixir and Phoenix LiveView\s+running in your browser/

    assert about |> Locator.get_by_role(:heading, name: "How it works") |> Locator.count!() == 1
    assert about |> Locator.get_by_role(:listitem) |> Locator.count!() == 4
    assert about |> Locator.get_by_role(:figure) |> Locator.inner_text!() =~ "Web worker"

    assert about |> Locator.get_by_role(:link, name: "Popcorn") |> Locator.get_attribute!("href") ==
             "https://popcorn.swmansion.com/"

    # The tribute to asobi has its own section after About.
    asobi = Page.get_by_role(page, :region, name: "Thank you, asobi")

    assert asobi |> Locator.get_by_role(:link, name: "asobi", exact: true) |> Locator.get_attribute!("href") ==
             "https://asobi.myura.me/"

    assert Locator.inner_text!(asobi) =~ "Hayato1031"
    assert Locator.inner_text!(asobi) =~ "asobi’s player draws"

    gallery = Page.locator(page, ".sketches")
    assert gallery |> Locator.get_by_role(:link) |> Locator.count!() == 12

    watch_motion(home)
    pause = Locator.get_by_role(home, :button, name: "Pause")
    icon = Locator.locator(home, ".motion-toggle [aria-hidden=true]:visible")
    assert Locator.count!(icon) == 1
    assert pause |> Locator.locator(".tabler-player-pause-filled") |> Locator.is_visible!()
    pause_mask = Locator.evaluate!(icon, "el => getComputedStyle(el).maskImage")
    assert pause_mask =~ "data:image/svg+xml"
    Locator.click!(pause)
    play = Locator.get_by_role(home, :button, name: "Play", exact: true)
    assert play |> Locator.locator(".tabler-player-play-filled") |> Locator.is_visible!()
    play_mask = Locator.evaluate!(icon, "el => getComputedStyle(el).maskImage")
    assert play_mask =~ "data:image/svg+xml"
    assert play_mask != pause_mask
    paused = frame(home)
    petals = Locator.get_by_role(home, :slider, name: "Petals")
    speed = Locator.get_by_role(home, :slider, name: "Seconds per turn")

    wait_for_flower = fn count, seconds ->
      Page.wait_for_function!(
        page,
        """
        ([count, seconds]) => {
          const scene = JSON.parse(document.querySelector("#bloom").dataset.reel).scene;
          return scene[1].every === seconds && scene[2][1][0][1].length === count;
        }
        """,
        [count, seconds]
      )
    end

    wait_for_flower.(8, 12)
    Locator.press!(speed, "Home")
    wait_for_flower.(8, 1)
    assert frame(home) == paused
    %{x: x, y: y, width: width, height: height} = Locator.bounding_box!(petals)
    mouse = Page.mouse(page)
    Mouse.move!(mouse, x + width / 2, y + height / 2)
    Mouse.down!(mouse)
    Mouse.move!(mouse, x + width / 2 + 50, y + height / 2, steps: 10)
    Mouse.up!(mouse)
    wait_for_flower.(13, 1)
    assert frame(home) != paused
    Locator.press!(petals, "ArrowLeft")
    wait_for_flower.(12, 1)
    assert Locator.get_attribute!(petals, "aria-valuenow") == "12"
    home |> Locator.get_by_role(:button, name: "Change shape") |> Locator.click!()
    gradient = Locator.get_by_role(home, :button, name: ~r/Change gradient/)
    stops = Locator.locator(gradient, ".ink-dot")
    stops |> Locator.first() |> Locator.hover!()
    assert stops |> Locator.first() |> tooltip() == ~s|"#FF7F50"|
    stops |> Locator.last() |> Locator.hover!()
    assert stops |> Locator.first() |> tooltip() == "none"
    assert stops |> Locator.last() |> tooltip() == ~s|"#C71585"|
    Locator.click!(gradient)

    Page.wait_for_function!(
      page,
      ~s|() => document.querySelector("#code-flower").dataset.source.includes("[:lavender, :blueviolet]")|
    )

    flower = home |> Locator.locator("code") |> Locator.text_content!()
    assert flower =~ "[:lavender, :blueviolet]"
    stops |> Locator.first() |> Locator.hover!()
    assert stops |> Locator.first() |> tooltip() == ~s|"#E6E6FA"|
    center = Locator.locator(home, "code > .ink-dot")
    Locator.hover!(center)
    assert tooltip(center) == ~s|"#FFD700"|

    assert stops
           |> Locator.first()
           |> Locator.evaluate!("el => el.offsetWidth > 0 && el.offsetWidth === el.offsetHeight")

    page |> Page.mouse() |> Mouse.move!(0, 0)
    Locator.press!(petals, "Tab")
    assert tooltip(center) == ~s|"#FFD700"|
    home |> Locator.get_by_role(:slider, name: "Distance") |> Locator.press!("Shift+Tab")
    assert tooltip(gradient, "::before") == ~s|"#E6E6FA → #8A2BE2"|
    assert flower =~ "triangle(72)"
    assert flower =~ "repeat(12)"

    Page.evaluate!(page, """
    () => Object.defineProperty(navigator, "clipboard", {
      configurable: true, value: { writeText: async code => { window.copied = code; } }
    })
    """)

    home |> Locator.get_by_role(:button, name: "Copy code") |> Locator.click!()
    assert Page.evaluate!(page, "() => window.copied") == flower
    Page.evaluate!(page, "() => { delete navigator.clipboard; }")

    home |> Locator.locator(".edit-sketch") |> Locator.click!()
    Page.wait_for_selector!(page, "#stage.loaded")
    assert String.starts_with?(Page.url(page), url <> "playground?load=flower:")
    assert Locator.input_value!(source) == flower
    assert Page.evaluate!(page, "() => window.reel.scene[2][1][0][1].length") == 12
    draft = flower <> "\n# keep this edit"
    Locator.fill!(source, draft)
    Page.wait_for_url!(page, url <> "playground")
    Page.click!(page, "#masthead .wordmark")
    Locator.wait_for!(home)
    assert Page.url(page) == url
    Page.go_back!(page)
    Locator.wait_for!(source)
    assert Page.url(page) == url <> "playground"
    assert Locator.input_value!(source) == draft
    Page.go_forward!(page)
    Locator.wait_for!(home)
    assert home |> Locator.locator("code") |> Locator.text_content!() == flower

    list = Page.locator(page, "#draw-list")
    colors = Locator.locator(list, ".ink-dot")
    # Three colors repeat along the six numbers.
    assert Locator.count!(colors) == 3
    assert list |> Locator.locator(".palette") |> Locator.text_content!() =~ "[:slateblue, :coral, :seagreen]"
    colors |> Locator.first() |> Locator.hover!()
    assert colors |> Locator.first() |> tooltip() == ~s|"#6A5ACD"|
    page |> Page.mouse() |> Mouse.move!(0, 0)
    colors |> Locator.first() |> Locator.press!("Tab")
    assert colors |> Locator.nth(1) |> tooltip() == ~s|"#FF7F50"|
    colors |> Locator.first() |> Locator.hover!()
    assert colors |> Locator.nth(1) |> tooltip() == "none"
    number = Locator.get_by_role(list, :slider, name: "Number 1")
    Locator.focus!(number)
    page |> Page.mouse() |> Mouse.move!(0, 0)
    assert colors |> Locator.first() |> tooltip() == "none"
    original = list |> Locator.locator("img") |> Locator.get_attribute!("src")
    Locator.press!(number, "End")
    Page.wait_for_function!(page, ~s|src => document.querySelector("#draw-list img").src !== src|, original)
    list |> Locator.get_by_role(:button, name: "Hearts") |> Locator.click!()
    list |> Locator.locator("code") |> Locator.filter(has_text: "heart(") |> Locator.wait_for!()
    list |> Locator.get_by_role(:button, name: "Shuffle") |> Locator.click!()
    list |> Locator.get_by_role(:button, name: "Remove number") |> Locator.click!()
    list |> Locator.get_by_role(:slider) |> Locator.nth(5) |> Locator.wait_for!(state: :detached)
    for _ <- 1..3, do: list |> Locator.get_by_role(:button, name: "Add number") |> Locator.click!()
    list |> Locator.get_by_role(:slider) |> Locator.nth(7) |> Locator.wait_for!()
    assert Locator.count!(colors) == 3
    list |> Locator.get_by_role(:button, name: "Bars") |> Locator.click!()
    list |> Locator.locator("code") |> Locator.filter(has_text: "rect(") |> Locator.wait_for!()

    for width <- [320, 375, 760] do
      Page.set_viewport_size!(page, %{width: width, height: 812})

      columns =
        gallery
        |> Locator.locator("article")
        |> Locator.evaluate_all!("cards => new Set(cards.map(card => card.getBoundingClientRect().left)).size")

      assert columns == if(width == 760, do: 3, else: 2), "Gallery columns at #{width}"
      assert_no_overflow(page, "Overflow at #{width}")
      assert list |> Locator.locator("code") |> Locator.evaluate!("el => el.scrollWidth <= el.clientWidth")
      assert home |> Locator.locator("code") |> Locator.evaluate!("el => el.scrollWidth <= el.clientWidth")
    end

    bars = list |> Locator.locator(".snippet") |> Locator.get_attribute!("data-source")
    list |> Locator.locator(".edit-sketch") |> Locator.click!()
    page |> Page.locator("#details") |> Locator.filter(has_text: "8 shapes") |> Locator.wait_for!()
    assert String.starts_with?(Page.url(page), url <> "playground?load=numbers:")
    assert Locator.input_value!(source) == bars
    Locator.select_option!(picker, "sunflower")
    Page.wait_for_url!(page, url <> "playground?load=example:sunflower")
    Locator.select_option!(picker, "restore")
    Page.wait_for_url!(page, url <> "playground")
    assert Locator.input_value!(source) == draft
    Page.click!(page, "#masthead .wordmark")

    meadow = Page.locator(page, "#meadow")
    watch_motion(meadow)
    Page.emulate_media!(page, reduced_motion: :reduce)
    meadow |> Locator.get_by_role(:button, name: "Play", exact: true) |> Locator.wait_for!()
    still = frame(meadow)
    plant = Locator.get_by_role(meadow, :button, name: "Plant a flower")
    count = Locator.get_by_role(meadow, :status)
    assert Locator.text_content!(count) == "5 flowers"
    Locator.click!(plant)
    assert frame(meadow) != still
    assert Locator.text_content!(count) == "6 flowers"
    for _ <- 1..8, do: Locator.press!(plant, "Enter")
    assert Locator.text_content!(count) == "12 flowers"
    assert_no_overflow(page)
    page |> Page.locator("#garden .edit-sketch") |> Locator.click!()

    Page.wait_for_function!(
      page,
      ~s|() => document.querySelector("#source").value.includes("Enum.with_index(seeds")|
    )

    page |> Page.locator("#status[data-state=ready]") |> Locator.wait_for!()
    check_external_links(page)
    Page.click!(page, "#masthead .wordmark")
    check_external_links(page)
    Page.click!(page, "#home-masthead .launch-link")
    Locator.wait_for!(source)
    assert renders(page) == 3

    Page.click!(page, "#masthead .wordmark")
    Page.click!(page, "#gallery-cta")
    page |> Page.locator("#example-grid") |> Locator.wait_for!()
    assert Page.url(page) =~ ~r|/examples$|
    Page.click!(page, "#examples-masthead .launch-link")
    Locator.wait_for!(source)
    assert renders(page) == 3

    # Open Disco garden last so its music can start in the playground below.
    for {id, group} <- [
          alpine_dusk: "patterns",
          paper_butterfly: "patterns",
          fireworks: "advanced",
          fractal_tree: "patterns",
          fireflies: "basics",
          disco_garden: "advanced"
        ] do
      id = Atom.to_string(id)
      previous = inner_text(page, "#details")
      if !Locator.is_visible!(home), do: Page.click!(page, "#masthead .wordmark")
      sketch = Page.locator(page, "#gallery-" <> id)
      sketch |> Locator.get_by_role(:button, name: "Play", exact: true) |> Locator.click!()
      watch_motion(sketch)
      sketch |> Locator.get_by_role(:link) |> Locator.click!()
      Page.wait_for_function!(page, ~s|last => document.querySelector("#details").innerText !== last|, previous)
      assert Locator.input_value!(picker) == id
      assert Locator.input_value!(source) == example_source(group, id)
    end

    assert renders(page) == 9
    assert submissions(page) == 0
    page |> stage_canvas() |> Locator.click!()
    Page.wait_for_function!(page, "() => window.AsobiPlayer._internals.sound().song?.playing")
    Page.click!(page, "#masthead .wordmark")
    Locator.wait_for!(home)
    Page.wait_for_function!(page, "() => !window.AsobiPlayer._internals.sound().song?.playing")
    Page.click!(page, "#home-masthead .launch-link")
    Locator.select_option!(picker, "restore")
    Page.wait_for_function!(page, ~s|code => document.querySelector("#source").value === code|, draft)
    assert Locator.input_value!(source) == draft
  end

  defp check_external_links(page) do
    nav = Page.get_by_role(page, :navigation, name: "Floret", exact: true)

    assert nav
           |> Locator.locator("a[target]")
           |> Locator.evaluate_all!(
             ~s|links => links.map(link => link.getAttribute("aria-label") \|\| link.textContent.trim())|
           ) == ["Learn", "API docs", "GitHub"]

    for {name, href} <- [
          {"Learn", "doc/your-first-flower.html"},
          {"API docs", "doc/index.html"},
          {"GitHub", "https://github.com/hwuethrich/floret"}
        ] do
      link = Locator.get_by_role(nav, :link, name: name, exact: true)
      assert Locator.get_attribute!(link, "href") == href
      assert Locator.get_attribute!(link, "target") == "_blank"
      assert Locator.get_attribute!(link, "rel") == "noopener"
    end
  end

  # Waits until the canvas inside `locator` changes within 2.5 seconds.
  defp watch_motion(locator) do
    Locator.scroll_into_view_if_needed!(locator)
    still = frame(locator)

    locator
    |> Locator.locator("canvas")
    |> Locator.evaluate!(
      """
      (canvas, still) => new Promise((resolve, reject) => {
        const deadline = performance.now() + 2500;
        function check() {
          if (canvas.toDataURL() !== still) resolve();
          else if (performance.now() > deadline) reject(Error("Preview did not animate"));
          else requestAnimationFrame(check);
        }
        check();
      })
      """,
      still
    )
  end

  defp tooltip(dot, pseudo \\ "::after") do
    Locator.evaluate!(dot, "(el, pseudo) => getComputedStyle(el, pseudo).content", pseudo)
  end

  # Independent reference reel from the handover. Never loaded by the playground.
  defp flower(count \\ 8, every \\ 8) do
    petals =
      for i <- 0..(count - 1) do
        a = 2 * :math.pi() * i / count
        {c, s} = {:math.cos(a), :math.sin(a)}
        ["place", [c, s, -s, c, 0, 0], ["move", 0, -45, ["draw", 0, rem(i, 2)]]]
      end

    %{
      "asobi" => "canvas",
      "v" => 1,
      "fps" => 60,
      "view" => [-100, -100, 200, 200],
      "background" => [7, 8, 18, 1],
      "colors" => [[255, 92, 125, 1], [68, 213, 255, 1]],
      "gradients" => [],
      "looks" => [%{"fill" => 0}, %{"fill" => 1}],
      "shapes" => [["ellipse", 12, 38]],
      "fonts" => [],
      "shared" => [],
      "code" => :null,
      "error" => :null,
      "scene" => ["word", %{"is" => "spin", "every" => every}, ["group", petals], [-84, -84, 168, 168]]
    }
  end

  defp stage_canvas(page), do: page |> Page.locator("#stage canvas") |> Locator.first()

  defp wait_for_new_frame(page, before) do
    Page.wait_for_function!(page, ~s|seen => document.querySelector("#stage canvas").toDataURL() !== seen|, before)
  end

  defp wait_idle(page) do
    page
    |> Page.locator(~s|#editor:not(.phx-submit-loading) #status:not([data-state="busy"])|)
    |> Locator.wait_for!()
  end

  defp check_ready(page) do
    wait_idle(page)
    assert Page.text_content!(page, "#error") == ""
    assert Page.text_content!(page, "#status") == "Ready"
  end

  defp filename(picker), do: Locator.evaluate!(picker, "select => select.selectedOptions[0].label")
  defp submissions(page), do: Page.evaluate!(page, "() => window.submissions")
  defp renders(page), do: Page.evaluate!(page, "() => window.renders")
  defp inner_text(page, selector), do: page |> Page.locator(selector) |> Locator.inner_text!()
  defp press(page, key), do: page |> Page.keyboard() |> Keyboard.press!(key)

  defp download_text(page) do
    page |> Page.locator("#download") |> Locator.evaluate!("a => fetch(a.href).then(r => r.text())")
  end

  defp exported_reel(html) do
    [_, reel] = Regex.run(~r/player\.update\(AsobiCheck\.reel\((\{.*\})\)\);/, html)
    JSON.decode!(reel)
  end

  # Bright pixels on the stage, as feedback trails build up.
  defp lit(page) do
    Page.evaluate!(page, """
    () => {
      const canvas = document.querySelector("#stage canvas");
      const { data } = canvas.getContext("2d").getImageData(0, 0, canvas.width, canvas.height);
      let count = 0;
      for (let i = 0; i < data.length; i += 4) if (data[i] + data[i + 1] + data[i + 2] > 120) count++;
      return count;
    }
    """)
  end

  defp next_frames(page) do
    Page.evaluate!(page, "() => new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done)))")
  end

  defp wait_for_trails(page, minimum) do
    case lit(page) do
      trails when trails >= minimum ->
        trails

      _ ->
        Page.wait_for_timeout!(page, 100)
        wait_for_trails(page, minimum)
    end
  end
end
