defmodule PhoenixDemoWeb.PageControllerTest do
  use PhoenixDemoWeb.ConnCase

  test "GET / renders the demo landing page", %{conn: conn} do
    conn = get(conn, ~p"/")
    assert html_response(conn, 200) =~ "Apache ECharts, rendered from Elixir"
  end

  test "GET /static renders a chart mounted by the static module", %{conn: conn} do
    conn = get(conn, ~p"/static")

    html = html_response(conn, 200)

    assert html =~ ~s(id="static-pie")
    assert html =~ "data-echarts-static"
    assert html =~ "/echarts/echarts_static.js"
  end
end
