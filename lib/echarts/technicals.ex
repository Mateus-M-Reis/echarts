defmodule ECharts.Technicals do
  @moduledoc """
  Small, dependency-free technical indicators.

  Every function returns a list with the same length as the input, using
  `nil` for the warm-up period. Values are floats, ready for JSON/ECharts.

  These functions feed `ECharts.Finance`, but they are plain lists and work
  with any data source:

    closes = [100.0, 101.0, 99.0, 103.0]

    ECharts.Technicals.sma(closes, 2)
    #=> [nil, 100.5, 100.0, 101.0]

    ECharts.Technicals.macd(closes, 2, 4, 2)

  """

  @doc "Simple moving average."
  @spec sma([number()], pos_integer()) :: [float() | nil]
  def sma(values, period) when is_list(values) and period > 0 do
    values
    |> Enum.with_index()
    |> Enum.map(fn {_value, index} ->
      if index + 1 < period do
        nil
      else
        values
        |> Enum.slice(index - period + 1, period)
        |> mean()
      end
    end)
  end

  @doc "Exponential moving average seeded with the first SMA."
  @spec ema([number()], pos_integer()) :: [float() | nil]
  def ema(values, period) when is_list(values) and period > 0 do
    alpha = 2 / (period + 1)

    {result, _previous} =
      values
      |> Enum.with_index()
      |> Enum.map_reduce(nil, fn {value, index}, previous ->
        cond do
          index + 1 < period ->
            {nil, nil}

          index + 1 == period ->
            seed = values |> Enum.slice(0, period) |> mean()
            {seed, seed}

          true ->
            current = value * alpha + previous * (1 - alpha)
            {current, current}
        end
      end)

    result
  end

  @doc """
  Moving Average Convergence Divergence.

  The MACD line is `EMA(fast) - EMA(slow)`, the signal line is the EMA of the
  MACD line, and the histogram is `MACD - signal`. All three lists align with
  the input and use `nil` during warm-up.
  """
  @spec macd([number()], pos_integer(), pos_integer(), pos_integer()) :: map()
  def macd(values, fast \\ 12, slow \\ 26, signal \\ 9) when is_list(values) do
    unless fast > 0 and slow > fast and signal > 0 do
      raise ArgumentError,
            "MACD requires positive periods with fast < slow, got: " <>
              "#{fast}/#{slow}/#{signal}"
    end

    macd_line = subtract(ema(values, fast), ema(values, slow))
    signal_line = ema_ignoring_nil(macd_line, signal)
    histogram = subtract(macd_line, signal_line)

    %{macd: macd_line, signal: signal_line, histogram: histogram}
  end

  @doc "Relative Strength Index (simple average gains/losses)."
  @spec rsi([number()], pos_integer()) :: [float() | nil]
  def rsi(values, period \\ 14) when is_list(values) and period > 0 do
    changes =
      values
      |> Enum.chunk_every(2, 1, :discard)
      |> Enum.map(fn [previous, current] -> current - previous end)

    values
    |> Enum.with_index()
    |> Enum.map(fn {_value, index} ->
      if index < period do
        nil
      else
        window = Enum.slice(changes, index - period, period)
        gains = window |> Enum.filter(&(&1 > 0)) |> Enum.sum()
        losses = window |> Enum.filter(&(&1 < 0)) |> Enum.map(&abs/1) |> Enum.sum()

        cond do
          gains == 0 and losses == 0 -> 50.0
          losses == 0 -> 100.0
          gains == 0 -> 0.0
          true -> 100 - 100 / (1 + gains / losses)
        end
      end
    end)
  end

  @doc """
  Average True Range with Wilder's smoothing.

  `highs`, `lows` and `closes` must be aligned. The true range of the first
  candle is `high - low`, since it has no previous close; the following ones
  are the largest of `high - low`, `abs(high - previous_close)` and
  `abs(low - previous_close)`, so gaps count as volatility.

  The first value lands on index `period - 1` (the mean of the first `period`
  true ranges) and each following value is
  `(previous * (period - 1) + true_range) / period`.
  """
  @spec atr([number()], [number()], [number()], pos_integer()) :: [float() | nil]
  def atr(highs, lows, closes, period \\ 14)
      when is_list(highs) and is_list(lows) and is_list(closes) and period > 0 do
    unless length(highs) == length(lows) and length(lows) == length(closes) do
      raise ArgumentError,
            "atr requires aligned highs/lows/closes, got " <>
              "#{length(highs)}, #{length(lows)} and #{length(closes)}"
    end

    highs
    |> Enum.zip(lows)
    |> Enum.zip(closes)
    |> Enum.map(fn {{high, low}, close} -> {high, low, close} end)
    |> true_ranges()
    |> wilder(period)
  end

  @doc "Bollinger bands (population standard deviation)."
  @spec bollinger([number()], pos_integer(), number()) :: map()
  def bollinger(values, period \\ 20, deviations \\ 2.0)
      when is_list(values) and period > 0 do
    bands =
      values
      |> Enum.with_index()
      |> Enum.map(fn {_value, index} ->
        if index + 1 < period do
          {nil, nil, nil}
        else
          window = Enum.slice(values, index - period + 1, period)
          middle = mean(window)
          width = standard_deviation(window, middle) * deviations
          {middle, middle + width, middle - width}
        end
      end)

    %{
      middle: Enum.map(bands, &elem(&1, 0)),
      upper: Enum.map(bands, &elem(&1, 1)),
      lower: Enum.map(bands, &elem(&1, 2))
    }
  end

  @doc """
  Donchian channel: highest high and lowest low over `period` candles.

  `highs` and `lows` must be aligned. The middle line is the midpoint of the
  channel and, like the other indicators, the warm-up values are `nil`.
  """
  @spec donchian([number()], [number()], pos_integer()) :: map()
  def donchian(highs, lows, period \\ 20)
      when is_list(highs) and is_list(lows) and period > 0 do
    if length(highs) != length(lows) do
      raise ArgumentError,
            "donchian requires highs and lows of the same length, got " <>
              "#{length(highs)} and #{length(lows)}"
    end

    pairs = Enum.zip(highs, lows)

    bands =
      pairs
      |> Enum.with_index()
      |> Enum.map(fn {_pair, index} ->
        if index + 1 < period do
          {nil, nil}
        else
          window = Enum.slice(pairs, index - period + 1, period)
          upper = window |> Enum.map(&elem(&1, 0)) |> Enum.max()
          lower = window |> Enum.map(&elem(&1, 1)) |> Enum.min()
          {upper, lower}
        end
      end)

    %{
      upper: Enum.map(bands, &elem(&1, 0)),
      middle: Enum.map(bands, fn {upper, lower} -> midpoint(upper, lower) end),
      lower: Enum.map(bands, &elem(&1, 1))
    }
  end

  defp true_ranges([]), do: []

  defp true_ranges([{high, low, close} | rest]) do
    {tail, _last_close} =
      Enum.map_reduce(rest, close, fn {high, low, close}, previous_close ->
        true_range = Enum.max([high - low, abs(high - previous_close), abs(low - previous_close)])
        {true_range, close}
      end)

    [high - low | tail]
  end

  defp wilder(values, period) do
    {result, _previous} =
      values
      |> Enum.with_index()
      |> Enum.map_reduce(nil, fn {value, index}, previous ->
        cond do
          index + 1 < period ->
            {nil, previous}

          index + 1 == period ->
            average = values |> Enum.slice(0, period) |> mean()
            {average, average}

          true ->
            current = (previous * (period - 1) + value) / period
            {current, current}
        end
      end)

    result
  end

  defp midpoint(nil, _lower), do: nil
  defp midpoint(_upper, nil), do: nil
  defp midpoint(upper, lower), do: (upper + lower) / 2

  defp subtract(left, right) do
    Enum.zip_with(left, right, fn left, right ->
      if is_number(left) and is_number(right), do: left - right, else: nil
    end)
  end

  defp ema_ignoring_nil(values, period) do
    indexed =
      values
      |> Enum.with_index()
      |> Enum.filter(fn {value, _index} -> is_number(value) end)

    indices = Enum.map(indexed, &elem(&1, 1))

    signal_by_index =
      indexed
      |> Enum.map(&elem(&1, 0))
      |> ema(period)
      |> then(&Map.new(Enum.zip(indices, &1)))

    values
    |> Enum.with_index()
    |> Enum.map(fn {_value, index} -> Map.get(signal_by_index, index) end)
  end

  defp mean([]), do: nil
  defp mean(values), do: Enum.sum(values) / length(values)

  defp standard_deviation(values, mean) do
    variance =
      values
      |> Enum.map(fn value -> (value - mean) ** 2 end)
      |> Enum.sum()
      |> Kernel./(length(values))

    :math.sqrt(variance)
  end
end
