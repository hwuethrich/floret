import { bindKeys } from "../player/keyboard.js";
import { bindPointer, preparePreview } from "../player/preview.js";
import { syncSlider } from "./sliders.js";

// Drive Asobi's compiled motions on demand.
export const InputPreview = {
  mounted() {
    this.sliders = new Map();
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
    if (canvas) bindPointer(canvas, this.pointer, () => this.paint());
  },

  updated() {
    const { draw, reacts } = preparePreview(this.el);
    this.draw = draw;
    this.keys ??= bindKeys(this.el, reacts, () => this.paint());
    for (const input of this.el.querySelectorAll("input")) {
      this.sliders.set(input.name, syncSlider(input));
    }
    this.paint();
  },

  paint() {
    this.draw(0, signal => {
      if (signal.slider) return this.sliders.get(signal.slider);
      if (signal.key) return this.keys.read(signal.key);
      return this.pointer[signal.from];
    });
  },

  destroyed() {
    cancelAnimationFrame(this.pending);
    this.keys?.destroy();
  }
};
