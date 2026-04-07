defmodule Mealplanner.MealPlanStore do
  @moduledoc """
  GenServer that wraps ETS operations for MealPlan storage.
  Provides persistence across restarts via :ets.file2tab.
  """

  use GenServer

  @table_name :meal_plans
  @persist_file "meal_plans.ets"

  @doc """
  Starts the MealPlanStore GenServer.
  """
  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @impl true
  def init(_opts) do
    ensure_storage_dir()
    load_from_disk()
    create_table()
    {:ok, %{}}
  end

  @impl true
  def terminate(_reason, _state) do
    save_to_disk()
    :ok
  end

  defp ensure_storage_dir do
    priv_dir = Application.app_dir(:mealplanner, "priv")
    storage_dir = Path.join(priv_dir, "storage")

    unless File.exists?(storage_dir) do
      File.mkdir_p!(storage_dir)
    end
  end

  defp persist_file_path do
    priv_dir = Application.app_dir(:mealplanner, "priv")
    Path.join([priv_dir, "storage", @persist_file])
  end

  defp create_table do
    case :ets.info(@table_name) do
      :undefined ->
        :ets.new(@table_name, [:set, :named_table, :public, read_concurrency: true])
      _ ->
        :ok
    end
  end

  defp load_from_disk do
    file_path = persist_file_path()

    case File.exists?(file_path) do
      true ->
        try do
          :ets.file2tab(String.to_charlist(file_path))
        rescue
          _e ->
            File.rm(file_path)
            create_table()
        end
      false ->
        create_table()
    end
  end

  defp save_to_disk do
    file_path = persist_file_path()
    :ets.tab2file(@table_name, String.to_charlist(file_path))
  end

  @doc """
  Stores a meal plan in ETS.
  """
  def put(meal_plan) do
    GenServer.cast(__MODULE__, {:put, meal_plan})
  end

  @doc """
  Stores a meal plan synchronously.
  """
  def put_sync(meal_plan) do
    GenServer.call(__MODULE__, {:put, meal_plan})
  end

  @doc """
  Retrieves a meal plan by date.
  """
  def get(date) do
    case :ets.lookup(@table_name, date) do
      [{^date, meal_plan}] -> {:ok, meal_plan}
      [] -> {:error, :not_found}
    end
  end

  @doc """
  Retrieves all meal plans as a list.
  """
  def get_all do
    :ets.tab2list(@table_name)
    |> Enum.map(fn {_date, plan} -> plan end)
  end

  @doc """
  Deletes a meal plan by date.
  """
  def delete(date) do
    GenServer.cast(__MODULE__, {:delete, date})
  end

  @doc """
  Deletes a meal plan synchronously.
  """
  def delete_sync(date) do
    GenServer.call(__MODULE__, {:delete, date})
  end

  @doc """
  Deletes all meal plans.
  """
  def delete_all do
    GenServer.cast(__MODULE__, :delete_all)
  end

  @doc """
  Gets meal plans within a date range.
  """
  def get_range(start_date, end_date) do
    start_tuple = Date.to_erl(start_date)
    end_tuple = Date.to_erl(end_date)

    :ets.tab2list(@table_name)
    |> Enum.filter(fn {date, _plan} ->
      date_tuple = Date.to_erl(date)
      start_tuple <= date_tuple and date_tuple <= end_tuple
    end)
    |> Enum.map(fn {_date, plan} -> plan end)
    |> Enum.sort_by(fn plan -> plan.date end)
  end

  @impl true
  def handle_cast({:put, meal_plan}, state) do
    :ets.insert(@table_name, {meal_plan.date, meal_plan})
    save_to_disk()
    {:noreply, state}
  end

  @impl true
  def handle_cast({:delete, date}, state) do
    :ets.delete(@table_name, date)
    save_to_disk()
    {:noreply, state}
  end

  @impl true
  def handle_cast(:delete_all, state) do
    :ets.delete_all_objects(@table_name)
    save_to_disk()
    {:noreply, state}
  end

  @impl true
  def handle_call({:put, meal_plan}, _from, state) do
    :ets.insert(@table_name, {meal_plan.date, meal_plan})
    save_to_disk()
    {:reply, :ok, state}
  end

  @impl true
  def handle_call({:delete, date}, _from, state) do
    :ets.delete(@table_name, date)
    save_to_disk()
    {:reply, :ok, state}
  end
end
