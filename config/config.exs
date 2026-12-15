import Config

config :popcorn,
  # Code.eval_string/3 needs the compiler and dynamically called modules.
  treeshake: false,
  # PipetteWeb.Playground.Examples already embeds the sketch sources.
  exclude_priv: ["static", phoenix: "templates", local_live_view: "*", pipette: "examples"]

config :esbuild,
  version: "0.25.0",
  live: [
    args: ~w(assets/live.js --bundle --format=esm --minify
      --alias:@swmansion/popcorn=./index.mjs --external:./index.mjs)
  ]
