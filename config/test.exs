import Config

config :logger, level: :warning

# The browser tests use the installed Chrome. Set CHROME_BIN to run another Chromium.
config :playwright, :test,
  launch_options: if(chrome = System.get_env("CHROME_BIN"), do: [executable_path: chrome], else: [channel: "chrome"]),
  action_timeout: 15_000,
  navigation_timeout: 30_000
