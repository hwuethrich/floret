import { CodeExample, MotionPreview } from "./examples.js";
import { InputPreview } from "./input_preview.js";
import { Bloom, Pool, Snippet } from "./home.js";
import { SketchControls } from "./sliders.js";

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
      home: "Pipette",
      playground: "Pipette · Elixir playground",
      guide: "Guide · Pipette"
    }[page];
    if (focus) {
      this.el.querySelector("#" + page + "-page").focus({ preventScroll: true });
      window.scrollTo(0, 0);
    }
  }
};

async function boot() {
  if (!window.crossOriginIsolated || typeof SharedArrayBuffer === "undefined") {
    throw new Error("Use localhost or HTTPS with COOP: same-origin and COEP: require-corp.");
  }
  const [{ LiveSocket, Socket, LLVEngine }, { Playground }] = await Promise.all([
    import("./out/live.js"), import("./playground.js")
  ]);
  // LocalLiveView routes this page's channels to Popcorn inside the worker.
  const hooks = { Playground, SketchControls, Navigation, CodeExample, InputPreview, Bloom, Pool, Snippet, MotionPreview };
  const live = new LiveSocket("/live", Socket, { hooks });
  const assetsUrl = new URL("./out/", import.meta.url).href;
  const engine = LLVEngine.create(live, { assetsUrl });
  live.connect();
  engine.connect();
}

const startup = document.querySelector("#startup");
const help = "Check the Popcorn files and isolation headers, then reload the page.";
boot().then(() => {
  // LLV boots asynchronously and reports worker startup failures to the console.
  setTimeout(() => {
    if (startup.isConnected) startup.textContent = "Still starting Pipette. " + help;
  }, 15000);
}).catch(error => {
  startup.textContent = "Could not start Pipette. " + error.message + " " + help;
});
