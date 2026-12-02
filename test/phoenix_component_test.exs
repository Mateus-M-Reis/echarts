defmodule ECharts.Phoenix.ComponentTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest
  require Phoenix.LiveViewTest

  alias ECharts.Phoenix.Component

  @chart ECharts.new(%{
           "xAxis" => %{"type" => "category", "data" => ["a", "b"]},
           "yAxis" => %{"type" => "value"},
           "series" => [%{"type" => "bar", "data" => [1, 2]}]
         })

  describe "echarts/1" do
    test "renders the hook and the JSON payload" do
      html = render_component(&Component.echarts/1, %{id: "sales", chart: @chart})

      assert html =~ ~s(id="sales")
      assert html =~ ~s(phx-hook="EChartsHook")
      assert html =~ ~s(data-asset-base="/echarts")
      assert html =~ ~s(data-asset-version="6.1.0")
      assert html =~ ~s(style="height: 420px;")

      payload =
        html
        |> LazyHTML.from_document()
        |> LazyHTML.query("#sales")
        |> LazyHTML.attribute("data-echarts")
        |> List.first()
        |> Jason.decode!()

      assert payload["height"] == 420
      assert payload["option"]["series"] == [%{"type" => "bar", "data" => [1, 2]}]
    end

    test "accepts a raw option map" do
      html = render_component(&Component.echarts/1, %{id: "raw", chart: ECharts.option(@chart)})
      assert html =~ ~s(id="raw")
      assert html =~ ~s(phx-hook="EChartsHook")
    end

    test "passes class, style and extra attributes" do
      html =
        render_component(&Component.echarts/1, %{
          id: "styled",
          chart: @chart,
          class: "h-96 w-full",
          style: "border: 1px solid red",
          rest: %{"data-testid" => "chart"}
        })

      assert html =~ ~s(class="h-96 w-full")
      assert html =~ ~s(style="height: 420px; border: 1px solid red")
      assert html =~ ~s(data-testid="chart")
    end

    test "uses the chart height" do
      chart = ECharts.new(ECharts.option(@chart), height: 240)
      html = render_component(&Component.echarts/1, %{id: "short", chart: chart})
      assert html =~ ~s(style="height: 240px;")
    end

    test "rejects invalid charts" do
      assert_raise ArgumentError, ~r/expected an ECharts.Chart/, fn ->
        render_component(&Component.echarts/1, %{id: "bad", chart: 123})
      end
    end
  end

  describe "static_echarts/2" do
    test "renders a container, the payload and the module loader" do
      html = Component.static_echarts(@chart, id: "static-chart") |> rendered_to_string()

      assert html =~ ~s(id="static-chart")
      assert html =~ "data-echarts-static"
      assert html =~ ~s(data-asset-base="/echarts")
      assert html =~ ~s(src="/echarts/echarts_static.js")

      payload =
        html
        |> LazyHTML.from_document()
        |> LazyHTML.query("#static-chart")
        |> LazyHTML.attribute("data-echarts")
        |> List.first()
        |> Jason.decode!()

      assert payload["option"]["series"] == [%{"type" => "bar", "data" => [1, 2]}]
    end

    test "honours a custom asset base" do
      html =
        Component.static_echarts(@chart, id: "cdn", asset_base: "https://cdn.example.com/echarts")
        |> rendered_to_string()

      assert html =~ "https://cdn.example.com/echarts/echarts_static.js"
    end

    test "escapes the payload inside the attribute" do
      chart =
        ECharts.new(%{
          "title" => %{"text" => "</script><script>alert(1)</script>"},
          "series" => []
        })

      html = Component.static_echarts(chart, id: "escaped") |> rendered_to_string()

      refute html =~ "</script><script>alert(1)</script>"

      payload =
        html
        |> LazyHTML.from_document()
        |> LazyHTML.query("#escaped")
        |> LazyHTML.attribute("data-echarts")
        |> List.first()
        |> Jason.decode!()

      assert payload["option"]["title"]["text"] == "</script><script>alert(1)</script>"
    end

    test "rejects component-style assigns with a helpful error" do
      assert_raise ArgumentError, ~r/static_echarts\/2 is a function/, fn ->
        Component.static_echarts(%{chart: @chart, id: "sales"})
      end
    end

    test "rejects invalid ids" do
      assert_raise ArgumentError, ~r/valid DOM id/, fn ->
        Component.static_echarts(@chart, id: "bad id")
      end
    end
  end
end
