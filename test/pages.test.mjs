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
    // Directory redirects are independent of the one isolation reload.
    if (response.request().isNavigationRequest() && response.ok()) {
      navigations.push(response.fromServiceWorker());
    }
  });

  const sketch = url + "playground?example=paper_butterfly";
  await page.goto(sketch);
  await page.waitForSelector("#stage.loaded");
  assert.equal(page.url(), sketch);
  assert.equal(await page.inputValue("#examples"), "paper_butterfly");
  assert.match(await page.inputValue("#source"), /mirror\(wing\)/);
  assert.equal(await page.evaluate(() => window.crossOriginIsolated), true);
  assert.deepEqual(navigations, [false, true]);
  assert.equal(await page.locator("#status").textContent(), "Ready");

  // Reload the clean address with an already active service worker.
  await page.reload();
  await page.waitForSelector("#stage.loaded");
  assert.equal(page.url(), sketch);
  assert.equal(await page.inputValue("#examples"), "paper_butterfly");
  assert.deepEqual(navigations, [false, true, true]);

  await page.locator("#masthead .wordmark").click();
  await page.waitForSelector("#home-masthead");
  assert.equal(page.url(), url);
  await page.locator("#home-masthead .launch-link").click();
  await page.waitForSelector("#stage.loaded");
  assert.equal(page.url(), url + "playground");
  assert.deepEqual(navigations, [false, true, true]);
  assert.equal(await page.locator("#masthead a[aria-label='API docs']").evaluate(a => a.href), url + "doc/index.html");

  await page.goto(url + "index.html?page=playground&example=afterglow");
  await page.waitForSelector("#stage.loaded");
  assert.equal(page.url(), url + "playground?example=afterglow");
  assert.equal(await page.inputValue("#examples"), "afterglow");

  // A fresh homepage and a reset in the editor must share the same draft key.
  await page.goto(url);
  await page.locator("#home-masthead .launch-link").click();
  await page.waitForSelector("#stage.loaded");
  const draft = "import Floret\nstar(5, 12)\n# unsaved";
  await page.fill("#source", draft);
  await Promise.all([page.waitForEvent("load"), page.click("#reset")]);
  await page.waitForSelector("#source");
  assert.equal(page.url(), url + "playground");
  assert.equal(await page.inputValue("#source"), draft);
  assert.deepEqual(errors, []);
});
