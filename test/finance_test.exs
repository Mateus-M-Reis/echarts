defmodule ECharts.FinanceTest do
  use ExUnit.Case, async: true

  alias ECharts.Finance

  @candles [
    %{
      "date" => "2026-01-02",
      "open" => 100.0,
      "high" => 106.0,
      "low" => 98.0,
      "close" => 104.0,
      "volume" => 1_200
    },
    %{
      "date" => "2026-01-03",
      "open" => 104.0,
      "high" => 109.0,
      "low" => 102.0,
      "close" => 107.0,
      "volume" => 1_800
    },
    %{
      "date" => "2026-01-04",
      "open" => 107.0,
      "high" => 108.0,
      "low" => 99.0,
      "close" => 101.0,
      "volume" => 2_100
    },
    %{
      "date" => "2026-01-05",
      "open" => 101.0,
      "high" => 112.0,
      "low" => 100.0,
      "close" => 111.0,
      "volume" => 2_400
    }
  ]

  defp candles, do: @candles

  test "builds a candlestick with volume and RSI panes" do
    chart =
      Finance.candlestick(candles(),
        x: "date",
        open: "open",
        high: "high",
        low: "low",
        close: "close",
        volume: "volume",
        sma: [2],
        rsi: true,
        height: 620
      )

    option = chart.option

    assert chart.height == 620
    assert length(option["grid"]) == 3
    assert length(option["xAxis"]) == 3
    assert length(option["yAxis"]) == 3

    assert option["xAxis"] |> Enum.map(& &1["data"]) |> Enum.uniq() == [
             ["2026-01-02", "2026-01-03", "2026-01-04", "2026-01-05"]
           ]

    assert [candlestick, sma, volume, rsi] = option["series"]
    assert candlestick["type"] == "candlestick"

    assert candlestick["data"] == [
             [100.0, 104.0, 98.0, 106.0],
             [104.0, 107.0, 102.0, 109.0],
             [107.0, 101.0, 99.0, 108.0],
             [101.0, 111.0, 100.0, 112.0]
           ]

    assert sma["name"] == "SMA 2"
    assert sma["data"] == [nil, 105.5, 104.0, 106.0]
    assert volume["type"] == "bar"
    assert [%{"value" => 1_200} | _] = volume["data"]
    assert rsi["name"] == "RSI 14"
    assert length(rsi["data"]) == 4
  end

  test "supports explicit MACD-only panes without a volume field" do
    chart =
      Finance.candlestick(candles(),
        x: "date",
        open: "open",
        high: "high",
        low: "low",
        close: "close",
        panes: [:macd],
        height: 480
      )

    option = chart.option

    assert length(option["grid"]) == 2
    assert [candlestick, macd, signal, histogram] = option["series"]
    assert candlestick["type"] == "candlestick"
    assert macd["name"] == "MACD 12/26"
    assert signal["name"] == "Sinal 9"
    assert histogram["type"] == "bar"
  end

  test "adds Bollinger and Donchian overlays" do
    chart =
      Finance.candlestick(candles(),
        x: "date",
        open: "open",
        high: "high",
        low: "low",
        close: "close",
        bollinger: {2, 2.0},
        donchian: 2,
        panes: []
      )

    types = Enum.map(chart.option["series"], & &1["type"])
    names = Enum.map(chart.option["series"], & &1["name"])

    assert "Banda superior" in names
    assert "Donchian superior" in names
    assert Enum.count(types, &(&1 == "line")) >= 5
  end

  test "accepts columnar data and atom keys" do
    data = %{
      date: ["2026-01-02", "2026-01-03"],
      open: [100.0, 104.0],
      high: [106.0, 109.0],
      low: [98.0, 102.0],
      close: [104.0, 107.0]
    }

    chart =
      Finance.candlestick(data,
        x: :date,
        open: :open,
        high: :high,
        low: :low,
        close: :close,
        panes: []
      )

    assert [%{"data" => [[100.0, 104.0, 98.0, 106.0], [104.0, 107.0, 102.0, 109.0]]}] =
             chart.option["series"]
  end

  test "rejects missing fields, bad panes and invalid options" do
    assert_raise ArgumentError, ~r/:close/, fn ->
      Finance.candlestick(candles(), x: "date", open: "open", high: "high", low: "low")
    end

    assert_raise ArgumentError, ~r/:panes/, fn ->
      Finance.candlestick(candles(),
        x: "date",
        open: "open",
        high: "high",
        low: "low",
        close: "close",
        panes: [:volume]
      )
    end

    assert_raise ArgumentError, ~r/:panes/, fn ->
      Finance.candlestick(candles(),
        x: "date",
        open: "open",
        high: "high",
        low: "low",
        close: "close",
        panes: [:unknown]
      )
    end

    assert_raise ArgumentError, ~r/fast < slow/, fn ->
      Finance.candlestick(candles(),
        x: "date",
        open: "open",
        high: "high",
        low: "low",
        close: "close",
        macd: {6, 3, 2},
        panes: [:macd]
      )
    end

    assert_raise ArgumentError, ~r/numeric/, fn ->
      Finance.candlestick(
        [%{"date" => "x", "open" => "nope", "high" => 1, "low" => 1, "close" => 1}],
        x: "date",
        open: "open",
        high: "high",
        low: "low",
        close: "close",
        panes: []
      )
    end
  end
end
