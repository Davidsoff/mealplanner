defmodule Mealplanner.ShoppingCart.Provider do
  @moduledoc """
  Behaviour for shopping cart providers that aggregate ingredients from meal plans
  and add them to retailer carts.

  ## Implementing a New Provider

  To add support for a new retailer, implement this behaviour with the following steps:

  1. Create a new module (e.g., `Mealplanner.ShoppingCart.AlbertHeijn`)
  2. Implement all callbacks
  3. Add configuration to `config/config.exs`
  4. Set the provider in application config or runtime configuration

  ## Example: Albert Heijn Provider

  ```elixir
  defmodule Mealplanner.ShoppingCart.AlbertHeijn do
    @behaviour Mealplanner.ShoppingCart.Provider

    @impl true
    def fetch_shopping_list(meal_plans) do
      # Aggregate ingredients from meal plans
      # Convert to Albert Heijn product format
      ingredients = Mealplanner.ShoppingCart.Aggregator.aggregate(meal_plans)
      Enum.map(ingredients, &to_ah_product/1)
    end

    @impl true
    def add_to_cart(items) do
      # Call Albert Heijn API
      # Return :ok or {:error, reason}
    end

    defp to_ah_product(ingredient) do
      # Map ingredient to Albert Heijn product ID
    end
  end
  ```

  ## Example: Picnic Provider

  ```elixir
  defmodule Mealplanner.ShoppingCart.Picnic do
    @behaviour Mealplanner.ShoppingCart.Provider

    @impl true
    def fetch_shopping_list(meal_plans) do
      ingredients = Mealplanner.ShoppingCart.Aggregator.aggregate(meal_plans)
      Enum.map(ingredients, &to_picnic_item/1)
    end

    @impl true
    def add_to_cart(items) do
      # Call Picnic API
    end

    defp to_picnic_item(ingredient) do
      # Map ingredient to Picnic item
    end
  end
  ```

  ## Configuration

  In `config/config.exs`:

  ```elixir
  config :mealplanner, :shopping_cart_provider,
    adapter: Mealplanner.ShoppingCart.AlbertHeijn
  ```

  Or at runtime:

  ```elixir
  Application.put_env(:mealplanner, :shopping_cart_provider,
    adapter: Mealplanner.ShoppingCart.Picnic)
  ```
  """

  @type shopping_item :: %{
          name: String.t(),
          quantity: number(),
          unit: String.t(),
          recipe_path: String.t()
        }

  @type cart_result :: :ok | {:error, String.t()}

  @doc """
  Fetches the aggregated shopping list from meal plans.

  Takes a list of `MealPlan.t()` structs and returns a list of
  aggregated shopping items with quantities combined where possible.

  Returns a list of maps with:
  - `:name` - The ingredient name
  - `:quantity` - The total quantity needed
  - `:unit` - The unit of measurement
  - `:recipe_path` - Source recipe for reference
  """
  @callback fetch_shopping_list([Mealplanner.MealPlan.t()]) :: [shopping_item()]

  @doc """
  Adds items to the retailer's cart.

  Takes a list of shopping items (as returned by `fetch_shopping_list/1`)
  and attempts to add them to the user's cart with the configured retailer.

  Returns `:ok` on success or `{:error, reason}` on failure.
  """
  @callback add_to_cart([shopping_item()]) :: cart_result()

  @doc """
  Returns the provider name for display purposes.
  """
  @callback name() :: String.t()

  @doc """
  Validates that the provider is properly configured and can make API calls.
  """
  @callback health_check() :: :ok | {:error, String.t()}

  @doc """
  Convenience function to get the configured provider module.
  """
  def get_provider do
    Application.get_env(:mealplanner, :shopping_cart_provider, [])
    |> Keyword.get(:adapter, Mealplanner.ShoppingCart.StubProvider)
  end

  @doc """
  Convenience wrapper to fetch shopping list using the configured provider.
  """
  defdelegate fetch_shopping_list(meal_plans), to: __MODULE__.Client

  @doc """
  Convenience wrapper to add items to cart using the configured provider.
  """
  defdelegate add_to_cart(items), to: __MODULE__.Client
end
