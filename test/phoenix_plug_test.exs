defmodule ECharts.Phoenix.PlugTest do
  use ExUnit.Case, async: true

  import Plug.Test

  test "serves a bundled asset" do
    conn = ECharts.Phoenix.Plug.call(conn(:get, "/echarts.min.js"), ECharts.Phoenix.Plug.init([]))

    assert conn.status == 200
    assert Plug.Conn.get_resp_header(conn, "content-type") == ["text/javascript; charset=utf-8"]

    assert Plug.Conn.get_resp_header(conn, "cache-control") == [
             "public, max-age=31536000, immutable"
           ]

    assert byte_size(conn.resp_body) > 100_000
  end

  test "serves the client modules" do
    for name <- ~w(echarts_hook.js echarts_client.js echarts_kino.js echarts_static.js) do
      conn = ECharts.Phoenix.Plug.call(conn(:get, "/#{name}"), ECharts.Phoenix.Plug.init([]))
      assert conn.status == 200
      assert Plug.Conn.get_resp_header(conn, "content-type") == ["text/javascript; charset=utf-8"]
    end
  end

  test "returns 404 for unknown and nested paths" do
    for path <- ["/nope.js", "/licenses/echarts-liquidfill.txt", "/echarts.min.js/extra"] do
      conn = ECharts.Phoenix.Plug.call(conn(:get, path), ECharts.Phoenix.Plug.init([]))
      assert conn.status == 404
    end
  end
end
