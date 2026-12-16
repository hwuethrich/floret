import assert from "node:assert/strict";
import { test } from "node:test";
import { chromium } from "playwright-core";
import { preview } from "../scripts/preview.mjs";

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
  const draw = example("draw/1");
  assert.match(await draw.locator("code").innerText(), /\|> draw\(\)/);
  assert.match(await draw.locator("img").getAttribute("src"), /^data:image\/svg\+xml;base64,/);
  assert.equal(await example("to_html/1").count(), 0, "ordinary Elixir fences stay code-only");
  const columns = () => draw.evaluate(el => {
    const [code, preview] = el.children;
    return code.getBoundingClientRect().right <= preview.getBoundingClientRect().left;
  });
  assert.ok(await columns());

  await page.context().setOffline(true);
  const spin = example("spin/2");
  const frame = node => node.locator("canvas").evaluate(canvas => canvas.toDataURL());
  await spin.scrollIntoViewIfNeeded();
  const first = await frame(spin);
  await spin.getByRole("button", { name: "Play" }).click();
  await page.waitForFunction(before =>
    document.querySelector('[id="spin/2"] canvas').toDataURL() !== before, first);
  await spin.getByRole("button", { name: "Pause" }).click();

  const input = example("slider/1");
  await input.scrollIntoViewIfNeeded();
  const start = await frame(input);
  await input.getByRole("slider", { name: "twist" }).press("End");
  assert.notEqual(await frame(input), start);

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
  assert.equal(await columns(), false);
  assert.ok(await page.evaluate(() => document.body.scrollWidth <= innerWidth));
  await page.goto(url + "doc/Floret.Drawable.html");
  await page.locator(".floret-preview img").first().evaluate(img => img.decode());
  for (const request of requests) {
    assert.ok(request === url + "doc" || request.startsWith(url + "doc/"), request);
    assert.ok(!request.endsWith(".wasm"), request);
  }
  assert.deepEqual(errors, []);
});
