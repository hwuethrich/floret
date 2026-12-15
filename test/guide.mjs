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
  assert.equal(await page.locator("#guide-view-host").getAttribute("data-pop-view"), "PipetteWeb.GuideLive");
  assert.equal(await page.title(), "Guide · Pipette");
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
  assert.ok(await flower.evaluate(el => {
    const code = el.querySelector("pre").getBoundingClientRect();
    return el.querySelector(".example-preview").getBoundingClientRect().top > code.bottom;
  }));
  // Capture a copy without touching the system clipboard.
  await page.evaluate(() => Object.defineProperty(navigator, "clipboard", {
    configurable: true, value: { writeText: async code => { window.copied = code; } }
  }));
  await flower.getByRole("button", { name: "Copy code" }).click();
  assert.equal(await page.evaluate(() => window.copied), await flower.locator("pre code").textContent());
  assert.match(await page.evaluate(() => window.copied), /^import Pipette\n\n34\n\|> petal\(12\)\n\|> repeat\(9\)/);
  await page.evaluate(() => { delete navigator.clipboard; });

  await page.emulateMedia({ reducedMotion: "reduce" });
  await page.click('.chapters [href*="topic=motion"]');
  await waitForChapter("Motion and interaction");
  assert.equal(new URL(page.url()).searchParams.get("topic"), "motion");
  for (const id of ["motion-bounce", "motion-eight"]) {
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
  await page.emulateMedia({ reducedMotion: "no-preference" });
  await page.goBack();
  await waitForChapter("Getting started");
  await page.goForward();
  await waitForChapter("Motion and interaction");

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

export async function checkGuideEntry(page, url) {
  await page.goto(url + "?page=guide&topic=data");
  await page.waitForSelector("#chapter-title");
  assert.equal(await page.locator("#chapter-title").innerText(), "Data to art");
  assert.equal(await page.locator("#source").count(), 0);
  assert.equal(await page.evaluate(() => window.submissions), 0);
  await page.context().setOffline(true);
  const topics = ["data", "shapes", "layout", "paths", "color", "patterns", "masks", "noise", "motion", "export", "editor"];
  for (const topic of topics) {
    if (topic !== "data") await page.click(".next-chapter");
    await page.waitForSelector(`.chapters [aria-current][href*="topic=${topic}"]`);
    const previews = page.locator(".example-preview img");
    assert.equal(await previews.count(), ["motion", "editor"].includes(topic) ? 0 : 2);
    await previews.evaluateAll(images => Promise.all(images.map(img => img.decode())));
    assert.ok(await page.locator(".guide-example").evaluateAll(examples => examples.every(el => {
      const code = el.querySelector("pre");
      return code.textContent.startsWith("import Pipette\n\n") && code.querySelector(".function") &&
        code.getBoundingClientRect().right <= el.querySelector(".example-preview").getBoundingClientRect().left;
    })));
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
}
