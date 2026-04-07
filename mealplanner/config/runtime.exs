import Config

config :mealplanner, MealplannerWeb.Endpoint,
  http: [ip: {0, 0, 0, 0}, port: 4000],
  secret_key_base: System.get_env("SECRET_KEY_BASE") || raise """
  environment variable SECRET_KEY_BASE is missing.
  You can generate one by calling: mix phx.gen.secret
  """,
  live_view: [signing_salt: System.get_env("LIVE_VIEW_SIGNING_SALT") || raise """
  environment variable LIVE_VIEW_SIGNING_SALT is missing.
  You can generate one by calling: mix phx.gen.secret
  """]

config :logger, level: :info
