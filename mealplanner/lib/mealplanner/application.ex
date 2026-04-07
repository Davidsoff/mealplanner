defmodule Mealplanner.Application do
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      {DNSCluster, query: Application.get_env(:mealplanner, :dns_cluster_query) || :default},
      {Phoenix.PubSub, name: Mealplanner.PubSub},
      {Finch, name: Mealplanner.Finch},
      {Telemetry.Metrics.ConsoleReporter, []},
      MealplannerWeb.Endpoint,
      Mealplanner.MealPlanStore
    ]

    opts = [strategy: :one_for_one, name: Mealplanner.Supervisor]
    Supervisor.start_link(children, opts)
  end

  @impl true
  def config_change(changed, _new, removed) do
    MealplannerWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
