import { CodeExample, playback, prepareMotion } from "./examples.js";

// Only send changes to a discrete choice. The LiveView owns the code and picture.
export const Snippet = {
  ...CodeExample,
  mounted() {
    CodeExample.mounted.call(this);
    const el = this.el;
    const change = (target, value) => this.pushEvent("change", {
      demo: el.dataset.demo, index: Number(target.dataset.index), value
    });
    const limits = target => ({
      min: Number(target.ariaValueMin), max: Number(target.ariaValueMax),
      value: Number(target.ariaValueNow)
    });
    const clamp = (n, { min, max }) => Math.max(min, Math.min(max, n));
    let drag;

    el.addEventListener("click", event => {
      const target = event.target.closest("[data-next]");
      if (target) change(target, Number(target.dataset.next));
    });
    el.addEventListener("keydown", event => {
      const target = event.target;
      if (!target.matches(".scrub")) return;
      const range = limits(target);
      const { min, max, value } = range;
      const next = {
        ArrowRight: value + 1, ArrowUp: value + 1, ArrowLeft: value - 1, ArrowDown: value - 1,
        Home: min, End: max, PageUp: value + 5, PageDown: value - 5
      }[event.key];
      if (next !== undefined) {
        event.preventDefault();
        change(target, clamp(next, range));
      }
    });
    el.addEventListener("pointerdown", event => {
      if (event.button !== 0 || !event.isPrimary || !event.target.matches(".scrub")) return;
      const target = event.target;
      target.focus({ preventScroll: true });
      el.setPointerCapture(event.pointerId);
      const range = limits(target);
      drag = { target, x: event.clientX, range, last: range.value, moved: false };
    });
    el.addEventListener("pointermove", event => {
      if (!drag || !el.hasPointerCapture(event.pointerId)) return;
      const dx = event.clientX - drag.x;
      const { min, max, value } = drag.range;
      const pixels = Math.min(10, 260 / (max - min));
      const next = clamp(value + Math.round(dx / pixels), drag.range);
      if (Math.abs(dx) >= 4) drag.moved = true;
      if (drag.last !== next) {
        drag.last = next;
        change(drag.target, next);
      }
    });
    el.addEventListener("pointerup", event => {
      if (!drag || !el.hasPointerCapture(event.pointerId)) return;
      const { min, max, value } = drag.range;
      if (!drag.moved) change(drag.target, value === max ? min : value + 1);
      drag = null;
    });
    el.addEventListener("lostpointercapture", () => { drag = null; });
  }
};

// Keep the angle when a change of shape or speed replaces the reel.
export const Bloom = {
  mounted() {
    this.turn = 0;
    this.updated();
    let last = 0;
    this.player = playback(this.el, this.el.querySelector("button"), time => {
      this.turn = (this.turn + (time - last) / this.period) % 1;
      last = time;
      this.draw(this.turn * this.period);
    });
  },

  updated() {
    const reel = JSON.parse(this.el.dataset.reel);
    this.period = reel.scene[1].every;
    this.draw = prepareMotion(this.el, reel);
    this.draw(this.turn * this.period);
  },

  destroyed() { this.player.destroy(); }
};

export const Pool = {
  mounted() {
    const water = this.el.querySelector(".water");
    const canvas = water.querySelector("canvas");
    const ctx = canvas.getContext("2d");
    const status = this.el.querySelector("[role=status]");
    // Each skin is the guide's real Pipette drawing. Reuse five small canvases
    // even when the visitor fills the pool with swimmers.
    const skins = JSON.parse(this.el.dataset.swimmers).map(reel => {
      const sprite = document.createElement("canvas");
      sprite.width = 210;
      sprite.height = 360;
      const picture = window.AsobiPaint.prepare(window.AsobiCheck.reel(reel));
      const context = sprite.getContext("2d");
      return (t) => {
        picture.draw(context, sprite.width, sprite.height, { t });
        return sprite;
      };
    });
    const swimmers = [];
    let time = 0;
    let pointer;
    const current = { x: .5, y: .5, weight: 0 };
    function add(x, y, scale) {
      if (swimmers.length >= 12) swimmers.shift();
      const index = (swimmers.at(-1)?.index ?? -1) + 1;
      swimmers.push({ x, y, scale, index });
      status.textContent = swimmers.length + " jellyfish";
    }
    add(.13, .43, .87);
    add(.34, .68, .68);
    add(.53, .39, 1);
    add(.72, .64, .75);
    add(.89, .37, .56);

    const draw = seconds => {
      const dt = seconds - time;
      time = seconds;
      const { width, height } = canvas;
      if (!width || !height) return;
      ctx.clearRect(0, 0, width, height);

      // Ease toward the pointer, then drift back to the original positions.
      const amount = 1 - Math.exp(-6 * dt);
      if (pointer) {
        current.x += (pointer.x - current.x) * amount;
        current.y += (pointer.y - current.y) * amount;
      }
      current.weight += ((pointer ? 1 : 0) - current.weight) * amount;

      ctx.lineWidth = height / 300;
      for (let i = 0; i < 24; i++) {
        const rise = (i * .73 + time / (6 + i % 9)) % 1;
        const x = width * ((i * .39) % 1 + .015 * Math.sin(time + i));
        ctx.strokeStyle = "rgba(177, 199, 255, " + .25 * Math.sin(Math.PI * rise) + ")";
        ctx.beginPath();
        ctx.arc(x, height * (1 - rise), height * (.004 + .004 * (i % 4)), 0, 2 * Math.PI);
        ctx.stroke();
      }

      const sprites = new Map();
      for (const { x, y, scale, index } of swimmers) {
        const style = index % skins.length;
        if (!sprites.has(style)) sprites.set(style, skins[style](time));
        const size = scale * Math.min(height * .49, width * .31);
        const phase = time * .75 + index * 2;
        const sway = Math.sin(phase);
        const dx = (current.x - x) * current.weight * .09;
        const dy = (current.y - y) * current.weight * .14;
        ctx.save();
        ctx.translate(width * (x + dx) + size * .13 * sway, height * (y + dy) + size * .09 * Math.cos(phase));
        ctx.rotate(.14 * sway + 2 * dx);
        ctx.drawImage(sprites.get(style), -size * .5, -size * .86, size, size * 1.72);
        ctx.restore();
      }
    };

    const position = event => {
      const box = water.getBoundingClientRect();
      return { x: (event.clientX - box.left) / box.width, y: (event.clientY - box.top) / box.height };
    };
    water.onpointermove = event => { pointer = position(event); };
    water.onpointerleave = () => { pointer = null; };
    water.onclick = event => {
      const { x, y } = event.detail ? position(event) : { x: .2 + Math.random() * .6, y: .5 };
      add(Math.min(.94, Math.max(.06, x)), Math.min(.78, Math.max(.25, y)), .55 + Math.random() * .35);
      draw(time);
    };
    this.resize = new ResizeObserver(() => {
      const scale = Math.min(2, devicePixelRatio);
      canvas.width = water.clientWidth * scale;
      canvas.height = water.clientHeight * scale;
      draw(time);
    });
    this.resize.observe(water);
    this.player = playback(water, this.el.querySelector(".motion-toggle"), draw);
  },

  destroyed() {
    this.player.destroy();
    this.resize.disconnect();
  }
};
