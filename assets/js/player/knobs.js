// Asobi exposes a normalized range input for each slider in the reel.
// Keep the renderer in charge of playback, including in standalone HTML.
export function configureKnobs(stage, knobs, { reset, playground }) {
  for (const input of stage.querySelectorAll(".asobi-knobs input")) {
    const spec = knobs[input.getAttribute("aria-label")];
    if (!spec) continue;
    const linked = playground && spec.linked;
    input.closest("label").style.display = linked ? "none" : "";
    input.step = spec.step;
    if (linked || reset) {
      input.value = spec.position;
      input.dispatchEvent(new Event("input"));
    }
  }
}
