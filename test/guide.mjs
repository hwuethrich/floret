import assert from "node:assert/strict";

export async function checkGuide(page) {
  const source = page.locator("#source");
  const original = await source.inputValue();
  const draft = original + "\n# Work in progress";
  const waitForChapter = title => page.waitForFunction(
    title => document.querySelector("#chapter-title")?.innerText === title, title
  );

  await source.fill(draft);
  await page.evaluate(() => {
    window.editorNode = document.querySelector("#source");
    window.previewNode = document.querySelector("#stage canvas");
  });

  await page.click("#guide");
  await page.waitForSelector("#guide-content");
  assert.equal(new URL(page.url()).search, "?page=guide");
  assert.equal(await page.locator("#guide-view-host").getAttribute("data-pop-view"), "FloretWeb.GuideLive");
  assert.equal(await page.title(), "Guide · Floret");
  assert.ok(await source.isHidden());
  assert.ok(await page.evaluate(() => document.body.scrollWidth <= innerWidth));
  await page.keyboard.press("Control+Enter");
  assert.equal(await page.evaluate(() => window.submissions), 1);

  const petals = page.locator("#flower-demo svg use");
  assert.equal(await petals.count(), 8);
  await page.click('[aria-label="More petals"]');
  await page.locator("output").filter({ hasText: "9" }).waitFor();
  assert.equal(await petals.count(), 9);
  assert.equal(await page.locator("#flower-demo mark").innerText(), "9");
  const flower = page.locator("#flower-demo");
  assert.ok(await flower.evaluate(el => el.querySelector("figure").offsetWidth === el.clientWidth),
    "The code and preview should use the full lesson width");
  assert.ok(await flower.evaluate(el => {
    const code = el.querySelector("pre").getBoundingClientRect();
    return el.querySelector(".example-preview").getBoundingClientRect().top > code.bottom;
  }));
  const copied = await copyExample(page, flower);
  assert.match(copied, /^import Floret\n\npetal\(34, 12\)\n\|> repeat\(9\)/);

  await page.emulateMedia({ reducedMotion: "reduce" });
  await page.click('.chapters [href*="topic=motion"]');
  await waitForChapter("Motion and timing");
  assert.equal(new URL(page.url()).searchParams.get("topic"), "motion");
  await checkMotion(page, "motion-bounce");
  await checkMotion(page, "motion-eight");
  await page.emulateMedia({ reducedMotion: "no-preference" });
  await page.goBack();
  await waitForChapter("Getting started");
  await page.goForward();
  await waitForChapter("Motion and timing");

  await page.click("#back-to-playground");
  await source.waitFor();
  assert.equal(await source.inputValue(), draft);
  assert.ok(await page.evaluate(() =>
    window.editorNode === document.querySelector("#source") &&
    window.previewNode === document.querySelector("#stage canvas")
  ));
  await page.goBack();
  await page.waitForSelector("#guide-content");
  await page.goForward();
  await source.waitFor();
  assert.equal(await source.inputValue(), draft);
  await source.fill(original);
}

async function checkMotion(page, id) {
  const motion = page.locator("#" + id);
  const frame = () => motion.locator("canvas").evaluate(canvas => canvas.toDataURL());
  const still = await frame();
  await motion.getByRole("button", { name: "Play" }).click();
  await page.waitForFunction(({ id, still }) =>
    document.getElementById(id).querySelector("canvas").toDataURL() !== still, { id, still });
  await motion.getByRole("button", { name: "Pause" }).click();
  const paused = await frame();
  await page.evaluate(() => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve))));
  assert.equal(await frame(), paused);
}

// Exercise the copy button without touching the system clipboard.
async function copyExample(page, example) {
  await page.evaluate(() => Object.defineProperty(navigator, "clipboard", {
    configurable: true, value: { writeText: async code => { window.copied = code; } }
  }));
  await example.getByRole("button", { name: "Copy code" }).click();
  const copied = await page.evaluate(() => {
    delete navigator.clipboard;
    return window.copied;
  });
  assert.equal(copied, await example.locator("pre code").textContent());
  return copied;
}

async function checkComparison(example, choices) {
  const pictures = new Set();
  const original = await example.locator("img").getAttribute("src");
  for (const [label, code] of choices) {
    const button = example.getByRole("button", { name: label, exact: true });
    await button.click();
    await example.getByRole("button", { name: label, exact: true, pressed: true }).waitFor();
    assert.ok((await example.locator("code").textContent()).includes(code));
    pictures.add(await example.locator("img").evaluate(async img => {
      await img.decode();
      return img.src;
    }));
  }
  assert.equal(pictures.size, choices.length);
  await example.getByRole("button", { name: choices[0][0], exact: true }).click();
  await example.getByRole("button", { name: choices[0][0], exact: true, pressed: true }).waitFor();
  assert.equal(await example.locator("img").getAttribute("src"), original);
}

async function checkInputs(page) {
  const frame = id => page.locator("#input-" + id + " canvas").evaluate(el => el.toDataURL());
  const twist = page.getByRole("slider", { name: "Twist" });
  const initial = await frame("pinwheel");
  const track = () => twist.evaluate(input => getComputedStyle(input).backgroundImage);
  const initialTrack = await track();
  await twist.press("End");
  assert.equal(await page.locator("#input-pinwheel output").innerText(), "1");
  assert.notEqual(await track(), initialTrack, "The slider track should follow its value");
  const twisted = await frame("pinwheel");
  assert.notEqual(twisted, initial);

  const eyes = page.locator("#input-eyes canvas");
  const centered = await frame("eyes");
  await eyes.press("ArrowLeft");
  const left = await frame("eyes");
  assert.notEqual(left, centered);
  await eyes.press("ArrowDown");
  assert.notEqual(await frame("eyes"), left);
  await eyes.hover({ position: { x: 8, y: 8 } });
  const upperLeft = await frame("eyes");
  const box = await eyes.boundingBox();
  await eyes.dispatchEvent("pointerdown", {
    pointerType: "touch", clientX: box.x + box.width - 8, clientY: box.y + box.height - 8
  });
  assert.notEqual(await frame("eyes"), upperLeft);

  const star = page.locator("#input-points");
  const points = star.getByRole("slider", { name: "Points" });
  const seven = await frame("points");
  const geometry = await star.getAttribute("data-reel");
  await points.press("End");
  await page.waitForFunction(old => document.querySelector("#input-points").dataset.reel !== old, geometry);
  assert.equal(await star.getByRole("slider").count(), 1);
  assert.equal(await points.inputValue(), "15");
  assert.notEqual(await frame("points"), seven);
  assert.equal(await frame("pinwheel"), twisted);

  const pulse = page.getByRole("button", { name: "A Pulse" });
  const toggle = page.getByRole("button", { name: "S Toggle" });
  const still = await frame("keys");
  await pulse.click();
  const matches = same => page.waitForFunction(({ still, same }) =>
    (document.querySelector("#input-keys canvas").toDataURL() === still) === same, { still, same });
  await matches(false);
  await matches(true);
  await pulse.press("s");
  assert.equal(await toggle.getAttribute("aria-pressed"), "true");
  await matches(false);
  await toggle.click();
  assert.equal(await toggle.getAttribute("aria-pressed"), "false");
  await matches(true);

  const viewport = page.viewportSize();
  await page.setViewportSize({ width: 390, height: 844 });
  assert.ok(await page.evaluate(() => document.body.scrollWidth <= innerWidth));
  assert.ok(await star.evaluate(el => el.querySelector("canvas").getBoundingClientRect().top >
    el.querySelector("input").getBoundingClientRect().bottom));
  await page.setViewportSize(viewport);
  assert.equal(await page.evaluate(() => window.submissions), 0);
}

export async function checkGuideEntry(page, url, checkReady) {
  await page.emulateMedia({ reducedMotion: "reduce" });
  await page.goto(url + "?page=guide&topic=data");
  await page.waitForSelector("#chapter-title");
  assert.equal(await page.locator("#chapter-title").innerText(), "Drawing values");
  assert.equal(await page.locator("#source").count(), 0);
  assert.equal(await page.evaluate(() => window.submissions), 0);
  await page.context().setOffline(true);
  await checkComparison(page.locator("#example-values"), [
    ["Discs", "|> draw()"], ["Labels", "Enum.map(&text/1)"], ["Bars", "Enum.map(&rect(1, &1))"]
  ]);
  await checkMotion(page, "motion-jellyfish");
  await page.emulateMedia({ reducedMotion: "no-preference" });
  const preview = JSON.parse(await page.locator("#motion-jellyfish").getAttribute("data-reel"));
  const copies = [];
  for (const id of ["types", "lettering", "jellyfish"]) {
    copies.push(await copyExample(page, page.locator("#example-" + id)));
  }
  assert.ok(copies[2].includes("%Jelly{}"));
  assert.ok(copies[2].includes("%Jelly{color: :gold, period: 4}"));
  const topics = ["data", "shapes", "layout", "paths", "color", "patterns", "masks", "noise", "motion", "inputs", "export", "editor"];
  for (const topic of topics) {
    if (topic !== "data") await page.click(".next-chapter");
    await page.waitForSelector(`.chapters [aria-current][href*="topic=${topic}"]`);
    const previews = page.locator(".example-preview img");
    const previewCounts = { data: 3, motion: 0, inputs: 0, editor: 0 };
    assert.equal(await previews.count(), previewCounts[topic] ?? 2);
    await previews.evaluateAll(images => Promise.all(images.map(img => img.decode())));
    assert.ok(await page.locator(".guide-example").evaluateAll(examples => examples.every(el => {
      const code = el.querySelector("pre");
      return code.textContent.startsWith("import Floret\n\n") && code.querySelector(".function") &&
        code.getBoundingClientRect().right <= el.querySelector(".example-preview").getBoundingClientRect().left;
    })));
    if (topic === "inputs") await checkInputs(page);
    if (topic === "layout") await checkComparison(page.locator("#example-layout"), [
      ["Grid", "in_grid("], ["Ring", "in_ring("], ["Spiral", "in_spiral("]
    ]);
    if (topic === "paths") await checkComparison(page.locator("#example-path"), [
      ["Straight", "smooth: false"], ["Smooth", "smooth: true"]
    ]);
    if (topic === "noise") await checkComparison(page.locator("#example-seed"), [
      ["Seed 5", "seed: 5"], ["Seed 13", "seed: 13"], ["Seed 21", "seed: 21"]
    ]);
  }
  await page.click(".previous-chapter");
  await page.waitForSelector("#example-snapshot");
  await page.click("#back-to-playground");
  await page.waitForSelector("#stage.loaded");
  assert.equal(await page.evaluate(() => window.submissions), 1);

  // Run the exact snippets in Popcorn, including a new protocol implementation.
  const results = [];
  for (const source of copies) {
    await page.locator("#source").fill(source);
    await page.click("#run");
    await checkReady();
    results.push(await page.evaluate(() => window.reel));
  }
  const [mixed, lettering, jellyfish] = results;
  const labels = reel => reel.shapes.filter(([kind]) => kind === "text").map(shape => shape[1]);
  assert.deepEqual(labels(mixed), ["8", "eight"]);
  assert.deepEqual(labels(lettering), ["I", "Elixir"]);
  assert.deepEqual(jellyfish.colors, preview.colors);
  assert.deepEqual(jellyfish.scene, preview.scene);
}
