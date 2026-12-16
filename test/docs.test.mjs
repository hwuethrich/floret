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

  await page.setViewportSize({ width: 390, height: 844 });
  assert.equal(await columns(), false);
  assert.ok(await page.evaluate(() => document.body.scrollWidth <= innerWidth));
  await page.context().setOffline(false);
  await page.goto(url + "doc/Floret.Drawable.html");
  await page.locator(".floret-preview img").first().evaluate(img => img.decode());
  for (const request of requests) {
    assert.ok(request === url + "doc" || request.startsWith(url + "doc/"), request);
    assert.ok(!request.endsWith(".wasm"), request);
  }
  assert.deepEqual(errors, []);
});
