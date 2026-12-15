import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { once } from "node:events";
import { test } from "node:test";
import { chromium } from "playwright-core";
import { flower } from "./flower.mjs";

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

test("Pipette static build", { timeout: 90000 }, async t => {
  const server = spawn("python3", ["scripts/serve.py", "0"]);
  t.after(() => server.kill());
  const started = await Promise.race([
    once(server.stdout, "data"),
    once(server, "exit").then(() => { throw new Error("Preview server stopped before startup"); })
  ]);
  const url = started[0].toString().trim();
  const browser = await chromium.launch(process.env.CHROME_BIN
    ? { executablePath: process.env.CHROME_BIN }
    : { channel: "chrome" });
  t.after(() => browser.close());
  const page = await browser.newPage();
  const context = page.context();
  page.setDefaultTimeout(12000);
  const errors = [];
  const requests = [];
  page.on("pageerror", error => errors.push(error.message));
  context.on("request", request => requests.push([request.method(), request.url()]));
  const source = page.locator("#source");
  const run = page.locator("#run");
  const reset = page.locator("#reset");
  const wait = () => page.locator('#status:not([data-state="busy"])').waitFor();
  const checkReady = async () => {
    await wait();
    assert.equal(await page.locator("#error").textContent(), "");
    assert.equal(await page.locator("#status").textContent(), "Ready");
  };

  await page.goto(url);
  await checkReady();
  const original = await source.inputValue();
  const variant = original.replace("4 * 2", "Enum.sum([5, 7])").replace("every: 8", "every: 2");
  await hasColors(page, [0xff5c7d, 0x44d5ff]);
  await animates(page);
  assert.equal(await page.locator("#details").innerText(), "8 petals · 8s loop");
  assert.ok(requests.every(([method, path]) => method === "GET" && path.startsWith(url)));
  requests.length = 0;

  // Observe real VM calls without replacing the evaluator or renderer.
  await page.evaluate(async () => {
    window.canvas = document.querySelector("#stage canvas");
    window.calls = 0;
    const { Popcorn } = await import("./out/index.mjs");
    const call = Popcorn.prototype.tryCall;
    Popcorn.prototype.tryCall = async function (...args) {
      window.calls++;
      const reply = await call.apply(this, args);
      if (reply.data?.ok) window.reel = reply.data.reel;
      return reply;
    };
  });

  await context.setOffline(true);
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
  assert.equal(await page.locator("#details").innerText(), "12 petals · 2s loop");
  await hasColors(page, [0xaabb11, 0x1554bb]);
  await animates(page);
  assert.equal(await page.evaluate(() => window.calls), 3);

  for (const [code, message] of [
    ["import Sketch\ncount =", /sketch.exs:2/],
    [edited.replace("#aabb11", "#xxx"), /six-digit hex/],
    ["42", /Expected a Sketch drawing/],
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
  assert.equal(await page.locator("#details").innerText(), "8 petals · Still");
  assert.deepEqual(requests, []);
  await context.setOffline(false);

  const delayed = "Process.sleep(6500)\n" + original;
  await source.fill(delayed);
  await run.click();
  assert.ok(await run.isDisabled());
  await source.press("Control+Enter");
  await wait();
  assert.match(await page.locator("#error").textContent(), /Timed out/);
  assert.equal(await page.evaluate(() => window.calls), 9);
  assert.deepEqual(requests, []);
  await reset.click();
  await checkReady();
  assert.equal(await source.inputValue(), delayed);
  assert.equal(await page.evaluate(() => window.calls), 9);

  // Also reset with a request in flight. Its rejected promise must be ignored.
  await run.click();
  await reset.click();
  await checkReady();
  assert.equal(await source.inputValue(), delayed);
  assert.equal(await page.evaluate(() => window.calls), 10);
  await source.fill(edited);
  await run.click();
  await checkReady();
  await hasColors(page, [0xaabb11, 0x1554bb]);
  assert.equal(await page.locator("#stage .asobi-root").count(), 1);
  assert.ok(await page.evaluate(() => window.canvas === document.querySelector("#stage canvas")));

  await page.setViewportSize({ width: 390, height: 844 });
  assert.ok(await page.evaluate(() => document.body.scrollWidth <= innerWidth));
  await page.click("#expand");
  await page.waitForSelector(".preview.expanded");
  await page.keyboard.press("Escape");
  await page.click("#guide");
  await page.waitForSelector("dialog[open]");
  await page.keyboard.press("Escape");
  await page.click("#examples");
  await page.click('[data-example="sun"]');
  assert.equal(await page.evaluate(() => window.calls), 11);
  await run.click();
  await checkReady();
  await hasColors(page, [0xffc64b, 0xff754a]);
  await page.click("#examples");
  await page.click("#restore");
  assert.equal(await source.inputValue(), edited);
  assert.deepEqual(errors, []);
});
