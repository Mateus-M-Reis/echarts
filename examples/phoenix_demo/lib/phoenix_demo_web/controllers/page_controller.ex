defmodule PhoenixDemoWeb.PageController do
  use PhoenixDemoWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end

  def static(conn, _params) do
    chart =
      ECharts.Express.pie(
        [
          %{"name" => "Line", "value" => 39},
          %{"name" => "Bar", "value" => 24},
          %{"name" => "Pie", "value" => 18},
          %{"name" => "Other", "value" => 19}
        ],
        name: "name",
        value: "value",
        title: "Static chart, mounted by echarts_static.js",
        donut: true,
        height: 420
      )

    render(conn, :static, chart: chart)
  end
end
