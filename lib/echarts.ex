defmodule ECharts do
  @moduledoc """
  Apache [ECharts](https://echarts.apache.org) charts for Elixir.

  `ECharts` renders raw ECharts option maps. That keeps the full ECharts
  surface available — candlesticks, `dataZoom`, financial tooltips, multiple
  grids, maps, 3D and any series type ECharts supports — without a
  grammar-of-graphics layer in between.

  The ECharts 6 bundle is vendored, so charts work offline and do not depend
  on a CDN.

  ## Integrations

    * **Livebook** — `ECharts.Kino.new/2` renders a chart and
      `ECharts.Kino.push/2` updates it in place. `ECharts.Kino.subscribe/3`
      delivers browser events to a process
    * **Phoenix LiveView** — `ECharts.Phoenix.Component.echarts/1` renders a
      chart in a template and `ECharts.Phoenix.push_update/3` updates it
      without a round trip through the DOM differ
    * **Static HTML** — `ECharts.Phoenix.Component.static_echarts/2` renders
      a chart in a controller-rendered page

  ## Usage

      chart =
        ECharts.new(%{
          xAxis: %{type: "category", data: ["Mon", "Tue", "Wed"]},
          yAxis: %{type: "value"},
          series: [%{type: "line", data: [120, 200, 150]}]
        })

      ECharts.Kino.render(chart)

  For one-call charts from tabular data, see `ECharts.Express`:

      ECharts.Express.line(data, x: "date", y: "close", title: "Close")
      |> ECharts.Kino.render()

  Options are sent to the browser as JSON, so values must be JSON-encodable.
  Atom keys are accepted and become strings.

  Assets are public in every integration. Never put secrets (API keys,
  account balances you would not show on screen) in the option map.
  """

  alias ECharts.Chart

  @type option :: Chart.option()
  @type chart :: Chart.t()

  @doc """
  Builds a chart from a raw ECharts option map.

  See `ECharts.Chart.new/2` for the accepted options and examples.
  """
  @spec new(option(), keyword()) :: chart()
  def new(option, opts \\ []), do: Chart.new(option, opts)

  @doc "Returns the payload consumed by the JavaScript clients."
  @spec to_map(chart()) :: map()
  def to_map(%Chart{} = chart), do: Chart.to_map(chart)

  @doc "Returns the payload as a JSON string."
  @spec to_json(chart()) :: String.t()
  def to_json(%Chart{} = chart), do: Chart.to_json(chart)

  @doc "Returns the raw ECharts option map."
  @spec option(chart()) :: option()
  def option(%Chart{} = chart), do: Chart.option(chart)

  @doc """
  Merges two charts into one layered chart.

  See `ECharts.Chart.merge/2` for the merge rules.
  """
  @spec merge(chart(), chart()) :: chart()
  def merge(%Chart{} = left, %Chart{} = right), do: Chart.merge(left, right)

  @doc "Returns the vendored Apache ECharts version."
  @spec version() :: String.t()
  def version, do: ECharts.Assets.echarts_version()
end
