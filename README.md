# Pipette

An Elixir playground that runs in the browser. Popcorn 1.0.2 evaluates the editor text in a WebAssembly worker. The result is a Canvas v1 reel, which Asobi validates and animates locally. Once the runtime is ready, you can disconnect and keep editing and running sketches.

## Run locally

Use Elixir 1.20.4 compiled for OTP 29 and Erlang/OTP 29.1.3 (pinned in `.tool-versions`), a C compiler and Make. Install `inotify-tools` for file watching on Linux. With mise, run `mise install` first.

```sh
mix local.hex --force
mix local.rebar --force
mix deps.get
mix popcorn.dev
```

Open [localhost:4000](http://localhost:4000) or the URL printed by Mix. Initial setup downloads dependencies. The default flower runs once. Try changing `count` to `Enum.sum([5, 7])` and the last line to `|> spin(every: 2)`, then press **Run** or **⌘/Ctrl + Enter**. Examples load into the editor and wait for Run.

The drawing API in `lib/sketch.ex` currently supports one translated ellipse, repeated in a fan of 2–256 copies, a palette of six-digit hex colors and optional clockwise spin. The view and spin bounds are fixed. The guide in the app covers the functions. Each evaluation starts with fresh bindings. Edits are in memory only.

## Static deployment

After installing dependencies, build and preview with Python 3.9+ on [127.0.0.1:4000](http://127.0.0.1:4000). Stop the dev server first or pass another port to the script.

```sh
mix popcorn.cook --out-dir public/out
python3 scripts/serve.py
```

Publish the contents of **public/** together, including `out/otp`. The build replaces `public/out/`. Assets use relative paths. Use HTTPS or localhost, serve `.wasm` as `application/wasm` and `.mjs` as JavaScript, and send these response headers. A host that reads `_headers` can use the included file.

```http
Cross-Origin-Opener-Policy: same-origin
Cross-Origin-Embedder-Policy: require-corp
```

Opening the HTML over `file://` won't work. If startup fails, check `crossOriginIsolated`, `SharedArrayBuffer`, worker requests and MIME types in the console. If a script CSP is set, Popcorn 1.0.2 needs `'unsafe-eval'`. Confine this to the playground.

**Run only your own trusted code.** Popcorn can call page JavaScript. Keep credentials and secrets out of the origin, config and bundle. A shared runner would need isolation and a separate security review. Pipette sends no editor text to a server. A sketch itself can make requests.

Errors keep the last good drawing. A five-second timeout stops waiting while the VM can keep working. **Reset runtime** terminates the worker and reloads its assets, preserving the editor and waiting for Run. Reloads and resets require access to the static files. No service worker or persistence is included.

For a future Tauri shell, the drawing API and `Sketch.Asobi` have no browser dependencies. Test worker loading, isolation and shared memory in each target webview before packaging. Keep native privileges inaccessible to sketches.

## Verify

```sh
mix format --check-formatted
mix test
mix popcorn.cook --out-dir public/out
npm ci
npm test
```

The last two commands are only for browser tests. They need Node 20+, Python 3.9+ and installed Chrome (or set `CHROME_BIN` to a Chromium executable). The test uses a temporary loopback server, compares both VM-produced reels to `test/flower.mjs` through the real checker, inspects animated pixels, disables networking and exercises errors, keyboard shortcuts and recovery.

## Vendor sources

The unmodified `check.js`, `paint.js` and `player.js` in `public/vendor/asobi/` come from [Hayato1031/asobi at 5e56244b51f1d242efc4e7007d73fcd65a5108d2](https://github.com/Hayato1031/asobi/tree/5e56244b51f1d242efc4e7007d73fcd65a5108d2/lib/asobi/web) under the [MIT license](public/vendor/asobi/LICENSE). Popcorn is pinned in `mix.lock`. Tree-shaking is disabled because `Code.eval_string/3` needs the compiler and dynamically called modules.
