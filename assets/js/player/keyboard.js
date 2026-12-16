// The guide and API reference share the same controls. Keep events inside
// the focused example so the same letter can appear in multiple sketches.
export function bindKeys(element, reacts, redraw) {
  const keys = new Map();
  for (const button of element.querySelectorAll("button[data-key]")) {
    const name = button.dataset.key.toLowerCase();
    const trigger = reacts.find(r => r.turn === "key" && r.key.toLowerCase() === name);
    const key = { button, trigger, value: 0 };
    keys.set(name, key);
    button.onclick = () => press(key);
  }
  if (!keys.size) return;

  const visibility = new IntersectionObserver(entries => {
    if (entries.at(-1).isIntersecting) return;
    for (const key of keys.values()) if (key.trigger) reset(key);
    redraw();
  });
  visibility.observe(element);

  function keydown(event) {
    if (event.ctrlKey || event.metaKey || event.altKey || event.isComposing) return;
    if (!event.target.matches("canvas, button[data-key]")) return;
    const key = keys.get(event.key === " " ? "space" : event.key.toLowerCase());
    if (!key) return;
    event.preventDefault();
    event.stopPropagation();
    if (!event.repeat) key.button.click();
  }
  element.addEventListener("keydown", keydown);

  function reset(key) {
    cancelAnimationFrame(key.frame);
    key.value = 0;
    key.button.removeAttribute("data-active");
    if (key.button.hasAttribute("aria-pressed")) key.button.setAttribute("aria-pressed", "false");
  }

  function press(key) {
    // Focus can scroll the preview back into view before its observer fires.
    const { top, bottom } = element.getBoundingClientRect();
    if (bottom <= 0 || top >= innerHeight) return;
    const { button, trigger, value } = key;
    const toggle = button.hasAttribute("aria-pressed");
    const on = button.getAttribute("aria-pressed") !== "true";
    if (toggle) button.setAttribute("aria-pressed", on);
    else button.setAttribute("data-active", "");

    // by(key(...)) and by(toggle(...)) supply a fraction. A when_pressed
    // trigger instead drives the motion's own clock, in seconds.
    cancelAnimationFrame(key.frame);
    const start = performance.now();
    const offset = trigger && toggle ? value : 0;
    const end = trigger && !on ? Math.ceil(offset / trigger.length) * trigger.length : trigger?.length;
    function tick(now) {
      const elapsed = Math.max(0, now - start) / 1000;
      if (trigger) {
        key.value = offset + elapsed;
        if ((toggle && on) || key.value < end) key.frame = requestAnimationFrame(tick);
        else reset(key);
      } else {
        const t = Math.min(1, elapsed * 2);
        const ease = (1 - Math.cos(t * Math.PI)) / 2;
        key.value = toggle ? value + (Number(on) - value) * ease : (1 - t) ** 2;
        if (t < 1) key.frame = requestAnimationFrame(tick);
        else button.removeAttribute("data-active");
      }
      redraw();
    }
    tick(start);
  }

  return {
    read: name => keys.get(name.toLowerCase())?.value,
    destroy() {
      visibility.disconnect();
      element.removeEventListener("keydown", keydown);
      for (const key of keys.values()) {
        key.button.onclick = null;
        cancelAnimationFrame(key.frame);
      }
    }
  };
}
