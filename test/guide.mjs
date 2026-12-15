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
  assert.match(await page.evaluate(() => window.copied), /^import Pipette\n\npetal.*\n\|> repeat\(9\)/);
  await page.evaluate(() => { delete navigator.clipboard; });

  await page.emulateMedia({ reducedMotion: "reduce" });
  await page.click('.chapters [href*="topic=motion"]');
  await waitForChapter("Motion and interaction");
  assert.equal(new URL(page.url()).searchParams.get("topic"), "motion");
  const motion = page.locator("#guide-motion");
  const frame = () => motion.locator("canvas").evaluate(canvas => canvas.toDataURL());
  const still = await frame();
  await motion.getByRole("button", { name: "Play" }).click();
  await page.waitForFunction(previous => document.querySelector("#guide-motion canvas").toDataURL() !== previous, still);
  await motion.getByRole("button", { name: "Pause" }).click();
  const paused = await frame();
  await page.evaluate(() => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve))));
  assert.equal(await frame(), paused);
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

export async function checkGuideEntry(page, url) {
  await page.goto(url + "?page=guide&topic=data");
  await page.waitForSelector("#chapter-title");
  assert.equal(await page.locator("#chapter-title").innerText(), "Data to art");
  assert.equal(await page.locator("#source").count(), 0);
  assert.equal(await page.evaluate(() => window.submissions), 0);
  await page.context().setOffline(true);
  for (const topic of ["data", "shapes", "layout", "color", "motion", "export", "editor"]) {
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
    if (topic === "layout") {
      const layout = page.locator("#example-layout");
      const pictures = new Set();
      for (const name of ["grid", "ring", "spiral"]) {
        await layout.locator(`[phx-value-layout="${name}"]`).click();
        await layout.locator(`[phx-value-layout="${name}"][aria-pressed=true]`).waitFor();
        assert.ok((await layout.locator("code").textContent()).includes(`in_${name}(`));
        pictures.add(await layout.locator("img").getAttribute("src"));
      }
      assert.equal(pictures.size, 3);
    }
  }
  await page.click(".previous-chapter");
  await page.waitForSelector("#example-snapshot");
  await page.click("#back-to-playground");
  await page.waitForSelector("#stage.loaded");
  assert.equal(await page.evaluate(() => window.submissions), 1);
}
