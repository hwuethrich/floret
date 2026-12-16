# Used by "mix format"
[
  import_deps: [:phoenix],
  plugins: [Phoenix.LiveView.HTMLFormatter, Styler],
  subdirectories: ["priv/examples"],
  inputs: [
    "{mix,.formatter}.exs",
    "{config,docs,lib,test}/**/*.{ex,exs,heex}"
  ]
]
