import assert from "node:assert/strict";

export async function checkHome(page, url) {
  await page.setViewportSize({ width: 1280, height: 760 });
  await page.emulateMedia({ reducedMotion: "no-preference" });
  await page.goto(url);
  const home = page.locator("#logo-walkthrough");
  const source = page.locator("#source");
  const code = home.locator("code");
  const steps = home.locator(".logo-steps");
  const choose = async id => {
    await steps.locator('[phx-value-id="' + id + '"]').click();
    await page.waitForSelector('#logo-walkthrough[data-step="' + id + '"]');
  };

  await home.waitFor();
  assert.equal(await page.title(), "Pipette");
  assert.equal(await source.count(), 0);
  assert.equal(await page.evaluate(() => window.submissions), 0);
  await page.context().setOffline(true);
  const about = page.getByRole("region", { name: "About Pipette" });
  assert.match(await about.innerText(), /tech demo inspired by Asobi/);
  assert.match(await about.innerText(), /Popcorn runs Elixir and Phoenix LiveView in your browser/);
  const gallery = page.getByRole("region", { name: "Example sketches" });
  assert.equal(await gallery.getByRole("link").count(), 3);
  await gallery.locator("img").evaluateAll(images => Promise.all(images.map(image => image.decode())));

  const play = home.getByRole("button", { name: "Play", exact: true });
  const pause = home.getByRole("button", { name: "Pause", exact: true });
  assert.equal(await home.getAttribute("data-step"), "drop");
  await pause.waitFor();
  await page.waitForSelector('#logo-walkthrough[data-step="shade"]');
  await home.locator("#logo-transition img").waitFor();
  await home.locator("#logo-transition img").waitFor({ state: "detached" });
  assert.match(await code.textContent(), /drop\(86\)\n\|> colored\(/);
  await page.evaluate(() => Object.defineProperty(navigator, "clipboard", {
    configurable: true, value: { writeText: async code => { window.copied = code; } }
  }));
  await home.getByRole("button", { name: "Copy code" }).click();
  await play.waitFor();
  assert.equal(await page.evaluate(() => window.copied), await code.textContent());
  await page.evaluate(() => { delete navigator.clipboard; });
  await choose("fan");
  assert.equal(await home.locator("#logo-transition img").count(), 6);
  await choose("spin");
  await pause.waitFor();
  assert.equal(await home.locator("#logo-transition img").count(), 0);
  assert.equal(await home.locator(".copy-example [role=status]").textContent(), "");
  const slider = home.getByRole("slider", { name: "Speed" });
  await slider.waitFor();
  assert.equal(await home.getAttribute("data-step"), "interactive");
  await slider.press("End");
  const petals = home.getByRole("slider", { name: "Petals" });
  const waitForFlower = (count, seconds) => page.waitForFunction(([count, seconds]) => {
    const scene = JSON.parse(document.querySelector("#spinning-logo").dataset.reel).scene;
    return scene[1].every === seconds && scene[2][1].length === count;
  }, [count, seconds]);
  await waitForFlower(6, 4);
  assert.equal(await slider.inputValue(), "15");
  assert.equal(await steps.getByRole("button", { name: "Make it interactive", pressed: true }).count(), 1);
  await pause.click();
  const frame = () => home.locator("canvas").evaluate(canvas => canvas.toDataURL());
  const paused = await frame();
  await slider.press("Home");
  await waitForFlower(6, 60);
  assert.equal(await slider.inputValue(), "1");
  assert.equal(await frame(), paused);
  await petals.press("End");
  await waitForFlower(16, 60);
  assert.notEqual(await frame(), paused);
  await page.emulateMedia({ reducedMotion: "reduce" });
  await play.waitFor();

  const drawings = new Set();
  for (const [id, line] of [
    ["drop", "drop(86)"], ["shade", "around: {-9.6, 5, 44}"],
    ["fan", "|> repeat(6)\n|> in_fan()"], ["spin", "|> spin(every: 12)"]
  ]) {
    await choose(id);
    await play.waitFor();
    assert.equal(await home.locator("#logo-transition > *").count(), 0);
    assert.ok((await code.textContent()).includes(line));
    assert.equal(await steps.getByRole("button", { pressed: true }).count(), 1);
    assert.equal(await home.locator(".edit-logo").getAttribute("href"), "?page=playground&logo=" + id);
    if (id !== "spin") {
      drawings.add(await home.locator("img").evaluate(async img => {
        await img.decode();
        return img.src;
      }));
    }
  }
  assert.equal(drawings.size, 3);
  const still = await frame();
  await play.click();
  await page.waitForFunction(still => document.querySelector("#spinning-logo canvas").toDataURL() !== still, still);
  await pause.click();
  const angle = await frame();
  await choose("interactive");
  await play.waitFor();
  assert.equal(await frame(), angle);
  assert.match(await code.textContent(), /petals = slider\(:petals, 3\.\.16, default: 6\)/);
  assert.match(await code.textContent(), /\|> spin\(every: 60 \/ value\(rpm\)\)$/);
  assert.equal(await slider.inputValue(), "5");
  assert.equal(await petals.inputValue(), "6");

  const logo = await code.textContent();
  await home.locator(".edit-logo").click();
  await page.waitForSelector("#stage.loaded");
  assert.equal(await source.inputValue(), logo);
  assert.equal(await page.locator("#details").innerText(), "6 shapes · Interactive");
  await page.locator("#preview").getByRole("slider", { name: "Speed" }).waitFor();

  const draft = logo + "\n# keep this edit";
  await source.fill(draft);
  await page.click("#masthead .wordmark");
  await home.waitFor();
  await page.goBack();
  await source.waitFor();
  assert.equal(await source.inputValue(), draft);
  await page.goForward();
  await home.waitFor();
  await page.setViewportSize({ width: 375, height: 812 });
  assert.ok(await page.evaluate(() => document.body.scrollWidth <= innerWidth));
  assert.ok(await slider.evaluate(input => input.getBoundingClientRect().right < innerWidth));
  await steps.getByRole("button", { name: "Add a gradient" }).press("Enter");
  await home.locator('[phx-value-id="shade"][aria-pressed="true"]').waitFor();
  const shade = await code.textContent();
  await home.locator(".edit-logo").click();
  await page.locator("#details").filter({ hasText: "1 shape · Still" }).waitFor();
  assert.equal(await source.inputValue(), shade);
  await page.click("#examples");
  await page.click("#restore");
  assert.equal(await source.inputValue(), draft);

  await page.click("#masthead .wordmark");
  await page.click("#home-masthead .guide-link");
  await page.waitForSelector("#flower-demo");
  await page.click("#guide-masthead .wordmark");
  await page.click("#home-masthead .launch-link");
  await source.waitFor();
  assert.equal(await source.inputValue(), draft);
  assert.equal(await page.evaluate(() => window.submissions), 2);

  // Gallery links reuse the same offline editor and keep a recoverable draft.
  for (const id of ["lace", "type_rings", "tunnel"]) {
    const previous = await page.locator("#details").innerText();
    await page.click("#masthead .wordmark");
    await gallery.locator(`a[href="?page=playground&example=${id}"]`).click();
    const example = page.locator(`[data-example="${id}"]`);
    await page.waitForFunction(last => document.querySelector("#details").innerText !== last, previous);
    assert.equal(await source.inputValue(), await example.getAttribute("data-source"));
  }
  assert.equal(await page.evaluate(() => window.submissions), 5);
  await page.click("#examples");
  await page.click("#restore");
  assert.equal(await source.inputValue(), draft);
}
