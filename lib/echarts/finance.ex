defmodule ECharts.Finance do
  @moduledoc """
  Candlestick charts with volume, moving averages and oscillator panes.

  `ECharts.Finance` is a higher-level companion to `ECharts.Express`: it takes
  row-oriented OHLC data and builds a multi-grid financial chart with
  server-computed indicators from `ECharts.Technicals`.

  ## Data

  A list of maps, a columnar map or an `Explorer.DataFrame`. The OHLC fields
  are configured explicitly; string and atom keys both work:

      candles = [
        %{"date" => "2026-01-02", "open" => 100.0, "high" => 106.0,
          "low" => 98.0, "close" => 104.0, "volume" => 1_200},
        %{"date" => "2026-01-03", "open" => 104.0, "high" => 109.0,
          "low" => 102.0, "close" => 107.0, "volume" => 1_800}
      ]

      ECharts.Finance.candlestick(candles,
        x: "date",
        open: "open",
        high: "high",
        low: "low",
        close: "close",
        volume: "volume",
        sma: [20, 50],
        rsi: true,
        height: 620
      )
      |> ECharts.Kino.render()

  ## Panes

  By default the chart adds a volume pane when `:volume` is given, plus an RSI
  or MACD pane when those indicators are enabled. Pass `:panes` to choose
  explicitly:

      ECharts.Finance.candlestick(candles, ..., panes: [:volume, :macd])

  The price grid always occupies the first grid; each pane gets its own grid,
  x-axis and y-axis, and all of them share the data zoom and crosshair.

  ## Indicators

    * `:sma` - period or list of periods
    * `:ema` - period or list of periods
    * `:bollinger` - `true` for 20/2, a period, or `{period, deviations}`
    * `:donchian` - `true` for 20 or a period
    * `:rsi` - `true` for 14 or a period (adds a pane)
    * `:macd` - `true` for 12/26/9 or `{fast, slow, signal}` (adds a pane)

  All indicator math lives in `ECharts.Technicals`; values are aligned with the
  candles and `nil` during warm-up.
  """

  alias ECharts.Chart
  alias ECharts.Data
  alias ECharts.Technicals

  @up "#26a69a"
  @down "#ef5350"
  @colors %{
    sma: "#f59e0b",
    sma_alt: "#38bdf8",
    ema: "#34d399",
    bollinger: "#c084fc",
    donchian: "#f472b6",
    rsi: "#a78bfa",
    macd: "#38bdf8",
    macd_signal: "#f59e0b"
  }

  @chart_opts [
    :height,
    :theme,
    :renderer,
    :gl,
    :plugins,
    :maps,
    :functions,
    :events,
    :themes,
    :theme_event
  ]

  @defaults [
    x: nil,
    open: nil,
    high: nil,
    low: nil,
    close: nil,
    volume: nil,
    sma: [],
    ema: [],
    bollinger: false,
    donchian: false,
    rsi: false,
    macd: false,
    panes: nil,
    title: nil,
    subtitle: nil,
    height: nil,
    theme: nil,
    renderer: nil,
    gl: false,
    plugins: [],
    maps: %{},
    functions: %{},
    events: nil,
    themes: %{},
    theme_event: nil
  ]

  @doc """
  Builds a multi-pane candlestick chart.

  Accepts the options documented in the module and the rendering options of
  `ECharts.new/2`.
  """
  @spec candlestick(Enumerable.t() | map(), keyword()) :: Chart.t()
  def candlestick(data, opts \\ []) do
    opts = Keyword.validate!(opts, @defaults)

    x_field = fetch_required!(opts, :x)
    open_field = fetch_required!(opts, :open)
    high_field = fetch_required!(opts, :high)
    low_field = fetch_required!(opts, :low)
    close_field = fetch_required!(opts, :close)
    volume_field = opts[:volume]

    rows = Data.rows(data)
    labels = Enum.map(rows, &Data.field!(&1, x_field))
    opens = Enum.map(rows, &Data.field!(&1, open_field))
    highs = Enum.map(rows, &Data.field!(&1, high_field))
    lows = Enum.map(rows, &Data.field!(&1, low_field))
    closes = Enum.map(rows, &Data.field!(&1, close_field))

    Data.ensure_numbers!(opens, open_field)
    Data.ensure_numbers!(highs, high_field)
    Data.ensure_numbers!(lows, low_field)
    Data.ensure_numbers!(closes, close_field)

    volumes =
      if volume_field do
        values = Enum.map(rows, &Data.field!(&1, volume_field))
        Data.ensure_numbers!(values, volume_field)
        values
      end

    sma_periods = periods(opts[:sma], :sma)
    ema_periods = periods(opts[:ema], :ema)
    bollinger = bollinger_config(opts[:bollinger])
    donchian = donchian_config(opts[:donchian])
    rsi = rsi_config(opts[:rsi])
    macd = macd_config(opts[:macd])

    panes = panes(opts[:panes], volume_field, rsi, macd)

    rsi = if is_nil(rsi) and :rsi in panes, do: 14, else: rsi
    macd = if is_nil(macd) and :macd in panes, do: {12, 26, 9}, else: macd

    height = opts[:height] || 520

    {grids, panel_index} = layout(height, panes)
    axis_indexes = Enum.to_list(0..length(panes))

    option =
      %{
        "title" => title(opts),
        "animation" => false,
        "axisPointer" => %{"link" => [%{"xAxisIndex" => "all"}]},
        "tooltip" => %{"trigger" => "axis", "axisPointer" => %{"type" => "cross"}},
        "grid" => grids,
        "xAxis" => x_axes(labels, panes),
        "yAxis" => y_axes(panes),
        "dataZoom" => data_zoom(length(labels), axis_indexes),
        "series" =>
          [candle_series(opens, closes, lows, highs)] ++
            average_series(closes, sma_periods, ema_periods) ++
            bollinger_series(closes, bollinger) ++
            donchian_series(highs, lows, donchian) ++
            volume_series(opens, closes, volumes, panel_index) ++
            rsi_series(closes, rsi, panel_index) ++
            macd_series(closes, macd, panel_index)
      }
      |> compact()

    ECharts.new(option, chart_opts(opts, height))
  end

  defp chart_opts(opts, height) do
    opts
    |> Keyword.take(@chart_opts)
    |> Keyword.put(:height, height)
    |> Enum.reject(fn {_key, value} -> is_nil(value) end)
  end

  defp fetch_required!(opts, key) do
    case Keyword.fetch(opts, key) do
      {:ok, value} when not is_nil(value) -> value
      _ -> raise ArgumentError, "expected the #{inspect(key)} option to be set"
    end
  end

  defp periods(nil, _key), do: []
  defp periods([], _key), do: []

  defp periods(period, key) when is_integer(period),
    do: [positive!(period, key)]

  defp periods(list, key) when is_list(list),
    do: Enum.map(list, &positive!(&1, key))

  defp periods(other, _key) do
    raise ArgumentError, "expected a period or list of periods, got: #{inspect(other)}"
  end

  defp positive!(value, _key) when is_integer(value) and value > 0, do: value

  defp positive!(value, key) do
    raise ArgumentError,
          "expected #{inspect(key)} to be a positive integer, got: #{inspect(value)}"
  end

  defp bollinger_config(false), do: nil
  defp bollinger_config(nil), do: nil
  defp bollinger_config(true), do: {20, 2.0}
  defp bollinger_config(period) when is_integer(period), do: {positive!(period, :bollinger), 2.0}

  defp bollinger_config({period, deviations}) when is_integer(period) and is_number(deviations) do
    {positive!(period, :bollinger), deviations}
  end

  defp bollinger_config(other) do
    raise ArgumentError,
          "expected :bollinger to be true, a period or {period, deviations}, got: #{inspect(other)}"
  end

  defp donchian_config(false), do: nil
  defp donchian_config(nil), do: nil
  defp donchian_config(true), do: 20
  defp donchian_config(period) when is_integer(period), do: positive!(period, :donchian)

  defp donchian_config(other) do
    raise ArgumentError, "expected :donchian to be true or a period, got: #{inspect(other)}"
  end

  defp rsi_config(false), do: nil
  defp rsi_config(nil), do: nil
  defp rsi_config(true), do: 14
  defp rsi_config(period) when is_integer(period), do: positive!(period, :rsi)

  defp rsi_config(other) do
    raise ArgumentError, "expected :rsi to be true or a period, got: #{inspect(other)}"
  end

  defp macd_config(false), do: nil
  defp macd_config(nil), do: nil
  defp macd_config(true), do: {12, 26, 9}

  defp macd_config({fast, slow, signal})
       when is_integer(fast) and is_integer(slow) and is_integer(signal) do
    unless fast > 0 and slow > fast and signal > 0 do
      raise ArgumentError,
            "MACD requires positive periods with fast < slow, got: #{fast}/#{slow}/#{signal}"
    end

    {fast, slow, signal}
  end

  defp macd_config(other) do
    raise ArgumentError,
          "expected :macd to be true or {fast, slow, signal}, got: #{inspect(other)}"
  end

  defp panes(nil, volume_field, rsi, macd) do
    []
    |> maybe_append(volume_field != nil, :volume)
    |> maybe_append(rsi != nil, :rsi)
    |> maybe_append(macd != nil, :macd)
  end

  defp panes(panes, volume_field, _rsi, _macd) when is_list(panes) do
    panes = Enum.map(panes, &normalize_pane!/1) |> Enum.uniq()

    if :volume in panes and is_nil(volume_field) do
      raise ArgumentError, "the :volume pane in :panes requires the :volume field"
    end

    panes
  end

  defp panes(other, _volume_field, _rsi, _macd) do
    raise ArgumentError, "expected :panes to be a list, got: #{inspect(other)}"
  end

  defp normalize_pane!(pane) when pane in [:volume, :rsi, :macd], do: pane

  defp normalize_pane!(pane) do
    raise ArgumentError,
          "expected :panes to be a subset of [:volume, :rsi, :macd], got: #{inspect(pane)}"
  end

  defp maybe_append(list, true, value), do: list ++ [value]
  defp maybe_append(list, false, _value), do: list

  defp layout(height, panes) do
    top = 28
    bottom = 64
    gap = 10
    count = length(panes)

    panel_height =
      if count > 0 do
        height
        |> Kernel.-(top + bottom)
        |> Kernel.*(0.16)
        |> round()
        |> max(52)
        |> min(96)
      else
        0
      end

    price_height = max(180, height - top - bottom - count * (panel_height + gap))

    price = %{
      "left" => 16,
      "right" => 68,
      "top" => top,
      "height" => price_height,
      "containLabel" => true
    }

    {grids, _cursor} =
      Enum.map_reduce(panes, top + price_height + gap, fn _pane, cursor ->
        grid = %{
          "left" => 16,
          "right" => 68,
          "top" => cursor,
          "height" => panel_height,
          "containLabel" => true
        }

        {grid, cursor + panel_height + gap}
      end)

    panel_index = panes |> Enum.with_index(1) |> Map.new()

    {[price | grids], panel_index}
  end

  defp x_axes(labels, panes) do
    last = length(panes)

    for index <- 0..last do
      %{
        "type" => "category",
        "gridIndex" => index,
        "data" => labels,
        "boundaryGap" => true,
        "axisTick" => %{"show" => false},
        "axisLabel" => %{"show" => index == last},
        "splitLine" => %{"show" => false}
      }
    end
  end

  defp y_axes(panes) do
    [
      price_axis()
      | Enum.map(Enum.with_index(panes, 1), fn {pane, index} -> pane_axis(pane, index) end)
    ]
  end

  defp price_axis do
    %{
      "gridIndex" => 0,
      "type" => "value",
      "scale" => true,
      "position" => "right"
    }
  end

  defp pane_axis(:volume, index) do
    %{
      "gridIndex" => index,
      "type" => "value",
      "scale" => true,
      "position" => "right",
      "splitNumber" => 2,
      "axisLabel" => %{"show" => false},
      "splitLine" => %{"show" => false}
    }
  end

  defp pane_axis(:rsi, index) do
    %{
      "gridIndex" => index,
      "type" => "value",
      "min" => 0,
      "max" => 100,
      "interval" => 50,
      "position" => "right"
    }
  end

  defp pane_axis(:macd, index) do
    %{
      "gridIndex" => index,
      "type" => "value",
      "scale" => true,
      "position" => "right",
      "splitNumber" => 2
    }
  end

  defp data_zoom(length, axis_indexes) do
    visible = min(180, max(length, 1))
    start = max(0, 100 - visible / max(length, 1) * 100)

    [
      %{"type" => "inside", "xAxisIndex" => axis_indexes, "start" => start, "end" => 100},
      %{
        "type" => "slider",
        "xAxisIndex" => axis_indexes,
        "start" => start,
        "end" => 100,
        "height" => 18,
        "bottom" => 10
      }
    ]
  end

  defp candle_series(opens, closes, lows, highs) do
    %{
      "name" => "Preço",
      "type" => "candlestick",
      "xAxisIndex" => 0,
      "yAxisIndex" => 0,
      "data" =>
        Enum.zip_with([opens, closes, lows, highs], fn [open, close, low, high] ->
          [open, close, low, high]
        end),
      "itemStyle" => %{
        "color" => @up,
        "color0" => @down,
        "borderColor" => @up,
        "borderColor0" => @down
      }
    }
  end

  defp average_series(closes, sma_periods, ema_periods) do
    sma =
      Enum.map(sma_periods, fn period ->
        line("SMA #{period}", Technicals.sma(closes, period), @colors.sma)
      end)

    ema =
      Enum.map(ema_periods, fn period ->
        line("EMA #{period}", Technicals.ema(closes, period), @colors.ema, %{"type" => "dashed"})
      end)

    sma ++ ema
  end

  defp bollinger_series(_closes, nil), do: []

  defp bollinger_series(closes, {period, deviations}) do
    bands = Technicals.bollinger(closes, period, deviations)

    [
      line("Banda superior", bands.upper, @colors.bollinger, %{"width" => 1, "opacity" => 0.8}),
      line("Banda central", bands.middle, @colors.bollinger, %{
        "width" => 1,
        "opacity" => 0.5,
        "type" => "dashed"
      }),
      line("Banda inferior", bands.lower, @colors.bollinger, %{"width" => 1, "opacity" => 0.8})
    ]
  end

  defp donchian_series(_highs, _lows, nil), do: []

  defp donchian_series(highs, lows, period) do
    channel = Technicals.donchian(highs, lows, period)

    [
      line("Donchian superior", channel.upper, @colors.donchian, %{
        "width" => 1,
        "opacity" => 0.8,
        "type" => "dashed"
      }),
      line("Donchian inferior", channel.lower, @colors.donchian, %{
        "width" => 1,
        "opacity" => 0.8,
        "type" => "dashed"
      })
    ]
  end

  defp line(name, data, color, style \\ %{}) do
    %{
      "name" => name,
      "type" => "line",
      "xAxisIndex" => 0,
      "yAxisIndex" => 0,
      "data" => data,
      "showSymbol" => false,
      "connectNulls" => false,
      "lineStyle" =>
        Map.merge(
          %{"width" => 1.2, "color" => color, "opacity" => 1, "type" => "solid"},
          style
        ),
      "itemStyle" => %{"color" => color},
      "emphasis" => %{"focus" => "series"}
    }
  end

  defp volume_series(_opens, _closes, nil, _panels), do: []

  defp volume_series(opens, closes, volumes, panels) do
    case Map.fetch(panels, :volume) do
      {:ok, index} ->
        data =
          Enum.zip_with([volumes, opens, closes], fn [volume, open, close] ->
            %{
              "value" => volume || 0,
              "itemStyle" => %{
                "color" => if(close >= open, do: @up, else: @down),
                "opacity" => 0.45
              }
            }
          end)

        [
          %{
            "name" => "Volume",
            "type" => "bar",
            "xAxisIndex" => index,
            "yAxisIndex" => index,
            "barMaxWidth" => 10,
            "data" => data
          }
        ]

      :error ->
        []
    end
  end

  defp rsi_series(_closes, nil, _panels), do: []

  defp rsi_series(closes, period, panels) do
    case Map.fetch(panels, :rsi) do
      {:ok, index} ->
        [
          %{
            "name" => "RSI #{period}",
            "type" => "line",
            "xAxisIndex" => index,
            "yAxisIndex" => index,
            "data" => Technicals.rsi(closes, period),
            "showSymbol" => false,
            "connectNulls" => false,
            "lineStyle" => %{"width" => 1.2, "color" => @colors.rsi},
            "itemStyle" => %{"color" => @colors.rsi},
            "markLine" => %{
              "silent" => true,
              "symbol" => "none",
              "label" => %{"show" => false},
              "lineStyle" => %{"color" => "rgba(148, 163, 184, 0.25)", "type" => "dashed"},
              "data" => [%{"yAxis" => 70}, %{"yAxis" => 30}]
            }
          }
        ]

      :error ->
        []
    end
  end

  defp macd_series(_closes, nil, _panels), do: []

  defp macd_series(closes, {fast, slow, signal}, panels) do
    case Map.fetch(panels, :macd) do
      {:ok, index} ->
        %{macd: macd, signal: signal_line, histogram: histogram} =
          Technicals.macd(closes, fast, slow, signal)

        histogram_data =
          Enum.map(histogram, fn value ->
            %{
              "value" => value,
              "itemStyle" => %{
                "color" => if(is_number(value) and value >= 0, do: @up, else: @down),
                "opacity" => 0.55
              }
            }
          end)

        [
          %{
            "name" => "MACD #{fast}/#{slow}",
            "type" => "line",
            "xAxisIndex" => index,
            "yAxisIndex" => index,
            "data" => macd,
            "showSymbol" => false,
            "lineStyle" => %{"width" => 1, "color" => @colors.macd}
          },
          %{
            "name" => "Sinal #{signal}",
            "type" => "line",
            "xAxisIndex" => index,
            "yAxisIndex" => index,
            "data" => signal_line,
            "showSymbol" => false,
            "lineStyle" => %{"width" => 1, "color" => @colors.macd_signal, "type" => "dashed"}
          },
          %{
            "name" => "Histograma",
            "type" => "bar",
            "xAxisIndex" => index,
            "yAxisIndex" => index,
            "data" => histogram_data,
            "barMaxWidth" => 6
          }
        ]

      :error ->
        []
    end
  end

  defp title(opts) do
    case opts[:title] do
      nil -> nil
      text -> %{"text" => text, "subtext" => opts[:subtitle]} |> compact()
    end
  end

  defp compact(map) do
    map
    |> Enum.reject(fn {_key, value} -> is_nil(value) end)
    |> Map.new()
  end
end
