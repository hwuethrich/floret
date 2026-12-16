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

// Static hosts serve a directory index at playground/. Keep both LiveView
// routes at the same level so their relative links resolve identically.
function normalizeLocation() {
  const url = new URL(location.href);
  const root = new URL("../", import.meta.url).pathname;
  const playground = root + "playground";
  const page = url.searchParams.get("page");
  if (url.pathname === playground + "/" || url.pathname === playground + "/index.html") {
    url.pathname = playground;
  } else if (page === "playground" || page === "home") {
    // Preserve previously shared example and demo links.
    url.pathname = page === "playground" ? playground : root;
    url.searchParams.delete("page");
  }
  if (url.href !== location.href) history.replaceState(history.state, "", url);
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
  normalizeLocation();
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
