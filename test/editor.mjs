import assert from "node:assert/strict";

// Run on the already loaded playground, with the browser offline.
export async function checkEditor(page) {
  const source = page.locator("#source");
  const popup = page.locator("#assist");
  const list = page.locator("#functions");
  const docs = page.locator("#function-doc");
  const selected = list.locator('[aria-selected="true"]');
  const header = "import Floret\n\n";
  const type = text => source.pressSequentially(text);

  const metrics = await page.locator("#source, #highlight").evaluateAll(layers =>
    layers.map(layer => {
      const { fontFamily, fontSize, lineHeight, tabSize, paddingTop } = getComputedStyle(layer);
      return [layer.offsetLeft, layer.offsetWidth, fontFamily, fontSize, lineHeight, tabSize, paddingTop];
    }));
  assert.deepEqual(metrics[0], metrics[1], "The syntax layer must line up with the textarea");

  const ellipse = await page.locator("#highlight .function").first().boundingBox();
  await page.mouse.move(ellipse.x + 6, ellipse.y + 5);
  await docs.waitFor();
  assert.match(await docs.innerText(), /Floret\.ellipse.*\nDraw an ellipse/);
  await page.mouse.move(0, 0);

  await source.fill(header);
  await type("dro");
  assert.match(await docs.innerText(), /Floret\.droplet\(height.*20\)/);
  await source.press("Tab");
  assert.equal(await source.inputValue(), header + "droplet()");

  await source.fill(header);
  await type("cir");
  assert.match(await selected.innerText(), /^circle/);
  assert.match(await docs.innerText(), /Floret\.circle\(radius.*10\)/);
  assert.equal(await source.getAttribute("aria-activedescendant"), await selected.getAttribute("id"));
  await source.press("Tab");
  assert.equal(await source.inputValue(), header + "circle()");
  assert.equal(await list.isVisible(), false);
  assert.equal(await docs.isVisible(), true);
  await source.press(process.platform === "darwin" ? "Meta+z" : "Control+z");
  assert.equal(await source.inputValue(), header + "cir");

  await source.fill(header + "circle(10) |> ");
  await type("sp");
  assert.match(await selected.innerText(), /^spin/);
  assert.match(await docs.innerText(), /clockwise: false/);
  await source.press("ArrowDown");
  assert.match(await docs.innerText(), /Floret\.space/);
  await source.press("ArrowUp");
  await source.press("Enter");
  await type("every: 3)");
  assert.equal(await source.inputValue(), header + "circle(10) |> spin(every: 3)");
  assert.equal(await popup.isVisible(), false);
  await source.press("ArrowLeft");
  await source.press("Control+Shift+Space");
  assert.match(await docs.innerText(), /Floret\.spin/);
  await source.press("Escape");
  assert.equal(await popup.isVisible(), false);

  await source.fill(header + "1..4 |> Enum");
  await type(".");
  assert.equal(await list.isVisible(), true);
  await type("ma");
  assert.match(await docs.innerText(), /Enum\.map\(enumerable, fun\)/);
  await list.locator('[role="option"]').first().click();
  await type("&cir");
  await source.press("Tab");
  await type("&1))");
  assert.equal(await source.inputValue(), header + "1..4 |> Enum.map(&circle(&1))");

  await source.fill("Floret.cir(25)");
  await source.evaluate((el, cursor) => el.setSelectionRange(cursor, cursor), "Floret.cir".length);
  await source.press("Control+Space");
  await source.press("Enter");
  assert.equal(await source.inputValue(), "Floret.circle(25)");
  assert.equal(await source.evaluate(el => el.selectionStart), "Floret.circle(".length);

  for (const literal of ['# cir', '"cir', ':cir', 'unknown.cir']) {
    await source.fill(header + literal);
    await source.press("Control+Space");
    assert.equal(await popup.isVisible(), false, literal);
  }

  await source.fill(header);
  assert.equal(await page.locator("#suggest").count(), 0);
  await source.press("Control+Space");
  await list.waitFor();
  await type("dra");
  assert.match(await docs.innerText(), /draw\(\[1, 2, 3\]/);
  await source.press("Escape");
  assert.equal(await source.inputValue(), header + "dra");

  await page.setViewportSize({ width: 390, height: 844 });
  await source.fill(":math");
  await type(".si");
  await list.waitFor();
  assert.match(await docs.innerText(), /:math\.sin/);
  const rect = await popup.boundingBox();
  assert.ok(rect.x >= 0 && rect.x + rect.width <= 390 && rect.y >= 0 && rect.y + rect.height <= 844);
  await source.press("Escape");
  await page.setViewportSize({ width: 1280, height: 800 });
  assert.equal(await page.evaluate(() => window.submissions), 0);
  assert.equal(await page.evaluate(() => window.calls), 1, "Only the first edit should notify LiveView");
}
