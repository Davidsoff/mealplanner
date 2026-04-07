defmodule MealplannerWeb.Endpoint do
  use Phoenix.Endpoint, otp_app: :mealplanner

  @session_options [
    store: :cookie,
    key: "_mealplanner_key",
    signing_salt: "mealplanner_salt",
    same_site: "Lax"
  ]

  socket "/live", Phoenix.LiveView.Socket,
    websocket: [connect_info: [session: @session_options]],
    longpoll: false

  socket "/phoenix/live_reload/socket", Phoenix.LiveReloader.Socket
  plug Phoenix.LiveReloader.Channel
  plug Phoenix.LiveReloader.Code

  plug Phoenix.CodeReloader

  plug Phoenix.LiveView.Static

  plug Plug.Static,
    at: "/",
    from: :mealplanner,
    gzip: false,
    only: MealplannerWeb.Endpoint.static_paths()

  if code_reloading? do
    socket "/phoenix/live_reload/socket", Phoenix.LiveReloader.Socket
    plug Phoenix.LiveReloader.Endpoint
  end

  plug Plug.RequestId
  plug Plug.Telemetry, event_prefix: [:phoenix, :endpoint]

  plug Plug.Parsers,
    parsers: [:urlencoded, :multipart, :json],
    pass: ["*/*"],
    json_decoder: Phoenix.json_library()

  plug Plug.MethodOverride
  plug Plug.Head
  plug Plug.Session, @session_options
  plug MealplannerWeb.Router
end
