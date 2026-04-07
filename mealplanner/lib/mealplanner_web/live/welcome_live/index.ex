defmodule MealplannerWeb.WelcomeLive do
  use MealplannerWeb, :live_view

  @impl true
  def render(assigns) do
    ~H"""
    <div class="container mx-auto p-8">
      <h1 class="text-4xl font-bold mb-6 text-green-700">Welcome to Mealplanner</h1>
      <p class="text-xl text-gray-600 mb-8">Your personal meal planning assistant.</p>
      
      <div class="grid md:grid-cols-3 gap-6">
        <div class="bg-green-50 p-6 rounded-lg border border-green-200">
          <h2 class="text-xl font-semibold mb-2">Recipes</h2>
          <p class="text-gray-600">Browse and manage your recipes.</p>
        </div>
        <div class="bg-green-50 p-6 rounded-lg border border-green-200">
          <h2 class="text-xl font-semibold mb-2">Meal Planning</h2>
          <p class="text-gray-600">Plan your meals for the week.</p>
        </div>
        <div class="bg-green-50 p-6 rounded-lg border border-green-200">
          <h2 class="text-xl font-semibold mb-2">Shopping Lists</h2>
          <p class="text-gray-600">Generate shopping lists from your meal plans.</p>
        </div>
      </div>
    </div>
    """
  end

  @impl true
  def mount(_params, _session, socket) do
    {:ok, socket}
  end
end
