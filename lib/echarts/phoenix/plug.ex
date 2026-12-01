if Code.ensure_loaded?(Plug) do
  defmodule ECharts.Phoenix.Plug do
    @moduledoc """
    Serves the vendored ECharts bundles and the JavaScript clients.

    Mount it in your router:

        forward "/echarts", ECharts.Phoenix.Plug

    This makes the files listed by `ECharts.Assets.files/0` available under
    `/echarts`, for example `/echarts/echarts.min.js` and
    `/echarts/echarts_hook.js`.

    The plug only serves an allowlist of bundled files. Unknown paths return
    404, so it cannot be used to read arbitrary files.
    """

    @behaviour Plug

    import Plug.Conn

    @impl true
    def init(opts), do: opts

    @impl true
    def call(%Plug.Conn{path_info: [name]} = conn, _opts) do
      if ECharts.Assets.asset?(name) do
        conn
        |> put_resp_header("content-type", ECharts.Assets.mime_type(name))
        |> put_resp_header("cache-control", "public, max-age=31536000, immutable")
        |> send_file(200, ECharts.Assets.path(name))
        |> halt()
      else
        conn
        |> send_resp(404, "not found")
        |> halt()
      end
    end

    def call(conn, _opts) do
      conn
      |> send_resp(404, "not found")
      |> halt()
    end
  end
end
