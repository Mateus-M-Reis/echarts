defmodule ECharts.Express do
  @moduledoc """
  Concise builders for the most common ECharts charts.

  `ECharts.Express` turns tabular data into a validated `ECharts.Chart`
  without writing the option map by hand. It is a convenience layer, not a
  different renderer: every function accepts the rendering options of
  `ECharts.new/2`, and the result works in Livebook, Phoenix LiveView and
  static HTML alike.

  ## Data sources

    * a list of maps with string or atom keys — `[%{"month" => "Jan", "sales" => 42}]`
    * a columnar map — `%{"month" => ["Jan", "Feb"], "sales" => [42, 55]}`
    * an `Explorer.DataFrame` when Explorer is available

  ## Examples

      data = [
        %{"month" => "Jan", "sales" => 42},
        %{"month" => "Feb", "sales" => 55},
        %{"month" => "Mar", "sales" => 38}
      ]

      ECharts.Express.bar(data, x: "month", y: "sales", title: "Monthly sales")
      |> ECharts.Kino.render()

  Multiple `:y` columns become multiple series:

      ECharts.Express.line(data, x: "month", y: ["sales", "cost"])

  """

  alias ECharts.Chart

  @chart_opts [:height, :theme, :renderer, :gl, :plugins, :maps, :functions, :events]

  @cartesian_defaults [
    x: nil,
    y: nil,
    title: nil,
    subtitle: nil,
    x_type: nil,
    y_type: nil,
    smooth: false,
    stack: nil,
    area: false,
    data_zoom: nil,
    symbol_size: nil,
    height: nil,
    theme: nil,
    renderer: nil,
    gl: false,
    plugins: [],
    maps: %{},
    functions: %{},
    events: nil
  ]

  @pie_defaults [
    name: nil,
    value: nil,
    title: nil,
    subtitle: nil,
    donut: false,
    rose: false,
    height: nil,
    theme: nil,
    renderer: nil,
    gl: false,
    plugins: [],
    maps: %{},
    functions: %{},
    events: nil
  ]

  @candlestick_defaults [
    x: nil,
    open: nil,
    high: nil,
    low: nil,
    close: nil,
    volume: nil,
    title: nil,
    subtitle: nil,
    data_zoom: true,
    height: nil,
    theme: nil,
    renderer: nil,
    gl: false,
    plugins: [],
    maps: %{},
    functions: %{},
    events: nil
  ]

  @doc """
  Builds a line chart.

  Options are the cartesian options below plus the rendering options accepted
  by `ECharts.new/2` (`:height`, `:theme`, `:renderer`, `:gl`, `:plugins`,
  `:maps`, `:functions`, `:events`).

    * `:x` - field used for the category/value axis (required)
    * `:y` - field or list of fields used for the values (required)
    * `:title` / `:subtitle` - chart title and subtitle
    * `:x_type` - `"category"`, `"value"`, `"time"` or `"log"`; inferred as
      `"value"` when every x value is a number, `"category"` otherwise
    * `:y_type` - `"value"` (default) or `"log"`
    * `:smooth` - draw smooth curves
    * `:area` - fill the area under the line
    * `:stack` - stack series under a shared name
    * `:symbol_size` - marker size in pixels
    * `:data_zoom` - `true` for inside + slider zoom, or a list/map passed to
      `dataZoom`
  """
  @spec line(Enumerable.t() | map(), keyword()) :: Chart.t()
  def line(data, opts \\ []), do: cartesian(:line, data, opts)

  @doc """
  Builds a bar chart. Accepts the same options as `line/2`.
  """
  @spec bar(Enumerable.t() | map(), keyword()) :: Chart.t()
  def bar(data, opts \\ []), do: cartesian(:bar, data, opts)

  @doc """
  Builds a line chart with a filled area. Accepts the same options as
  `line/2`; `:area` is implied.
  """
  @spec area(Enumerable.t() | map(), keyword()) :: Chart.t()
  def area(data, opts \\ []) do
    opts = Keyword.update(opts, :area, true, fn _ -> true end)
    cartesian(:line, data, opts)
  end

  @doc """
  Builds a scatter chart. Accepts the same options as `line/2`; two numeric
  columns produce an `[x, y]` point cloud, a category x column produces one
  marker per category.
  """
  @spec scatter(Enumerable.t() | map(), keyword()) :: Chart.t()
  def scatter(data, opts \\ []), do: cartesian(:scatter, data, opts)

  @doc """
  Builds a pie or donut chart.

  ## Options

    * `:name` - field with the slice label (required)
    * `:value` - field with the slice value (required)
    * `:title` / `:subtitle` - chart title and subtitle
    * `:donut` - render a donut instead of a pie
    * `:rose` - use the rose (nightingale) layout
    * plus the rendering options accepted by `ECharts.new/2`

  ## Example

      ECharts.Express.pie(
        [%{"name" => "A", "value" => 40}, %{"name" => "B", "value" => 60}],
        name: "name",
        value: "value",
        donut: true
      )

  """
  @spec pie(Enumerable.t() | map(), keyword()) :: Chart.t()
  def pie(data, opts \\ []) do
    opts = Keyword.validate!(opts, @pie_defaults)
    name_field = fetch_required!(opts, :name)
    value_field = fetch_required!(opts, :value)

    points =
      data
      |> rows()
      |> Enum.map(fn row ->
        %{"name" => field!(row, name_field), "value" => field!(row, value_field)}
      end)

    series =
      %{
        "type" => "pie",
        "radius" => if(opts[:donut], do: ["45%", "70%"], else: "70%"),
        "roseType" => if(opts[:rose], do: "radius", else: nil),
        "avoidLabelOverlap" => true,
        "itemStyle" => %{"borderRadius" => 6},
        "label" => %{"show" => true},
        "data" => points
      }
      |> compact()

    option =
      %{
        "title" => title(opts),
        "tooltip" => %{"trigger" => "item"},
        "legend" => %{"bottom" => 0},
        "series" => [series]
      }
      |> compact()

    ECharts.new(option, chart_opts(opts))
  end

  @doc """
  Builds a candlestick (OHLC) chart, optionally with a volume panel.

  ECharts expects each candle as `[open, close, low, high]`; this function
  reads those fields from the rows for you.

  ## Options

    * `:x` - field used for the category axis (required)
    * `:open`, `:high`, `:low`, `:close` - OHLC fields (required)
    * `:volume` - optional volume field; when given, a volume panel is added
      below the price grid and both grids share the zoom
    * `:data_zoom` - defaults to `true`; pass `false` to disable the zoom
    * plus the rendering options accepted by `ECharts.new/2`

  ## Example

      ECharts.Express.candlestick(candles,
        x: "date",
        open: "open",
        high: "high",
        low: "low",
        close: "close",
        volume: "volume",
        height: 480
      )

  """
  @spec candlestick(Enumerable.t() | map(), keyword()) :: Chart.t()
  def candlestick(data, opts \\ []) do
    opts = Keyword.validate!(opts, @candlestick_defaults)

    x_field = fetch_required!(opts, :x)
    open_field = fetch_required!(opts, :open)
    high_field = fetch_required!(opts, :high)
    low_field = fetch_required!(opts, :low)
    close_field = fetch_required!(opts, :close)
    volume_field = opts[:volume]

    rows = rows(data)
    categories = Enum.map(rows, &field!(&1, x_field))

    candles =
      Enum.map(rows, fn row ->
        [
          field!(row, open_field),
          field!(row, close_field),
          field!(row, low_field),
          field!(row, high_field)
        ]
      end)

    if volume_field do
      volumes = Enum.map(rows, &field!(&1, volume_field))

      option = %{
        "title" => title(opts),
        "tooltip" => %{"trigger" => "axis", "axisPointer" => %{"type" => "cross"}},
        "axisPointer" => %{"link" => [%{"xAxisIndex" => "all"}]},
        "grid" => [
          %{"left" => 12, "right" => 24, "top" => 48, "height" => "52%", "containLabel" => true},
          %{
            "left" => 12,
            "right" => 24,
            "top" => "74%",
            "height" => "16%",
            "containLabel" => true
          }
        ],
        "xAxis" => [
          %{
            "type" => "category",
            "data" => categories,
            "boundaryGap" => false,
            "axisLabel" => %{"show" => false},
            "min" => "dataMin",
            "max" => "dataMax"
          },
          %{
            "type" => "category",
            "gridIndex" => 1,
            "data" => categories,
            "boundaryGap" => false,
            "axisLabel" => %{"show" => false},
            "min" => "dataMin",
            "max" => "dataMax"
          }
        ],
        "yAxis" => [
          %{"scale" => true, "splitArea" => %{"show" => true}},
          %{
            "scale" => true,
            "gridIndex" => 1,
            "splitNumber" => 2,
            "axisLabel" => %{"show" => false},
            "axisLine" => %{"show" => false},
            "splitLine" => %{"show" => false}
          }
        ],
        "dataZoom" => data_zoom(opts[:data_zoom], [0, 1]),
        "series" => [
          %{
            "type" => "candlestick",
            "name" => "OHLC",
            "data" => candles,
            "itemStyle" => %{
              "color" => "#10b981",
              "color0" => "#ef4444",
              "borderColor" => "#10b981",
              "borderColor0" => "#ef4444"
            }
          },
          %{
            "type" => "bar",
            "name" => "Volume",
            "xAxisIndex" => 1,
            "yAxisIndex" => 1,
            "data" => volumes,
            "itemStyle" => %{"color" => "#64748b", "opacity" => 0.6}
          }
        ]
      }

      ECharts.new(option, chart_opts(opts))
    else
      option = %{
        "title" => title(opts),
        "tooltip" => %{"trigger" => "axis", "axisPointer" => %{"type" => "cross"}},
        "grid" => %{
          "left" => 12,
          "right" => 24,
          "top" => 48,
          "bottom" => 48,
          "containLabel" => true
        },
        "xAxis" => %{
          "type" => "category",
          "data" => categories,
          "boundaryGap" => false,
          "min" => "dataMin",
          "max" => "dataMax"
        },
        "yAxis" => %{"scale" => true, "splitArea" => %{"show" => true}},
        "dataZoom" => data_zoom(opts[:data_zoom], [0]),
        "series" => [
          %{
            "type" => "candlestick",
            "name" => "OHLC",
            "data" => candles,
            "itemStyle" => %{
              "color" => "#10b981",
              "color0" => "#ef4444",
              "borderColor" => "#10b981",
              "borderColor0" => "#ef4444"
            }
          }
        ]
      }

      ECharts.new(option, chart_opts(opts))
    end
  end

  defp cartesian(type, data, opts) do
    opts = Keyword.validate!(opts, @cartesian_defaults)

    x_field = fetch_required!(opts, :x)
    y_fields = opts |> fetch_required!(:y) |> List.wrap()
    rows = rows(data)

    x_values = Enum.map(rows, &field!(&1, x_field))
    x_type = opts[:x_type] || infer_axis(x_values)

    unless x_type in ~w(category value time log) do
      raise ArgumentError,
            "expected :x_type to be one of \"category\", \"value\", \"time\" or \"log\", " <>
              "got: #{inspect(x_type)}"
    end

    pairs? = x_type in ~w(value time log)

    series =
      Enum.map(y_fields, fn y_field ->
        values =
          if pairs? do
            Enum.zip_with(x_values, Enum.map(rows, &field!(&1, y_field)), fn x, y -> [x, y] end)
          else
            Enum.map(rows, &field!(&1, y_field))
          end

        %{
          "type" => Atom.to_string(type),
          "name" => to_string(y_field),
          "data" => values,
          "smooth" => if(type == :line, do: opts[:smooth], else: nil),
          "showSymbol" => if(type == :line and length(values) > 120, do: false, else: nil),
          "symbolSize" => opts[:symbol_size],
          "areaStyle" => if(opts[:area], do: %{"opacity" => 0.18}, else: nil),
          "stack" => normalize_stack(opts[:stack])
        }
        |> compact()
      end)

    x_axis =
      %{
        "type" => x_type,
        "data" => if(pairs?, do: nil, else: x_values),
        "boundaryGap" => if(type == :bar and not pairs?, do: true, else: nil),
        "scale" => if(pairs?, do: true, else: nil)
      }
      |> compact()

    option =
      %{
        "title" => title(opts),
        "tooltip" => %{"trigger" => if(type == :scatter, do: "item", else: "axis")},
        "legend" => if(length(y_fields) > 1, do: %{"top" => 0}, else: nil),
        "grid" => %{
          "left" => 12,
          "right" => 24,
          "top" => if(length(y_fields) > 1, do: 56, else: 48),
          "bottom" => 36,
          "containLabel" => true
        },
        "xAxis" => x_axis,
        "yAxis" => %{"type" => opts[:y_type] || "value", "scale" => true},
        "dataZoom" => data_zoom(opts[:data_zoom], [0]),
        "series" => series
      }
      |> compact()

    ECharts.new(option, chart_opts(opts))
  end

  defp chart_opts(opts) do
    opts
    |> Keyword.take(@chart_opts)
    |> Enum.reject(fn {_key, value} -> is_nil(value) end)
  end

  defp title(opts) do
    case opts[:title] do
      nil ->
        nil

      text ->
        %{"text" => text, "subtext" => opts[:subtitle]}
        |> compact()
    end
  end

  defp data_zoom(nil, _indexes), do: nil
  defp data_zoom(false, _indexes), do: nil

  defp data_zoom(true, indexes) do
    [
      %{"type" => "inside", "xAxisIndex" => indexes},
      %{"type" => "slider", "xAxisIndex" => indexes, "height" => 18, "bottom" => 4}
    ]
  end

  defp data_zoom(zoom, _indexes) when is_list(zoom) or is_map(zoom), do: zoom

  defp data_zoom(other, _indexes) do
    raise ArgumentError,
          "expected :data_zoom to be a boolean, a map or a list, got: #{inspect(other)}"
  end

  defp normalize_stack(nil), do: nil
  defp normalize_stack(false), do: nil
  defp normalize_stack(stack) when is_atom(stack), do: Atom.to_string(stack)
  defp normalize_stack(stack) when is_binary(stack), do: stack

  defp normalize_stack(stack) do
    raise ArgumentError,
          "expected :stack to be a boolean, atom or string, got: #{inspect(stack)}"
  end

  defp infer_axis(values) do
    if values != [] and Enum.all?(values, &is_number/1) do
      "value"
    else
      "category"
    end
  end

  defp fetch_required!(opts, key) do
    case Keyword.fetch(opts, key) do
      {:ok, nil} ->
        raise ArgumentError, "expected the #{inspect(key)} option to be set"

      {:ok, value} ->
        value

      :error ->
        raise ArgumentError, "expected the #{inspect(key)} option to be set"
    end
  end

  # -- data access ----------------------------------------------------------

  defp rows(data) when is_list(data) do
    Enum.map(data, fn
      row when is_map(row) ->
        row

      other ->
        raise ArgumentError,
              "expected every data row to be a map, got: #{inspect(other)}"
    end)
  end

  defp rows(%{__struct__: module} = data) do
    if Code.ensure_loaded?(module) and function_exported?(module, :names, 1) and
         function_exported?(module, :pull, 2) and Code.ensure_loaded?(Explorer.Series) do
      names = apply(module, :names, [data])

      columns =
        Map.new(names, fn name ->
          series = apply(module, :pull, [data, name])
          {name, apply(Explorer.Series, :to_list, [series])}
        end)

      rows(columns)
    else
      raise ArgumentError,
            "expected a list of maps, a columnar map or an Explorer.DataFrame, " <>
              "got: #{inspect(data)}"
    end
  end

  defp rows(data) when is_map(data) do
    values = Map.values(data)

    cond do
      data == %{} ->
        []

      Enum.all?(values, &is_list/1) ->
        lengths = values |> Enum.map(&length/1) |> Enum.uniq()

        unless length(lengths) == 1 do
          raise ArgumentError, "expected every column to have the same length"
        end

        keys = Map.keys(data)

        values
        |> Enum.zip_with(fn column -> keys |> Enum.zip(column) |> Map.new() end)

      true ->
        raise ArgumentError,
              "expected a columnar map of lists, got: #{inspect(data)}"
    end
  end

  defp rows(other) do
    raise ArgumentError,
          "expected a list of maps, a columnar map or an Explorer.DataFrame, " <>
            "got: #{inspect(other)}"
  end

  defp field!(row, key) do
    cond do
      Map.has_key?(row, key) ->
        Map.fetch!(row, key)

      is_atom(key) and Map.has_key?(row, Atom.to_string(key)) ->
        Map.fetch!(row, Atom.to_string(key))

      is_binary(key) and existing_atom?(key) ->
        Map.fetch!(row, String.to_existing_atom(key))

      true ->
        raise ArgumentError,
              "column #{inspect(key)} is not present in the data row; " <>
                "available columns: #{inspect(Map.keys(row))}"
    end
  end

  defp existing_atom?(key) do
    String.to_existing_atom(key)
    true
  rescue
    ArgumentError -> false
  end

  defp compact(map) do
    map
    |> Enum.reject(fn {_key, value} -> is_nil(value) end)
    |> Map.new()
  end
end
