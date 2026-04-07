import Config

config :mealplanner, MealplannerWeb.Endpoint,
  url: [host: "localhost"],
  cache_static_manifest: "priv/static/cache_manifest.json",
  live_view: [signing_salt: "mealplanner_secret"]

config :mealplanner, MealplannerWeb.Endpoint,
  http: [ip: {0, 0, 0, 0}, port: 4000],
  server: true

config :esbuild,
  version: "0.17.11",
  mealplanner: [
    args:
      ~w(js/app.js --bundle --target=es2017 --outdir=../priv/static/assets --external:/fonts/* --external:/images/*),
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => Path.expand("../deps", __DIR__)}
  ]

config :tailwind,
  version: "3.4.0",
  mealplanner: [
    args: ~w(
      --config=tailwind.config.js
      --input=css/app.css
      --output=../priv/static/assets/app.css
    ),
    cd: Path.expand("../assets", __DIR__)
  ]

config :logger, :console,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

config :phoenix, :json_library, Jason

config :mealplanner, :shopping_cart_provider,
  adapter: Mealplanner.ShoppingCart.StubProvider

import_config "#{config_env()}.exs"
