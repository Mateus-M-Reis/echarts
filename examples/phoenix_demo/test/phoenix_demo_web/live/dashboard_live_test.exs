defmodule PhoenixDemoWeb.DashboardLiveTest do
  use PhoenixDemoWeb.ConnCase

  import Phoenix.LiveViewTest

  test "renders the chart component", %{conn: conn} do
    {:ok, view, html} = live(conn, ~p"/dashboard")

    assert html =~ "ECharts + Phoenix LiveView"
    assert has_element?(view, "#sales[phx-hook='EChartsHook']")
    assert has_element?(view, "#sales[data-echarts]")
  end

  test "randomize assigns a new chart", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/dashboard")

    before = payload(view)
    render_click(view, "randomize")
    updated = payload(view)

    assert is_binary(before)
    assert is_binary(updated)
    assert before != updated
  end

  test "push_update sends the echarts:update event", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/dashboard")

    render_click(view, "push_update")

    assert_push_event(view, "echarts:update", %{
      id: "sales",
      chart: %{option: %{"series" => [%{"type" => "bar"}]}}
    })
  end

  test "toggle_theme rebuilds the chart with the dark theme", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/dashboard")

    render_click(view, "toggle_theme")

    payload = payload(view) |> Jason.decode!()
    assert payload["theme"] == "dark"
  end

  test "forwards echarts_event to the LiveView", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/dashboard")

    render_hook(view, "echarts_event", %{
      "type" => "click",
      "data" => %{"name" => "Mon", "seriesName" => "sales"}
    })

    html = render(view)
    assert html =~ "click"
    assert html =~ "Mon"
  end

  defp payload(view) do
    view
    |> render()
    |> LazyHTML.from_fragment()
    |> LazyHTML.query("#sales")
    |> LazyHTML.attribute("data-echarts")
    |> List.first()
  end
end
