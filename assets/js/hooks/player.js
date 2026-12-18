import { mountPlayer } from "../player/index.js";

export const Player = {
  mounted() {
    this.player = mountPlayer(this.el);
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
    // PROTOTYPE: frames of a live simulation, acknowledged with the input since the last one.
    this.handleEvent("player:frame", payload => {
      const ack = this.player.frame(payload);
      if (ack) this.pushEvent("sim:ack", ack);
    });
  },

  updated() {
    this.player.sync();
  },

  destroyed() {
    this.player.destroy();
  }
};
