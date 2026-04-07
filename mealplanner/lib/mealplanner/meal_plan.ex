defmodule Mealplanner.MealPlan do
  @moduledoc """
  A meal plan for a specific date containing assigned recipes.
  """

  @type meal_type :: :breakfast | :lunch | :dinner | :snack

  @type meal :: %{
          required(:recipe_path) => String.t(),
          required(:meal_type) => meal_type()
        }

  @type t :: %__MODULE__{
          id: String.t(),
          date: Date.t(),
          meals: [meal()]
        }

  @enforce_keys [:id, :date, :meals]
  defstruct [:id, :date, meals: []]

  @doc """
  Creates a new empty MealPlan for the given date.
  """
  def new(date) do
    %__MODULE__{
      id: UUID.uuid4(:hex),
      date: date,
      meals: []
    }
  end

  @doc """
  Validates a meal type.
  """
  def valid_meal_type?(:breakfast), do: true
  def valid_meal_type?(:lunch), do: true
  def valid_meal_type?(:dinner), do: true
  def valid_meal_type?(:snack), do: true
  def valid_meal_type?(_), do: false

  @doc """
  Returns the default meal types for daily slots.
  """
  def default_meal_types, do: [:breakfast, :lunch, :dinner]
end
