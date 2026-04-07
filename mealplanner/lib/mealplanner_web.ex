defmodule MealplannerWeb do
  @moduledoc false

  def router do
    quote do
      use Phoenix.Router, helpers: false

      import Plug.Conn
      import Phoenix.Controller
      import Phoenix.LiveView.Router
    end
  end

  @doc """
  The root layout template for LiveView pages.
  """
  def live_view_root do
    quote do
      use MealplannerWeb.Layouts, :root

      @moduledoc """
      Wrapper for LiveView root layout.
      """
    end
  end

  defmacro __using__(which) when is_atom(which) do
    apply(__MODULE__, which, [])
  end
end
