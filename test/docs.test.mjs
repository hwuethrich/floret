import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { test } from "node:test";
import { chromium } from "playwright-core";
import { preview } from "./preview.mjs";

async function checkEffects(page, examples) {
  const webgl = await page.evaluate(() => window.AsobiScreen.ok);
  for (const effect of ["grain", "crt", "glitch", "chromatic", "pixelated", "feedback"]) {
    const example = examples.filter({ hasText: effect + ":" });
    await example.scrollIntoViewIfNeeded();
    const canvas = example.locator("canvas");
    await canvas.waitFor();
    if (!webgl && effect !== "grain") {
      assert.match(await example.getByRole("status").textContent(), /WebGL/);
      continue;
    }
    const frame = () => canvas.evaluate(c => c.toDataURL());
    const before = await frame();
    if (effect === "chromatic") {
      await canvas.press("ArrowRight");
    } else if (effect === "pixelated") {
      await canvas.press("ArrowDown");
    } else if (effect === "glitch" || effect === "feedback") {
      await example.getByRole("button", { name: "Play", exact: true }).click();
      await page.waitForFunction(([el, data]) => el.toDataURL() !== data, [await canvas.elementHandle(), before]);
      await example.getByRole("button", { name: "Pause" }).click();
    } else {
      // Check that a still with grain or CRT differs from plain Canvas.
      const plain = await canvas.evaluate(c => {
        const reel = JSON.parse(c.parentElement.dataset.reel);
        const copy = c.cloneNode();
        window.AsobiPaint.prepare(window.AsobiCheck.reel(reel))
          .draw(copy.getContext("2d"), c.width, c.height, { t: 0 });
        return copy.toDataURL();
      });
      assert.ok(plain !== before, effect);
      continue;
    }
    assert.ok(await frame() !== before, effect);
  }
}

async function checkPlaygroundLinks(page, url) {
  const link = page.locator('[id="show/2"] figure').filter({ hasText: "glitch:" })
    .getByRole("link", { name: "Open in playground" });
  const opened = page.waitForEvent("popup");
  await link.click();
  const editor = await opened;
  await editor.waitForSelector("#stage.loaded", { timeout: 12000 });
  const index = JSON.parse(await readFile(new URL("../priv/doc_examples.json", import.meta.url), "utf8"));
  const selected = new URL(editor.url()).searchParams.get("load");
  assert.match(selected, /^doc:/);
  assert.equal(editor.url(), url + "playground?load=" + selected);
  assert.equal(await editor.inputValue("#source"), index[selected]);
  assert.match(index[selected], /glitch: amount/);
  await editor.selectOption("#examples", "fireflies");
  await editor.waitForURL(url + "playground?load=example:fireflies");
  await editor.close();

  // Verify every link against the exact source shown next to it, including
  // module documentation and multiple examples of the same function.
  for (const name of ["Floret", "Floret.Picture", "Floret.Drawable"]) {
    if (name !== "Floret") await page.goto(url + "doc/" + name + ".html");
    const examples = await page.locator(".floret-example").evaluateAll(figures =>
      figures.map(el => ({
        href: el.querySelector('a.floret-open[target="_blank"][rel="noopener"]').href,
        code: el.querySelector("pre code.elixir").textContent.trim()
      })));
    assert.ok(examples.length > 0);
    for (const { href, code } of examples) {
      const target = new URL(href);
      assert.equal(target.origin + target.pathname, url + "playground/index.html");
      assert.deepEqual([...target.searchParams.keys()], ["load"]);
      const load = target.searchParams.get("load");
      assert.match(load, /^doc:/);
      const source = /^import Floret$/m.test(code) ? code : "import Floret\n\n" + code;
      assert.equal(index[load], source);
    }
  }
}

async function checkKeyboard(page, example) {
  const canvas = id => example(id).locator("canvas");
  const button = (id, name) => example(id).getByRole("button", { name, exact: true });
  const snapshot = id => canvas(id).evaluate(el => el.toDataURL());
  const matches = (id, before, same) => page.waitForFunction(({ id, before, same }) =>
    (document.getElementById(id).querySelector("canvas").toDataURL() === before) === same,
    { id, before, same });

  const stars = "key/1";
  await example(stars).scrollIntoViewIfNeeded();
  const still = await snapshot(stars);
  await canvas(stars).click();
  await page.keyboard.press("s");
  await matches(stars, still, false);
  await matches(stars, still, true);
  await button(stars, "A").click();
  await matches(stars, still, false);

  const heart = "toggle/1";
  await example(heart).scrollIntoViewIfNeeded();
  const heartColor = rgb => page.waitForFunction(rgb => {
    const canvas = document.querySelector('[id="toggle/1"] canvas');
    const { data } = canvas.getContext("2d").getImageData(canvas.width / 2, canvas.height / 2, 1, 1);
    return (data[0] << 16 | data[1] << 8 | data[2]) === rgb;
  }, rgb);
  const toggle = button(heart, "S");
  assert.equal(await toggle.getAttribute("aria-pressed"), "false");
  await toggle.click();
  await heartColor(0xffd700);
  assert.equal(await toggle.getAttribute("aria-pressed"), "true");
  await toggle.dispatchEvent("keydown", { key: "s", repeat: true });
  await toggle.dispatchEvent("keydown", { key: "s", ctrlKey: true });
  const search = page.locator("input.search-input");
  await search.press("s");
  assert.equal(await search.inputValue(), "s");
  await search.press("Escape");
  assert.equal(await toggle.getAttribute("aria-pressed"), "true");
  await toggle.press("s");
  assert.equal(await toggle.getAttribute("aria-pressed"), "false");
  await heartColor(0xda70d6);

  const fans = "when_pressed/3";
  await example(fans).scrollIntoViewIfNeeded();
  const resting = await snapshot(fans);
  const once = button(fans, "Z");
  const loop = button(fans, "X");
  await once.click();
  await matches(fans, resting, false);
  await once.press("x");
  await example(fans).locator("[data-active]").waitFor({ state: "detached" });
  assert.equal(await loop.getAttribute("aria-pressed"), "true");
  await matches(fans, resting, false);
  await loop.click();
  await matches(fans, resting, true);
  await loop.press("x");
  await example(stars).scrollIntoViewIfNeeded();
  await page.waitForFunction(() => document.querySelector('[id="when_pressed/3"] [aria-pressed="false"]'));
}

async function checkMicrophone(page, mic) {
  // Supply a real MediaStream from an oscillator. No microphone or speakers.
  await page.evaluate(() => {
    window.micCalls = 0;
    navigator.mediaDevices.getUserMedia = async () => {
      window.micCalls++;
      throw new DOMException("Blocked", "NotAllowedError");
    };
  });
  await mic.scrollIntoViewIfNeeded();
  const start = mic.getByRole("button", { name: "Use microphone" });
  const stop = mic.getByRole("button", { name: "Stop microphone" });
  await mic.locator("canvas").click();
  assert.equal(await page.evaluate(() => window.micCalls), 0);
  await start.click();
  await mic.getByText(/Microphone blocked/).waitFor();

  await page.evaluate(() => {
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
  });
  const expectLargerFlower = side => page.waitForFunction(side => {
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
  }, side);

  await start.click();
  await expectLargerFlower("left");
  await page.evaluate(() => window.tone.frequency.value = 3500);
  await expectLargerFlower("right");
  await stop.click();
  assert.equal(await page.evaluate(() => window.testTrack.readyState), "ended");

  // Grant a pending permission request only after the example is off screen.
  await page.evaluate(() => {
    const grant = navigator.mediaDevices.getUserMedia;
    navigator.mediaDevices.getUserMedia = () => new Promise(resolve => {
      window.grant = () => resolve(grant());
    });
  });
  await start.click();
  await page.locator('[id="draw/1"]').scrollIntoViewIfNeeded();
  await start.waitFor();
  await page.evaluate(() => window.grant());
  await page.waitForFunction(() => window.testTrack.readyState === "ended");
  await page.evaluate(() => window.tone.context.close());
}

test("ExDoc serves executable examples as a static reference under /doc/", { timeout: 30000 }, async t => {
  const { server, url } = await preview();
  t.after(() => server.close());
  const browser = await chromium.launch(process.env.CHROME_BIN
    ? { executablePath: process.env.CHROME_BIN }
    : { channel: "chrome" });
  t.after(() => browser.close());
  const page = await browser.newPage({ reducedMotion: "reduce" });
  page.setDefaultTimeout(5000);
  const errors = [];
  const requests = [];
  page.on("pageerror", e => errors.push(e.message));
  page.on("response", r => {
    if (r.status() >= 400) errors.push(r.url());
  });
  page.on("request", req => {
    if (req.url().startsWith("http")) requests.push(req.url());
  });

  await page.goto(url + "doc");
  await page.waitForURL(url + "doc/Floret.html");
  const example = id => page.locator('[id="' + id + '"] .floret-example');
  const missing = await page.locator("section.detail").evaluateAll(
    sections => sections.filter(el => !el.querySelector("pre code.elixir")).map(el => el.id)
  );
  assert.deepEqual(missing, []);
  await page.locator(".floret-preview img").evaluateAll(images => Promise.all(images.map(img => {
    img.loading = "eager";
    return img.decode();
  })));
  const draw = example("draw/1").first();
  assert.match(await draw.locator("code").innerText(), /\|> draw\(\)/);
  assert.match(await draw.locator("img").getAttribute("src"), /^data:image\/svg\+xml;base64,/);
  assert.equal(await example("to_html/1").count(), 0, "ordinary Elixir fences stay code-only");
  const layout = () => draw.evaluate(el => {
    const [code, preview] = el.children;
    return {
      sideBySide: code.getBoundingClientRect().right <= preview.getBoundingClientRect().left,
      position: getComputedStyle(preview).position
    };
  });
  assert.deepEqual(await layout(), { sideBySide: true, position: "sticky" });

  await page.context().setOffline(true);
  const spin = example("spin/2");
  const frame = node => node.locator("canvas").evaluate(canvas => canvas.toDataURL());
  await spin.scrollIntoViewIfNeeded();
  const first = await frame(spin);
  await spin.getByRole("button", { name: "Play" }).click();
  await page.waitForFunction(before =>
    document.querySelector('[id="spin/2"] canvas').toDataURL() !== before, first);
  await spin.getByRole("button", { name: "Pause" }).click();

  // A slider is a number. Small ranges get the playground's slider control
  // with a precomputed still for each step.
  assert.equal(await example("slider/1").locator(".floret-slider").count(), 0);
  const petals = example("slider/3");
  await petals.scrollIntoViewIfNeeded();
  const control = petals.locator("label.floret-slider");
  assert.equal(await control.locator(".floret-slider-name").textContent(), "Petals");
  assert.equal(await control.locator("output.floret-slider-value").textContent(), "6");
  const still = await petals.locator("img").getAttribute("src");
  await petals.getByRole("slider", { name: "Petals" }).press("End");
  assert.equal(await control.locator("output.floret-slider-value").textContent(), "16");
  assert.notEqual(await petals.locator("img").getAttribute("src"), still);

  assert.equal(await example("mouse/1").count(), 2);
  for (const pointer of await example("mouse/1").all()) {
    await pointer.scrollIntoViewIfNeeded();
    const canvas = pointer.locator("canvas");
    await canvas.hover({ position: { x: 60, y: 60 } });
    const left = await frame(pointer);
    await canvas.hover({ position: { x: 210, y: 60 } });
    const right = await frame(pointer);
    assert.notEqual(right, left);
    await canvas.press("ArrowDown");
    assert.notEqual(await frame(pointer), right);
  }

  await checkKeyboard(page, example);
  await checkEffects(page, example("show/2"));

  // Percussion and pitched notes are synthesized locally, even offline.
  const sound = () => page.evaluate(() => window.AsobiPlayer._internals.sound());
  const pads = example("sounding/2").first();
  const bars = example("sounding/2").last();
  await pads.scrollIntoViewIfNeeded();
  assert.equal((await sound()).context, null);
  await pads.locator("canvas").click();
  assert.equal((await sound()).played.at(-1).sound, "clap");
  await bars.scrollIntoViewIfNeeded();
  await bars.locator("canvas").click();
  assert.equal((await sound()).played.at(-1).note, 64);
  assert.equal(requests.some(path => path.endsWith(".mp3")), false);

  await checkMicrophone(page, example("mic/1"));

  await page.context().setOffline(false);
  const spectrum = example("bands/2");
  await spectrum.scrollIntoViewIfNeeded();
  await spectrum.getByRole("button", { name: "Play loop" }).click();
  await page.waitForFunction(() => {
    const { song, music } = window.AsobiPlayer._internals.sound();
    return song?.time > 0 && music.volume > 0;
  });
  assert.ok(requests.includes(url + "doc/assets/groove.mp3"));
  const barsAtStart = await frame(spectrum);
  await page.waitForFunction(before =>
    document.querySelector('[id="bands/2"] canvas').toDataURL() !== before, barsAtStart);
  await spectrum.getByRole("button", { name: "Stop loop" }).click();
  assert.equal((await sound()).song, null);
  await example("play/3").scrollIntoViewIfNeeded();
  await example("play/3").getByRole("button", { name: "Play loop" }).click();
  await page.waitForFunction(() => window.AsobiPlayer._internals.sound().song?.time > 0);
  await draw.scrollIntoViewIfNeeded();
  await page.waitForFunction(() => window.AsobiPlayer._internals.sound().song === null);

  await page.setViewportSize({ width: 390, height: 844 });
  assert.deepEqual(await layout(), { sideBySide: false, position: "static" });
  assert.ok(await page.evaluate(() => document.body.scrollWidth <= innerWidth));
  await checkPlaygroundLinks(page, url);
  await page.locator(".floret-preview img").first().evaluate(img => img.decode());
  for (const request of requests) {
    assert.ok(request === url + "doc" || request.startsWith(url + "doc/"), request);
    assert.ok(!request.endsWith(".wasm"), request);
  }
  assert.deepEqual(errors, []);
});
