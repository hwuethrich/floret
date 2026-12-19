<h1 align="center">
  <img src="assets/images/mark.svg" width="72" height="72" alt=""><br>
  Floret
</h1>

<p align="center">Draw and animate with Elixir in your browser.</p>

<p align="center">
  <a href="https://floret.5px.ch/">Home</a> ·
  <a href="https://floret.5px.ch/playground"><strong>Playground</strong></a> ·
  <a href="https://floret.5px.ch/doc/your-first-flower.html">Learn</a> ·
  <a href="https://floret.5px.ch/doc/">API reference</a>
</p>

[![The Floret editor beside a golden spiral of 320 seeds. Open the Sunflower sketch.](docs/playground.png)](https://floret.5px.ch/playground?load=example:sunflower)

Floret is a drawing library and playground for Elixir. [Popcorn](https://github.com/software-mansion/popcorn) runs Elixir and Phoenix LiveView in your browser using WebAssembly. The whole site ships as static files, and you can keep drawing offline once it loads.

## Spin a flower

Paste this into the [playground](https://floret.5px.ch/playground) and press **Run** or **⌘/Ctrl + Enter**.

```elixir
import Floret

petal(32, 14)
|> repeat(8)
|> in_fan()
|> colored([:coral, :gold])
|> spin(every: 8)
```

`repeat(8)` returns a list of eight petals. `in_fan()` arranges them around a common center, and `spin(every: 8)` turns the flower once every eight seconds. Change the period to `every: 2` to speed it up, or append `|> save("flower.html")` to download the animation.

## Explore the 40 sketches

Browse them on the [examples page](https://floret.5px.ch/examples). Search by name or by a function such as `orbit`, and filter by feature (animation, interactive, sliders, sound, simulation) and difficulty. Click a thumbnail to play the sketch full screen, or the `</>` icon after its title to open its code in the playground. In the playground, the filename dropdown above the editor lists the same sketches. Choose **Restore my sketch** to return to your edits.

- **Getting started** — Combine two rotations in [Comet tails](https://floret.5px.ch/playground?load=example:comet_tails).
- **Generative art** — Change the frequency in [Chladni plates](https://floret.5px.ch/playground?load=example:chladni_plates) to rearrange thousands of grains.
- **Play with it** — Tap a bead in [Glass harp](https://floret.5px.ch/playground?load=example:glass_harp), then sweep across the strings.
- **Going further** — Tap [Afterglow](https://floret.5px.ch/playground?load=example:afterglow) to start the [original track](assets/audio/afterglow.mp3). Change the ribbon pattern and light trails as the music plays. Then steer the black hole in [Event horizon](https://floret.5px.ch/playground?load=example:event_horizon) or turn the [Lit cube](https://floret.5px.ch/playground?load=example:lit_cube) with the pointer.

**Run only code you trust.** Sketches can call JavaScript in the page. Save your work before reloading.

## Run locally

Install the [pinned versions of Elixir and Erlang](.tool-versions), Git, Make and a C compiler. On Linux, install `inotify-tools` for automatic rebuilds.

```sh
mix local.hex --force
mix local.rebar --force
mix setup
mix docs
mix popcorn.dev
```

Open the [homepage](http://127.0.0.1:4000/) or [playground](http://127.0.0.1:4000/playground). Refresh the browser after a rebuild. The [browser tests](docs/development.md#build-and-test) also need Chrome. See the [development guide](docs/development.md#static-hosting) for static deployment.

## Credits

Hannes Wüthrich created Floret as an Elixir take on [asobi](https://github.com/Hayato1031/asobi), Hayato1031’s creative coding library for Ruby. Floret uses asobi’s Canvas player, scene validator and WebGL effects. Its color palette and several sketches, including [Fireworks](priv/examples/advanced/fireworks.exs), are adapted from asobi.

Thanks to [Software Mansion](https://github.com/software-mansion/popcorn) and the Popcorn and LocalLiveView contributors for bringing the BEAM to the browser. See [upstream projects and licenses](docs/development.md#upstream-sources-and-notices) for the full credits.

## License

Floret is released under the [MIT License](LICENSE). Bundled third-party code keeps its own license. See [upstream sources and notices](docs/development.md#upstream-sources-and-notices).
