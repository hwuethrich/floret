# Live `simulate` prototype: findings

Measured on 2026-12-18 in headless Chrome on an Apple Silicon Mac, with the
static build served by `mix floret.preview --port 4100`. Shapes are gold dots
unless noted. Numbers are medians over 5 s with the pointer moving.

## What the prototype does

```elixir
flies
|> simulate(step, view, live: true, fps: 30)
|> show(size: {320, 200})
```

- `Floret.simulate/4` returns a `Floret.Live` value. The evaluator draws the
  first state through the normal render path.
- When the player confirms that frame, `PlaygroundLive` starts `Floret.Sim`, a
  GenServer that steps, draws and compiles one reel per tick.
- Frames reach the player through LiveView (`player:frame`). The player
  acknowledges each frame with `sim:ack`, which also carries the input since the
  previous frame: `mouse`, held `keys`, new `pressed` keys and `clicks`, all in
  drawing units. Only one frame is in flight at a time, so a slow frame lowers
  the frame rate instead of queuing reels.
- Ticks run on an absolute schedule. A relative `send_after` lost about 10% of
  the frame rate to timer overshoot.
- An exception shows `sketch.exs:LINE — message` and stops the loop. A frame
  that takes longer than 1 s is killed by a watchdog in the LiveView.
- A new Run, a slider change or leaving the page stops the simulation.
- `transport: :direct` sends frames through `Popcorn.JS.run` instead, and
  `memory: :hibernate | :task` changes how frames are built. Both are
  diagnostics and can be removed.

## Speed

| Shapes | Target | Achieved | BEAM (step + view + compile) | Transport round trip | asobi update / paint | Payload |
| --- | --- | --- | --- | --- | --- | --- |
| 40 | 60 | 59.7 | 1.1 ms | 2.1 ms | 0.1 / 0.1 ms | 3 KB |
| 1,000 | 30 | 30.1 | 6.0 ms | 5.0 ms | 0.05 / 0.1 ms | 58 KB |
| 1,000 | 60 | 60.1 | 4.5 ms | 4.0 ms | 0.04 / 0.1 ms | 58 KB |
| 3,000 | 30 | 30.1 | 13.1 ms | 10.8 ms | 0.1 / 0.2 ms | 175 KB |
| 10,000 | 30 | 11.6 | 47 ms | 38.6 ms | 0.3 / 0.6 ms | 581 KB |
| 500 glowing petals | 30 | 28 | 6.7 ms | 9.1 ms | 0.3 / **32 ms** | 58 KB |

- **Cost model:** roughly 2 ms + 8 µs per shape per frame. That allows about
  3,500–4,000 simple shapes at 30 fps and about 1,800 at 60 fps.
- **Where BEAM time goes:** `view` (building `Picture`s) is about 70% of it,
  then compiling the reel (about 25%). The sketch's own `step` is small.
- **WASM vs native:** the same per-frame work is about 6× faster on native
  Erlang (`run_native.exs`). It's about 100× slower when a sketch falls back from
  `Script.compile` to `eval`, so live sketches must stay compilable.
- **Transport:** the cost is serialisation, not LiveView. The direct
  `Popcorn.JS.run` path plus `JSON.encode!` costs the same in total (3,000
  shapes: 2.9 + 7.9 ms vs 10.8 ms through LiveView). Keep the LiveView path.
- **Main thread:** the page stayed at 60 rAF/s with no long tasks for plain
  shapes at every size. Effects change that: 500 glowing petals take 32 ms to
  paint, and the page drops to 10 rAF/s. That limit applies equally to
  ordinary animations.
- **Pipelining:** today a frame's BEAM work and its transport happen in
  sequence. Building frame N+1 while frame N is in flight would raise the
  ceiling towards the larger of the two, roughly 2×.
- **Input latency (estimate, not measured):** about one to two frame intervals
  plus BEAM time and transport. That's roughly 40–70 ms at 30 fps and 20–35 ms
  at 60 fps. Input waits for the next acknowledgement, then for the next tick.

## Memory: a Popcorn leak, now fixed in Floret

**Popcorn 1.0.2's BEAM leaked freed process heaps.** This also happened without
`simulate`: running one heavy sketch six times in a row crashed the playground.

- **Symptom:** Chrome's memory grew until the 2 GB WASM limit (256 MB on
  mobile). Then `eheap_alloc: Cannot allocate … (of type "heap")` killed the
  VM. `:erlang.memory(:total)` stayed at 25–40 MB the whole time.
- **Growth rate:** about 34 MB/s at 1,000 shapes per frame and 115 MB/s at
  3,000.
- **Cause:** reported in
  [software-mansion/popcorn#959](https://github.com/software-mansion/popcorn/issues/959).
  ERTS takes large carriers from `mmap` and shrinks or trims them with partial
  `munmap` calls. Emscripten only unmaps whole mappings, so the call fails, the
  whole carrier is lost and ERTS no longer counts it.
- **Upstream fix:**
  [PR #933](https://github.com/software-mansion/popcorn/pull/933), merged
  2026-11-19, adds the emulator flags `-Mummc 0 -Musac true`. Every allocator
  then takes its carriers from `malloc`. No release includes it yet: 1.0.2 is
  the newest on hex.

**Floret's fix:** `assets/js/popcorn.js` wraps Popcorn's `Popcorn` class and
adds the same flags. It keeps Popcorn's default scheduler flags, which any
`emulatorArgs` would otherwise replace. `config/config.exs` points esbuild's
`@swmansion/popcorn` alias at the wrapper, so LocalLiveView's
`new Popcorn(...)` picks it up unchanged. Once a Popcorn release includes
PR #933, delete the wrapper and restore the alias.

Results with the fix:

| Check | Before | After |
| --- | --- | --- |
| `mseg_alloc` calls after boot | 53 | 0 |
| Heavy sketch run repeatedly (`rerun.mjs churn.exs`) | crash on run 6, 2.4 GB | 12 runs, 450–530 MB |
| 3,000 shapes live for 40 s | +115 MB/s, crash at ~18 s | flat at 466–475 MB, 1,180 frames |
| 10,000 shapes live for 40 s | crash after 60–200 frames | flat at 479–488 MB, 760 frames |
| Speed at 3,000 shapes, 30 fps | 30.1 fps, BEAM 13.1 ms | 29.9 fps, BEAM 13.1–13.6 ms |

The unit tests and all four browser suites pass with the fix.

The earlier workaround, `-MHsbct 16384 -MHlmbcs 65536`, only moved heaps under
16 MB away from the leaking path. It's no longer needed. Note that
`emulatorArgs` go straight to `beam`, so they use the `-M…` form rather than
`erl`'s `+M…`.

## Limitations

- **Export:** `save/2` can't export a live simulation, because an HTML file has
  no BEAM. A baked version (precomputed frames) could cover export.
- **Sliders:** moving a slider reruns the sketch and resets the simulation's
  state.
- **One at a time:** one simulation per playground. Docs and Learn previews
  don't run live sketches.
- **Fixed view:** the view is fixed by the first frame unless `show/2` sets
  `size:` or `view:`.
- **Keys:** key names are raw `KeyboardEvent.key` values (`" "`, `"ArrowLeft"`).
  The stage takes focus when clicked.
- **Not measured:** mobile speed, Firefox and Safari.

## Recommendation

1. Ship the Popcorn allocator fix (`assets/js/popcorn.js`) on its own, because
   it also fixes crashes in today's playground. Remove it after upgrading to a
   Popcorn release that includes PR #933.
2. With the leak fixed, live `simulate` is viable for sketches up to a few
   thousand simple shapes at 30 fps on a desktop. Keep the LiveView transport
   and the one-frame-in-flight design.
3. Before shipping, add pipelining, a frame budget hint in the preview (the
   prototype's fps badge) and a baked fallback for export.

## Reproducing

```sh
mix floret.build && mix floret.preview --port 4100 &
mix run prototype/live/run_native.exs                    # native per-frame costs
node prototype/live/run_sketch.mjs prototype/live/bench_sketch.exs bench  # the same in WASM
node prototype/live/bench_live.mjs '[[1000,30],[3000,30,"dot","direct"]]'  # end to end
prototype/live/rss.sh &  node prototype/live/none.mjs 3000 none 20      # memory growth
node prototype/live/rerun.mjs prototype/live/churn.exs 8                 # leak without simulate
node prototype/live/behaviour.mjs                                        # errors, limit, input
```

Run `rss.sh` in the background and stop it afterwards. It prints the largest
resident size among the Chrome processes Playwright launched. `try_flags.sh`
patches the built `app.js` with emulator flags for one run. Rebuild afterwards
to undo the patch.
