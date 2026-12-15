import { playback, prepareMotion } from "./examples.js";

const reduced = matchMedia("(prefers-reduced-motion: reduce)");
const ease = "cubic-bezier(.2,.7,.3,1)";
const unfoldMs = 880;

// Keep the outgoing frame just long enough to blend into the new LiveView DOM.
function snapshot(frame) {
  const image = frame.querySelector("img, canvas");
  return image instanceof HTMLCanvasElement ? image : image.cloneNode();
}

// Unfold copies of the actual shaded drop, using the sketch's dimensions.
function fanOut(layer, drop, { count, scale, distance }) {
  const pose = angle => `rotate(${angle}deg) translateY(${distance * 100}%) scale(${scale})`;
  for (let i = 0; i < count; i++) {
    const petal = drop.cloneNode();
    layer.append(petal);
    petal.animate([
      { transform: "rotate(0deg) translateY(0%) scale(1)", opacity: i ? 0 : 1, easing: ease },
      { transform: pose(0), opacity: 1, offset: .34, easing: ease },
      { transform: pose(i * 360 / count) }
    ], { duration: unfoldMs, fill: "forwards" });
  }
}

function transition(root, previous, from) {
  const layer = root.querySelector("#logo-transition");
  for (const animation of layer.getAnimations()) animation.cancel();
  layer.replaceChildren();
  if (reduced.matches || !previous) return;

  const source = root.querySelector(".logo-code");
  const showLines = { clipPath: ["inset(0 0 calc(100% - max(3lh, var(--offset))) 0)", "inset(0)"] };
  for (const pre of source.children) pre.animate(showLines, { duration: 410, easing: ease });
  root.querySelector(".step-tip, #logo-controls").animate(
    { opacity: [0, 1], transform: ["translateY(7px)", "translateY(0)"] },
    { duration: 380, easing: ease }
  );

  const next = root.querySelector(".logo-frame > img, #spinning-logo");
  const to = root.dataset.step;
  // Spin and interactive share a running clock and the same canvas.
  if (next.id === "spinning-logo" && (from === "fan" || previous instanceof HTMLCanvasElement)) return;

  const unfold = from === "shade" && to === "fan";
  if (unfold) fanOut(layer, previous, JSON.parse(root.dataset.fan));
  else layer.append(previous);

  // For the same silhouette, fading only the top layer keeps the drop opaque.
  const timing = unfold ? { delay: unfoldMs, duration: 100 } : { duration: 480, easing: ease };
  const sameDrop = [from, to].every(id => id === "shade" || id === "drop");
  if (!sameDrop) next.animate({ opacity: [0, 1] }, { ...timing, fill: "backwards" });
  const fade = layer.animate({ opacity: [1, 0] }, timing);
  fade.onfinish = () => layer.replaceChildren();
}

export const LogoWalkthrough = {
  mounted() {
    const toggle = this.el.querySelector("#logo-playback");
    this.player = playback(this.el, toggle, this.step());
    this.el.addEventListener("click", event => {
      const step = event.target.closest(".logo-steps button")?.getAttribute("phx-value-id");
      if (step) this.selected = step;
      if (step === "interactive" && this.current === step) this.hold();
      if (step === "spin" || step === "interactive") this.player.autoplay();
      else if (step || event.target.closest(".copy-example")) this.player.pause();
    });
    this.el.querySelector(".logo-code").addEventListener("pointerdown", this.player.pause);
  },

  beforeUpdate() {
    if (!reduced.matches) this.previous = snapshot(this.el.querySelector(".logo-frame"));
  },

  updated() {
    if (this.current !== this.el.dataset.step) {
      const from = this.current;
      this.player.restart(this.step());
      transition(this.el, this.previous, from);
    } else if (this.current === "interactive") {
      this.prepareFlower();
    }
    this.previous = null;
  },

  // Carry the fraction of a turn across changes to both period and geometry.
  // A paused flower can gain petals without changing its angle.
  prepareFlower() {
    const canvas = this.el.querySelector("[data-reel]");
    if (!canvas) {
      this.turn = 0;
      this.draw = null;
      return;
    }
    const reel = JSON.parse(canvas.dataset.reel);
    this.period = reel.scene[1].every;
    this.draw = prepareMotion(canvas, reel);
    this.draw(this.turn * this.period);
  },

  step() {
    const { step, next } = this.el.dataset;
    const seconds = Number(this.el.dataset.seconds);
    this.current = step;
    const active = this.el.querySelector(".logo-steps [aria-pressed=true]");
    this.prepareFlower();
    const holder = this.el.querySelector("#logo-controls");
    let last = 0;
    let held = false;
    this.hold = null;
    if (holder) {
      this.hold = () => {
        held = true;
        active.style.removeProperty("--progress");
      };
      if (this.selected === step) this.hold();
      holder.addEventListener("pointerdown", this.hold);
      holder.addEventListener("focusin", this.hold);
      holder.addEventListener("input", this.hold);
    }
    let advancing = false;

    // Frame playback stays in the browser between step or slider changes.
    return elapsed => {
      if (advancing) return;
      if (this.draw) {
        this.turn = (this.turn + (elapsed - last) / this.period) % 1;
        last = elapsed;
        this.draw(this.turn * this.period);
      }
      if (held) return;
      active.style.setProperty("--progress", Math.min(1, elapsed / seconds));
      if (elapsed >= seconds) {
        advancing = true;
        this.pushEvent("step", { id: next });
      }
    };
  },

  destroyed() { this.player.destroy(); }
};
