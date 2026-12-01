defmodule ECharts.Application do
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    register_smart_cell()

    Supervisor.start_link([], strategy: :one_for_one, name: ECharts.Supervisor)
  end

  # The smart cell is only compiled when Kino is available. Register it here
  # so Livebook can discover it without the user calling register/1.
  defp register_smart_cell do
    with true <- Code.ensure_loaded?(Kino.SmartCell),
         true <- Code.ensure_loaded?(ECharts.Kino.SmartCell) do
      # apply/3 keeps the optional Kino dependency out of compile-time
      # resolution, so apps without Kino do not get an undefined-module
      # warning.
      apply(Kino.SmartCell, :register, [ECharts.Kino.SmartCell])
    else
      _ -> :ok
    end
  end
end
