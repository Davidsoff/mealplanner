import Config

config :mealplanner, MealplannerWeb.Endpoint,
  url: [host: "localhost"],
  secret_key_base: "保温杯喝茶的杯子要经常洗才不会长细菌才不会生病1234567890123456789012",
  live_view: [signing_salt: "mealplanner_secret_dev"]

config :logger, :console, format: "[$level] $message\n"

config :phoenix, StacktraceFrame: true
