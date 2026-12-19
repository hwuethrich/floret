import { mountPlayer } from "../player/index.js";

export const Player = {
  mounted() {
    this.player = mountPlayer(this.el);
    // Running an example from the examples page fills the window, and leaving
    // the playground restores it. Clicking the button runs the same commands
    // as the user would, including the inert editor and header.
    const expand = wanted => {
      if (this.el.classList.contains("expanded") !== wanted) this.el.querySelector("#expand").click();
    };
    // Opened from the examples page, the preview is an overlay: closing it
    // with Escape or the close button goes back to the examples. JS commands
    // keep the attribute across LiveView patches.
    this.handleEvent("player:expand", ({ overlay }) => {
      if (overlay) this.js().setAttribute(this.el, "data-overlay", "");
      expand(true);
    });
    this.handleEvent("player:collapse", () => {
      this.js().removeAttribute(this.el, "data-overlay");
      expand(false);
    });
    // LiveView applies the class a frame after the click, and other classes
    // change meanwhile, so only a change from expanded to collapsed counts.
    let expanded = this.el.classList.contains("expanded");
    this.overlay = new MutationObserver(() => {
      const was = expanded;
      expanded = this.el.classList.contains("expanded");
      if (was && !expanded && this.el.hasAttribute("data-overlay")) {
        this.js().removeAttribute(this.el, "data-overlay");
        history.back();
      }
    });
    this.overlay.observe(this.el, { attributes: true, attributeFilter: ["class"] });
    this.handleEvent("player:render", payload => {
      const { request_id } = payload;
      try {
        this.player.present(payload);
      } catch (error) {
        this.pushEvent(this.el.dataset.onError, { request_id, message: error.message });
        return;
      }
      this.pushEvent(this.el.dataset.onRendered, { request_id });
    });
    // Frames of a running simulation, acknowledged with the input since the
    // previous one. A frame the player rejects ends the simulation.
    this.handleEvent("player:frame", payload => {
      let ack;
      try {
        ack = this.player.frame(payload);
      } catch (error) {
        this.pushEvent("sim:error", { frame: payload.frame, message: error.message });
        return;
      }
      if (ack) this.pushEvent("sim:ack", ack);
    });
  },

  updated() {
    this.player.sync();
  },

  destroyed() {
    this.overlay.disconnect();
    this.player.destroy();
  }
};
