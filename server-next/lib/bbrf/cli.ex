defmodule BBRF.CLI do
  @moduledoc """
  Boot for the one-off commands (`BBRF.Metrics.CLI`, `BBRF.Favorites.CLI`):
  starts the Repo on the configured database (BBRF_DB) with neither the
  API nor the ingester, and never migrates. Each query gets half an hour
  instead of the pool's 15 seconds: a run is meant to take its time.
  """

  alias BBRF.Repo

  # DBConnection's :timeout bounds the whole checkout, the query included,
  # and the pool interrupts the query when it passes: a chunk that scans the
  # window next to the ingester can outrun the 15s default. Half an hour
  # leaves room for that and still ends a query that is stuck.
  @timeout_minutes 30

  def start_repo do
    :ok = loaded(Application.load(:bbrf))
    {:ok, _} = Application.ensure_all_started(:ecto_sqlite3)
    {:ok, _} = Repo.start_link(pool_size: 1, log: false, timeout: @timeout_minutes * 60_000)
    :ok
  end

  def database, do: Application.get_env(:bbrf, Repo, [])[:database]

  def pending_migrations do
    for {:down, version, _name} <- Ecto.Migrator.migrations(Repo), do: version
  end

  defp loaded(:ok), do: :ok
  defp loaded({:error, {:already_loaded, :bbrf}}), do: :ok
end
