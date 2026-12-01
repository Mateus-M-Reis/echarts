defmodule ECharts.PhoenixTest do
  use ExUnit.Case, async: true

  @chart ECharts.new(%{
           "xAxis" => %{"type" => "category", "data" => ["a"]},
           "yAxis" => %{"type" => "value"},
           "series" => [%{"type" => "line", "data" => [1]}]
         })

  test "push_update/3 queues an echarts:update event" do
    socket = ECharts.Phoenix.push_update(%Phoenix.LiveView.Socket{}, "sales", @chart)

    assert [["echarts:update", payload]] = socket.private.live_temp.push_events
    assert payload.id == "sales"
    assert payload.chart.option == ECharts.option(@chart)
    assert payload.chart.height == 420
  end

  test "push_update/3 accepts a raw option map" do
    socket =
      ECharts.Phoenix.push_update(%Phoenix.LiveView.Socket{}, "sales", ECharts.option(@chart))

    assert [["echarts:update", %{id: "sales"}]] = socket.private.live_temp.push_events
  end
end
