import { Socket } from "phoenix";
import { LiveSocket } from "phoenix_live_view";
import { LLVEngine } from "local_live_view";

import "../vendor/asobi/check.js";
import "../vendor/asobi/paint.js";
import "../vendor/asobi/screen.js";
import "../vendor/asobi/player.js";

import { MotionPreview } from "./hooks/examples.js";
import { Bloom, Garden, Snippet } from "./hooks/home.js";
import { Editor } from "./hooks/editor.js";
import { Player } from "./hooks/player.js";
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
    if (this.page === page) return;
    this.page = page;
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

// Static hosts serve a directory index at playground/. Keep both LiveView
// routes at the same level so their relative links resolve identically.
function normalizePlaygroundPath() {
  const url = new URL(location.href);
  const playground = new URL("../playground", import.meta.url).pathname;
  if (url.pathname === playground + "/" || url.pathname === playground + "/index.html") {
    url.pathname = playground;
    history.replaceState(history.state, "", url);
  }
}

// GitHub Pages needs one navigation through the worker to isolate the document.
async function isolatePage() {
  const workers = navigator.serviceWorker;
  if (!workers) throw new Error("Use HTTPS or localhost and allow service workers, or serve COOP and COEP headers.");
  const previous = workers.controller;
  const registration = await workers.register(new URL("../isolation.js", import.meta.url));
  if (previous) {
    // Returning visitors may have a worker that only handles the homepage.
    // Registering the same URL can return before the update check finishes.
    await registration.update();
    if (previous === workers.controller && (registration.installing || registration.waiting)) {
      await new Promise(resolve => workers.addEventListener("controllerchange", resolve, { once: true }));
    }
    if (previous === workers.controller && performance.getEntriesByType("navigation")[0]?.type === "reload") {
      throw new Error("The service worker could not isolate this page.");
    }
  } else {
    await workers.ready;
  }
  location.reload();
}

async function boot() {
  if (!window.crossOriginIsolated) return isolatePage();
  if (typeof SharedArrayBuffer === "undefined") throw new Error("This browser needs SharedArrayBuffer support.");
  normalizePlaygroundPath();
  // LocalLiveView routes this page's channels to Popcorn inside the worker.
  const hooks = { Editor, Player, SketchControls, Navigation, Bloom, Garden, Snippet, MotionPreview };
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
  // Stop the splash animation so the error reads as final.
  document.querySelector("#splash")?.toggleAttribute("data-failed", true);
  startup.textContent = "Could not start Floret. " + error.message + " " + help;
});
