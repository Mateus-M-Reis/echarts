defmodule ECharts.TechnicalsTest do
  use ExUnit.Case, async: true

  alias ECharts.Technicals

  test "sma has a warm-up of nil values" do
    assert Technicals.sma([1.0, 2.0, 3.0, 4.0, 5.0], 3) == [nil, nil, 2.0, 3.0, 4.0]
  end

  test "ema is seeded with the first sma" do
    assert Technicals.ema([1.0, 2.0, 3.0, 4.0, 5.0], 3) == [nil, nil, 2.0, 3.0, 4.0]
  end

  test "bollinger keeps nil during warm-up and wraps the moving average" do
    bands = Technicals.bollinger([1.0, 2.0, 3.0], 3, 2.0)

    assert bands.middle == [nil, nil, 2.0]
    assert [nil, nil, upper] = bands.upper
    assert_in_delta upper, 3.632_993, 1.0e-5
  end

  test "donchian tracks the rolling highs and lows" do
    channels = Technicals.donchian([10.0, 12.0, 11.0, 15.0], [8.0, 9.0, 7.0, 10.0], 2)

    assert channels.upper == [nil, 12.0, 12.0, 15.0]
    assert channels.lower == [nil, 8.0, 7.0, 7.0]
    assert channels.middle == [nil, 10.0, 9.5, 11.0]
  end

  test "donchian rejects misaligned inputs" do
    assert_raise ArgumentError, ~r/same length/, fn ->
      Technicals.donchian([1.0, 2.0], [1.0], 2)
    end
  end

  test "rsi is 100 for a pure uptrend and 50 for a flat series" do
    assert Technicals.rsi([1.0, 2.0, 3.0, 4.0], 3) == [nil, nil, nil, 100.0]
    assert Technicals.rsi([1.0, 1.0, 1.0, 1.0], 3) == [nil, nil, nil, 50.0]
  end

  test "macd aligns the line, signal and histogram" do
    values = Enum.map(1..30, &(&1 * 1.0))
    %{macd: macd, signal: signal, histogram: histogram} = Technicals.macd(values, 3, 6, 3)

    assert length(macd) == 30
    assert length(signal) == 30
    assert length(histogram) == 30
    assert Enum.take(macd, 5) == [nil, nil, nil, nil, nil]
    assert is_float(Enum.at(macd, 5))
    assert Enum.take(signal, 7) == [nil, nil, nil, nil, nil, nil, nil]
    assert is_float(Enum.at(signal, 7))
    assert_in_delta Enum.at(histogram, 7), Enum.at(macd, 7) - Enum.at(signal, 7), 1.0e-9
  end

  test "macd is flat for a flat series" do
    %{macd: macd, signal: signal, histogram: histogram} =
      Technicals.macd(List.duplicate(100.0, 40), 3, 6, 3)

    assert Enum.drop(macd, 5) |> Enum.all?(&(&1 == 0.0))
    assert Enum.drop(signal, 7) |> Enum.all?(&(&1 == 0.0))
    assert Enum.drop(histogram, 7) |> Enum.all?(&(&1 == 0.0))
  end

  test "macd rejects invalid periods" do
    assert_raise ArgumentError, ~r/fast < slow/, fn ->
      Technicals.macd([1.0, 2.0, 3.0], 6, 3, 2)
    end
  end

  test "atr uses the true range, including gaps, with wilder smoothing" do
    highs = [10.0, 12.0, 11.0, 13.0, 12.0]
    lows = [8.0, 9.0, 9.0, 10.0, 9.0]
    closes = [9.0, 11.0, 10.0, 12.0, 10.0]

    # true ranges: 2, 3 (gap up), 2, 3, 3 (gap down)
    assert [nil, nil, first, second, third] = Technicals.atr(highs, lows, closes, 3)
    assert_in_delta first, 7 / 3, 1.0e-9
    assert_in_delta second, (7 / 3 * 2 + 3) / 3, 1.0e-9
    assert_in_delta third, (second * 2 + 3) / 3, 1.0e-9
  end

  test "atr is flat for candles with a constant range" do
    highs = List.duplicate(2.0, 4)
    lows = List.duplicate(0.0, 4)
    closes = List.duplicate(1.0, 4)

    assert Technicals.atr(highs, lows, closes, 2) == [nil, 2.0, 2.0, 2.0]
  end

  test "atr rejects misaligned inputs" do
    assert_raise ArgumentError, ~r/aligned/, fn ->
      Technicals.atr([1.0, 2.0], [1.0], [1.0, 2.0], 2)
    end
  end
end
