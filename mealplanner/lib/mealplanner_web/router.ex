defmodule MealplannerWeb.Router do
  use MealplannerWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {MealplannerWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  scope "/", MealplannerWeb do
    pipe_through :browser

    get "/", PageController, :home
    live "/welcome", WelcomeLive
  end
end
