import assert from "node:assert/strict";
import { test } from "node:test";
import { chromium } from "playwright-core";
import { preview } from "../scripts/preview.mjs";

const chapters = [
  ["your-first-flower", "Your first flower"],
  ["patterns", "Patterns"],
  ["motion", "Motion"],
  ["interaction", "Interaction"],
  ["drawing-with-data", "Drawing with data"]
];

async function checkStills(page) {
  for (const figure of await page.locator("[data-stills]").all()) {
    await figure.scrollIntoViewIfNeeded();
    const slider = figure.getByRole("slider");
    const image = figure.locator("img");
    const initial = await image.getAttribute("src");
    await slider.press("ArrowRight");
    assert.ok(initial !== await image.getAttribute("src"));
    await image.evaluate(img => img.decode());
    await slider.press("ArrowLeft");
    assert.ok(initial === await image.getAttribute("src"));
  }
}

test("Learn keeps the draft open and serves five interactive ExDoc chapters", { timeout: 60000 }, async t => {
  const { server, url } = await preview(0, { prefix: "/floret/" });
  t.after(() => server.close());
  const browser = await chromium.launch(process.env.CHROME_BIN
    ? { executablePath: process.env.CHROME_BIN }
    : { channel: "chrome" });
  t.after(() => browser.close());
  const context = await browser.newContext({ reducedMotion: "reduce" });
  const errors = [];
  context.on("weberror", event => errors.push(event.error().message));
  context.on("response", response => {
    if (response.status() >= 400) errors.push(response.url());
  });

  const editor = await context.newPage();
  await editor.goto(url + "?page=playground");
  await editor.waitForSelector("#stage.loaded");
  const draft = "import Floret\n# Unsaved\nstar(5, 12)";
  await editor.fill("#source", draft);
  const opened = editor.waitForEvent("popup");
  await editor.getByRole("link", { name: "Learn", exact: true }).click();
  const page = await opened;
  page.setDefaultTimeout(6000);
  const index = await editor.evaluate(async () => (await import("./out/functions.js")).docExamples);
  const requests = [];
  page.on("request", req => requests.push(req.url()));
  const examples = [];

  for (const [i, [slug, title]] of chapters.entries()) {
    if (i) await page.locator('a[rel="next"]').click();
    await page.waitForURL(url + "doc/" + slug + ".html");
    await page.getByRole("heading", { level: 1, name: title, exact: true }).waitFor();
    assert.ok(await page.locator(".floret-example").count() >= 3);
    if (i === 0) {
      await page.locator("#extras-list-tab-button").waitFor();
      assert.equal(await page.locator("#extras-list-tab-button").textContent(), "Guides");
      const sidebar = await page.locator("#sidebar").innerText();
      assert.match(sidebar, /learn/i);
      for (const [, heading] of chapters) assert.ok(sidebar.includes(heading), heading);
      assert.equal(await page.locator("[data-stills]").count(), 1);
    }
    if (i === 1) assert.equal(await page.locator("[data-stills]").count(), 2);
    if (i) assert.equal(await page.locator('a[rel="prev"]').getAttribute("href"), chapters[i - 1][0] + ".html");
    await checkStills(page);

    if (slug === "interaction") {
      const twist = page.getByRole("slider", { name: "twist" });
      await twist.press("End");
      assert.equal(await twist.inputValue(), "1");
      const hearts = page.locator("figure").filter({ hasText: "toggle(" });
      await hearts.scrollIntoViewIfNeeded();
      const toggle = hearts.getByRole("button", { name: "S", exact: true });
      await toggle.click();
      assert.equal(await toggle.getAttribute("aria-pressed"), "true");
      await hearts.locator("canvas").press("s");
      assert.equal(await toggle.getAttribute("aria-pressed"), "false");
      const music = page.locator("figure").filter({ hasText: "sounding(" });
      await music.scrollIntoViewIfNeeded();
      await music.locator(".asobi-root canvas").first().waitFor();
    }

    const links = await page.locator(".floret-example").evaluateAll(figures => figures.map(el => ({
      href: el.querySelector("a.floret-open").href,
      code: el.querySelector("pre code.elixir").textContent.trim()
    })));
    for (const { href, code } of links) {
      const target = new URL(href);
      assert.equal(target.origin + target.pathname, url + "index.html");
      assert.equal(target.searchParams.get("page"), "playground");
      assert.equal(index[target.searchParams.get("doc")], code);
      examples.push(code);
    }
    await page.setViewportSize({ width: 375, height: 812 });
    assert.ok(await page.evaluate(() => document.body.scrollWidth <= innerWidth), title);
    await page.setViewportSize({ width: 1280, height: 800 });
  }

  assert.ok(requests.every(req => !req.includes("/out/")));
  assert.equal(await editor.inputValue("#source"), draft);
  const jelly = page.locator("figure").filter({ hasText: "%Jelly{}" });
  await jelly.scrollIntoViewIfNeeded();
  const popup = page.waitForEvent("popup");
  await jelly.getByRole("link", { name: "Open in playground" }).click();
  const sketch = await popup;
  await sketch.waitForSelector("#stage.loaded");
  assert.match(await sketch.inputValue("#source"), /%Jelly\{color: :gold, period: 4\}/);
  assert.equal(await editor.inputValue("#source"), draft);

  // Each example must work as a standalone sketch in the browser VM.
  await sketch.bringToFront();
  await context.setOffline(true);
  await sketch.evaluate(() => {
    window.renders = 0;
    window.addEventListener("phx:floret:render", () => window.renders++);
  });
  for (const code of examples) {
    const count = await sketch.evaluate(() => window.renders);
    await sketch.fill("#source", code);
    await sketch.click("#run");
    await sketch.waitForFunction(before =>
      window.renders > before || document.querySelector("#error").textContent, count);
    assert.equal(await sketch.textContent("#error"), "", code);
  }
  await context.setOffline(false);

  for (const [topic, dest] of [["data", "drawing-with-data"], ["inputs", "interaction"],
    ["noise", "patterns#draw-a-landscape-from-points"], ["unknown", "your-first-flower"]]) {
    const [chapter, anchor] = dest.split("#");
    await page.goto(url + "?page=guide&topic=" + topic);
    await page.waitForURL(url + "doc/" + chapter + ".html" + (anchor ? "#" + anchor : ""));
    if (anchor) await page.locator("#" + anchor).waitFor();
  }
  assert.deepEqual(errors, []);
});
