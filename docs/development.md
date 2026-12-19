# Developing Floret

Start with [local setup](../README.md#run-locally) and the [API reference](https://floret.5px.ch/doc/).

## Web application

The drawing API and evaluator live in [`lib/floret/`](../lib/floret). The browser UI lives in [`lib/floret_web/`](../lib/floret_web). [`FloretWeb`](../lib/floret_web.ex) defines the `:live_view` and `:html` entry points. LocalLiveView supplies the browser transport for the views. Components use Phoenix directly. Keep HEEx inline with `~H` in the view’s `render/1` or in the function component that owns the markup.

- [`AppLive`](../lib/floret_web/live/app_live.ex) is the main LocalLiveView mounted by [`index.html`](../public/index.html). Its `handle_params/3` callback uses [`FloretWeb.Router`](../lib/floret_web/router.ex) to select the page. Each page mounts on first visit and stays mounted so navigation preserves the draft, canvas and player.
- [`HomeLive`](../lib/floret_web/live/home_live.ex) renders the flower, list and garden. [`HomeLive.Sketch`](../lib/floret_web/live/home_live/sketch.ex) constructs the two editable pictures and their source from bounded choices. The [homepage hooks](../assets/js/hooks/home.js) send discrete number changes to LiveView, keep the flower’s rotation continuous and draw the [wildflowers](../priv/examples/basics/garden.exs). Each frame, the garden renders a row of flowers into one offscreen canvas. Clicking plants another copy of a flower from the row. Planting and wind run locally, with up to twelve flowers on screen.
- [`Gallery`](../lib/floret_web/gallery.ex) supplies the twelve animated previews on the homepage and looks up bundled sketches by ID.
- [`ExamplesLive`](../lib/floret_web/live/examples_live.ex) lists every bundled sketch in a grid. Its search and filter form sends `filter` via `phx-change`, and [`Examples.filter/4`](../lib/floret_web/playground/examples.ex) keeps the sketches that match every search term and every selected feature, at any selected level. The view hides the other cards instead of removing them, so thumbnails stay loaded. Each card links to the playground twice: the thumbnail fills the window with the preview, and the `</>` link after the title shows the editor.
- [`PlaygroundLive`](../lib/floret_web/live/playground_live.ex) coordinates two Phoenix function components, [`Editor`](../lib/floret_web/components/editor.ex) and [`Player`](../lib/floret_web/components/player.ex). It owns navigation and runs the actions returned by [`Session`](../lib/floret_web/playground/session.ex), a pure Elixir module that tracks evaluations and the last working [`Preview`](../lib/floret_web/playground/preview.ex).
- [`Layouts`](../lib/floret_web/components/layouts.ex) provides the shared header and navigation in `app/1` and the LocalLiveView mount points in `local_page/1`. [Core components](../lib/floret_web/components/core_components.ex) provide the icons and the sketch slider control.

The header and favicon use [`assets/images/mark.svg`](../assets/images/mark.svg), a still of the opening flower. To refresh the mark after changing the default sketch, run `File.write!("assets/images/mark.svg", Floret.to_svg(FloretWeb.HomeLive.Sketch.flower().scene))` in `iex -S mix`. Export the same mark to [`public/favicon.ico`](../public/favicon.ico) at 16, 32 and 64 pixels for browsers that request it during the ExDoc redirect.

The root opens the interactive homepage. Use `/playground` for the editor or `/playground?load=example:garden` to edit the wildflowers. Phoenix patch links keep the current worker alive while you move between the homepage and the editor. **Learn** and **API docs** open in a separate tab so the current sketch stays intact.

[`Document`](../lib/floret_web/playground/document.ex) resolves the optional `load` parameter to a bundled sketch or a homepage drawing. It never evaluates code from the URL.

| `load` value | Sketch |
| --- | --- |
| `example:paper_butterfly` | A bundled example by filename without the extension |
| `doc:<id>` | A bundled Learn or API snippet by content ID |
| `flower:1,72,42,8,12,4` | The homepage flower with its shape, size, distance, count, period and palette |
| `numbers:0,4,9,6,13,5,8` | The homepage list with a drawing mode followed by the numbers |

The example picker sends `select_example` via `phx-change`. The view replaces the current URL with `push_patch/2` and sends the source to the editor. Picking a file leaves the drawing alone until you press **Run**. The first edit sends a single `edited` event without the source and clears `load`. Returning from the homepage preserves edits unless you follow a new sketch link.

A thumbnail on the examples page adds `expand=1` to the example link. On entering the playground, the view pushes `player:expand`, which clicks the expand button. It then replaces the URL without the parameter, so a reload or an edit shows the editor again. `AppLive` adds the previous page to the route as `from`. Coming from the examples page, the preview opens as an overlay: the [player hook](../assets/js/hooks/player.js) sets `data-overlay`, and the toolbar shows **Edit code** and a close button instead of the expand button. Closing the overlay with the button or **Escape** calls `history.back()` to return to the grid. **Edit code** removes the attribute first and stays in the playground. Leaving the playground any other way pushes `player:collapse`, so the preview is never full screen on the next visit.

LocalLiveView writes history entries without state, so the `Navigation` hook in [`app.js`](../assets/js/app.js) saves the scroll position in the current entry with `history.replaceState()`. Back and Forward restore it, and a link to another page starts at the top. LocalLiveView stops `popstate` from reaching other listeners, so the hook reads the position when the page changes instead.

### Standalone LocalLiveView

LocalLiveView's [installation guide](https://local-live-view.hexdocs.pm/installation.html) starts with a Phoenix server and a separate `local/` project. Floret itself is the browser project. It uses [standalone navigation](https://local-live-view.hexdocs.pm/navigation.html), with one main LocalLiveView handling patches and passing assigns to its children. The [pinned revision](https://github.com/software-mansion/popcorn/tree/0e6a55d1fe38599f6769dc672cbf6a963450da81/local-live-view) uses Popcorn's BEAM runtime.

The static host serves files. Floret supplies the mount points that the Phoenix host would normally generate. When upgrading LocalLiveView, compare [the root HTML](../public/index.html) and [`Layouts.local_page/1`](../lib/floret_web/components/layouts.ex) with the dependency's `LocalLiveView.Component` markup and assign encoding. Check that [`app.js`](../assets/js/app.js) still creates the engine before connecting the LiveSocket. The [Pages test](../test/browser/pages_test.exs) exercises startup, patches and refreshes.

### Local development

Run `mix popcorn.dev` to build, serve and watch the app. Floret [aliases this command](../mix.exs) to [`mix floret.dev`](../lib/mix/tasks/floret.dev.ex). It runs `mix popcorn.cook` on startup and uses Popcorn's `file_system` dependency to watch the sources. On Linux, install `inotify-tools` for file watching. Refresh the browser after a rebuild. Run `mix docs` separately to regenerate Learn and the API reference.

Run [`mix floret.preview`](../lib/mix/tasks/floret.preview.ex) to serve an existing build without rebuilding it. Both tasks use Erlang/OTP's HTTP server on `127.0.0.1:4000` with directory indexes and Popcorn's isolation headers. Use `--port 4001` to choose a port or `--dir dist` to serve a staged build.

## Browser assets

Edit the sources in [`assets/`](../assets/). [Tailwind CSS and esbuild](../config/config.exs) compile [`css/app.css`](../assets/css/app.css) and [`js/app.js`](../assets/js/app.js) into `public/assets/app.css` and `public/assets/app.js`. [`public/index.html`](../public/index.html) loads both using relative URLs that end in the release version, such as `app.css?v=0.3.0`. GitHub Pages lets browsers cache files for ten minutes, so the version makes a new release load its own stylesheet and script. release-please updates the version with `mix.exs`. Both compilers run through Mix without Node.js.

| Source directory | Contents |
| --- | --- |
| [`css/app.css`](../assets/css/app.css) | Tailwind theme, source paths, base defaults, shared utilities and variants |
| [`audio/`](../assets/audio/) | The four-second groove and the 90-second Afterglow track for `play/3` |
| [`images/`](../assets/images/) | The flower mark embedded by `FloretWeb.Layouts` |
| [`js/hooks/`](../assets/js/hooks/) | LiveView hooks for the homepage, playground, examples and controls |
| [`js/editor/`](../assets/js/editor/) | Editor state, highlighting, completions and function help |
| [`js/player/`](../assets/js/player/) | Playground playback, animated previews, keyboard and microphone input |
| [`js/slider.js`](../assets/js/slider.js) and [`css/slider.css`](../assets/css/slider.css) | The sketch slider control shared by the playground and the reference |
| [`tailwind/tabler-icons.js`](../assets/tailwind/tabler-icons.js) | Tailwind plugin that embeds the Tabler icons used by the interface |
| [`vendor/`](../assets/vendor/) | asobi renderer sources, licenses and notices |

Keep layout and interaction styles on the elements in HEEx or JavaScript. Tailwind scans `lib/floret_web/`, `assets/js/` and `public/index.html`. Use complete class names so the compiler can find them. For runtime values, set a CSS variable and use it in a static utility.

The sketch slider is the one exception. The playground and the documentation previews show the same control, and the reference does not use Tailwind. [`slider_control/1`](../lib/floret_web/components/core_components.ex) renders it in HEEx and [`createSlider/3`](../assets/js/slider.js) builds the same markup for the reference. Both bundles import its plain CSS from [`slider.css`](../assets/css/slider.css). `syncSlider/1` sets `--fill` for the track and writes the value with as many decimals as the step. Change all three together.

The [Tailwind entry file](../assets/css/app.css) defines colors, fonts and breakpoints for classes such as `text-forest` and `tablet:grid-cols-3`. It also defines shared utilities such as `editor-layer`, which keeps the textarea and highlighted text aligned. The `thumb:` variant targets both WebKit and Firefox range controls. Floret uses Tailwind utilities for its base defaults and omits Preflight.

Use the [icon component](../lib/floret_web/components/core_components.ex) with a literal name such as `<.icon name="tabler-book" class="size-5" />`. Append `-filled` for filled variants such as `tabler-player-play-filled`. Icons inherit the text color. Give icon-only buttons an accessible label. Mix fetches [Tabler Icons](https://tabler.io/icons) at build time, and Tailwind embeds the selected SVG masks in `app.css` so they work offline.

The [Mix aliases](../mix.exs) follow Phoenix's asset workflow. `mix assets.setup` installs the pinned compilers if needed. `mix assets.build` compiles the project and bundles the frontend. `mix assets.deploy` minifies both bundles. For CSS and JavaScript work on an existing build, pair `mix floret.preview` with [`mix assets.build --watch`](../lib/mix/tasks/floret.assets.ex) to skip rebuilding the runtime.

[`mix floret.build`](../lib/mix/tasks/floret.build.ex) packages the Popcorn runtime, runs `assets.build` or (in production) `assets.deploy`, writes the editor index and copies third-party notices. `mix popcorn.dev` invokes this task through the `popcorn.cook` alias on startup and when sources change. Run the full build after changing the logo or asobi sources because Elixir also embeds those files.

To stage a build elsewhere, use `MIX_ENV=prod mix floret.build --out-dir dist/out`. Popcorn replaces `dist/out/`, both compilers write to `dist/assets/` and the build generates `dist/playground/index.html`, `dist/examples/index.html` and the example thumbnails in `dist/examples/`. Copy `public/index.html`, `public/favicon.ico`, `public/isolation.js` and `public/_headers` into `dist/` before serving it.

## From a sketch to a canvas

1. [`app.js`](../assets/js/app.js) starts the browser client and a Popcorn worker. LocalLiveView routes events to the BEAM in the worker. On mount, the [editor hook](../assets/js/hooks/editor.js) sends `editor:ready`. PlaygroundLive runs the trusted starting document automatically unless the browser recovered a draft. The [editor](../assets/js/editor/index.js) keeps the text, selection, undo history and completions local as you type.
2. **Run** submits the editor text once. [`Floret.Evaluator`](../lib/floret/evaluator.ex) serializes runs and starts a supervised task with fresh bindings for each sketch. [`Floret.Script.compile/2`](../lib/floret/script.ex) parses the entire source, evaluates the top-level `defmodule`, `defprotocol` and `defimpl` forms in order, then compiles every other top-level expression into one function. Struct literals expand using the new definitions, and calling the function is about ten times faster than interpreting the sketch. Sketches that use `binding/0`, `__ENV__`, `use` or nested definitions run through `Floret.Script.eval/2` instead. It splits the top level after each definition and carries variables, imports and aliases between blocks with `Code.eval_quoted_with_env/3`. If compilation fails, the evaluator also falls back to `eval/2`, which reports the error at its line in `sketch.exs`. Modules can persist until the VM restarts.
3. [`Floret`](../lib/floret.ex) exposes the drawing functions. [`Floret.Drawable`](../lib/floret/drawable.ex) converts data into [pictures](../lib/floret/picture.ex) with cached bounds. [Layouts](../lib/floret/layout.ex), [styles](../lib/floret/style.ex) and [motions](../lib/floret/motion.ex) compose those pictures. [`Floret.Scene`](../lib/floret/scene.ex) adds framing, background, sound and effects.
4. [`Floret.Asobi`](../lib/floret/asobi.ex) computes shape counts and timing as it compiles the scene to an asobi Canvas v1 reel. The reel shares tables of shapes, colors, styles and frames. PlaygroundLive sends it and any export bytes once in a `player:render` event and keeps both out of socket assigns.
5. The [player hook](../assets/js/hooks/player.js) asks the [player](../assets/js/player/index.js) to validate the reel with asobi and start playback. It replies with `player:rendered` or `player:error`. Each evaluation and reply carries a request ID so the session can ignore late results. The new source, controls and download replace the previous preview only when the player accepts the drawing.
6. Named motions run in the player. For custom animations, Elixir samples the callback during evaluation. Transform-only frames can share a single picture. Playback needs no further calls to the VM. Navigating away stops audio and keeps the canvas mounted.

A sketch is a function of its sliders. `slider/3` returns a plain number. [`Floret.Slider`](../lib/floret/slider.ex) records each named slider in the evaluation task and returns the value from the browser if it lies on the declared grid, otherwise the default. Outside the playground there is no task state, so the default applies. Live inputs such as `mouse/1` produce immutable `Floret.Input` values for `by/2` and screen effects. The renderer receives only those signals and never sees a slider.

The Player component renders the [HEEx controls](../lib/floret_web/components/core_components.ex). With a mouse, they float over the bottom of the drawing and fade in with the toolbar and footer while the pointer is over the preview or a control has keyboard focus. Touch screens show them below the drawing. The [slider hook](../assets/js/hooks/sliders.js) sends a snapshot of their values at most once per animation frame. The preview keeps the same revision across slider adjustments. The session ignores stale revisions, retains only the latest pending snapshot and reruns the source behind the visible drawing. A rerun calls the function compiled by the last **Run** of that source. The evaluator keeps the three most recent compilations and compiles again on a miss, for example after several failed runs. This keeps sliders usable after a failed run and leaves unsaved edits alone.

`simulate/4` returns a [`Floret.Simulation`](../lib/floret/simulation.ex) instead of a picture. The evaluator draws the starting state like any drawing. Once the player shows it, PlaygroundLive starts a [runner](../lib/floret/simulation/runner.ex) process that steps, draws and compiles one reel per frame and sends it as a `player:frame` event. The player acknowledges each frame with `sim:ack`, which also carries the pointer, clicks and keys gathered since the previous acknowledgement. One frame is in flight at a time, and the runner computes the next one while the browser draws. The runner lives in its own process so that PlaygroundLive can kill a frame that takes longer than one second and stay responsive. That limit starts after the frame interval, so a slow frame rate never trips it. The runner watches PlaygroundLive and stops when it exits. **Run** stops the runner. Leaving the playground pauses it: PlaygroundLive holds the next acknowledgement until the playground shows again. When the player cannot show a frame, it sends `sim:error` and the simulation ends with that message. The runner calls the step and view inside `Floret.Slider.collect/2` with the slider values of the run, because they live in the process dictionary of the process that evaluated the sketch. A slider rerun whose starting state is unchanged swaps the new step, view and slider values into the running process, and the player keeps the current frame. Each frame also carries the time the runner spent on the step, view and reel. The [player](../assets/js/player/live.js) averages it over the last second and shows it next to the measured frame rate in `#sim-stats`. A simulation with a song attaches it to every frame, and asobi keeps a song with the same id running across updates. asobi measures a song only while the picture follows it, so [`Floret.Simulation`](../lib/floret/simulation.ex) adds a nearly transparent part driven by `music()`. The player then reads the levels and beat count from `AsobiPlayer._internals.sound()` and sends them with each acknowledgement. Check that interface when updating asobi. Outside the playground, and inside other pictures, a simulation is pre-rendered into sampled frames with the same fixed time step and seed.

In the browser VM a frame costs roughly 2 ms plus 8 µs per shape, mostly in `view` and the reel compiler. Plain shapes run at 30 fps up to about 3,500 shapes and at 60 fps up to about 1,800, measured before pipelining in desktop Chrome. Screen effects such as glow cost more on the main thread than on the BEAM. A sketch that falls back to `Floret.Script.eval/2` runs about 100 times slower.

The LED wall shares one sampled opacity curve across 2,040 dots. The compiler puts each sample in the fill color of a single shape, so the player can draw it directly. Groups and shapes with strokes still use a layer to fade overlapping pixels together.

Kinetic Poster uses `fade/2` on individual characters. For a plain glyph with a solid fill, the compiler interpolates between two opacities of the same ink. This keeps the timing of each letter and avoids copying a canvas per letter. Text runs and color emoji keep their original compositing.

[`Floret.Export`](../lib/floret/export.ex) prepares a portable file in memory. HTML includes the drawing, asobi inputs, player scripts and their license. [SVG](../lib/floret/svg.ex) renders a still. The player creates the download URL and releases it when the drawing changes or the component unmounts.

## Learn and API documentation

`mix docs --warnings-as-errors` builds Learn and the API reference in `public/doc/`. The [Mix configuration](../mix.exs) selects the `docs` environment so the Popcorn development and production builds omit ExDoc and its dependencies. Use `mix docs --output dist/doc` when staging the playground in `dist/`. The docs use relative URLs and can also be served on their own. The [preview server](../lib/mix/tasks/floret.preview.ex) handles both `/doc` and `/doc/`.

Edit the five [Learn chapters](learn/) as Markdown. [`DocExamples.guides/0`](../lib/floret_web/playground/doc_examples.ex) sets the reading order for [ExDoc extras](https://hexdocs.pm/ex_doc/ExDoc.html#module-extras). Use one level-one heading for the title and level-two headings for the sidebar. ExDoc supplies previous and next links. Reference a function with a qualified name such as `Floret.in_fan/2`. Use the same `floret` fences as the API docs, including `import Floret` so readers can copy each sketch by itself. After editing a chapter, run `mix floret.build` and `mix docs --warnings-as-errors` to refresh both the playground links and the chapter.

Document a function in [`Floret`](../lib/floret.ex) with a short opening paragraph for editor help, followed by any options and examples. Add `@doc group: "Shapes"` or another group declared on the module. To show a preview with **Open in playground**, put a `floret` fence on its own line inside `@doc` or `@moduledoc` in one of the public API modules.

````elixir
@doc group: "Shapes"
@doc """
Draw a petal extending upward from the origin.

```floret
# A fan of coral petals
petal(30, 10)
|> repeat(5)
|> in_fan(over: 160)
|> colored(:coral)
```
"""
````

The [Markdown adapter](markdown.exs) extends [ExDoc’s Markdown processor](https://ex-doc.hexdocs.pm/ExDoc.Markdown.html). Each `floret` block runs as trusted Elixir on the build machine with fresh bindings and `import Floret`. Its last expression must produce a picture, a list of pictures, a scene or a prepared export. A leading comment describes the picture for screen readers. A broken example fails the build. Only build documentation from trusted sources. Use an ordinary `elixir` fence for file writes, external media or examples returning other values. Those blocks are highlighted without evaluation.

When you run `mix floret.build`, [`DocExamples`](../lib/floret_web/playground/doc_examples.ex) reads the same fences from the Learn Markdown files and compiled modules. It generates `priv/doc_examples.json` before Popcorn packages the app. The link opens the playground in a new tab. `PlaygroundLive` uses the full `doc:<id>` key to read the snippet from the bundled index. Rebuild and publish the playground and reference together after editing examples so the IDs match.

Every visual example includes an SVG still. For motion, grain and screen effects, the adapter embeds a precomputed scene that the [docs bundle](../assets/js/docs.js) plays with asobi. Browsers without WebGL show the original picture with a notice. The lightweight previews support `by(mouse(...))` and keyboard input. For still pictures with one slider of at most 24 steps, the adapter generates a still for each step and shows the shared slider control. Larger ranges, several sliders and moving pictures use the default values without a control. Prefer small discrete ranges such as `-90..90//15` in examples so they stay interactive. The browser never evaluates Elixir on the documentation pages.

ExDoc swaps the main content when you follow chapter or module links. The docs bundle listens for `exdoc:loaded` to dispose of old players and observe the new previews. Check navigation between pages as well as direct URLs.

Keyboard previews generate one button per key in the compiled scene. Learn and the reference share [keyboard handling](../assets/js/player/keyboard.js). Shortcuts work while the picture or a key button has focus. The player uses a fraction for `key/1` and `toggle/1`, and elapsed seconds for `when_pressed/3`. Triggered loops stop off screen.

Click, hover and music examples use the playground’s asobi player. The short loop in `play("assets/groove.mp3")` ships inside the JavaScript bundle. The playground preloads [Afterglow](../assets/audio/afterglow.mp3) separately when you first open the editor. Once the download finishes, `play("assets/afterglow.mp3")` works offline in that tab. The homepage alone never fetches it.

[Afterglow](../priv/examples/advanced/afterglow.exs) pairs 48 bars of original synthesized music at 128 BPM with a 64-band spectrum. The Lobes and Echoes sliders rerun the sketch. The player keeps the track running while the new paths and feedback strength replace the old ones. **Stop music** and **Stop mic** release the audio. Returning home or running another sketch does the same. The reference loads its sample when you choose **Play loop** and stops it when you scroll away or hide the tab.

The [microphone preview](../assets/js/player/microphone.js) requests access only after **Use microphone**. It owns the stream so it can release the tracks immediately on stop, scroll or tab change. It uses the pinned player's `_internals.analysis` for the same frequency response as the playground. Check that interface when updating asobi. The browser test feeds the preview synthetic tones without using a physical microphone.

## Editor completions

The build task calls [`FloretWeb.Playground.FunctionIndex`](../lib/floret_web/playground/function_index.ex) on the host. It reads signatures and the first paragraph of each function’s documentation using `Code.fetch_docs/1` and writes `public/out/functions.js`. Add an `@doc` to each new public Floret function. Update the module list in the index to cover another library.

[Completion matching](../assets/js/editor/completions.js) and the [suggestion panel](../assets/js/editor/assist.js) run locally in the browser. The editor masks comments and strings, ranks functions after a pipe, and finds the innermost open call for signature help. It does not evaluate code while you type. The index covers Floret and selected standard library modules. It cannot discover variables or functions defined inside a sketch.

## Add an example

1. Add a complete sketch to `basics`, `patterns`, `interactive` or `advanced` under [`priv/examples/`](../priv/examples/). Begin with `import Floret` and end with a picture, scene or export. The `home` directory holds the separate garden walkthrough.
2. Register its filename stem and display title in [`FloretWeb.Playground.Examples`](../lib/floret_web/playground/examples.ex), with a difficulty `level` from 1 to 3 and the `features` it shows: `:animation`, `:interactive`, `:sliders`, `:sound` and `:simulation`. A test checks the sliders, sound and simulation tags against the functions the sketch calls. Set `still` to the second its thumbnail should show if the sketch starts out empty. Keep IDs unique across sections. The first entry is the startup sketch and runs automatically, so keep it small and self-contained.
3. Run `mix format` and the checks below. Include attribution for any adapted artwork.

Mix tracks each example as an external resource and embeds its source as text. For the homepage, `Gallery` evaluates the garden and the twelve featured sketches at compile time. Each featured sketch returns a widescreen scene (16∶9). The homepage plays the animation without a soundtrack. The example ZIP includes all 40 sketches, the three homepage demos and the asobi license. The motion hook schedules frames only for previews visible on screen. The example selector and gallery work offline after startup. The examples page shows a still of each sketch from `examples/<id>.svg`. `mix floret.build` evaluates every sketch on the host and writes these files, letterboxed to 16∶9, so the Popcorn bundle stays small. The browser fetches them lazily as the cards scroll into view. The search uses the comment at the top of each sketch and the Floret functions it calls. [`config/config.exs`](../config/config.exs) excludes the original files from the runtime package to avoid a second copy.

## Build and test

Run `mix format` to apply Styler to the application and tests. Phoenix's HTML formatter handles HEEx templates. The playground sketches use [Elixir's standard formatter](../priv/examples/.formatter.exs) so shape constructors keep their arguments, as in `droplet(86) |> colored(:violet)`. Start data pipelines with the input, as in `corners |> path(closed: true) |> colored(:gold)`. The Learn browser test runs each Markdown example in the playground.

Run these checks from the repository root after `mix setup`.

```sh
mix lint
mix test --warnings-as-errors
MIX_ENV=prod mix floret.build
mix docs --warnings-as-errors
```

`mix lint` audits the Hex packages, rejects unused lock entries, checks formatting, compiles with warnings as errors and runs Dialyzer against the typespecs. Dialyzer keeps its PLTs in `_build/plts`. The first run builds them in under a minute, later runs reuse them.

The browser tests drive Chrome with [PhoenixTest.Playwright](https://hexdocs.pm/phoenix_test_playwright). They are excluded from `mix test` because they need a build. Install the Playwright driver once, then run them against `public/`.

```sh
MIX_ENV=test mix playwright.install --no-browsers
mix test --only browser:playground
mix test --only browser:docs
```

`browser:playground` needs `mix floret.build`. `browser:docs` also needs `mix docs`. Run `mix test --only browser` for both. A failed test leaves an error context with an accessibility snapshot in `test-results/`. Add `@tag Playwright.Test.use(trace: :on)` to record a trace.

The [CI workflow](../.github/workflows/ci.yaml) runs all of these checks on every pull request and push to `main`. The [deploy workflow](../.github/workflows/deploy.yml) runs the Pages and Learn tests again before publishing.

The [playground test](../test/browser/playground_test.exs) checks the default flower against a reference reel, the editor, the homepage, canvas pixels and each example offline. It also checks keyboard shortcuts, error recovery, resets, custom protocols, downloads and the absence of WebSocket connections. The [Learn test](../test/browser/learn_test.exs) follows all five chapters, exercises the controls and runs the examples offline. The [documentation test](../test/browser/docs_test.exs) checks the deployed URL, highlighted examples, SVGs, offline animation, screen effects, sliders, pointer and keyboard input, synthesized sounds, track playback and mobile layout. It opens a sketch in the playground and checks each example link against the source in the latest playground build.

[`FloretWeb.BrowserCase`](../test/support/browser_case.ex) gives each test PhoenixTest's `conn` and the Playwright `page` and `context` of the same session. Use PhoenixTest for navigation and plain interactions, and Playwright for canvas pixels, audio, events and timing. A [test server](../test/support/static_server.ex) simulates different hosting paths and isolation headers. Set `CHROME_BIN` to use a different Chromium executable.

The `phoenix` and `playwright` agent skills in [`.claude/skills/`](../.claude/skills/) bundle the usage rules of Phoenix, PhoenixTest.Playwright and Playwright. Run `mix usage_rules.sync` after updating those dependencies. It runs in the test environment, where the browser test dependencies live, and reads the [`usage_rules` configuration](../mix.exs).

See [Browser assets](#browser-assets) for the JavaScript and CSS watcher. `public/assets/`, `public/out/`, `public/playground/` and `public/doc/` are generated and ignored by Git.

### Build choices

- [`mix.exs`](../mix.exs) defaults to `MIX_TARGET=wasm`. LocalLiveView selects its browser dispatcher at compile time. If a watcher was started with the host target, restart it with the default target.
- Popcorn packages every compiled application in the current Mix environment, including dependencies with `runtime: false`. Use `MIX_ENV=prod` when publishing to keep development tools such as Styler out of the download.
- The JavaScript bundle includes the Phoenix and LocalLiveView clients from Mix dependencies and the asobi renderer. The Popcorn client and function index stay in `out/` alongside the worker. Third-party licenses and notices go into `out/licenses/`.
- Tree shaking is disabled so sketches can call modules that aren't referenced by the playground. Protocol consolidation is disabled so sketches can define new `Floret.Drawable` implementations. To run [Orrery](../priv/examples/advanced/orrery.exs) locally in `iex -S mix`, use `File.read!("priv/examples/advanced/orrery.exs") |> Floret.Script.eval()`. This gives `%Planet{}` the same compilation order as in the editor. A single `Code.eval_string/3` call would try to expand the literal before `Planet` exists.

## Releases

[release-please](../.github/workflows/release-please.yml) keeps a release pull request open on `main`. It collects the [Conventional Commits](https://www.conventionalcommits.org/) since the last release into `CHANGELOG.md` and bumps the version in `mix.exs` and [the manifest](../.release-please-manifest.json). Merging the pull request tags `vX.Y.Z` and publishes a GitHub release, which starts the deploy workflow. release-please authenticates with the `RELEASE_PLEASE_TOKEN` secret, a fine-grained personal access token for this repository with read and write access to **Contents** and **Pull requests**. With the default `GITHUB_TOKEN`, the release pull request wouldn't run CI and the release wouldn't start the deploy. The masthead shows the version from `mix.exs` and links to its release notes.

## Static hosting

The [deploy workflow](../.github/workflows/deploy.yml) runs for each published release. It builds the release tag, checks the production build in Chrome and deploys `public/` to GitHub Pages. To redeploy or roll back, run it from the Actions tab on a tag or branch, for example `gh workflow run deploy.yml --ref v0.2.0`. Allow the `v*` tags next to `main` under **Settings → Environments → github-pages → Deployment branches and tags**. Select **GitHub Actions** as the publishing source in **Settings → Pages**. Set the custom domain to `floret.5px.ch` there, point the `floret` DNS CNAME at `hwuethrich.github.io`, then enable **Enforce HTTPS** once GitHub issues the certificate. Custom workflows use the Pages setting for the domain.

Serve the contents of `public/` together, including `assets/`, `out/`, `playground/`, `examples/` and `doc/`. Use a static host that serves `index.html` for directories. The build generates `playground/index.html` and `examples/index.html` from the homepage so direct visits to `/playground` and `/examples` work without server rewrites. The browser removes the trailing slash before LiveView starts. All links are relative to support hosting under a project path.

Use HTTPS or a loopback address. Configure `.wasm` as `application/wasm` and `.mjs` as JavaScript. Where possible, serve the response headers in [`_headers`](../public/_headers) to enable shared memory immediately.

```http
Cross-Origin-Opener-Policy: same-origin
Cross-Origin-Embedder-Policy: require-corp
```

On GitHub Pages the app registers [`isolation.js`](../public/isolation.js) next to the HTML entry point and reloads once. This service worker adds the headers to the app document and its workers. It leaves the reference and asset requests alone and stores no files. Browsers that block service workers need a host with the headers. [The Pages test](../test/browser/pages_test.exs) covers first and subsequent visits at a project subpath without headers.

If startup stalls, check that `window.crossOriginIsolated` is true and `SharedArrayBuffer` is available. In the network inspector, verify the worker, `assets/app.js`, `out/index.mjs` and `out/otp/manifest.json` load with the correct content types. A host that serves `index.html` for missing assets can mask a broken upload.

**Treat the playground as an evaluator for trusted code.** Popcorn can call JavaScript in the page. Keep it on an isolated origin without authentication cookies or secrets. Popcorn 1.0.2 uses dynamic JavaScript evaluation, so a restrictive script CSP may need `'unsafe-eval'` on that origin. Floret sends editor text to the local worker. Sketches can make their own requests.

- Errors keep the last successful drawing. A five-second timeout stops the evaluation task. Processes started by a sketch can outlive it.
- **Reset runtime** temporarily stores the editor and draft in the tab’s session storage, reloads the page, then restores and clears the saved copy. Restored code waits for **Run**. If storage is disabled, copy your changes before reloading.
- Built-in examples work offline after startup. Reloads, resets and new external assets still require access to their source.
- For a future Tauri app, verify isolation, shared memory and worker loading in each target webview. Keep privileged native commands inaccessible to sketches.

## Upstream sources and notices

Floret builds on the work of the Elixir and Erlang/OTP communities. Franciszek Kubis and Mateusz Front [developed the early Local LiveView implementation](https://github.com/software-mansion/popcorn/releases/tag/v0.2.0). Chris McCord and the Phoenix contributors created Phoenix and Phoenix LiveView. The ExDoc contributors built the documentation generator and search interface. Paweł Kuna and the Tabler contributors created the icons.

| Source | What Floret uses |
| --- | --- |
| [asobi at `5e56244`](https://github.com/Hayato1031/asobi/tree/5e56244b51f1d242efc4e7007d73fcd65a5108d2/lib/asobi/web) | The renderer lives in [`assets/vendor/asobi/`](../assets/vendor/asobi). Floret adds `onAudioStart` and `stopAudio()` to `player.js` and resolves song URLs on the first tap for offline playback. In `paint.js`, simple trails use direct alpha compositing. A few changes keep blurred and layered sketches fast where the canvas draws on the CPU, as in Firefox: a gradient on a single filled shape is drawn straight onto the canvas, clipped to the gradient's area, instead of through an offscreen layer; a wide blur draws its contents at a smaller scale, blurs them by about 4 pixels and scales the result back up; and a look that only adds alpha or a blend around another look passes both down instead of drawing its own layer. In `screen.js`, feedback only restarts when the view or background changes, so trails carry on when a slider reruns the sketch. Retain these changes and the [MIT notice](../assets/vendor/asobi/LICENSE) when updating asobi. |
| [asobi colors](https://github.com/Hayato1031/asobi/blob/5e56244b51f1d242efc4e7007d73fcd65a5108d2/lib/asobi/color.rb) and [showcase](https://github.com/Hayato1031/asobi/tree/5e56244b51f1d242efc4e7007d73fcd65a5108d2/examples/showcase) | The [CSS names](../lib/floret/css_colors.txt) derive from the Ruby color table. [Fireworks](../priv/examples/advanced/fireworks.exs) adapts `hanabi.rb`. The [Sunflower](../priv/examples/patterns/sunflower.exs) and [Orrery](../priv/examples/advanced/orrery.exs) sketches build on asobi’s phyllotaxis and planetary orbit examples. |
| [Popcorn](https://github.com/software-mansion/popcorn) and [LocalLiveView at `0e6a55d`](https://github.com/software-mansion/popcorn/tree/0e6a55d1fe38599f6769dc672cbf6a963450da81/local-live-view) | Popcorn 1.0.2 and a compatible LocalLiveView Git revision are pinned in [`mix.lock`](../mix.lock). See the [Apache license](../assets/vendor/POPCORN-LICENSE) and [LocalLiveView notice](../assets/vendor/LOCAL_LIVE_VIEW-NOTICE). |
| [Phoenix](https://github.com/phoenixframework/phoenix) and [Phoenix LiveView](https://github.com/phoenixframework/phoenix_live_view) | The build includes their MIT notices in `out/licenses/phoenix-LICENSE.md` and `out/licenses/phoenix_live_view-LICENSE.md`. |
| [ExDoc](https://github.com/elixir-lang/ex_doc) | The documentation site uses ExDoc’s HTML, syntax highlighting and search. See the [Apache 2.0 license](https://github.com/elixir-lang/ex_doc/blob/main/LICENSE). |
| [Tailwind CSS](https://github.com/tailwindlabs/tailwindcss/tree/v4.3.3) | The generated stylesheet includes Tailwind utilities. See the [MIT license](../assets/vendor/TAILWINDCSS-LICENSE) from Tailwind Labs. |
| [Tabler Icons at `c703485`](https://github.com/tabler/tabler-icons/tree/c703485ba549bed90bbaae32d87b74f794f97f9f) | Icons by Paweł Kuna. The [MIT license](../assets/vendor/TABLER_ICONS-LICENSE) ships in `out/licenses/`. |
| Erlang Brotli bindings | [License and credits for Jihyun Yu and Łukasz Niemier](../assets/vendor/BROTLI-LICENSE). |
| Elixir standard library and Erlang `:math` | [Documentation sources and notices](../assets/vendor/FUNCTION_DOCS-NOTICE) for signatures and summaries in the editor index. |
