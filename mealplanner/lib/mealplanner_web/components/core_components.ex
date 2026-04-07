defmodule MealplannerWeb.CoreComponents do
  use Phoenix.Component

  attr :kind, :atom, required: true
  attr :title, :string, default: nil
  attr :flash, :map, required: true

  def flash(assigns) do
    ~H"""
    <%= if live_flash(@flash, @kind) do %>
      <div class={[
        "fixed top-4 right-4 px-4 py-3 rounded-lg shadow-lg z-50",
        case @kind do
          :info -> "bg-blue-500 text-white"
          :error -> "bg-red-500 text-white"
          :warning -> "bg-yellow-500 text-black"
          :ok -> "bg-green-500 text-white"
          _ -> "bg-gray-500 text-white"
        end
      ]}>
        <p class="font-medium"><%= @title && live_flash(@flash, :title) %></p>
        <p><%= live_flash(@flash, @kind) %></p>
      </div>
    <% end %>
    """
  end
end
