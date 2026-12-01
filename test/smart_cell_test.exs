defmodule ECharts.Kino.SmartCellTest do
  use ExUnit.Case, async: true

  alias ECharts.Kino.SmartCell

  @base %{
    "chart_type" => "line",
    "data_variable" => "df",
    "x_field" => "month",
    "y_field" => "sales",
    "name_field" => "",
    "value_field" => "",
    "open_field" => "",
    "high_field" => "",
    "low_field" => "",
    "close_field" => "",
    "volume_field" => "",
    "title" => "",
    "height" => "420",
    "theme" => "light"
  }

  describe "to_source/1" do
    test "generates a line chart call" do
      assert SmartCell.to_source(@base) ==
               ~s[ECharts.Express.line(df, x: "month", y: "sales", height: 420) |> ECharts.Kino.render()]
    end

    test "carries the title, height and theme" do
      attrs = %{
        @base
        | "chart_type" => "bar",
          "title" => "Sales",
          "height" => "360",
          "theme" => "dark"
      }

      assert SmartCell.to_source(attrs) ==
               ~s[ECharts.Express.bar(df, x: "month", y: "sales", title: "Sales", height: 360, theme: :dark) |> ECharts.Kino.render()]
    end

    test "generates area and scatter calls" do
      assert SmartCell.to_source(%{@base | "chart_type" => "area"}) =~ "ECharts.Express.area(df,"

      assert SmartCell.to_source(%{@base | "chart_type" => "scatter"}) =~
               "ECharts.Express.scatter(df,"
    end

    test "generates a pie call" do
      attrs = %{@base | "chart_type" => "pie", "name_field" => "label", "value_field" => "total"}

      assert SmartCell.to_source(attrs) ==
               ~s[ECharts.Express.pie(df, name: "label", value: "total", height: 420) |> ECharts.Kino.render()]
    end

    test "generates a candlestick call with volume" do
      attrs = %{
        @base
        | "chart_type" => "candlestick",
          "open_field" => "open",
          "high_field" => "high",
          "low_field" => "low",
          "close_field" => "close",
          "volume_field" => "volume"
      }

      source = SmartCell.to_source(attrs)

      assert source =~ "ECharts.Express.candlestick(df, x: \"month\", open: \"open\""
      assert source =~ "volume: \"volume\""
    end

    test "returns a comment when the fields are incomplete" do
      assert SmartCell.to_source(%{@base | "x_field" => ""}) ==
               "# Select a data variable and the chart fields"

      assert SmartCell.to_source(%{@base | "data_variable" => ""}) ==
               "# Select a data variable and the chart fields"
    end

    test "rejects variable names that are not identifiers" do
      assert SmartCell.to_source(%{@base | "data_variable" => "df; System.halt()"}) ==
               "# Select a data variable and the chart fields"
    end

    test "ignores an invalid height" do
      source = SmartCell.to_source(%{@base | "height" => "abc"})
      refute source =~ "height:"
    end
  end

  describe "columns_for/1" do
    test "reads string and atom keys from a list of maps" do
      assert SmartCell.columns_for([%{"b" => 1, "a" => 2}]) == [
               %{"name" => "a", "type" => "any"},
               %{"name" => "b", "type" => "any"}
             ]

      assert SmartCell.columns_for([%{a: 1, b: 2}]) == [
               %{"name" => "a", "type" => "any"},
               %{"name" => "b", "type" => "any"}
             ]
    end

    test "reads columnar maps" do
      assert SmartCell.columns_for(%{"x" => [1, 2], "y" => [3, 4]}) == [
               %{"name" => "x", "type" => "any"},
               %{"name" => "y", "type" => "any"}
             ]
    end

    test "returns nil for non-tabular values" do
      assert SmartCell.columns_for(42) == nil
      assert SmartCell.columns_for("text") == nil
      assert SmartCell.columns_for([1, 2, 3]) == nil
      assert SmartCell.columns_for(%{}) == nil
    end
  end

  test "is registered with Kino" do
    assert SmartCell in Application.get_env(:kino, :smart_cell_modules, [])
  end
end
