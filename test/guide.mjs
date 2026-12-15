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

  await page.click('.chapters [href*="topic=motion"]');
  await waitForChapter("Motion and interaction");
  assert.equal(new URL(page.url()).searchParams.get("topic"), "motion");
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
  await page.click(".next-chapter");
  await page.waitForFunction(() => document.querySelector("#chapter-title").innerText === "Shapes and layers");
  await page.click("#back-to-playground");
  await page.waitForSelector("#stage.loaded");
  assert.equal(await page.evaluate(() => window.submissions), 1);
}
