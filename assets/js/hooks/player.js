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
    this.player.destroy();
  }
};
