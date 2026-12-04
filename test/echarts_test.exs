defmodule EChartsTest do
  use ExUnit.Case, async: true

  alias ECharts.Chart

  @option %{
    "xAxis" => %{"type" => "category", "data" => ["a", "b", "c"]},
    "yAxis" => %{"type" => "value"},
    "series" => [%{"type" => "line", "data" => [1, 3, 2]}]
  }

  describe "new/2" do
    test "builds a chart with the documented defaults" do
      chart = ECharts.new(@option)

      assert %Chart{} = chart
      assert chart.option == @option
      assert chart.height == 420
      assert chart.theme == nil
      assert chart.renderer == "canvas"
      assert chart.gl == false
      assert chart.plugins == []
      assert chart.maps == %{}
      assert chart.functions == %{}
      assert chart.events == ["click", "legendselectchanged"]
      assert chart.themes == %{}
      assert chart.theme_event == nil
    end

    test "accepts rendering options" do
      chart =
        ECharts.new(@option,
          height: 300,
          theme: :dark,
          renderer: "svg",
          plugins: [:wordcloud],
          events: [:click]
        )

      assert chart.height == 300
      assert chart.theme == "dark"
      assert chart.renderer == "svg"
      assert chart.plugins == ["wordcloud"]
      assert chart.events == ["click"]
    end

    test "normalizes light and dark presets" do
      assert ECharts.new(@option, theme: :light).theme == nil
      assert ECharts.new(@option, theme: "light").theme == nil
      assert ECharts.new(@option, theme: :dark).theme == "dark"
      assert ECharts.new(@option, theme: "dark").theme == "dark"
      assert ECharts.new(@option, theme: :corporate).theme == "corporate"
    end

    test "keeps theme maps" do
      theme = ECharts.Theme.dark()
      assert ECharts.new(@option, theme: theme).theme == theme
    end

    test "supports :all events" do
      chart = ECharts.new(@option, events: :all)
      assert chart.events == ECharts.Events.all()
    end

    test "rejects options that are not maps" do
      assert_raise ArgumentError, ~r/expected an ECharts option map/, fn ->
        ECharts.new([%{"type" => "line"}])
      end
    end

    test "rejects invalid rendering options" do
      assert_raise ArgumentError, ~r/:height/, fn -> ECharts.new(@option, height: 0) end
      assert_raise ArgumentError, ~r/:renderer/, fn -> ECharts.new(@option, renderer: "webgl") end
      assert_raise ArgumentError, ~r/unknown keys/, fn -> ECharts.new(@option, width: 800) end
      assert_raise ArgumentError, ~r/:maps/, fn -> ECharts.new(@option, maps: "nope") end

      assert_raise ArgumentError, ~r/:functions/, fn ->
        ECharts.new(@option, functions: %{"renderItem" => :not_source})
      end

      assert_raise ArgumentError, ~r/:gl/, fn -> ECharts.new(@option, gl: :yes) end

      assert_raise ArgumentError, ~r/:plugins to be a list/, fn ->
        ECharts.new(@option, plugins: "x")
      end

      assert_raise ArgumentError, ~r/:events/, fn -> ECharts.new(@option, events: [:ok, 1]) end
      assert_raise ArgumentError, ~r/:themes/, fn -> ECharts.new(@option, themes: "x") end
      assert_raise ArgumentError, ~r/:theme_event/, fn -> ECharts.new(@option, theme_event: 1) end
    end

    test "rejects unknown plugins" do
      assert_raise ArgumentError, ~r/subset of/, fn ->
        ECharts.new(@option, plugins: ["flash"])
      end
    end

    test "rejects SVG for the GL renderer" do
      assert_raise ArgumentError, ~r/requires the canvas renderer/, fn ->
        ECharts.new(@option, gl: true, renderer: "svg")
      end
    end

    test "accepts theme variants and a theme event" do
      themes = %{"light" => ECharts.Theme.light(), "dark" => "dark"}

      chart =
        ECharts.new(@option,
          theme: ECharts.Theme.dark(),
          themes: themes,
          theme_event: "app:theme"
        )

      assert chart.themes == themes
      assert chart.theme_event == "app:theme"
      assert ECharts.to_map(chart).themes == themes
    end

    test "validates maps and functions entries" do
      assert_raise ArgumentError, ~r/:maps/, fn ->
        ECharts.new(@option, maps: %{"demo" => "not geojson"})
      end

      assert_raise ArgumentError, ~r/:functions/, fn ->
        ECharts.new(@option, functions: %{render_item: :not_source})
      end
    end
  end

  describe "to_map/1 and to_json/1" do
    test "returns the client payload" do
      chart = ECharts.new(@option, height: 300, theme: ECharts.Theme.dark())
      payload = ECharts.to_map(chart)

      assert payload.option == @option
      assert payload.height == 300
      assert payload.theme == ECharts.Theme.dark()
      assert payload.renderer == "canvas"
      assert payload.gl == false
      assert payload.plugins == []
      assert payload.maps == %{}
      assert payload.functions == %{}
      assert payload.events == ["click", "legendselectchanged"]
      assert payload.themes == %{}
      assert payload.theme_event == nil
      assert payload.version == ECharts.version()
    end

    test "JSON-encodes atom keys and values" do
      chart =
        ECharts.new(%{
          xAxis: %{type: "category", data: ["a", "b"]},
          series: [%{type: "bar", data: [1, 2]}]
        })

      json = ECharts.to_json(chart)
      decoded = Jason.decode!(json)

      assert decoded["option"]["xAxis"]["type"] == "category"
      assert decoded["option"]["series"] == [%{"type" => "bar", "data" => [1, 2]}]
    end
  end

  describe "themes" do
    test "expose light and dark palettes" do
      assert ECharts.Theme.light()["backgroundColor"] == "#ffffff"
      assert ECharts.Theme.dark()["backgroundColor"] == "#0b0f14"
      assert length(ECharts.Theme.light_palette()) > 2
      assert length(ECharts.Theme.dark_palette()) > 2
    end
  end

  describe "assets" do
    test "expose the vendored versions" do
      assert ECharts.version() == "6.1.0"
      assert ECharts.Assets.echarts_gl_version() == "2.1.0"
    end

    test "allowlist the servable files" do
      assert ECharts.Assets.asset?("echarts.min.js")
      assert ECharts.Assets.asset?("echarts_hook.js")
      assert ECharts.Assets.asset?("echarts_kino.js")
      refute ECharts.Assets.asset?("../mix.exs")
      refute ECharts.Assets.asset?("licenses/echarts-liquidfill.txt")
    end

    test "resolve known paths and reject unknown ones" do
      assert ECharts.Assets.path("echarts.min.js") |> File.exists?()

      assert_raise ArgumentError, ~r/unknown ECharts asset/, fn ->
        ECharts.Assets.path("../mix.exs")
      end
    end

    test "map plugin names to bundle files" do
      assert ECharts.Assets.plugin_file(:wordcloud) == "echarts-wordcloud.min.js"
      assert ECharts.Assets.plugin_file("liquidfill") == "echarts-liquidfill.min.js"

      assert_raise ArgumentError, ~r/unknown ECharts plugin/, fn ->
        ECharts.Assets.plugin_file("flash")
      end
    end
  end
end
