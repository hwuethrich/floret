import { preparePreview } from "../player/preview.js";
import { syncSlider } from "./sliders.js";

const clamp = n => Math.min(1, Math.max(0, n));
const arrows = { ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowUp: [0, -1], ArrowDown: [0, 1] };

// Drive Asobi's compiled motions on demand. Keep the guide's keys scoped
// to the lesson so a hidden tab or an editor shortcut cannot play them.
export const InputPreview = {
  mounted() {
    this.sliders = new Map();
    this.keys = new Map();
    this.pointer = { mouse_x: 0.5, mouse_y: 0.5 };
    this.updated();

    this.el.oninput = ({ target }) => {
      this.sliders.set(target.name, syncSlider(target));
      if (!target.closest("[data-rebuild]")) return this.paint();
      if (this.pending) return;
      this.pending = requestAnimationFrame(() => {
        this.pending = null;
        const controls = Array.from(this.el.querySelectorAll("[data-rebuild] input"));
        const values = Object.fromEntries(controls.map(input => [input.name, input.valueAsNumber]));
        this.pushEventTo(this.el, "adjust", { values });
      });
    };

    const canvas = this.el.querySelector(".pointer-canvas");
    if (canvas) {
      canvas.onpointerdown = canvas.onpointermove = event => {
        const box = canvas.getBoundingClientRect();
        this.pointer.mouse_x = clamp((event.clientX - box.left) / box.width);
        this.pointer.mouse_y = clamp((event.clientY - box.top) / box.height);
        this.paint();
      };
      canvas.onkeydown = event => {
        const delta = arrows[event.key];
        if (!delta) return;
        event.preventDefault();
        this.pointer.mouse_x = clamp(this.pointer.mouse_x + delta[0] / 10);
        this.pointer.mouse_y = clamp(this.pointer.mouse_y + delta[1] / 10);
        this.paint();
      };
    }

    const buttons = this.el.querySelectorAll("[data-key]");
    for (const button of buttons) {
      button.onclick = () => this.press(button);
      button.onkeydown = event => {
        if (event.repeat || event.ctrlKey || event.metaKey || event.altKey) return;
        for (const key of buttons) {
          if (key.dataset.key === event.key.toLowerCase()) key.click();
        }
      };
    }
  },

  updated() {
    this.draw = preparePreview(this.el).draw;
    for (const input of this.el.querySelectorAll("input")) {
      this.sliders.set(input.name, syncSlider(input));
    }
    this.paint();
  },

  paint() {
    this.draw(0, signal => {
      if (signal.slider) return this.sliders.get(signal.slider);
      if (signal.key) return this.keys.get(signal.key)?.value;
      return this.pointer[signal.from];
    });
  },

  press(button) {
    const key = button.dataset.key;
    const toggle = button.hasAttribute("aria-pressed");
    const on = button.getAttribute("aria-pressed") !== "true";
    if (toggle) button.setAttribute("aria-pressed", on);
    const previous = this.keys.get(key);
    if (previous) cancelAnimationFrame(previous.frame);
    const state = { value: previous?.value || 0 };
    this.keys.set(key, state);
    const start = performance.now();
    const from = state.value;
    const step = now => {
      const t = clamp((now - start) / 500);
      const ease = (1 - Math.cos(t * Math.PI)) / 2;
      state.value = toggle ? from + (Number(on) - from) * ease : (1 - t) ** 2;
      this.paint();
      if (t < 1) state.frame = requestAnimationFrame(step);
    };
    step(start);
  },

  destroyed() {
    cancelAnimationFrame(this.pending);
    for (const key of this.keys.values()) cancelAnimationFrame(key.frame);
  }
};
