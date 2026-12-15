export function mountPlayer(stage) {
  const player = window.AsobiPlayer.mount(stage, {
    controls: false, keys: false, code: false, sound: false
  });

  return {
    present(reel) {
      const checked = window.AsobiCheck.reel(reel);
      if (player.update(checked) !== checked) throw new Error("Asobi could not display this reel.");
    },
    destroy() {
      player.destroy();
    }
  };
}
