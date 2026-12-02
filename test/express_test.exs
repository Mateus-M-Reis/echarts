defmodule ECharts.ExpressTest do
  use ExUnit.Case, async: true

  alias ECharts.Chart

  @rows [
    %{"month" => "Jan", "sales" => 42, "cost" => 10},
    %{"month" => "Feb", "sales" => 55, "cost" => 15},
    %{"month" => "Mar", "sales" => 38, "cost" => 12}
  ]

  describe "line/2" do
    test "builds a category line chart from a list of maps" do
      chart = ECharts.Express.line(@rows, x: "month", y: "sales", title: "Sales")

      assert %Chart{} = chart
      option = ECharts.option(chart)

      assert option["xAxis"] == %{"type" => "category", "data" => ["Jan", "Feb", "Mar"]}

      assert [series] = option["series"]
      assert series["type"] == "line"
      assert series["name"] == "sales"
      assert series["data"] == [42, 55, 38]
      assert option["title"] == %{"text" => "Sales"}
    end

    test "accepts atom keys and rendering options" do
      rows = [%{month: "Jan", sales: 42}, %{month: "Feb", sales: 55}]

      chart =
        ECharts.Express.line(rows,
          x: :month,
          y: :sales,
          height: 300,
          theme: :dark,
          smooth: true
        )

      assert chart.height == 300
      assert chart.theme == "dark"

      option = ECharts.option(chart)
      assert [series] = option["series"]
      assert series["smooth"] == true
    end

    test "creates one series per y field" do
      chart = ECharts.Express.line(@rows, x: "month", y: ["sales", "cost"])
      option = ECharts.option(chart)

      assert [sales, cost] = option["series"]
      assert sales["name"] == "sales"
      assert cost["name"] == "cost"
      assert option["legend"] == %{"top" => 0}
    end

    test "stacks series" do
      chart = ECharts.Express.area(@rows, x: "month", y: "sales", stack: "total")
      [series] = ECharts.option(chart)["series"]

      assert series["areaStyle"] == %{"opacity" => 0.18}
      assert series["stack"] == "total"
    end

    test "accepts a columnar map" do
      chart =
        ECharts.Express.line(%{"month" => ["Jan", "Feb"], "sales" => [1, 2]},
          x: :month,
          y: :sales
        )

      option = ECharts.option(chart)
      assert option["xAxis"]["data"] == ["Jan", "Feb"]
      assert [%{"data" => [1, 2]}] = option["series"]
    end
  end

  describe "bar/2 and scatter/2" do
    test "bar sets boundary gap" do
      option = ECharts.Express.bar(@rows, x: "month", y: "sales") |> ECharts.option()
      assert option["xAxis"]["boundaryGap"] == true
      assert [%{"type" => "bar"}] = option["series"]
    end

    test "numeric x values become [x, y] pairs on a value axis" do
      rows = [%{"x" => 1, "y" => 10}, %{"x" => 2, "y" => 20}]

      option = ECharts.Express.scatter(rows, x: "x", y: "y") |> ECharts.option()

      assert option["xAxis"]["type"] == "value"
      assert option["xAxis"]["scale"] == true
      assert [%{"data" => [[1, 10], [2, 20]]}] = option["series"]
    end

    test "explicit time axes keep pairs" do
      rows = [
        %{"at" => ~D[2026-01-01], "value" => 1},
        %{"at" => ~D[2026-01-02], "value" => 2}
      ]

      option = ECharts.Express.line(rows, x: "at", y: "value", x_type: "time") |> ECharts.option()

      assert option["xAxis"]["type"] == "time"
      assert [%{"data" => [[~D[2026-01-01], 1], [~D[2026-01-02], 2]]}] = option["series"]
    end
  end

  describe "pie/2" do
    test "builds slices from name and value fields" do
      rows = [%{"label" => "A", "total" => 40}, %{"label" => "B", "total" => 60}]

      chart = ECharts.Express.pie(rows, name: "label", value: "total", donut: true)
      option = ECharts.option(chart)

      assert [series] = option["series"]
      assert series["type"] == "pie"
      assert series["radius"] == ["45%", "70%"]
      assert series["data"] == [%{"name" => "A", "value" => 40}, %{"name" => "B", "value" => 60}]
      assert option["tooltip"] == %{"trigger" => "item"}
    end

    test "supports rose charts" do
      chart = ECharts.Express.pie(@rows, name: "month", value: "sales", rose: true)
      [series] = ECharts.option(chart)["series"]
      assert series["roseType"] == "radius"
    end
  end

  describe "candlestick/2" do
    @candles [
      %{
        "date" => "2026-01-01",
        "open" => 100,
        "high" => 110,
        "low" => 95,
        "close" => 105,
        "volume" => 10
      },
      %{
        "date" => "2026-01-02",
        "open" => 105,
        "high" => 115,
        "low" => 100,
        "close" => 102,
        "volume" => 20
      }
    ]

    test "orders values as [open, close, low, high]" do
      chart =
        ECharts.Express.candlestick(@candles,
          x: "date",
          open: "open",
          high: "high",
          low: "low",
          close: "close"
        )

      option = ECharts.option(chart)
      assert [series] = option["series"]
      assert series["type"] == "candlestick"
      assert series["data"] == [[100, 105, 95, 110], [105, 102, 100, 115]]
      assert option["xAxis"]["data"] == ["2026-01-01", "2026-01-02"]
    end

    test "adds a volume panel when :volume is given" do
      chart =
        ECharts.Express.candlestick(@candles,
          x: "date",
          open: "open",
          high: "high",
          low: "low",
          close: "close",
          volume: "volume"
        )

      option = ECharts.option(chart)

      assert [price, volume] = option["series"]
      assert price["type"] == "candlestick"
      assert volume["type"] == "bar"
      assert volume["data"] == [10, 20]
      assert volume["xAxisIndex"] == 1
      assert length(option["grid"]) == 2
      assert length(option["xAxis"]) == 2
    end

    test "omits the volume panel without :volume" do
      option =
        ECharts.Express.candlestick(@candles,
          x: "date",
          open: "open",
          high: "high",
          low: "low",
          close: "close"
        )
        |> ECharts.option()

      assert [_series] = option["series"]
      assert is_map(option["grid"])
    end
  end

  describe "errors" do
    test "require x and y" do
      assert_raise ArgumentError, ~r/:x/, fn -> ECharts.Express.line(@rows, y: "sales") end
      assert_raise ArgumentError, ~r/:y/, fn -> ECharts.Express.line(@rows, x: "month") end
    end

    test "reject unknown columns" do
      assert_raise ArgumentError, ~r/column "nope" is not present/, fn ->
        ECharts.Express.line(@rows, x: "nope", y: "sales")
      end
    end

    test "reject unknown options" do
      assert_raise ArgumentError, ~r/unknown keys/, fn ->
        ECharts.Express.line(@rows, x: "month", y: "sales", color: "red")
      end
    end

    test "reject unsupported data shapes" do
      assert_raise ArgumentError, ~r/expected every data row to be a map/, fn ->
        ECharts.Express.line([1, 2, 3], x: "x", y: "y")
      end

      assert_raise ArgumentError, ~r/columnar map of lists/, fn ->
        ECharts.Express.line(%{"x" => 1}, x: "x", y: "y")
      end
    end

    test "reject mismatched column lengths" do
      assert_raise ArgumentError, ~r/same length/, fn ->
        ECharts.Express.line(%{"x" => [1, 2], "y" => [1]}, x: "x", y: "y")
      end
    end

    test "reject invalid x_type" do
      assert_raise ArgumentError, ~r/:x_type/, fn ->
        ECharts.Express.line(@rows, x: "month", y: "sales", x_type: "ordinal")
      end
    end
  end

  describe "histogram/2" do
    test "bins values and returns a bar series" do
      rows = for value <- 0..9, do: %{"v" => value}
      option = ECharts.Express.histogram(rows, value: "v", bins: 5) |> ECharts.option()

      assert option["xAxis"]["type"] == "category"
      assert length(option["xAxis"]["data"]) == 5
      assert [series] = option["series"]
      assert series["type"] == "bar"
      assert series["data"] == [2, 2, 2, 2, 2]
      assert Enum.sum(series["data"]) == 10
    end

    test "uses Sturges' rule by default and a single bin for a constant value" do
      rows = for _ <- 1..100, do: %{"v" => 1}
      option = ECharts.Express.histogram(rows, value: "v") |> ECharts.option()

      assert option["xAxis"]["data"] == ["1"]
      assert [%{"data" => [100]}] = option["series"]
    end

    test "supports an explicit bin width" do
      rows = [%{"v" => 0}, %{"v" => 1}, %{"v" => 2}, %{"v" => 3}]
      option = ECharts.Express.histogram(rows, value: "v", bin_width: 2) |> ECharts.option()

      assert length(option["xAxis"]["data"]) == 2
      assert [%{"data" => [2, 2]}] = option["series"]
    end

    test "handles empty data" do
      option = ECharts.Express.histogram([], value: "v") |> ECharts.option()
      assert option["xAxis"]["data"] == []
      assert [%{"data" => []}] = option["series"]
    end

    test "rejects non-numeric values and invalid bins" do
      assert_raise ArgumentError, ~r/numeric/, fn ->
        ECharts.Express.histogram([%{"v" => "nope"}], value: "v")
      end

      assert_raise ArgumentError, ~r/:bins/, fn ->
        ECharts.Express.histogram([%{"v" => 1}], value: "v", bins: 0)
      end
    end
  end

  describe "boxplot/2" do
    test "summarises each group as five numbers" do
      rows = Enum.map([1, 2, 3, 4, 5], fn value -> %{"g" => "A", "v" => value} end)

      option = ECharts.Express.boxplot(rows, x: "g", y: "v") |> ECharts.option()

      assert option["xAxis"]["data"] == ["A"]

      assert [%{"type" => "boxplot", "data" => [[1, 2, 3, 4, 5]]}] = option["series"]
    end

    test "interpolates quartiles for an even count" do
      rows = Enum.map([1, 2, 3, 4], fn value -> %{"g" => "A", "v" => value} end)

      option = ECharts.Express.boxplot(rows, x: "g", y: "v") |> ECharts.option()
      [series] = option["series"]
      [stats] = series["data"]

      assert stats == [1, 1.75, 2.5, 3.25, 4]
    end

    test "keeps group order and adds outliers" do
      rows =
        for group <- ["B", "A"],
            value <- [1, 2, 3, 4, 100],
            do: %{"g" => group, "v" => value}

      option = ECharts.Express.boxplot(rows, x: "g", y: "v", outliers: true) |> ECharts.option()

      assert option["xAxis"]["data"] == ["B", "A"]
      assert [boxplot, scatter] = option["series"]
      assert boxplot["type"] == "boxplot"
      assert scatter["type"] == "scatter"
      assert [_, _] = scatter["data"]
    end

    test "rejects non-numeric values" do
      assert_raise ArgumentError, ~r/numeric/, fn ->
        ECharts.Express.boxplot([%{"g" => "A", "v" => "nope"}], x: "g", y: "v")
      end
    end
  end

  describe "heatmap/2" do
    test "builds category axes and [x, y, value] points" do
      rows = [
        %{"x" => "a", "y" => "u", "v" => 1},
        %{"x" => "b", "y" => "u", "v" => 2},
        %{"x" => "a", "y" => "v", "v" => 3}
      ]

      option = ECharts.Express.heatmap(rows, x: "x", y: "y", value: "v") |> ECharts.option()

      assert option["xAxis"]["data"] == ["a", "b"]
      assert option["yAxis"]["data"] == ["u", "v"]
      assert option["visualMap"]["min"] == 1
      assert option["visualMap"]["max"] == 3

      assert [%{"type" => "heatmap", "data" => data}] = option["series"]
      assert data == [[0, 0, 1], [1, 0, 2], [0, 1, 3]]
    end

    test "can omit the visual map and labels" do
      rows = [%{"x" => "a", "y" => "u", "v" => 1}]

      option =
        ECharts.Express.heatmap(rows, x: "x", y: "y", value: "v", visual_map: false, label: false)
        |> ECharts.option()

      refute Map.has_key?(option, "visualMap")
      assert [%{"label" => %{"show" => false}}] = option["series"]
    end

    test "skips nil values and rejects non-numeric ones" do
      rows = [%{"x" => "a", "y" => "u", "v" => nil}, %{"x" => "b", "y" => "u", "v" => 2}]
      option = ECharts.Express.heatmap(rows, x: "x", y: "y", value: "v") |> ECharts.option()
      assert [%{"data" => [[1, 0, 2]]}] = option["series"]

      assert_raise ArgumentError, ~r/numeric/, fn ->
        ECharts.Express.heatmap([%{"x" => "a", "y" => "u", "v" => "nope"}],
          x: "x",
          y: "y",
          value: "v"
        )
      end
    end
  end
end
