import assert from "node:assert/strict";
import { test } from "node:test";
import { chromium } from "playwright-core";
import { preview } from "./preview.mjs";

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

  const sketch = url + "playground?load=example:paper_butterfly";
  await page.goto(sketch);
  await page.waitForSelector("#stage.loaded");
  assert.equal(page.url(), sketch);
  assert.equal(await page.inputValue("#examples"), "paper_butterfly");
  assert.match(await page.inputValue("#source"), /mirror\(wing\)/);
  assert.equal(await page.evaluate(() => window.crossOriginIsolated), true);
  assert.deepEqual(navigations, [false, true]);
  await page.waitForSelector('#status[data-state="ready"]');

  // Reload the clean address with an already active service worker.
  await page.reload();
  await page.waitForSelector("#stage.loaded");
  assert.equal(page.url(), sketch);
  assert.equal(await page.inputValue("#examples"), "paper_butterfly");
  assert.deepEqual(navigations, [false, true, true]);

  const historyLength = await page.evaluate(() => history.length);
  const source = page.locator("#source");
  const picker = page.locator("#examples");
  const edited = (await source.inputValue()) + "\n# my edit";
  await source.fill(edited);
  await page.waitForURL(url + "playground");
  assert.equal(await page.evaluate(() => history.length), historyLength);
  assert.ok(await source.evaluate(el => document.activeElement === el));
  await page.locator("#masthead .wordmark").click();
  await page.waitForSelector("#home-masthead");
  assert.equal(page.url(), url);
  await page.goBack();
  await source.waitFor();
  assert.equal(page.url(), url + "playground");
  assert.equal(await source.inputValue(), edited);
  await page.goForward();
  await page.locator("#gallery-paper_butterfly a").click();
  await page.waitForFunction(() => document.querySelector("#examples").value === "paper_butterfly");
  assert.equal(page.url(), sketch);
  await picker.selectOption("restore");
  await page.waitForURL(url + "playground");
  assert.equal(await source.inputValue(), edited);
  await page.locator("#masthead .wordmark").click();
  await page.locator("#home-masthead .launch-link").click();
  await page.waitForSelector("#stage.loaded");
  assert.equal(page.url(), url + "playground");
  assert.deepEqual(navigations, [false, true, true]);
  assert.equal(await page.locator("#masthead a[aria-label='API docs']").evaluate(a => a.href), url + "doc/index.html");

  await page.goto(url + "playground/index.html?load=example:afterglow&ref=homepage#preview");
  await page.waitForSelector("#stage.loaded");
  assert.equal(page.url(), url + "playground?load=example:afterglow&ref=homepage#preview");
  assert.equal(await page.inputValue("#examples"), "afterglow");
  await picker.selectOption("sunflower");
  await page.waitForURL(url + "playground?ref=homepage&load=example:sunflower#preview");
  await source.fill(edited);
  await page.waitForURL(url + "playground?ref=homepage#preview");
  await picker.selectOption("fireflies");
  await page.waitForURL(url + "playground?ref=homepage&load=example:fireflies#preview");
  await page.reload();
  await page.waitForSelector("#stage.loaded");
  assert.equal(await picker.inputValue(), "fireflies");

  // Queue several changes before the browser worker can respond.
  await page.evaluate(code => {
    window.extraRuns = 0;
    window.addEventListener("phx:player:render", () => window.extraRuns++);
    const picker = document.querySelector("#examples");
    for (const id of ["afterglow", "boing", "sunflower"]) {
      picker.value = id;
      picker.dispatchEvent(new Event("change", { bubbles: true }));
    }
    const source = document.querySelector("#source");
    source.value = code;
    source.dispatchEvent(new Event("input", { bubbles: true }));
  }, edited);
  await page.waitForURL(url + "playground?ref=homepage#preview");
  await page.locator("#masthead .wordmark").click();
  await page.locator("#home-masthead .launch-link").click();
  await source.waitFor();
  assert.equal(await source.inputValue(), edited);
  assert.equal(await page.evaluate(() => window.extraRuns), 0);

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
