import { Socket } from "phoenix";
import { LiveSocket } from "phoenix_live_view";
import { LLVEngine } from "local_live_view";

import "../vendor/asobi/check.js";
import "../vendor/asobi/paint.js";
import "../vendor/asobi/screen.js";
import "../vendor/asobi/player.js";

import { MotionPreview } from "./hooks/examples.js";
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
      playground: "Floret · Elixir playground"
    }[page];
    if (focus) {
      this.el.querySelector("#" + page + "-page").focus({ preventScroll: true });
      window.scrollTo(0, 0);
    }
  }
};

// Preserve old in-app guide bookmarks, including sites served under a prefix.
function learnChapter(topic) {
  switch (topic) {
    case "data": return "drawing-with-data.html";
    case "inputs": return "interaction.html";
    case "motion": return "motion.html";
    case "layout":
    case "patterns": return "patterns.html";
    case "paths":
    case "noise": return "patterns.html#draw-a-landscape-from-points";
    case "masks": return "drawing-with-data.html#teach-draw-about-a-jellyfish";
    case "export":
    case "editor": return "your-first-flower.html#edit-and-save";
    default: return "your-first-flower.html";
  }
}

async function boot() {
  const params = new URLSearchParams(location.search);
  if (params.get("page") === "guide") {
    location.replace("doc/" + learnChapter(params.get("topic")));
    return;
  }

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
  const hooks = { Playground, SketchControls, Navigation, Bloom, Garden, Snippet, MotionPreview };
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
