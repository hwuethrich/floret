import Config

config :esbuild,
  version: "0.25.0",
  live: [
    args: ~w(assets/live.js --bundle --format=esm --minify
      --alias:@swmansion/popcorn=./index.mjs --external:./index.mjs)
  ]

config :popcorn,
  # Evaluating sketches needs the compiler and dynamically called modules.
  treeshake: false,
  # PipetteWeb.Playground.Examples already embeds the sketch sources.
  exclude_priv: ["static", phoenix: "templates", local_live_view: "*", pipette: "examples"]
