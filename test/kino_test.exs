defmodule ECharts.KinoTest do
  use ExUnit.Case, async: false

  @option %{
    "xAxis" => %{"type" => "category", "data" => ["a", "b", "c"]},
    "yAxis" => %{"type" => "value"},
    "series" => [%{"type" => "line", "data" => [1, 3, 2]}]
  }

  test "builds a live kino from an option map" do
    kino = ECharts.Kino.new(@option)

    assert %Kino.JS.Live{module: ECharts.Kino} = kino
    assert is_pid(kino.pid)
    assert is_binary(kino.ref)

    state = :sys.get_state(kino.pid)
    assert state.ctx.assigns.chart.option == @option
  end

  test "accepts a chart and rendering options" do
    chart = ECharts.new(@option, height: 300, theme: :dark)
    kino = ECharts.Kino.new(chart)

    assert :sys.get_state(kino.pid).ctx.assigns.chart == chart

    assert_raise ArgumentError, ~r/pass either/, fn ->
      ECharts.Kino.new(chart, height: 200)
    end
  end

  test "push/2 replaces the stored chart" do
    kino = ECharts.Kino.new(@option)

    new_option = %{
      "xAxis" => %{"type" => "category", "data" => ["x"]},
      "yAxis" => %{"type" => "value"},
      "series" => [%{"type" => "bar", "data" => [9]}]
    }

    assert :ok = ECharts.Kino.push(kino, new_option)
    assert :sys.get_state(kino.pid).ctx.assigns.chart.option == new_option
  end

  test "subscribe/2 forwards every event to the caller" do
    kino = ECharts.Kino.new(@option)

    assert :ok = ECharts.Kino.subscribe(kino, :chart_events)

    assert :ok =
             ECharts.Kino.dispatch_event(kino, %{"type" => "click", "data" => %{"name" => "a"}})

    assert_receive {:chart_events, %{"type" => "click", "data" => %{"name" => "a"}}}
  end

  test "subscribe/3 filters by event type" do
    kino = ECharts.Kino.new(@option)

    assert :ok = ECharts.Kino.subscribe(kino, :clicks, :click)
    assert :ok = ECharts.Kino.dispatch_event(kino, %{"type" => "legendselectchanged"})
    refute_receive {:clicks, _}

    assert :ok = ECharts.Kino.dispatch_event(kino, %{"type" => "click"})
    assert_receive {:clicks, %{"type" => "click"}}
  end

  test "subscribe/4 accepts an explicit pid" do
    kino = ECharts.Kino.new(@option)
    parent = self()

    pid =
      spawn(fn ->
        receive do
          {:forwarded, payload} -> send(parent, {:child_received, payload})
        end
      end)

    assert :ok = ECharts.Kino.subscribe(kino, pid, :forwarded)
    assert :ok = ECharts.Kino.dispatch_event(kino, %{"type" => "click"})
    assert_receive {:child_received, %{"type" => "click"}}
  end

  test "accepts JSON-encoded event payloads" do
    kino = ECharts.Kino.new(@option)
    assert :ok = ECharts.Kino.subscribe(kino, :events)

    payload = Jason.encode!(%{"type" => "click", "data" => %{"seriesName" => "s"}})
    assert :ok = Kino.JS.Live.cast(kino, {:dispatch_event, payload})

    assert_receive {:events, %{"type" => "click", "data" => %{"seriesName" => "s"}}}
  end

  test "packages the client, the shared module and the vendor bundles" do
    assets = ECharts.Kino.__assets_info__()
    assert assets.js_path == "echarts_kino.js"
    assert File.exists?(assets.archive_path)

    {:ok, entries} = :erl_tar.table(String.to_charlist(assets.archive_path), [:compressed])
    files = Enum.map(entries, &List.to_string/1)

    assert "echarts_kino.js" in files
    assert "echarts_client.js" in files
    assert "echarts.min.js" in files
    assert "echarts-gl.min.js" in files
  end
end
