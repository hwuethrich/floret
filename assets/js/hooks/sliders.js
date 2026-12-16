function syncSlider(input) {
  const progress = (input.valueAsNumber - input.min) / (input.max - input.min);
  input.style.setProperty("--fill", progress * 100 + "%");
  input.nextElementSibling.value = input.value;
}

// Show the value immediately, then send at most one snapshot per browser frame.
// The source stays in LiveView until the next explicit Run.
export const SketchControls = {
  mounted() {
    this.updated();
    this.el.addEventListener("input", event => {
      const input = event.target;
      syncSlider(input);
      if (this.frame) return;
      this.frame = requestAnimationFrame(() => {
        this.frame = null;
        const inputs = Array.from(this.el.querySelectorAll("input"));
        this.pushEvent(this.el.dataset.onChange, {
          revision: this.revision,
          values: Object.fromEntries(inputs.map(node => [node.name, node.valueAsNumber]))
        });
      });
    });
  },

  updated() {
    const revision = Number(this.el.dataset.revision);
    if (this.revision !== revision) {
      cancelAnimationFrame(this.frame);
      this.frame = null;
      this.revision = revision;
    }
    for (const input of this.el.querySelectorAll("input")) syncSlider(input);
  },

  destroyed() { cancelAnimationFrame(this.frame); }
};
