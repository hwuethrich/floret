import { Socket } from "phoenix";
import { LiveSocket } from "phoenix_live_view";
import { LLVEngine } from "local_live_view";

import "../vendor/asobi/check.js";
import "../vendor/asobi/paint.js";
import "../vendor/asobi/screen.js";
import "../vendor/asobi/player.js";

import { CodeExample, MotionPreview } from "./hooks/examples.js";
import { InputPreview } from "./hooks/input_preview.js";
import { Bloom, Garden, Snippet } from "./hooks/home.js";
import { Playground } from "./hooks/playground.js";
import { SketchControls } from "./hooks/sliders.js";

const Navigation = {
  mounted() {
    document.querySelector("link[rel=icon]").href = this.el.dataset.mark;
    this.syncPage(false);
  },

  updated() {
    this.syncPage(true);
  },

  syncPage(focus) {
    const { page } = this.el.dataset;
    document.title = {
      home: "Floret",
      playground: "Floret · Elixir playground",
      guide: "Guide · Floret"
    }[page];
    if (focus) {
      this.el.querySelector("#" + page + "-page").focus({ preventScroll: true });
      window.scrollTo(0, 0);
    }
  }
};

async function boot() {
  if (!window.crossOriginIsolated) {
    // Hosts with COOP and COEP skip this. On GitHub Pages the first visit
    // needs one new navigation through the worker to isolate the document.
    const workers = navigator.serviceWorker;
    if (!workers || workers.controller) {
      throw new Error("Use HTTPS or localhost and allow service workers, or serve COOP and COEP headers.");
    }
    await workers.register(new URL("../isolation.js", import.meta.url));
    await workers.ready;
    location.reload();
    return;
  }
  if (typeof SharedArrayBuffer === "undefined") throw new Error("This browser needs SharedArrayBuffer support.");
  // LocalLiveView routes this page's channels to Popcorn inside the worker.
  const hooks = { Playground, SketchControls, Navigation, CodeExample, InputPreview, Bloom, Garden, Snippet, MotionPreview };
  const live = new LiveSocket("/live", Socket, { hooks });
  const assetsUrl = new URL("../out/", import.meta.url).href;
  const engine = LLVEngine.create(live, { assetsUrl });
  live.connect();
  engine.connect();
}

const startup = document.querySelector("#startup");
const help = "Check the Popcorn files and isolation headers, then reload the page.";
boot().then(() => {
  // LLV boots asynchronously and reports worker startup failures to the console.
  setTimeout(() => {
    if (startup.isConnected) startup.textContent = "Still starting Floret. " + help;
  }, 15000);
}).catch(error => {
  startup.textContent = "Could not start Floret. " + error.message + " " + help;
});
