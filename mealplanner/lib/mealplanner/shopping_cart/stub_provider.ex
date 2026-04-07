defmodule Mealplanner.ShoppingCart.StubProvider do
  @moduledoc """
  Stub provider for testing the shopping cart integration.

  This provider does not make any real API calls. Instead, it:
  - Returns sample shopping items for development/testing
  - Logs cart additions without actually adding items
  - Always returns :ok for cart operations

  Use this for:
  - Unit testing without external dependencies
  - Development without retailer API credentials
  - UI development before backend integration
  """

  @behaviour Mealplanner.ShoppingCart.Provider

  @impl true
  def name, do: "Stub Provider (Testing)"

  @impl true
  def fetch_shopping_list(meal_plans) when is_list(meal_plans) do
    sample_items = [
      %{name: "Eggs", quantity: 12, unit: "pcs", recipe_path: "recipes/breakfast/scrambled-eggs"},
      %{name: "Bread", quantity: 1, unit: "loaf", recipe_path: "recipes/breakfast/toast"},
      %{name: "Milk", quantity: 1, unit: "liter", recipe_path: "recipes/breakfast/cereal"},
      %{name: "Chicken breast", quantity: 500, unit: "g", recipe_path: "recipes/lunch/grilled-chicken"},
      %{name: "Rice", quantity: 300, unit: "g", recipe_path: "recipes/lunch/grilled-chicken"},
      %{name: "Salad mix", quantity: 200, unit: "g", recipe_path: "recipes/lunch/salad"},
      %{name: "Pasta", quantity: 400, unit: "g", recipe_path: "recipes/dinner/spaghetti"},
      %{name: "Tomato sauce", quantity: 500, unit: "ml", recipe_path: "recipes/dinner/spaghetti"},
      %{name: "Cheese", quantity: 200, unit: "g", recipe_path: "recipes/dinner/spaghetti"}
    ]

    IO.puts("[StubProvider] Generating sample shopping list for #{length(meal_plans)} meal plans")

    sample_items
  end

  @impl true
  def add_to_cart(items) when is_list(items) do
    IO.puts("[StubProvider] Stub: Would add #{length(items)} items to cart")
    Enum.each(items, fn item ->
      IO.puts("  - #{item.quantity} #{item.unit} #{item.name}")
    end)
    :ok
  end

  @impl true
  def health_check do
    IO.puts("[StubProvider] Health check: OK (always returns OK)")
    :ok
  end
end
