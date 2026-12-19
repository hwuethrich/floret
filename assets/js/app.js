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

// LocalLiveView writes history entries without state, so save the scroll
// position in the current entry here. Back and Forward return to an entry
// with its position. A link creates a new entry and starts at the top.
const Navigation = {
  mounted() {
    document.querySelector("link[rel=icon]").href = this.el.dataset.mark;
    this.controls = new AbortController();
    const { signal } = this.controls;
    // Browsers limit how often a page may replace history state.
    let timer;
    window.addEventListener("scroll", () => {
      clearTimeout(timer);
      timer = setTimeout(() => this.saveScroll(), 150);
    }, { passive: true, signal });
    // Save a position right before a click can navigate away from it.
    document.addEventListener("click", () => {
      clearTimeout(timer);
      this.saveScroll();
    }, { capture: true, signal });
    this.syncPage(false);
  },

  destroyed() {
    this.controls.abort();
  },

  // Only while the page that scrolled is still shown, so a late timer never
  // writes into the entry of the next page.
  saveScroll() {
    if (this.el.dataset.page !== this.page) return;
    history.replaceState({ ...history.state, scroll: window.scrollY }, "", location.href);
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
      examples: "Floret · Examples",
      playground: "Floret · Playground"
    }[page];
    if (focus) {
      this.el.querySelector("#" + page + "-page").focus({ preventScroll: true });
      window.scrollTo(0, history.state?.scroll ?? 0);
    }
  }
};

// Static hosts serve a directory index at playground/ and examples/. Keep all
// LiveView routes at the same level so their relative links resolve identically.
function normalizePagePath() {
  const url = new URL(location.href);
  for (const name of ["playground", "examples"]) {
    const page = new URL("../" + name, import.meta.url).pathname;
    if (url.pathname === page + "/" || url.pathname === page + "/index.html") {
      url.pathname = page;
      history.replaceState(history.state, "", url);
    }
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
  normalizePagePath();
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
