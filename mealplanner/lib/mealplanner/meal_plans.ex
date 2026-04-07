defmodule Mealplanner.MealPlans do
  @moduledoc """
  Context module for managing meal plans.
  """

  alias Mealplanner.MealPlan
  alias Mealplanner.MealPlanStore

  @type constraints :: %{
          optional(:servings) => pos_integer(),
          optional(:tags) => [String.t()],
          optional(:max_cook_time) => pos_integer(),
          optional(:exclude_recipes) => [String.t()],
          optional(:meal_types) => [MealPlan.meal_type()]
        }

  @doc """
  Creates a new empty meal plan for the given date.
  """
  @spec create_meal_plan(Date.t()) :: {:ok, MealPlan.t()} | {:error, term()}
  def create_meal_plan(date) when is_struct(date, Date) do
    case MealPlanStore.get(date) do
      {:ok, _existing} ->
        {:error, :already_exists}

      {:error, :not_found} ->
        meal_plan = MealPlan.new(date)
        MealPlanStore.put_sync(meal_plan)
        {:ok, meal_plan}
    end
  end

  @doc """
  Adds a meal to an existing or new meal plan for the given date.
  """
  @spec add_meal_to_plan(Date.t(), String.t(), MealPlan.meal_type()) ::
          {:ok, MealPlan.t()} | {:error, term()}
  def add_meal_to_plan(date, recipe_path, meal_type)
      when is_struct(date, Date) and is_binary(recipe_path) do
    unless MealPlan.valid_meal_type?(meal_type) do
      return({:error, :invalid_meal_type})
    end

    meal_plan =
      case MealPlanStore.get(date) do
        {:ok, existing} -> existing
        {:error, :not_found} -> MealPlan.new(date)
      end

    new_meal = %{recipe_path: recipe_path, meal_type: meal_type}

    updated_plan = %{meal_plan | meals: meal_plan.meals ++ [new_meal]}
    MealPlanStore.put_sync(updated_plan)
    {:ok, updated_plan}
  end

  @doc """
  Removes a meal from the meal plan for the given date.
  """
  @spec remove_meal_from_plan(Date.t(), String.t()) ::
          {:ok, MealPlan.t()} | {:error, term()}
  def remove_meal_from_plan(date, recipe_path)
      when is_struct(date, Date) and is_binary(recipe_path) do
    case MealPlanStore.get(date) do
      {:ok, meal_plan} ->
        updated_meals = Enum.reject(meal_plan.meals, &(&1.recipe_path == recipe_path))
        updated_plan = %{meal_plan | meals: updated_meals}
        MealPlanStore.put_sync(updated_plan)
        {:ok, updated_plan}

      {:error, :not_found} ->
        {:error, :not_found}
    end
  end

  @doc """
  Returns the meal plan for a specific date.
  """
  @spec get_meal_plan_for_date(Date.t()) :: {:ok, MealPlan.t()} | {:error, :not_found}
  def get_meal_plan_for_date(date) when is_struct(date, Date) do
    MealPlanStore.get(date)
  end

  @doc """
  Returns meal plans for a date range (week).
  """
  @spec get_meal_plan_for_week(Date.t(), Date.t()) :: [MealPlan.t()]
  def get_meal_plan_for_week(start_date, end_date)
      when is_struct(start_date, Date) and is_struct(end_date, Date) do
    MealPlanStore.get_range(start_date, end_date)
  end

  @doc """
  Deletes a meal plan for the given date.
  """
  @spec delete_meal_plan(Date.t()) :: :ok | {:error, :not_found}
  def delete_meal_plan(date) when is_struct(date, Date) do
    case MealPlanStore.get(date) do
      {:ok, _meal_plan} ->
        MealPlanStore.delete_sync(date)
        :ok

      {:error, :not_found} ->
        {:error, :not_found}
    end
  end

  @doc """
  Generates a weekly meal plan with randomization and constraint satisfaction.

  Options:
  - :servings - Filter recipes by serving size
  - :tags - Filter recipes by tags (must match at least one)
  - :max_cook_time - Maximum cooking time in minutes
  - :exclude_recipes - Recipe paths to exclude
  - :meal_types - Which meal types to fill (default: [:breakfast, :lunch, :dinner])

  The algorithm:
  1. Fetches all available recipes
  2. Filters by constraints
  3. Randomly assigns recipes to slots for 7 days
  4. Avoids repeating the same recipe within 3 days
  """
  @spec generate_weekly_plan(Date.t(), constraints()) :: {:ok, [MealPlan.t()]} | {:error, term()}
  def generate_weekly_plan(start_date, constraints \\ %{}) do
    meal_types = Map.get(constraints, :meal_types, MealPlan.default_meal_types())

    recipes = fetch_available_recipes(constraints)

    if Enum.empty?(recipes) do
      {:error, :no_recipes_available}
    else
      plans = generate_plans_for_days(start_date, recipes, meal_types, constraints)
      {:ok, plans}
    end
  end

  defp fetch_available_recipes(constraints) do
    recipes =
      case Code.ensure_loaded?(Mealplanner.Recipes) do
        true ->
          Mealplanner.Recipes.list_recipes()
          |> filter_recipes_by_constraints(constraints)

        false ->
          []
      end

    case recipes do
      [] -> []
      _ -> recipes
    end
  end

  defp filter_recipes_by_constraints(recipes, constraints) do
    Enum.filter(recipes, fn recipe ->
      passes_constraints?(recipe, constraints)
    end)
  end

  defp passes_constraints?(recipe, constraints) do
    cond do
      constraints[:servings] && recipe.servings != constraints.servings ->
        false

      constraints[:tags] && !matches_any_tag?(recipe, constraints.tags) ->
        false

      constraints[:max_cook_time] && cook_time(recipe) > constraints.max_cook_time ->
        false

      constraints[:exclude_recipes] &&
          Enum.member?(constraints.exclude_recipes, recipe_path(recipe)) ->
        false

      true ->
        true
    end
  end

  defp matches_any_tag?(recipe, tags) do
    recipe_tags = Map.get(recipe, :tags, [])
    Enum.any?(tags, &Enum.member?(recipe_tags, &1))
  end

  defp cook_time(recipe) do
    Map.get(recipe, :cook_time, Map.get(recipe, :total_time, 999_999))
  end

  defp recipe_path(recipe) do
    Map.get(recipe, :path, Map.get(recipe, :id, ""))
  end

  defp generate_plans_for_days(start_date, recipes, meal_types, constraints) do
    used_recently = Map.new()

    Enum.reduce(0..6, {[], used_recently}, fn day_offset, {plans, used_recently_acc} ->
      current_date = Date.add(start_date, day_offset)
      meal_plan = generate_single_day_plan(current_date, recipes, meal_types, used_recently_acc)
      MealPlanStore.put_sync(meal_plan)
      {[meal_plan | plans], update_used_recently(used_recently_acc, meal_plan)}
    end)
    |> elem(0)
    |> Enum.reverse()
  end

  defp generate_single_day_plan(date, recipes, meal_types, used_recently) do
    meals =
      Enum.map(meal_types, fn meal_type ->
        {selected_recipe, _} = select_random_recipe(recipes, used_recently, [])
        %{recipe_path: recipe_path(selected_recipe), meal_type: meal_type}
      end)

    %MealPlan{id: UUID.uuid4(:hex), date: date, meals: meals}
  end

  defp select_random_recipe(recipes, used_recently, _attempt) do
    available =
      Enum.reject(recipes, fn recipe ->
        path = recipe_path(recipe)
        Map.get(used_recently, path, 0) > 0
      end)

    pool = if Enum.empty?(available), do: recipes, else: available
    recipe = Enum.random(pool)
    {recipe, Map.get(used_recently, recipe_path(recipe), 0)}
  end

  defp update_used_recently(used_recently, meal_plan) do
    Enum.reduce(meal_plan.meals, used_recently, fn meal, acc ->
      path = meal.recipe_path
      current = Map.get(acc, path, 0)

      acc
      |> Map.put(path, 3)
      |> Enum.map(fn {k, v} -> {k, max(0, v - 1)} end)
      |> Map.new()
      |> Map.put(path, 3)
    end)
  end
end
