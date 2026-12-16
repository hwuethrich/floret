import assert from "node:assert/strict";
import { test } from "node:test";
import { chromium } from "playwright-core";
import { preview } from "../scripts/preview.mjs";

test("GitHub Pages boots Popcorn with no host headers under a project path", { timeout: 60000 }, async t => {
  const { server, url } = await preview(0, { prefix: "/floret/", isolation: false });
  t.after(() => server.close());
  const browser = await chromium.launch(process.env.CHROME_BIN
    ? { executablePath: process.env.CHROME_BIN }
    : { channel: "chrome" });
  t.after(() => browser.close());
  const page = await browser.newPage();
  const errors = [];
  const navigations = [];
  page.on("pageerror", error => errors.push(error.message));
  page.on("response", response => {
    if (response.status() >= 400) errors.push(response.url());
    if (response.request().isNavigationRequest()) navigations.push(response.fromServiceWorker());
  });

  const sketch = url + "?page=playground&example=paper_butterfly";
  await page.goto(sketch);
  await page.waitForSelector("#stage.loaded");
  assert.equal(page.url(), sketch);
  assert.equal(await page.inputValue("#examples"), "paper_butterfly");
  assert.match(await page.inputValue("#source"), /mirror\(wing\)/);
  assert.equal(await page.evaluate(() => window.crossOriginIsolated), true);
  assert.deepEqual(navigations, [false, true]);
  assert.equal(await page.locator("#status").textContent(), "Ready");

  // ExDoc links use an explicit index.html. A returning visit needs no reload.
  await page.goto(url + "index.html?page=playground");
  await page.waitForSelector("#stage.loaded");
  assert.deepEqual(navigations, [false, true, true]);
  assert.deepEqual(errors, []);
});
