import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

export async function checkHome(page, url) {
  await page.setViewportSize({ width: 1280, height: 760 });
  await page.emulateMedia({ reducedMotion: "no-preference" });
  await page.goto(url);
  const home = page.locator("#flower");
  const source = page.locator("#source");
  const picker = page.getByRole("combobox", { name: "Examples" });
  await home.waitFor();
  assert.equal(await page.title(), "Floret");
  assert.equal(await home.locator("h1").innerText(), "Hello, Floret.");
  assert.match(await home.locator("code").textContent(), /heart\(72\)/);
  assert.equal(await source.count(), 0);
  assert.equal(await page.evaluate(() => window.submissions), 0);
  await page.context().setOffline(true);
  // The favicon and wordmark are the opening sketch before its first turn.
  const mark = page.locator("#home-masthead .wordmark img");
  assert.equal(await mark.getAttribute("src"), await page.locator("link[rel=icon]").getAttribute("href"));
  const difference = await mark.evaluate(async image => {
    await image.decode();
    const reel = JSON.parse(document.querySelector("#bloom").dataset.reel);
    const size = 128;
    const canvas = document.createElement("canvas");
    canvas.width = canvas.height = size;
    const ctx = canvas.getContext("2d", { willReadFrequently: true });
    ctx.drawImage(image, 0, 0, size, size);
    const logo = ctx.getImageData(0, 0, size, size).data;
    ctx.clearRect(0, 0, size, size);
    window.AsobiPaint.prepare(window.AsobiCheck.reel(reel)).draw(ctx, size, size, { t: 0 });
    const sketch = ctx.getImageData(0, 0, size, size).data;
    // SVG masks and canvas paths antialias edges differently.
    return logo.reduce((sum, channel, i) => sum + Math.abs(channel - sketch[i]), 0) / logo.length;
  });
  assert.ok(difference < 6, "The logo no longer matches the flower (mean difference " + difference + ")");
  const about = page.getByRole("region", { name: "About Floret" });
  assert.match(await about.locator(".about-headline").innerText(), /Elixir and Phoenix LiveView\s+running in your browser/);
  assert.equal(await about.getByRole("heading", { name: "Thank you, asobi", exact: true }).count(), 1);
  assert.equal(await about.getByRole("link", { name: "asobi", exact: true }).getAttribute("href"), "https://asobi.myura.me/");
  assert.match(await about.locator(".tribute").innerText(), /Hayato1031/);
  assert.match(await about.innerText(), /asobi’s animation player/);
  assert.equal(await about.getByRole("link", { name: "Popcorn" }).getAttribute("href"), "https://popcorn.swmansion.com/");
  const gallery = page.locator(".sketches");
  assert.equal(await gallery.getByRole("link").count(), 3);

  const frame = locator => locator.locator("canvas").evaluate(canvas => canvas.toDataURL());
  const watchMotion = async locator => {
    await locator.scrollIntoViewIfNeeded();
    const still = await frame(locator);
    await locator.locator("canvas").evaluate((canvas, still) => new Promise((resolve, reject) => {
      const deadline = performance.now() + 2500;
      function check() {
        if (canvas.toDataURL() !== still) resolve();
        else if (performance.now() > deadline) reject(Error("Preview did not animate"));
        else requestAnimationFrame(check);
      }
      check();
    }), still);
  };

  await watchMotion(home);
  const pause = home.getByRole("button", { name: "Pause" });
  const icon = home.locator(".motion-toggle [aria-hidden=true]:visible");
  assert.equal(await icon.count(), 1);
  assert.ok(await pause.locator(".tabler-player-pause-filled").isVisible());
  const pauseMask = await icon.evaluate(el => getComputedStyle(el).maskImage);
  assert.match(pauseMask, /data:image\/svg\+xml/);
  await pause.click();
  const play = home.getByRole("button", { name: "Play", exact: true });
  assert.ok(await play.locator(".tabler-player-play-filled").isVisible());
  const playMask = await icon.evaluate(el => getComputedStyle(el).maskImage);
  assert.match(playMask, /data:image\/svg\+xml/);
  assert.notEqual(playMask, pauseMask);
  const paused = await frame(home);
  const petals = home.getByRole("slider", { name: "Petals" });
  const speed = home.getByRole("slider", { name: "Seconds per turn" });
  const waitForFlower = (count, seconds) => page.waitForFunction(([count, seconds]) => {
    const scene = JSON.parse(document.querySelector("#bloom").dataset.reel).scene;
    return scene[1].every === seconds && scene[2][1][0][1].length === count;
  }, [count, seconds]);
  await waitForFlower(8, 12);
  await speed.press("Home");
  await waitForFlower(8, 1);
  assert.equal(await frame(home), paused);
  const { x, y, width, height } = await petals.boundingBox();
  await page.mouse.move(x + width / 2, y + height / 2);
  await page.mouse.down();
  await page.mouse.move(x + width / 2 + 50, y + height / 2, { steps: 10 });
  await page.mouse.up();
  await waitForFlower(13, 1);
  assert.notEqual(await frame(home), paused);
  await petals.press("ArrowLeft");
  await waitForFlower(12, 1);
  const backToFlower = about.getByRole("link", { name: "repeat(12)" });
  await backToFlower.click();
  await page.waitForFunction(() => document.querySelector("#flower").getBoundingClientRect().top < 2 && window.scrollY < 200);
  assert.equal(await petals.getAttribute("aria-valuenow"), "12");
  await home.getByRole("button", { name: "Change shape" }).click();
  const gradient = home.getByRole("button", { name: /Change gradient/ });
  const stops = gradient.locator(".ink-dot");
  const tooltip = (dot, pseudo = "::after") => dot.evaluate((el, pseudo) => getComputedStyle(el, pseudo).content, pseudo);
  await stops.first().hover();
  assert.equal(await tooltip(stops.first()), '"#FF7F50"');
  await stops.last().hover();
  assert.equal(await tooltip(stops.first()), "none");
  assert.equal(await tooltip(stops.last()), '"#C71585"');
  await gradient.click();
  await page.waitForFunction(() => document.querySelector("#code-flower").dataset.source.includes("[:lavender, :blueviolet]"));
  const flower = await home.locator("code").textContent();
  assert.match(flower, /\[:lavender, :blueviolet\]/);
  await stops.first().hover();
  assert.equal(await tooltip(stops.first()), '"#E6E6FA"');
  const center = home.locator("code > .ink-dot");
  await center.hover();
  assert.equal(await tooltip(center), '"#FFD700"');
  assert.ok(await stops.first().evaluate(el => el.offsetWidth > 0 && el.offsetWidth === el.offsetHeight));
  await page.mouse.move(0, 0);
  await petals.press("Tab");
  assert.equal(await tooltip(center), '"#FFD700"');
  await home.getByRole("slider", { name: "Distance" }).press("Shift+Tab");
  assert.equal(await tooltip(gradient, "::before"), '"#E6E6FA → #8A2BE2"');
  assert.match(flower, /triangle\(72\)/);
  assert.match(flower, /repeat\(12\)/);
  await page.evaluate(() => Object.defineProperty(navigator, "clipboard", {
    configurable: true, value: { writeText: async code => { window.copied = code; } }
  }));
  await home.getByRole("button", { name: "Copy code" }).click();
  assert.equal(await page.evaluate(() => window.copied), flower);
  await page.evaluate(() => { delete navigator.clipboard; });

  await home.locator(".edit-sketch").click();
  await page.waitForSelector("#stage.loaded");
  assert.ok(page.url().startsWith(url + "playground?load=flower:"));
  assert.equal(await source.inputValue(), flower);
  assert.equal(await page.evaluate(() => window.reel.scene[2][1][0][1].length), 12);
  const draft = flower + "\n# keep this edit";
  await source.fill(draft);
  await page.waitForURL(url + "playground");
  await page.click("#masthead .wordmark");
  await home.waitFor();
  assert.equal(page.url(), url);
  await page.goBack();
  await source.waitFor();
  assert.equal(page.url(), url + "playground");
  assert.equal(await source.inputValue(), draft);
  await page.goForward();
  await home.waitFor();
  assert.equal(await home.locator("code").textContent(), flower);

  const list = page.locator("#draw-list");
  const colors = list.locator(".ink-dot");
  assert.equal(await colors.count(), 6);
  assert.match(await list.locator(".palette").textContent(), /:slateblue, :coral, :orange/);
  await colors.first().hover();
  assert.equal(await tooltip(colors.first()), '"#6A5ACD"');
  await page.mouse.move(0, 0);
  await colors.first().press("Tab");
  assert.equal(await tooltip(colors.nth(1)), '"#FF7F50"');
  await colors.first().hover();
  assert.equal(await tooltip(colors.nth(1)), "none");
  await list.getByRole("slider", { name: "Number 1" }).focus();
  await page.mouse.move(0, 0);
  assert.equal(await tooltip(colors.first()), "none");
  const original = await list.locator("img").getAttribute("src");
  await list.getByRole("slider", { name: "Number 1" }).press("End");
  await page.waitForFunction(src => document.querySelector("#draw-list img").src !== src, original);
  await list.getByRole("button", { name: "Hearts" }).click();
  await list.locator("code").filter({ hasText: "heart(" }).waitFor();
  await list.getByRole("button", { name: "Shuffle" }).click();
  await list.getByRole("button", { name: "Remove number" }).click();
  await list.getByRole("slider").nth(5).waitFor({ state: "detached" });
  for (let i = 0; i < 3; i++) await list.getByRole("button", { name: "Add number" }).click();
  await list.getByRole("slider").nth(7).waitFor();
  assert.equal(await colors.count(), 8);
  await list.getByRole("button", { name: "Bars" }).click();
  await list.locator("code").filter({ hasText: "rect(" }).waitFor();

  for (const width of [320, 375, 760]) {
    await page.setViewportSize({ width, height: 812 });
    const columns = await gallery.locator("article").evaluateAll(cards =>
      new Set(cards.map(card => card.getBoundingClientRect().left)).size);
    assert.equal(columns, width === 760 ? 3 : 1, "Gallery columns at " + width);
    assert.ok(await page.evaluate(() => document.body.scrollWidth <= innerWidth), "Overflow at " + width);
    assert.ok(await list.locator("code").evaluate(el => el.scrollWidth <= el.clientWidth));
    assert.ok(await home.locator("code").evaluate(el => el.scrollWidth <= el.clientWidth));
  }
  const bars = await list.locator(".snippet").getAttribute("data-source");
  await list.locator(".edit-sketch").click();
  await page.locator("#details").filter({ hasText: "8 shapes" }).waitFor();
  assert.ok(page.url().startsWith(url + "playground?load=numbers:"));
  assert.equal(await source.inputValue(), bars);
  await picker.selectOption("sunflower");
  await page.waitForURL(url + "playground?load=example:sunflower");
  await picker.selectOption("restore");
  await page.waitForURL(url + "playground");
  assert.equal(await source.inputValue(), draft);
  await page.click("#masthead .wordmark");

  const meadow = page.locator("#meadow");
  await watchMotion(meadow);
  await page.emulateMedia({ reducedMotion: "reduce" });
  await meadow.getByRole("button", { name: "Play", exact: true }).waitFor();
  const still = await frame(meadow);
  const plant = meadow.getByRole("button", { name: "Plant a flower" });
  const count = meadow.getByRole("status");
  assert.equal(await count.textContent(), "5 flowers");
  await plant.click();
  assert.notEqual(await frame(meadow), still);
  assert.equal(await count.textContent(), "6 flowers");
  for (let i = 0; i < 8; i++) await plant.press("Enter");
  assert.equal(await count.textContent(), "12 flowers");
  assert.ok(await page.evaluate(() => document.body.scrollWidth <= innerWidth));
  await page.locator("#garden .edit-sketch").click();
  await page.waitForFunction(() => document.querySelector("#source").value.includes("Enum.with_index(seeds"));
  await page.locator("#status[data-state=ready]").waitFor();
  const checkExternalLinks = async () => {
    const nav = page.getByRole("navigation", { name: "Floret", exact: true });
    assert.deepEqual(await nav.locator("a[target]").evaluateAll(links =>
      links.map(link => link.getAttribute("aria-label") || link.textContent.trim())
    ), ["Learn", "API docs", "GitHub"]);
    for (const [name, href] of [
      ["Learn", "doc/your-first-flower.html"],
      ["API docs", "doc/index.html"],
      ["GitHub", "https://github.com/hwuethrich/floret"]
    ]) {
      const link = nav.getByRole("link", { name, exact: true });
      assert.equal(await link.getAttribute("href"), href);
      assert.equal(await link.getAttribute("target"), "_blank");
      assert.equal(await link.getAttribute("rel"), "noopener");
    }
  };
  await checkExternalLinks();
  await page.click("#masthead .wordmark");
  await checkExternalLinks();
  await page.click("#home-masthead .launch-link");
  await source.waitFor();
  assert.equal(await page.evaluate(() => window.renders), 3);

  await page.click("#masthead .wordmark");
  const download = page.waitForEvent("download");
  await page.getByRole("link", { name: "Download example code" }).click();
  assert.equal((await download).suggestedFilename(), "floret-examples.zip");

  for (const id of ["alpine_dusk", "paper_butterfly", "disco_garden"]) {
    const previous = await page.locator("#details").innerText();
    if (!await home.isVisible()) await page.click("#masthead .wordmark");
    const sketch = page.locator("#gallery-" + id);
    await sketch.getByRole("button", { name: "Play", exact: true }).click();
    await watchMotion(sketch);
    await sketch.getByRole("link").click();
    const group = id === "disco_garden" ? "advanced" : "patterns";
    const example = new URL(`../priv/examples/${group}/${id}.exs`, import.meta.url);
    await page.waitForFunction(last => document.querySelector("#details").innerText !== last, previous);
    assert.equal(await picker.inputValue(), id);
    assert.equal(await source.inputValue(), (await readFile(example, "utf8")).trimEnd());
  }
  assert.equal(await page.evaluate(() => window.renders), 6);
  assert.equal(await page.evaluate(() => window.submissions), 0);
  await page.locator("#stage canvas").first().click();
  await page.waitForFunction(() => window.AsobiPlayer._internals.sound().song?.playing);
  await page.click("#masthead .wordmark");
  await home.waitFor();
  await page.waitForFunction(() => !window.AsobiPlayer._internals.sound().song?.playing);
  await page.click("#home-masthead .launch-link");
  await picker.selectOption("restore");
  await page.waitForFunction(code => document.querySelector("#source").value === code, draft);
  assert.equal(await source.inputValue(), draft);
}
