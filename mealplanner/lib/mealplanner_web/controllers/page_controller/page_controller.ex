defmodule MealplannerWeb.PageController do
  use MealplannerWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
