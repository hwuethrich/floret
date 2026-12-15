import { updateWithSpeed } from "./speed.js";

export function mountPlayer(preview) {
  const stage = preview.querySelector("#stage");
  const download = preview.querySelector("#download");
  const player = window.AsobiPlayer.mount(stage, {
    controls: false, keys: false, code: false, knobs: true, sound: true
  });

  let speedControl;

  function present({ reel, file, speedSlider }) {
    const checked = window.AsobiCheck.reel(reel);
    speedControl?.remove();
    speedControl = null;
    if (speedSlider) speedControl = updateWithSpeed(player, checked, stage);
    else if (player.update(checked) !== checked) throw new Error("Asobi could not display this reel.");
    if (download.href) URL.revokeObjectURL(download.href);
    download.removeAttribute("href");
    download.hidden = !file;
    if (file) {
      download.href = URL.createObjectURL(new Blob([file.data], { type: file.mime }));
      download.download = file.name;
      download.textContent = file.mime === "text/html" ? "Download HTML" : "Download SVG";
    }
    stage.classList.add("loaded");
    const swatches = new Map();
    for (const [r, g, b] of reel.colors) {
      // An animated fill can have many opacity samples of the same color.
      const rgb = `rgb(${r},${g},${b})`;
      if (swatches.has(rgb)) continue;
      const swatch = document.createElement("i");
      swatch.style.backgroundColor = rgb;
      swatch.title = "#" + [r, g, b].map(x => x.toString(16).padStart(2, "0")).join("");
      swatches.set(rgb, swatch);
      if (swatches.size === 12) break;
    }
    preview.querySelector("#swatches").replaceChildren(...swatches.values());
    const details = describe(reel, speedSlider);
    preview.querySelector("#details").textContent = details;
    stage.setAttribute("aria-label", details);
  }

  return {
    present,
    destroy() {
      speedControl?.remove();
      if (download.href) URL.revokeObjectURL(download.href);
      player.destroy();
    }
  };
}

function describe(reel, speedSlider) {
  let count = 0;
  let interactive = false;
  const periods = new Set();
  function visit(node) {
    if (!node) return;
    switch (node[0]) {
      case "draw": count++; return;
      case "group": case "tiles": node[1].forEach(visit); return;
      case "move": visit(node[3]); return;
      case "frames":
        periods.add(node[2]);
        // A transform track shares a child. For full scenes, describe the
        // first frame so a shape is never counted once per animation frame.
        if (node[5]) visit(node[5]);
        else reel.frames[node[1]][0].forEach(visit);
        return;
      case "word": periods.add(node[1].every); break;
      case "react": interactive = true; break;
    }
    visit(node[2]);
  }
  visit(reel.scene);
  const loop = periods.size === 1 ? `${[...periods][0]}s loop` : periods.size ? "Animated" : "Still";
  const motion = interactive || speedSlider ? "Interactive" : loop;
  if (!count) return motion;
  const noun = count === 1 ? "shape" : "shapes";
  return `${count} ${noun} · ${motion}`;
}
