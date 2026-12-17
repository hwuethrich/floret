import assert from "node:assert/strict";
import { preview } from "./preview.mjs";
import { test } from "node:test";
import { chromium } from "playwright-core";
import { flower } from "./flower.mjs";
import { checkEditor } from "./editor.mjs";
import { checkHome } from "./home.mjs";

// BEAM and V8 can differ in the last bits of sin/cos.
function compare(actual, expected) {
  if (typeof expected === "number") {
    assert.equal(typeof actual, "number");
    assert.ok(Math.abs(actual - expected) < 1e-12, `${actual} ≠ ${expected}`);
  } else if (expected && typeof expected === "object") {
    assert.equal(Array.isArray(actual), Array.isArray(expected));
    assert.deepEqual(Object.keys(actual).sort(), Object.keys(expected).sort());
    for (const key of Object.keys(expected)) compare(actual[key], expected[key]);
  } else {
    assert.equal(actual, expected);
  }
}

async function hasColors(page, colors) {
  await page.waitForFunction(expected => {
    const canvas = document.querySelector("#stage canvas");
    const { width, height } = canvas;
    const { data } = canvas.getContext("2d").getImageData(0, 0, width, height);
    const missing = new Set(expected);
    for (let i = 0; i < data.length; i += 16) {
      missing.delete(data[i] * 65536 + data[i + 1] * 256 + data[i + 2]);
      if (!missing.size) return true;
    }
  }, colors);
}

async function animates(page) {
  await page.evaluate(() => {
    window.frame = document.querySelector("#stage canvas").toDataURL();
  });
  await page.waitForFunction(() => document.querySelector("#stage canvas").toDataURL() !== window.frame);
}

async function checkPreviewBars(page) {
  const bars = opacity => page.waitForFunction(expected =>
    ["preview-toolbar", "preview-footer"].every(id =>
      getComputedStyle(document.getElementById(id)).opacity === expected
    ), opacity);

  const stage = page.locator("#stage");
  const bounds = await stage.boundingBox();
  await page.mouse.move(0, 0);
  await bars("0");
  await stage.hover();
  await bars("1");
  assert.deepEqual(await stage.boundingBox(), bounds);
  await page.mouse.move(0, 0);
  await bars("0");
  await page.locator("#reset").press("Tab");
  assert.equal(await page.evaluate(() => document.activeElement.id), "expand");
  await bars("1");
  await page.keyboard.press("Shift+Tab");
  await bars("0");
}

async function checkSinging(page) {
  // Feed a generated tone to the real analyser without using the device mic.
  await page.evaluate(() => {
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
  });
  await page.locator("#stage canvas").first().click();
  await page.waitForFunction(() => AsobiPlayer._internals.sound().mic.volume > 0);
  await page.getByRole("button", { name: "Stop mic", exact: true }).click();
  await page.waitForFunction(() => window.track.readyState === "ended");
  await page.evaluate(() => window.tone.context.close());
}

// Count copies on the stage and its offscreen layers during one real frame.
// This catches per-dot or per-letter compositing independently of frame rate.
async function canvasCopies(page) {
  return page.evaluate(() => {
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
  });
}

test("Floret static build", { timeout: 90000 }, async t => {
  const { server, url } = await preview();
  t.after(() => server.close());
  const browser = await chromium.launch(process.env.CHROME_BIN
    ? { executablePath: process.env.CHROME_BIN }
    : { channel: "chrome" });
  t.after(() => browser.close());
  const context = await browser.newContext();
  const page = await context.newPage();
  page.setDefaultTimeout(12000);
  const errors = [];
  const requests = [];
  const sockets = [];
  page.on("websocket", socket => sockets.push(socket.url()));
  page.on("pageerror", error => errors.push(error.message));
  context.on("response", response => {
    if (response.status() >= 400) errors.push(response.status() + " " + response.url());
  });
  context.on("request", request => {
    if (!request.url().startsWith("blob:")) requests.push([request.method(), request.url()]);
  });
  // Observe the actual form submissions and LiveView pushes, including after
  // a reset. Neither the evaluator nor the renderer is mocked.
  await page.addInitScript(() => {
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
  });
  const source = page.getByRole("textbox", { name: "Elixir code" });
  const picker = page.getByRole("combobox", { name: "Examples" });
  const filename = () => picker.evaluate(select => select.selectedOptions[0].label);
  const run = page.locator("#run");
  const reset = page.locator("#reset");
  const wait = () => page.locator('#editor:not(.phx-submit-loading) #status:not([data-state="busy"])').waitFor();
  const checkReady = async () => {
    await wait();
    assert.equal(await page.locator("#error").textContent(), "");
    assert.equal(await page.locator("#status").textContent(), "Ready");
  };

  await page.goto(url + "playground");
  await page.waitForSelector('#stage.loaded');
  await checkReady();
  assert.equal(await page.locator("[data-pop-main]").getAttribute("data-pop-view"), "FloretWeb.AppLive");
  assert.equal(await page.locator("#editor-view-host").getAttribute("data-pop-view"), "FloretWeb.PlaygroundLive");
  assert.equal(await page.locator("#editor").getAttribute("phx-submit"), "run");
  assert.equal(await page.locator("#editor").getAttribute("phx-hook"), "Editor");
  assert.equal(await page.locator("#preview").getAttribute("phx-hook"), "Player");
  assert.equal(await page.locator("#playground").getAttribute("phx-hook"), null);
  assert.equal(await page.evaluate(() => window.submissions), 0);
  assert.equal(await page.evaluate(() => window.renders), 1);
  assert.match(await source.inputValue(), /heart\(72\)/);
  assert.equal(await filename(), "hello_floret.exs");
  assert.equal(await page.locator("#editor #examples").count(), 1);
  assert.equal(await picker.getAttribute("phx-change"), "select_example");
  assert.equal(await picker.locator("[data-source]").count(), 0);
  assert.equal(await page.locator("#masthead #examples").count(), 0);
  await checkPreviewBars(page);
  if (await picker.evaluate(el => getComputedStyle(el).appearance === "base-select")) {
    await picker.click();
    const option = picker.locator('option[value="sunflower"]');
    await option.waitFor();
    await page.keyboard.press("Escape");
    assert.equal(await filename(), "hello_floret.exs");
  }
  // Keep the independent reference reel separate from the changing catalogue.
  const original = `import Floret
count = 4 * 2
ellipse(12, 38)
|> move(0, -45)
|> repeat(count)
|> in_fan()
|> colored(["#ff5c7d", "#44d5ff"])
|> spin(every: 8)`;
  const variant = original.replace("4 * 2", "Enum.sum([5, 7])").replace("every: 8", "every: 2");
  await hasColors(page, [0xffd700, 0xfff8eb]);
  await animates(page);
  assert.equal(await page.locator("#details").innerText(), "9 shapes · 12s loop");
  assert.ok(requests.every(([method, path]) => method === "GET" && path.startsWith(url)));
  // The source tree is absent from a deployment. Only runtime modules live outside the bundles.
  const bundles = requests
    .map(([, path]) => path.slice(url.length))
    .filter(path => !path.startsWith("out/") && /\.(css|js)$/.test(path));
  assert.deepEqual(bundles.sort(), ["assets/app.css", "assets/app.js"]);
  requests.length = 0;

  // The player must animate without asking the local VM for every frame.
  await page.evaluate(async () => {
    window.canvas = document.querySelector("#stage canvas");
    window.calls = 0;
    const { Popcorn } = await import("./out/index.mjs");
    const call = Popcorn.prototype.tryCall;
    Popcorn.prototype.tryCall = function (...args) {
      window.calls++;
      return call.apply(this, args);
    };
  });

  await context.setOffline(true);
  await source.fill(original);
  await checkEditor(page);
  for (const [code, expected, shortcut] of [
    [original, flower(), "Control+Enter"],
    [variant, flower(12, 2), "Meta+Enter"]
  ]) {
    await source.fill(code);
    await source.press(shortcut);
    await checkReady();
    const [actual, checked, reference] = await page.evaluate(fixture => [
      window.reel, AsobiCheck.reel(window.reel), AsobiCheck.reel(fixture)
    ], expected);
    compare(actual, expected);
    compare(checked, reference);
  }

  const edited = variant.replace("#ff5c7d", "#aabb11").replace("#44d5ff", "#1554bb");
  await source.fill(edited);
  await run.click();
  await checkReady();
  assert.equal(await page.locator("#details").innerText(), "12 shapes · 2s loop");
  await hasColors(page, [0xaabb11, 0x1554bb]);
  const beforeFrame = await page.evaluate(() => window.calls);
  assert.ok(beforeFrame >= 3);
  await animates(page);
  assert.equal(await page.evaluate(() => window.calls), beforeFrame);

  for (const [code, message] of [
    ["import Floret\ncount =", /sketch.exs:2/],
    [edited.replace("#aabb11", "#xxx"), /six-digit hex/],
    ["42", /Expected a Floret drawing/],
    ['raise "<em>oops</em>"', /<em>oops<\/em>/]
  ]) {
    await source.fill(code);
    await run.click();
    await wait();
    assert.match(await page.locator("#error").textContent(), message);
    assert.equal(await page.locator("#error *").count(), 0);
    assert.equal(await source.inputValue(), code);
    await hasColors(page, [0xaabb11, 0x1554bb]);
    await animates(page);
  }

  await source.fill(original.split("|> spin")[0]);
  await run.click();
  await checkReady();
  await hasColors(page, [0xff5c7d, 0x44d5ff]);
  assert.equal(await page.locator("#details").innerText(), "8 shapes · Still");
  assert.deepEqual(requests, []);
  await context.setOffline(false);

  const delayed = "Process.sleep(6500)\n" + original;
  await source.fill(delayed);
  await run.click();
  await page.waitForSelector('#status[data-state="busy"]');
  assert.ok(await run.isDisabled());
  await source.press("Control+Enter");
  await wait();
  assert.match(await page.locator("#error").textContent(), /Timed out/);
  assert.equal(await page.evaluate(() => window.submissions), 9);
  assert.deepEqual(requests, []);
  assert.ok(await page.evaluate(() => window.canvas === document.querySelector("#stage canvas")));

  // A timeout stops the task, so another run works even before a reset.
  await source.fill(edited);
  await run.click();
  await checkReady();
  await hasColors(page, [0xaabb11, 0x1554bb]);
  await source.fill(delayed);
  await Promise.all([page.waitForEvent("load"), reset.click()]);
  await checkReady();
  assert.equal(await source.inputValue(), delayed);
  assert.equal(await page.evaluate(() => window.submissions), 0);
  assert.equal(await page.evaluate(() => window.renders), 0);

  // Also reset with a request in flight. Restoring code must never execute it.
  await run.click();
  await page.waitForSelector('#status[data-state="busy"]');
  await Promise.all([page.waitForEvent("load"), reset.click()]);
  await checkReady();
  assert.equal(await source.inputValue(), delayed);
  assert.equal(await page.evaluate(() => window.submissions), 0);
  assert.equal(await page.evaluate(() => window.renders), 0);
  await source.fill(edited);
  await run.click();
  await checkReady();
  await hasColors(page, [0xaabb11, 0x1554bb]);
  assert.equal(await page.locator("#stage .asobi-root").count(), 1);

  await page.setViewportSize({ width: 390, height: 844 });
  assert.ok(await page.evaluate(() => document.body.scrollWidth <= innerWidth));
  assert.ok(await page.locator("#expand .tabler-maximize").isVisible());
  await page.click("#expand");
  await page.waitForSelector(".preview.expanded");
  assert.ok(await page.locator("#expand .tabler-minimize").isVisible());
  assert.ok(await page.locator("#expand .tabler-maximize").isHidden());
  await page.keyboard.press("Escape");
  await context.setOffline(true);
  requests.length = 0;
  assert.equal(await filename(), "sketch.exs");
  const groups = picker.locator("optgroup");
  assert.deepEqual(await groups.evaluateAll(groups => groups.map(group => group.label)),
    ["Getting started", "Generative art", "Play with it", "Going further"]);
  const examples = await groups.locator("option").evaluateAll(options => options.map(o => o.value));
  assert.equal(new Set(examples).size, 26);
  await picker.selectOption("cellular_automata");
  await page.waitForURL(url + "playground?load=example:cellular_automata");
  assert.match(await source.inputValue(), /Stream.iterate/);
  assert.equal(await filename(), "cellular_automata.exs");
  for (const width of [320, 390, 801, 1001]) {
    await page.setViewportSize({ width, height: 844 });
    assert.ok(await picker.evaluate(select => {
      const run = document.querySelector("#run").getBoundingClientRect();
      return select.getBoundingClientRect().right < run.left && run.right <= innerWidth
        && document.body.scrollWidth <= innerWidth;
    }));
  }
  await picker.selectOption("boing");
  await page.waitForURL(url + "playground?load=example:boing");
  assert.equal(await page.evaluate(() => window.submissions), 1);
  await run.click();
  await checkReady();
  await hasColors(page, [0xffd700, 0xff7f50]);
  assert.equal(await filename(), "boing.exs");
  // Native select type-ahead keeps focus in the picker.
  await picker.press("f");
  await page.waitForURL(url + "playground?load=example:fireflies");
  assert.equal(await filename(), "fireflies.exs");
  assert.ok(await picker.evaluate(select => select === document.activeElement));
  await picker.selectOption({ label: "Restore my sketch" });
  await page.waitForURL(url + "playground");
  assert.equal(await filename(), "sketch.exs");
  assert.equal(await source.inputValue(), edited);
  await page.setViewportSize({ width: 1280, height: 800 });
  assert.ok(requests.every(([method, path]) => method === "GET" && path.startsWith(url)));
  requests.length = 0;
  await context.setOffline(true);
  const animations = ["hello_floret", "inchworm", "boing", "fireflies", "comet_tails", "sunflower",
    "paper_butterfly", "kaleidoscope", "orrery", "fireworks", "disco_garden", "afterglow", "event_horizon"];
  for (const id of examples) {
    await picker.selectOption(id);
    await page.waitForURL(url + "playground?load=example:" + id);
    assert.equal(await filename(), id + ".exs");
    await run.click();
    await wait();
    assert.equal(await page.locator("#error").textContent(), "", id + ": " + await page.locator("#error").textContent());
    if (animations.includes(id)) await animates(page);
    if (id === "fireworks") {
      assert.equal(await page.evaluate(() => window.reel.frames.length), 1);
    }
    if (["comet_tails", "sunflower", "chladni_plates", "cellular_automata", "paper_butterfly",
      "fireworks", "afterglow", "event_horizon", "lit_cube"].includes(id)) {
      const copies = await canvasCopies(page);
      assert.ok(copies < 20, `${id} used ${copies} canvas copies in one frame`);
    }
    if (id === "truchet_tiles") assert.equal(await page.getAttribute("#download", "download"), "tiles.svg");
    if (id === "chladni_plates") {
      const count = await page.textContent("#details");
      assert.ok(await page.locator("#sketch-controls").evaluate(el => el.scrollHeight <= el.clientHeight));
      await page.getByRole("slider", { name: "Mode" }).press("Home");
      await page.waitForFunction(before => document.querySelector("#details").textContent !== before, count);
      await checkReady();
    }
    if (id === "kaleidoscope") assert.equal(await page.locator("#preview input[type=range]").count(), 3);
    if (id === "whos_there") {
      const canvas = page.locator("#stage canvas").first();
      await canvas.hover({ position: { x: 30, y: 30 } });
      const left = await canvas.evaluate(c => c.toDataURL());
      await canvas.hover({ position: { x: 200, y: 60 } });
      await page.waitForFunction(before => document.querySelector("#stage canvas").toDataURL() !== before, left);
    }
    if (id === "lit_cube") {
      // The pointer picks a precomputed view: across turns the cube, down
      // lowers the eye. Views a quarter turn apart look the same, so avoid
      // positions 25 frames apart.
      const canvas = page.locator("#stage canvas").first();
      const { width, height } = await canvas.boundingBox();
      await canvas.hover({ position: { x: width * 0.3, y: height * 0.3 } });
      const before = await canvas.evaluate(c => c.toDataURL());
      await canvas.hover({ position: { x: width * 0.6, y: height * 0.3 } });
      await page.waitForFunction(seen => document.querySelector("#stage canvas").toDataURL() !== seen, before);
      const turned = await canvas.evaluate(c => c.toDataURL());
      await canvas.hover({ position: { x: width * 0.6, y: height * 0.6 } });
      await page.waitForFunction(seen => document.querySelector("#stage canvas").toDataURL() !== seen, turned);
    }
    if (id === "lights_out") {
      const canvas = page.locator("#stage canvas").first();
      const { width, height } = await canvas.boundingBox();
      const scale = Math.min(width / 240, height / 174);
      // Middle window on the top floor of the tallest building.
      await canvas.click({ position: { x: width / 2 - 28 * scale, y: height / 2 - 11 * scale } });
      await animates(page);
      await page.keyboard.press("l");
      await hasColors(page, [0xffe78b]);
    }
    if (id === "pocket_drums") {
      const canvas = page.locator("#stage canvas").first();
      const { width, height } = await canvas.boundingBox();
      await canvas.click({ position: { x: width * 0.15, y: height * 0.45 } });
      await page.keyboard.press("s");
      assert.deepEqual(await page.evaluate(() => AsobiPlayer._internals.sound().played.map(p => p.sound)),
        ["kick", "snare"]);
    }
    if (id === "sing_to_me") await checkSinging(page);
    if (id === "glass_harp") {
      const canvas = page.locator("#stage canvas").first();
      const { width, height } = await canvas.boundingBox();
      const scale = Math.min(width / 242.2, height / 198);
      // Tap the lowest bead and brush across the next string.
      await canvas.click({ position: { x: width / 2 - 101 * scale, y: height / 2 - 73 * scale } });
      await page.waitForFunction(() => AsobiPlayer._internals.sound().played.at(-1)?.note === 60);
      await canvas.hover({ position: { x: width / 2 - 81 * scale, y: height / 2 } });
      await page.waitForFunction(() => AsobiPlayer._internals.sound().played.at(-1)?.note === 62);
    }
    if (id === "disco_garden" || id === "afterglow") {
      assert.equal(await page.evaluate(() => AsobiPlayer._internals.sound().song.playing), false);
      await page.locator("#stage canvas").first().click();
      await page.waitForFunction(() => window.AsobiPlayer._internals.sound().song?.time > 0);
      await page.waitForFunction(() => AsobiPlayer._internals.sound().music.volume > 0);
      if (id === "afterglow") {
        assert.equal(await page.evaluate(() => window.reel.song.src), "assets/afterglow.mp3");
        assert.equal(await page.evaluate(() => window.reel.values.bands), 64);
        // Both sliders rerun the sketch. The track keeps playing.
        const echoes = page.getByRole("slider", { name: "Echoes" });
        await echoes.press("End");
        await page.waitForFunction(() => window.reel.screen.feedback === 1);
        await checkReady();
        const before = await page.evaluate(() => {
          window.previousReel = window.reel;
          return AsobiPlayer._internals.sound().song.time;
        });
        await page.getByRole("slider", { name: "Lobes" }).press("End");
        await page.waitForFunction(() => window.previousReel !== window.reel);
        assert.ok(await page.evaluate(() => AsobiPlayer._internals.sound().song.time) > before);
        assert.equal(await echoes.inputValue(), "1");
        assert.equal(await page.evaluate(() => window.reel.screen.feedback), 1);
        assert.equal(await page.locator("#stage .asobi-knobs input").count(), 0);
      }
      await page.getByRole("button", { name: "Stop music", exact: true }).click();
      assert.equal(await page.evaluate(() => AsobiPlayer._internals.sound().song.playing), false);
    }
  }
  assert.equal(await page.locator("#preview-footer #swatches").count(), 0);
  assert.deepEqual(requests, []);
  async function sketch(code) {
    await source.fill("import Floret\n\n" + code);
    await run.click();
    await checkReady();
    return page.evaluate(() => window.reel);
  }

  const reading = `
    defmodule Reading do
      defstruct [:level]
    end
    defimpl Floret.Drawable, for: Reading do
      def draw(%Reading{level: level}), do: Floret.square(level)
    end
    draw(%Reading{level: 12})
  `;
  assert.deepEqual((await sketch(reading)).shapes, [["rect", -6, -6, 12, 12]]);
  const editedReading = reading.replaceAll("level", "size").replace("12", "16");
  assert.deepEqual((await sketch(editedReading)).shapes, [["rect", -8, -8, 16, 16]]);

  await sketch(`
    [circle(), square(), triangle(), polygon(), star(), heart(), petal(),
     ring(), line(), wave(), arc(), text(:ok), path([{0, 0}, {5, 10}, {10, 2}], smooth: true)]
    |> in_grid(columns: 4, gap: 3)
    |> colored([:salmon, :gold, hsl(190)])
  `);
  await hasColors(page, [0xfa8072, 0xffd700]);
  await sketch(`
    [pulse(square()), sway(star()), orbit(circle()), fade(heart()), flash(rect()),
     bounce(triangle()), drift(ring()), shift_color(petal(), [:red, :green, :blue])]
    |> in_grid(columns: 4) |> shadowed() |> blended(:screen)
  `);
  await animates(page);
  await sketch(`
    [star() |> spin() |> when_clicked() |> sounding(:bell),
     heart() |> pulse() |> while_hovered(),
     square() |> drift() |> when_pressed("x", toggle: true),
     circle() |> bounce() |> by(mouse(:x))]
    |> in_row(gap: 4)
    |> show(grain: true, crt: slider(:crt))
  `);
  await sketch('text("<Floret & you>") |> save("type.svg")');
  const getFile = () => page.locator("#download").evaluate(a => fetch(a.href).then(r => r.text()));
  const svg = await getFile();
  assert.match(svg, /&lt;Floret &amp; you&gt;/);
  assert.equal(await page.evaluate(s => new DOMParser().parseFromString(s, "image/svg+xml")
    .documentElement.localName, svg), "svg");
  await sketch('text("Second export") |> save("type.svg")');
  assert.match(await getFile(), /Second export/);
  // Numbers only depend on the last submitted source. Draft edits must
  // never be run when the user changes a slider.
  await sketch(`
    petals = slider(:petals, 3..16, default: 6)
    rpm = slider(:speed, 1..15, default: 5)
    droplet(86)
    |> move(down: 51)
    |> repeat(petals)
    |> in_fan()
    |> spin(every: 60 / rpm)
  `);
  const draft = 'raise "unsubmitted draft"';
  await source.fill(draft);
  const controls = page.locator("#sketch-controls");
  const count = controls.getByRole("slider", { name: "Petals" });
  const speed = controls.getByRole("slider", { name: "Speed" });
  assert.equal(await count.inputValue(), "6");
  await page.click("#expand");
  await page.waitForSelector(".preview.expanded");
  await count.press("End");
  await page.waitForFunction(() => window.reel.scene[2][1].length === 16);
  assert.equal(await page.locator(".preview.expanded").count(), 1);
  assert.ok(await page.locator("#editor").evaluate(el => el.inert));
  await speed.press("End");
  await page.waitForFunction(() => window.reel.scene[1].every === 4);
  assert.equal(await count.inputValue(), "16");
  assert.equal(await page.locator("#details").innerText(), "16 shapes · Interactive");
  await page.keyboard.press("Escape");
  await page.waitForSelector(".preview.expanded", {state: "detached"});
  await checkReady();
  assert.equal(await source.inputValue(), draft);
  await animates(page);

  // Keep the last good preview, including its slider bindings, after a failure.
  await run.click();
  await wait();
  assert.match(await page.textContent("#error"), /unsubmitted draft/);
  assert.equal(await count.inputValue(), "16");
  await count.press("Home");
  await page.waitForFunction(() => window.reel.scene[2][1].length === 3);
  await checkReady();
  assert.equal(await source.inputValue(), draft);
  assert.equal(await page.locator("#details").innerText(), "3 shapes · Interactive");

  // Corrupt one incoming reel so the real asobi validator rejects it.
  await page.evaluate(() => { window.rejectNextReel = true; });
  await source.fill("Floret.circle(7)");
  await run.click();
  await wait();
  assert.match(await page.textContent("#error"), /an error reel/);
  assert.equal(await page.locator("#details").innerText(), "3 shapes · Interactive");
  await animates(page);
  await count.press("End");
  await page.waitForFunction(() => window.reel.scene[2]?.[1]?.length === 16);
  await checkReady();
  assert.equal(await source.inputValue(), "Floret.circle(7)");

  // The browser BEAM compiles each run once. A slider rerun calls that code
  // without evaluating the module body again.
  const counted = await sketch(`
    defmodule RunCount do
      :persistent_term.put(:floret_runs, :persistent_term.get(:floret_runs, 0) + 1)
    end

    size = slider(:size, 1..5)
    circle(10 * :persistent_term.get(:floret_runs) + size)
  `);
  const firstRadius = counted.shapes[0][1];
  await controls.getByRole("slider", { name: "Size" }).press("ArrowRight");
  await page.waitForFunction(r => window.reel.shapes[0][1] !== r, firstRadius);
  await checkReady();
  assert.equal(await page.evaluate(() => window.reel.shapes[0][1]), firstRadius + 1);

  // Feedback trails carry on when a slider reruns the sketch.
  const lit = () => page.evaluate(() => {
    const canvas = document.querySelector("#stage canvas");
    const { data } = canvas.getContext("2d").getImageData(0, 0, canvas.width, canvas.height);
    let count = 0;
    for (let i = 0; i < data.length; i += 4) if (data[i] + data[i + 1] + data[i + 2] > 120) count++;
    return count;
  });
  await sketch(`
    size = slider(:size, 2..4)
    circle(size) |> move(up: 30) |> repeat(3) |> in_fan() |> colored(:white)
    |> spin(every: 2) |> show(size: {96, 96}, feedback: 0.9)
  `);
  const frames = () => page.evaluate(() => new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done))));
  if (await page.evaluate(() => window.AsobiScreen.ok)) {
    // Until the player paints this sketch, the canvas still holds the previous
    // one on its light background, which would count as trails.
    await frames();
    let trails;
    while ((trails = await lit()) < 20000) await page.waitForTimeout(100);
    await controls.getByRole("slider", { name: "Size" }).press("ArrowRight");
    await page.waitForFunction(() => window.reel.shapes[0][1] === 3);
    await checkReady();
    await frames();
    assert.ok(await lit() > trails / 2, "feedback trails restarted after a slider rerun");
  }

  // A slider is a number. by/2 only takes live inputs and says so.
  await source.fill("import Floret\n\namount = slider(:amount, 2..10, default: 4)\ncircle(5) |> pulse() |> by(amount)");
  await run.click();
  await wait();
  assert.match(await page.textContent("#error"), /sketch\.exs:4 — by\/2 needs a live input/);
  await sketch(`
    amount = slider(:amount, 2..10, default: 4)
    circle(amount) |> pulse() |> by(mouse(:x)) |> save("pulse.html")
  `);
  assert.equal(await page.locator("#preview").getByRole("slider").count(), 1);
  assert.equal(await page.locator("#stage .asobi-knobs input").count(), 0);
  await controls.getByRole("slider", { name: "Amount" }).press("End");
  await page.waitForFunction(() => window.reel.shapes[0][1] === 10);
  await checkReady();
  const pulse = await getFile();
  assert.equal(JSON.parse(pulse.match(/player\.update\(AsobiCheck\.reel\((\{.*\})\)\);/)[1]).shapes[0][1], 10);
  const pulsePage = await context.newPage();
  await pulsePage.setContent(pulse);
  assert.equal(await pulsePage.getByRole("slider").count(), 0);
  await pulsePage.close();

  await sketch("circle(slider(:radius, 1..5, step: 0.25))");
  const radius = controls.getByRole("slider", { name: "Radius" });
  assert.equal(await radius.locator("xpath=following-sibling::output").textContent(), "1.00");
  await radius.press("ArrowRight");
  await page.waitForFunction(() => window.reel.shapes[0][1] === 1.25);
  assert.equal(await radius.locator("xpath=following-sibling::output").textContent(), "1.25");
  await sketch(`
    n = slider(:points, 3..9, default: 5)
    star(n) |> colored(:gold) |> spin() |> save("star.html")
  `);
  await controls.getByRole("slider", { name: "Points" }).press("End");
  await page.waitForFunction(() => document.querySelector("#sketch-controls input").getAttribute("value") === "9");
  await checkReady();
  const html = await getFile();
  const standalone = await context.newPage();
  await standalone.setContent(html);
  assert.equal(await standalone.getByRole("slider").count(), 0);
  const exported = JSON.parse(html.match(/player\.update\(AsobiCheck\.reel\((\{.*\})\)\);/)[1]);
  compare(exported.shapes, await page.evaluate(() => window.reel.shapes));
  await hasColors(standalone, [0xffd700]);
  await animates(standalone);
  await standalone.close();
  await sketch("circle()");
  assert.equal(await controls.count(), 0);
  await context.setOffline(false);
  await checkHome(page, url);
  assert.deepEqual(sockets, []);
  assert.deepEqual(errors, []);

  const touch = await browser.newPage({ hasTouch: true, isMobile: true, viewport: { width: 375, height: 812 } });
  await touch.goto(url + "playground");
  await touch.waitForSelector("#stage.loaded");
  for (const bar of ["#preview-toolbar", "#preview-footer"]) {
    assert.equal(await touch.locator(bar).evaluate(el => getComputedStyle(el).opacity), "1");
  }
  await touch.locator("#expand").tap();
  await touch.waitForSelector(".preview.expanded");
  await touch.close();
});
