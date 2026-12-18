defmodule FloretWeb.Browser.DocsTest do
  use FloretWeb.BrowserCase, async: true, reduced_motion: :reduce

  @moduletag browser: :docs
  @moduletag timeout: 120_000

  test "ExDoc serves executable examples as a static reference under /doc/", %{conn: conn, page: page, context: context} do
    url = Application.fetch_env!(:phoenix_test, :base_url)
    errors = collector()
    requests = collector()
    Page.on(page, :page_error, &collect(errors, Exception.message(&1)))
    Page.on(page, :response, &if(Response.status(&1) >= 400, do: collect(errors, Response.url(&1))))
    Page.on(page, :request, &if(String.starts_with?(Request.url(&1), "http"), do: collect(requests, Request.url(&1))))

    visit(conn, url <> "doc")
    Page.wait_for_url!(page, url <> "doc/Floret.html")
    example = &Page.locator(page, ~s|[id="#{&1}"] .floret-example|)

    missing =
      page
      |> Page.locator("section.detail")
      |> Locator.evaluate_all!(
        ~s|sections => sections.filter(el => !el.id.startsWith("t:") && !el.querySelector("pre code.elixir")).map(el => el.id)|
      )

    # Every function has an example. Types do not.
    assert missing == []

    page
    |> Page.locator(".floret-preview img")
    |> Locator.evaluate_all!("""
    images => Promise.all(images.map(img => {
      img.loading = "eager";
      return img.decode();
    }))
    """)

    draw = "draw/1" |> example.() |> Locator.first()
    assert draw |> Locator.locator("code") |> Locator.inner_text!() =~ "|> draw()"
    assert draw |> Locator.locator("img") |> Locator.get_attribute!("src") =~ ~r/^data:image\/svg\+xml;base64,/
    assert "to_html/1" |> example.() |> Locator.count!() == 0, "ordinary Elixir fences stay code-only"

    layout = fn ->
      Locator.evaluate!(draw, """
      el => {
        const [code, preview] = el.children;
        return {
          sideBySide: code.getBoundingClientRect().right <= preview.getBoundingClientRect().left,
          position: getComputedStyle(preview).position
        };
      }
      """)
    end

    assert layout.() == %{"sideBySide" => true, "position" => "sticky"}

    BrowserContext.set_offline!(context, true)
    spin = example.("spin/2")
    Locator.scroll_into_view_if_needed!(spin)
    first = frame(spin)
    spin |> Locator.get_by_role(:button, name: "Play") |> Locator.click!()

    Page.wait_for_function!(
      page,
      ~s|before => document.querySelector('[id="spin/2"] canvas').toDataURL() !== before|,
      first
    )

    spin |> Locator.get_by_role(:button, name: "Pause") |> Locator.click!()

    # A slider is a number. Small ranges get the playground's slider control
    # with a precomputed still for each step.
    assert "slider/1" |> example.() |> Locator.locator(".floret-slider") |> Locator.count!() == 0
    petals = example.("slider/3")
    Locator.scroll_into_view_if_needed!(petals)
    control = Locator.locator(petals, "label.floret-slider")
    assert control |> Locator.locator(".floret-slider-name") |> Locator.text_content!() == "Petals"
    assert control |> Locator.locator("output.floret-slider-value") |> Locator.text_content!() == "6"
    still = petals |> Locator.locator("img") |> Locator.get_attribute!("src")
    petals |> Locator.get_by_role(:slider, name: "Petals") |> Locator.press!("End")
    assert control |> Locator.locator("output.floret-slider-value") |> Locator.text_content!() == "16"
    assert petals |> Locator.locator("img") |> Locator.get_attribute!("src") != still

    assert "mouse/1" |> example.() |> Locator.count!() == 2

    for pointer <- "mouse/1" |> example.() |> Locator.all!() do
      Locator.scroll_into_view_if_needed!(pointer)
      canvas = Locator.locator(pointer, "canvas")
      Locator.hover!(canvas, position: %{x: 60, y: 60})
      left = frame(pointer)
      Locator.hover!(canvas, position: %{x: 210, y: 60})
      right = frame(pointer)
      assert right != left
      Locator.press!(canvas, "ArrowDown")
      assert frame(pointer) != right
    end

    check_keyboard(page, example)
    check_effects(page, example.("show/2"))

    # Percussion and pitched notes are synthesized locally, even offline.
    pads = "sounding/2" |> example.() |> Locator.first()
    bars = "sounding/2" |> example.() |> Locator.last()
    Locator.scroll_into_view_if_needed!(pads)
    assert sound(page)["context"] == :null
    pads |> Locator.locator("canvas") |> Locator.click!()
    assert List.last(sound(page)["played"])["sound"] == "clap"
    Locator.scroll_into_view_if_needed!(bars)
    bars |> Locator.locator("canvas") |> Locator.click!()
    assert List.last(sound(page)["played"])["note"] == 64
    refute Enum.any?(collected(requests), &String.ends_with?(&1, ".mp3"))

    check_microphone(page, example.("mic/1"))

    BrowserContext.set_offline!(context, false)
    spectrum = example.("bands/2")
    Locator.scroll_into_view_if_needed!(spectrum)
    spectrum |> Locator.get_by_role(:button, name: "Play loop") |> Locator.click!()

    Page.wait_for_function!(page, """
    () => {
      const { song, music } = window.AsobiPlayer._internals.sound();
      return song?.time > 0 && music.volume > 0;
    }
    """)

    assert (url <> "doc/assets/groove.mp3") in collected(requests)
    bars_at_start = frame(spectrum)

    Page.wait_for_function!(
      page,
      ~s|before => document.querySelector('[id="bands/2"] canvas').toDataURL() !== before|,
      bars_at_start
    )

    spectrum |> Locator.get_by_role(:button, name: "Stop loop") |> Locator.click!()
    assert sound(page)["song"] == :null
    "play/3" |> example.() |> Locator.scroll_into_view_if_needed!()
    "play/3" |> example.() |> Locator.get_by_role(:button, name: "Play loop") |> Locator.click!()
    Page.wait_for_function!(page, "() => window.AsobiPlayer._internals.sound().song?.time > 0")
    Locator.scroll_into_view_if_needed!(draw)
    Page.wait_for_function!(page, "() => window.AsobiPlayer._internals.sound().song === null")

    Page.set_viewport_size!(page, %{width: 390, height: 844})
    assert layout.() == %{"sideBySide" => false, "position" => "static"}
    assert_no_overflow(page)
    check_playground_links(page, url)
    page |> Page.locator(".floret-preview img") |> Locator.first() |> Locator.evaluate!("img => img.decode()")

    for request <- collected(requests) do
      assert request == url <> "doc" or String.starts_with?(request, url <> "doc/"), request
      refute String.ends_with?(request, ".wasm"), request
    end

    assert collected(errors) == []
  end

  defp check_effects(page, examples) do
    webgl = Page.evaluate!(page, "() => window.AsobiScreen.ok")

    for effect <- ~w(grain crt glitch chromatic pixelated feedback) do
      example = Locator.filter(examples, has_text: effect <> ":")
      Locator.scroll_into_view_if_needed!(example)
      canvas = Locator.locator(example, "canvas")
      Locator.wait_for!(canvas)

      if !webgl and effect != "grain" do
        assert example |> Locator.get_by_role(:status) |> Locator.text_content!() =~ "WebGL"
      else
        check_effect(page, effect, example, canvas)
      end
    end
  end

  # Check that a still with grain or CRT differs from plain Canvas.
  defp check_effect(_page, effect, _example, canvas) when effect in ["grain", "crt"] do
    before = Locator.evaluate!(canvas, "c => c.toDataURL()")

    plain =
      Locator.evaluate!(canvas, """
      c => {
        const reel = JSON.parse(c.parentElement.dataset.reel);
        const copy = c.cloneNode();
        window.AsobiPaint.prepare(window.AsobiCheck.reel(reel))
          .draw(copy.getContext("2d"), c.width, c.height, { t: 0 });
        return copy.toDataURL();
      }
      """)

    assert plain != before, effect
  end

  defp check_effect(page, effect, example, canvas) do
    before = Locator.evaluate!(canvas, "c => c.toDataURL()")

    case effect do
      "chromatic" ->
        Locator.press!(canvas, "ArrowRight")

      "pixelated" ->
        Locator.press!(canvas, "ArrowDown")

      _glitch_or_feedback ->
        example |> Locator.get_by_role(:button, name: "Play", exact: true) |> Locator.click!()
        handle = Locator.element_handle!(canvas)
        Page.wait_for_function!(page, "([el, data]) => el.toDataURL() !== data", [handle, before])
        example |> Locator.get_by_role(:button, name: "Pause") |> Locator.click!()
    end

    assert Locator.evaluate!(canvas, "c => c.toDataURL()") != before, effect
  end

  defp check_playground_links(page, url) do
    link =
      page
      |> Page.locator(~s|[id="show/2"] figure|)
      |> Locator.filter(has_text: "glitch:")
      |> Locator.get_by_role(:link, name: "Open in playground")

    editor = Page.expect_popup!(page, fn -> Locator.click!(link) end)
    Page.wait_for_selector!(editor, "#stage.loaded")
    index = doc_examples()
    selected = editor |> Page.url() |> query() |> Map.new() |> Map.fetch!("load")
    assert selected =~ ~r/^doc:/
    assert Page.url(editor) == url <> "playground?load=" <> selected
    assert Page.input_value!(editor, "#source") == index[selected]
    assert index[selected] =~ "glitch: amount"
    Page.select_option!(editor, "#examples", "fireflies")
    Page.wait_for_url!(editor, url <> "playground?load=example:fireflies")
    Page.close!(editor)

    # Verify every link against the exact source shown next to it, including
    # module documentation and multiple examples of the same function.
    for name <- ["Floret", "Floret.Picture", "Floret.Drawable"] do
      if name != "Floret", do: Page.goto!(page, url <> "doc/" <> name <> ".html")

      examples =
        page
        |> Page.locator(".floret-example")
        |> Locator.evaluate_all!("""
        figures => figures.map(el => ({
          href: el.querySelector('a.floret-open[target="_blank"][rel="noopener"]').href,
          code: el.querySelector("pre code.elixir").textContent.trim()
        }))
        """)

      assert examples != []

      for %{"href" => href, "code" => code} <- examples do
        assert without_query(href) == url <> "playground/index.html"
        assert [{"load", load}] = query(href)
        assert load =~ ~r/^doc:/
        source = if code =~ ~r/^import Floret$/m, do: code, else: "import Floret\n\n" <> code
        assert index[load] == source
      end
    end
  end

  defp check_keyboard(page, example) do
    canvas = &Locator.locator(example.(&1), "canvas")
    button = &Locator.get_by_role(example.(&1), :button, name: &2, exact: true)
    snapshot = &Locator.evaluate!(canvas.(&1), "el => el.toDataURL()")

    matches = fn id, before, same ->
      Page.wait_for_function!(
        page,
        """
        ({ id, before, same }) =>
          (document.getElementById(id).querySelector("canvas").toDataURL() === before) === same
        """,
        %{id: id, before: before, same: same}
      )
    end

    stars = "key/1"
    stars |> example.() |> Locator.scroll_into_view_if_needed!()
    still = snapshot.(stars)
    stars |> canvas.() |> Locator.click!()
    press(page, "s")
    matches.(stars, still, false)
    matches.(stars, still, true)
    stars |> button.("A") |> Locator.click!()
    matches.(stars, still, false)

    heart = "toggle/1"
    heart |> example.() |> Locator.scroll_into_view_if_needed!()

    heart_color = fn rgb ->
      Page.wait_for_function!(
        page,
        """
        rgb => {
          const canvas = document.querySelector('[id="toggle/1"] canvas');
          const { data } = canvas.getContext("2d").getImageData(canvas.width / 2, canvas.height / 2, 1, 1);
          return (data[0] << 16 | data[1] << 8 | data[2]) === rgb;
        }
        """,
        rgb
      )
    end

    toggle = button.(heart, "S")
    assert Locator.get_attribute!(toggle, "aria-pressed") == "false"
    Locator.click!(toggle)
    heart_color.(0xFFD700)
    assert Locator.get_attribute!(toggle, "aria-pressed") == "true"
    Locator.dispatch_event!(toggle, "keydown", %{key: "s", repeat: true})
    Locator.dispatch_event!(toggle, "keydown", %{key: "s", ctrlKey: true})
    search = Page.locator(page, "input.search-input")
    Locator.press!(search, "s")
    assert Locator.input_value!(search) == "s"
    Locator.press!(search, "Escape")
    assert Locator.get_attribute!(toggle, "aria-pressed") == "true"
    Locator.press!(toggle, "s")
    assert Locator.get_attribute!(toggle, "aria-pressed") == "false"
    heart_color.(0xDA70D6)

    fans = "when_pressed/3"
    fans |> example.() |> Locator.scroll_into_view_if_needed!()
    resting = snapshot.(fans)
    once = button.(fans, "Z")
    loop = button.(fans, "X")
    Locator.click!(once)
    matches.(fans, resting, false)
    Locator.press!(once, "x")
    fans |> example.() |> Locator.locator("[data-active]") |> Locator.wait_for!(state: :detached)
    assert Locator.get_attribute!(loop, "aria-pressed") == "true"
    matches.(fans, resting, false)
    Locator.click!(loop)
    matches.(fans, resting, true)
    Locator.press!(loop, "x")
    stars |> example.() |> Locator.scroll_into_view_if_needed!()
    Page.wait_for_function!(page, ~s|() => document.querySelector('[id="when_pressed/3"] [aria-pressed="false"]')|)
  end

  defp check_microphone(page, mic) do
    # Supply a real MediaStream from an oscillator. No microphone or speakers.
    Page.evaluate!(page, """
    () => {
      window.micCalls = 0;
      navigator.mediaDevices.getUserMedia = async () => {
        window.micCalls++;
        throw new DOMException("Blocked", "NotAllowedError");
      };
    }
    """)

    Locator.scroll_into_view_if_needed!(mic)
    start = Locator.get_by_role(mic, :button, name: "Use microphone")
    stop = Locator.get_by_role(mic, :button, name: "Stop microphone")
    mic |> Locator.locator("canvas") |> Locator.click!()
    assert Page.evaluate!(page, "() => window.micCalls") == 0
    Locator.click!(start)
    mic |> Locator.get_by_text(~r/Microphone blocked/) |> Locator.wait_for!()

    Page.evaluate!(page, """
    () => {
      const context = new AudioContext();
      const tone = context.createOscillator();
      tone.frequency.value = 130;
      tone.start();
      navigator.mediaDevices.getUserMedia = async () => {
        const output = context.createMediaStreamDestination();
        tone.connect(output);
        window.testTrack = output.stream.getAudioTracks()[0];
        return output.stream;
      };
      window.tone = tone;
    }
    """)

    expect_larger_flower = fn side ->
      Page.wait_for_function!(
        page,
        """
        side => {
          const canvas = document.querySelector('[id="mic/1"] canvas');
          const half = canvas.width / 2;
          const ink = x => {
            const { data } = canvas.getContext("2d").getImageData(x, 0, half, canvas.height);
            let pixels = 0;
            for (let i = 0; i < data.length; i += 4) if (data[i] > 40) pixels++;
            return pixels;
          };
          const left = ink(0), right = ink(half);
          return side === "left" ? left > 2 * right : right > 2 * left;
        }
        """,
        side
      )
    end

    Locator.click!(start)
    expect_larger_flower.("left")
    Page.evaluate!(page, "() => window.tone.frequency.value = 3500")
    expect_larger_flower.("right")
    Locator.click!(stop)
    assert Page.evaluate!(page, "() => window.testTrack.readyState") == "ended"

    # Grant a pending permission request only after the example is off screen.
    Page.evaluate!(page, """
    () => {
      const grant = navigator.mediaDevices.getUserMedia;
      navigator.mediaDevices.getUserMedia = () => new Promise(resolve => {
        window.grant = () => resolve(grant());
      });
    }
    """)

    Locator.click!(start)
    page |> Page.locator(~s|[id="draw/1"]|) |> Locator.scroll_into_view_if_needed!()
    Locator.wait_for!(start)
    Page.evaluate!(page, "() => window.grant()")
    Page.wait_for_function!(page, ~s|() => window.testTrack.readyState === "ended"|)
    Page.evaluate!(page, "() => window.tone.context.close()")
  end

  defp press(page, key), do: page |> Page.keyboard() |> Keyboard.press!(key)

  defp query(url), do: url |> URI.parse() |> Map.fetch!(:query) |> URI.query_decoder() |> Enum.to_list()
  defp without_query(url), do: url |> URI.parse() |> Map.merge(%{query: nil, fragment: nil}) |> URI.to_string()
end
