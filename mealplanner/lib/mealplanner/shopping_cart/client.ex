defmodule Mealplanner.ShoppingCart.Client do
  @moduledoc """
  Client module that delegates to the configured shopping cart provider.
  """

  alias Mealplanner.ShoppingCart.Provider

  defdelegate fetch_shopping_list(meal_plans), to: Provider, via: get_provider()

  defdelegate add_to_cart(items), to: Provider, via: get_provider()

  defp get_provider do
    provider = Provider.get_provider()
    {provider, :fetch_shopping_list, 1}
  end
end
