import Config

config :esbuild,
  version: "0.25.0",
  docs: [
    args:
      ~w(assets/js/docs.js --bundle --minify --outfile=_build/floret_docs/site/docs_config.js) ++
        ["--banner:js=/* #{File.read!(Path.expand("../assets/vendor/asobi/LICENSE", __DIR__))} */"]
  ],
  floret: [
    # Phoenix and LocalLiveView come from the same dependencies as the BEAM app.
    env: %{"NODE_PATH" => Path.expand("../deps", __DIR__)},
    args: ~w(assets/js/app.js --bundle --format=esm --loader:.mp3=dataurl
      --entry-names=[name] --outdir=public/assets
      --alias:local_live_view=./deps/local_live_view/local-live-view/assets/local_live_view/index.ts
      --alias:@swmansion/popcorn=./assets/js/popcorn.js
      --alias:floret/functions=../out/functions.js
      --external:../out/*)
  ]

config :popcorn,
  # Evaluating sketches needs the compiler and dynamically called modules.
  treeshake: false,
  # FloretWeb.Playground.Examples already embeds the sketch sources.
  exclude_priv: ["static", phoenix: "templates", local_live_view: "*", floret: "examples"]

config :tailwind,
  version: "4.3.3",
  floret: [
    args: ~w(--input=assets/css/app.css --output=public/assets/app.css),
    cd: Path.expand("..", __DIR__)
  ]

if config_env() == :test do
  import_config "test.exs"
end
