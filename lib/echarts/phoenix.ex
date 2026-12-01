if Code.ensure_loaded?(Phoenix.LiveView) do
  defmodule ECharts.Phoenix do
    @moduledoc """
    Helpers for Phoenix LiveView.

    See `ECharts.Phoenix.Component` for rendering and hook setup.
    """

    alias ECharts.Chart

    @doc """
    Pushes a chart update to a LiveView without going through the DOM differ.

    The chart container must have the same `id` used here. The hook handles
    the `"echarts:update"` event and re-renders only matching containers.

        def handle_event("refresh", _params, socket) do
          chart = build_chart()
          {:noreply, ECharts.Phoenix.push_update(socket, "sales", chart)}
        end

    This is the recommended path for large series, where serializing the
    option into a data attribute on every render would produce a large diff.
    """
    @spec push_update(Phoenix.LiveView.Socket.t(), String.t(), Chart.t() | ECharts.option()) ::
            Phoenix.LiveView.Socket.t()
    def push_update(socket, id, %Chart{} = chart) when is_binary(id) do
      Phoenix.LiveView.push_event(socket, "echarts:update", %{
        id: id,
        chart: ECharts.to_map(chart)
      })
    end

    def push_update(socket, id, option) when is_binary(id) and is_map(option) do
      push_update(socket, id, ECharts.new(option))
    end
  end
end
