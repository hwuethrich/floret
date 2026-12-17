# Browser tests need a build and Chrome: mix test --only browser (see docs/development.md).
ExUnit.start(exclude: [:browser])

Application.put_env(:phoenix_test, :base_url, FloretWeb.StaticServer.start_link!())
