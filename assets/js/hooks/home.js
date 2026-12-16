import { playback, preparePreview } from "../player/preview.js";
import { CodeExample } from "./examples.js";

// Only send changes to a discrete choice. The LiveView owns the code and picture.
export const Snippet = {
  ...CodeExample,
  mounted() {
    CodeExample.mounted.call(this);
    const el = this.el;
    const change = (target, value) => this.pushEvent(el.dataset.onChange, {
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
    this.draw = preparePreview(this.el, reel).draw;
    this.draw(this.turn * this.period);
  },

  destroyed() { this.player.destroy(); }
};

// The playground sketch draws one row. Render it once per frame and reuse
// its cells for the extra flowers, including when several share a color.
export const Garden = {
  mounted() {
    const soil = this.el.querySelector(".soil");
    const canvas = soil.querySelector("canvas");
    const ctx = canvas.getContext("2d");
    const status = this.el.querySelector("[role=status]");
    const reel = window.AsobiCheck.reel(JSON.parse(this.el.dataset.reel));
    const picture = window.AsobiPaint.prepare(reel);
    const count = Number(this.el.dataset.count);
    const strip = document.createElement("canvas");
    const row = strip.getContext("2d");
    const flowers = Array.from({ length: count }, (_, i) => ({
      cell: i, x: (i + .5) / count, scale: 1, bend: 0
    }));
    let next = 0;
    let time = 0;
    let pointer;
    const announce = () => { status.textContent = flowers.length + " flowers"; };
    announce();

    const draw = seconds => {
      const dt = seconds - time;
      time = seconds;
      const { width, height } = canvas;
      if (!width || !height) return;
      ctx.clearRect(0, 0, width, height);
      picture.draw(row, strip.width, strip.height, { t: time });

      // A little drifting pollen between the stems.
      ctx.fillStyle = "#ffed9c";
      for (let i = 0; i < 36; i++) {
        const phase = i * 3 + time * .8;
        const x = width * (i * .618 % 1) + height * .04 * Math.sin(phase);
        const y = height * (.48 + .39 * Math.cos(i * 2) + .08 * Math.sin(phase * .65));
        ctx.globalAlpha = .46 + .32 * Math.sin(phase);
        ctx.beginPath();
        ctx.arc(x, y, height * (.003 + i % 3 * .002), 0, 2 * Math.PI);
        ctx.fill();
      }
      ctx.globalAlpha = 1;

      const cellWidth = strip.width / count;
      for (const flower of flowers) {
        // Reserve space on either side for the head to sway, even at phone widths.
        const size = height * flower.scale;
        const edge = size * .29;
        const x = Math.min(width - edge, Math.max(edge, flower.x * width));
        const dx = pointer == null ? 0 : (x - pointer * width) / height;
        const wind = .65 * dx * Math.exp(-10 * dx * dx);
        flower.bend += (wind - flower.bend) * (1 - Math.exp(-7 * dt));
        const progress = flower.planted == null ? 1 : Math.min(1, (time - flower.planted) / .55);
        const h = size * (1 - .9 * (1 - progress) ** 3);
        const w = h * cellWidth / strip.height;
        ctx.save();
        ctx.translate(x, height + 1);
        ctx.rotate(flower.bend);
        ctx.drawImage(strip, flower.cell * cellWidth, 0, cellWidth, strip.height, -w / 2, -h, w, h);
        ctx.restore();
      }
    };

    const position = event => {
      const box = soil.getBoundingClientRect();
      return { x: (event.clientX - box.left) / box.width, y: (event.clientY - box.top) / box.height };
    };
    soil.onpointermove = event => { pointer = position(event).x; };
    soil.onpointerleave = () => { pointer = undefined; };
    soil.onclick = event => {
      const { x, y } = event.detail ? position(event) : { x: .1 + Math.random() * .8, y: .3 };
      if (flowers.length >= 12) flowers.shift();
      flowers.push({
        cell: next++ % count,
        x,
        scale: Math.min(1, Math.max(.38, 1.2 - y)),
        bend: 0,
        planted: this.player.playing ? time : null
      });
      announce();
      draw(time);
    };
    this.resize = new ResizeObserver(() => {
      const scale = Math.min(2, devicePixelRatio);
      canvas.width = soil.clientWidth * scale;
      canvas.height = soil.clientHeight * scale;
      // Whole cells avoid drawing a fractional pixel from the next flower.
      const cellWidth = Math.ceil(canvas.height * reel.view[2] / reel.view[3] / count);
      strip.width = count * cellWidth;
      strip.height = Math.round(strip.width * reel.view[3] / reel.view[2]);
      draw(time);
    });
    this.resize.observe(soil);
    this.player = playback(soil, this.el.querySelector(".motion-toggle"), draw);
  },

  destroyed() {
    this.player.destroy();
    this.resize.disconnect();
  }
};
