defmodule ECharts.ChartMergeTest do
  use ExUnit.Case, async: true

  alias ECharts.Chart

  @line %{
    "xAxis" => %{"type" => "category", "data" => ["a", "b"]},
    "yAxis" => %{"type" => "value"},
    "title" => %{"text" => "First"},
    "series" => [%{"type" => "line", "name" => "sales", "data" => [1, 2]}]
  }

  @bar %{
    "xAxis" => %{"type" => "category", "data" => ["a", "b"]},
    "yAxis" => %{"type" => "value"},
    "title" => %{"text" => "Second", "subtext" => "merged"},
    "series" => [%{"type" => "bar", "name" => "target", "data" => [2, 1]}]
  }

  test "concatenates series and deep-merges the other options" do
    left = ECharts.new(@line, height: 300)
    right = ECharts.new(@bar, height: 500)

    merged = Chart.merge(left, right)
    option = merged.option

    assert merged.height == 300
    assert [line, bar] = option["series"]
    assert line["type"] == "line"
    assert bar["type"] == "bar"
    assert option["title"] == %{"text" => "Second", "subtext" => "merged"}
    assert option["xAxis"]["data"] == ["a", "b"]
  end

  test "merges maps and functions and unions plugins and events" do
    geo_a = %{"type" => "FeatureCollection", "features" => []}
    geo_b = %{"type" => "FeatureCollection", "features" => []}

    left =
      ECharts.new(@line,
        maps: %{"a" => geo_a},
        functions: %{"one" => "function () {}"},
        plugins: ["wordcloud"],
        events: [:click]
      )

    right =
      ECharts.new(@bar,
        maps: %{"b" => geo_b},
        functions: %{"two" => "function () {}"},
        plugins: ["liquidfill"],
        events: [:legendselectchanged]
      )

    merged = Chart.merge(left, right)

    assert merged.maps == %{"a" => geo_a, "b" => geo_b}
    assert merged.functions == %{"one" => "function () {}", "two" => "function () {}"}
    assert merged.plugins == ["wordcloud", "liquidfill"]
    assert merged.events == ["click", "legendselectchanged"]
  end

  test "supports atom-keyed options" do
    left = ECharts.new(%{title: %{text: "A"}, series: [%{type: "line"}]})
    right = ECharts.new(%{title: %{text: "B"}, series: [%{type: "bar"}]})

    option = Chart.merge(left, right).option

    assert Enum.map(option[:series], & &1[:type]) == ["line", "bar"]
    assert option[:title][:text] == "B"
  end

  test "rejects charts with incompatible rendering options" do
    left = ECharts.new(@line, theme: :dark)

    assert_raise ArgumentError, ~r/different theme/, fn ->
      Chart.merge(left, ECharts.new(@bar, theme: :light))
    end

    assert_raise ArgumentError, ~r/different renderer/, fn ->
      Chart.merge(ECharts.new(@line), ECharts.new(@bar, renderer: "svg"))
    end

    assert_raise ArgumentError, ~r/different gl/, fn ->
      Chart.merge(ECharts.new(@line), ECharts.new(@bar, gl: true))
    end
  end

  test "ECharts.merge/2 delegates to Chart.merge/2" do
    merged = ECharts.merge(ECharts.new(@line), ECharts.new(@bar))
    assert %Chart{} = merged
    assert length(merged.option["series"]) == 2
  end
end
