import Config

config :mealplanner, MealplannerWeb.Endpoint,
  root: Path.relative_to(__DIR__, ".."),
  static_paths: ~w(assets fonts images favicon.ico robots.txt)

config :logger, :console,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

config :phoenix, :json_library, Jason

config :phoenix, :template_engines,
  heex: Phoenix.HTML.Engine

config :phoenix_live_view,
  debug_heex_annotations: true,
  enable_expensive_runtime_checks: true

config :ex_unit, capture_log: true
