# <img src="assets/images/mark.svg" width="36" height="36" alt="" align="center"> Floret

**Creative coding in Elixir.** Floret is a drawing library and a browser playground. Turn a list into a picture, arrange shapes with a pipeline, and animate the result. You can download a still as SVG or share a loop as a standalone HTML file.

Floret takes its inspiration and its animation player from [Asobi](https://github.com/Hayato1031/asobi), Hayato1031’s creative coding library for Ruby. [Popcorn and LocalLiveView](https://github.com/software-mansion/popcorn) run the Elixir editor logic and your sketches in the browser. The whole playground ships as static files.

[![Floret running Phyllotaxis. Elixir arranges 400 glowing dots in a spiral.](docs/playground.png)](priv/examples/showcase/phyllotaxis.exs)

[Open Floret](https://floret.5px.ch/) · [Run locally](#run-locally) · [Browse examples](priv/examples) · [API reference](https://floret.5px.ch/doc/) · [Development and testing](docs/development.md) · [Credits](#credits)

## Run locally

Use Elixir 1.20.4 for Erlang/OTP 29, Git, Make and a C compiler. The exact versions are in [`.tool-versions`](.tool-versions). If you use mise, run `mise install` first. Linux file watching also needs `inotify-tools`.

```sh
mix local.hex --force
mix local.rebar --force
mix setup
mix docs
mix popcorn.dev
```

`mix setup` fetches dependencies, installs the standalone Tailwind CSS and esbuild compilers, and builds the [frontend](assets/). `mix docs` generates the reference linked from **API docs** in the navigation. That link opens in a new tab so your sketch stays open. Run `mix popcorn.dev` to build and serve the playground. For automatic CSS and JavaScript rebuilds, run `mix assets.build --watch` in a second terminal and refresh after edits.

Open [localhost:4000](http://localhost:4000) or the address Mix prints. The flower in the header is the first frame of the [opening sketch](docs/home.png). Eight overlapping hearts surround a gold circle. Drag the `8` in `repeat(8)` to grow more petals. Tap a number to increment it or use the arrow keys. Click `heart` to try a triangle, square or drop. Hover over a color dot to see its hex code. Select the pair of dots to cycle through gradients.

In **Draw a list**, drag a number, add another one, or shuffle the list. Switch between discs, hearts and bars to see three ways to draw the same values. **Edit in playground** opens either sketch with your changes. Copying the code includes the full palette and `import Floret`.

In **Plant a garden**, tap to plant a wildflower or focus the garden and press **Enter**. Move the pointer through the stems to make them sway. The garden keeps the newest twelve flowers. **See how they grow** opens the [five original flowers](priv/examples/basics/garden.exs) in the playground. Animations pause when you scroll past them and start paused if you prefer reduced motion.

In **Keep playing**, select [Folding lace](http://localhost:4000/?page=playground&example=lace), [Type rings](http://localhost:4000/?page=playground&example=type_rings) or [Neon tunnel](http://localhost:4000/?page=playground&example=tunnel) to run the sketch and edit its code. Use **Examples → Restore my sketch** to return to your draft. **Download example code** at the bottom of the page saves all 27 starting sketches as Elixir files, even while offline.

To add a numeric slider to your own sketch, try `petals = slider(:petals, 3..16, default: 6)` and use `repeat(value(petals))`. Moving the slider runs the last submitted code again. Exported files use the selected numbers. For a live motion that stays interactive in an HTML export, try `circle(20) |> pulse() |> by(slider(:size))` or `by(mouse(:x))`.

**Open playground** takes you to the [editor](http://localhost:4000/?page=playground). In the default spinning flower, change `count = 4 * 2` to `count = 12` and press **Run** or **⌘/Ctrl + Enter**. Select the Floret wordmark to return home. You can keep drawing offline once the page has loaded.

**Run only code you trust.** Sketches can call JavaScript in this page. A normal reload discards edits. **Reset runtime** reloads the page and restores the editor text without running it. Both actions need access to the static files.

## Draw with Elixir

Type `cir` and press **Tab** to insert `circle()`. After a pipe, type `sp` to find `spin`. The editor shows the selected function’s signature and documentation. Try `Enum.` to explore a standard library module.

| In the editor | Shortcut |
| --- | --- |
| Show function suggestions | Ctrl + Space |
| Choose a function | ↑ / ↓ and Tab or Enter |
| Show docs for a call | Hover over the name or press Ctrl + Shift + Space |
| Dismiss suggestions or docs | Esc |

`draw([1, 2, 3])` draws three discs with radii 1, 2 and 3. For a custom drawing, use `Enum.map/2` to choose a shape for each value, then arrange the pictures.

```elixir
import Floret

[1, 1, 2, 3, 5, 8, 13, 21]
|> Enum.map(&star(5, &1))
|> in_row(gap: 3)
|> colored([:gold, :coral])
|> spin(every: 4)
|> one_by_one()
```

Each star spins around its own center. Remove `one_by_one()` to rotate the entire row. Append `|> save("stars.html")` to get a downloadable animation, or `|> at(1.5) |> save("stars.svg")` to capture a single frame.

Pictures are immutable values. `repeat/2` returns a list, and layouts accept any enumerable. You can also pass a picture directly to `Enum.map/2` or `Enum.with_index/2` to transform its parts. Pipe the resulting list into `group()` to keep the parts in place or into a layout to rearrange them.

[Spiral galaxy](priv/examples/showcase/galaxy.exs) uses each star’s index to control how far it twists. [LED wall](priv/examples/showcase/led_wall.exs) uses a `for` comprehension to draw a grid. [Planetary orbits](priv/examples/showcase/orbits.exs) defines a `Planet` struct, implements [`Floret.Drawable`](lib/floret/drawable.ex) and draws a list of `%Planet{}` values in the same sketch.

### Try a sketch

Choose **Examples**, pick a sketch, then press **Run**. **Restore my sketch** brings back your previous draft.

The [Guide](http://localhost:4000/?page=guide) pairs copyable Elixir code with previews. Start by changing the [flower’s petal count](docs/guide.png). In [Drawing values](http://localhost:4000/?page=guide&topic=data), try drawing the same list as discs, labels and bars, then implement `Floret.Drawable` for a trio of glowing jellyfish that swim at different speeds. You can also compare [three layouts](http://localhost:4000/?page=guide&topic=layout) or turn [straight lines into curves](http://localhost:4000/?page=guide&topic=paths).

Try drawing [patterns with a comprehension](http://localhost:4000/?page=guide&topic=patterns), [mixing colored lights](http://localhost:4000/?page=guide&topic=masks) or [generating a landscape from noise](http://localhost:4000/?page=guide&topic=noise). The [motion chapter](http://localhost:4000/?page=guide&topic=motion) shows how to animate a traveling wave and trace a figure eight.

In [Interactive inputs](http://localhost:4000/?page=guide&topic=inputs), twist a pinwheel, move a pair of eyes, change the points and color of a star with one slider, and compare a key press with a toggle. Each chapter has a shareable URL. Return to **Playground** with your sketch and preview intact.

| Sketch | Try changing |
| --- | --- |
| [Phyllotaxis](priv/examples/showcase/phyllotaxis.exs) | Adjust `spacing` to spread out the seeds in the screenshot. |
| [Flower sliders](priv/examples/basics/controls.exs) | Adjust the petal count, color and rotation speed. Try using the same value twice in the code. |
| [Kaleidoscope](priv/examples/basics/slider.exs) | Hover over the preview and drag the slider to twist the pattern. |
| [Fireworks](priv/examples/basics/fireworks.exs) | Change the exponent in `t ** 0.35` to alter how quickly the sparks expand. |
| [Bubble sort](priv/examples/showcase/bubble_sort.exs) | Change the initial order of the bars and watch each swap. |

## API reference

Run `mix docs` to build the searchable [Floret API](http://127.0.0.1:4000/doc/) in `public/doc/`. Use that URL with `npm run preview -- 4000`. With `mix popcorn.dev`, open [the HTML entry point](http://127.0.0.1:4000/doc/index.html) or run `mix docs --open` to view the reference directly. The source of the reference is [Floret’s function documentation](lib/floret.ex).

Each visual example shows Elixir code beside the drawing it produces. Try [draw/1](http://127.0.0.1:4000/doc/Floret.html#draw/1), pause a [spinning windmill](http://127.0.0.1:4000/doc/Floret.html#spin/2), or [twist petals with a slider](http://127.0.0.1:4000/doc/Floret.html#slider/1). ExDoc evaluates the examples at build time. The reference runs without Popcorn.

Choose **Open in playground** to run the example in a new tab with `import Floret` included. Try the [screen effects in show/2](http://127.0.0.1:4000/doc/Floret.html#show/2). Drag the glitch slider over the TV test pattern, then open it in the playground and add `crt: 0.6` to see both effects together.

Move a [star with the pointer](http://127.0.0.1:4000/doc/Floret.html#mouse/1), tap the [drum pads and melody bars](http://127.0.0.1:4000/doc/Floret.html#sounding/2), or choose **Play loop** on the [spectrum](http://127.0.0.1:4000/doc/Floret.html#bands/2). The four-second sample ships with both the reference and the playground, so the same code works in either one.

Focus a keyboard preview and press the indicated keys, or tap the buttons below the picture. Try [pulsing three stars](http://127.0.0.1:4000/doc/Floret.html#key/1), [switching a heart’s size and color](http://127.0.0.1:4000/doc/Floret.html#toggle/1) and [spinning two windmills](http://127.0.0.1:4000/doc/Floret.html#when_pressed/3).

In the [microphone example](http://127.0.0.1:4000/doc/Floret.html#mic/1), choose **Use microphone** and hum to grow the turquoise flower. Say “sss” to grow the coral one. The preview analyzes sound locally and stops listening when you leave the example.

## Publish a static page

The [Pages workflow](.github/workflows/pages.yml) builds and publishes the playground and API reference together on each push to `main`. On GitHub Pages, the first visit to the playground reloads once to enable shared memory for Popcorn. See [static hosting](docs/development.md#static-hosting) for the domain setup.

To build and preview the same site locally, run

```sh
MIX_ENV=prod mix floret.build
mix docs --warnings-as-errors
npm run preview -- 4002
```

The first command builds the playground and minifies its assets. The second builds the reference in a separate Mix environment. The optional last command previews the [playground](http://127.0.0.1:4002/) and [API reference](http://127.0.0.1:4002/doc/) using Node 20+ with no npm dependencies. You can also use `python3 scripts/serve.py 4002`.

Publish **all of [`public/`](public/)**, including the generated `assets/`, `out/` and `doc/` directories. Serve `/doc/` from `doc/index.html` and redirect `/doc` to `/doc/` to preserve relative asset URLs. Use HTTPS or localhost and set the response headers in [`public/_headers`](public/_headers) where supported. Opening `index.html` via `file://` won't work. There is no Phoenix server, database or WebSocket to deploy. See the [deployment checks](docs/development.md#static-hosting) for MIME types, isolation and troubleshooting.

## Credits

Floret was created by Hannes Wüthrich. It builds on work by the following authors and communities.

- **[Hayato1031](https://github.com/Hayato1031)** created [Asobi](https://github.com/Hayato1031/asobi). Floret uses its Canvas player, scene validator and WebGL effects, adapts its color table, and translates its [showcase sketches](https://github.com/Hayato1031/asobi/tree/5e56244b51f1d242efc4e7007d73fcd65a5108d2/examples/showcase) into Elixir. [Asobi MIT license](assets/vendor/asobi/LICENSE)
- **[Software Mansion](https://github.com/software-mansion/popcorn) and contributors** built Popcorn and LocalLiveView. [Franciszek Kubis and Mateusz Front](https://github.com/software-mansion/popcorn/releases/tag/v0.2.0) developed the early Local LiveView implementation. [Apache 2.0 license](assets/vendor/POPCORN-LICENSE) · [LocalLiveView notice](assets/vendor/LOCAL_LIVE_VIEW-NOTICE)
- **Chris McCord and contributors** created [Phoenix](https://github.com/phoenixframework/phoenix) and [Phoenix LiveView](https://github.com/phoenixframework/phoenix_live_view). The playground uses their components, templates and browser client. Both projects are MIT licensed.
- **The [ExDoc contributors](https://github.com/elixir-lang/ex_doc)** built the documentation generator and its search interface.
- **Paweł Kuna and contributors** created [Tabler Icons](https://tabler.io/icons), used throughout the interface. [MIT license](assets/vendor/TABLER_ICONS-LICENSE)
- The **[Elixir](https://github.com/elixir-lang/elixir) and [Erlang/OTP](https://github.com/erlang/otp) communities** provide the language, compiler and BEAM runtime behind each sketch.

See [upstream sources and notices](docs/development.md#upstream-sources-and-notices) for pinned revisions, file origins and other dependencies.
