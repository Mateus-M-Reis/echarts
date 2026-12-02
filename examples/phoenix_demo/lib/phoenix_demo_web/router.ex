defmodule PhoenixDemoWeb.Router do
  use PhoenixDemoWeb, :router

  pipeline :browser do
    plug(:accepts, ["html"])
    plug(:fetch_session)
    plug(:fetch_live_flash)
    plug(:put_root_layout, html: {PhoenixDemoWeb.Layouts, :root})
    plug(:protect_from_forgery)
    plug(:put_secure_browser_headers)
  end

  pipeline :api do
    plug(:accepts, ["json"])
  end

  # Serves the vendored ECharts bundles and the JavaScript clients. Kept
  # outside the scope so the scope alias does not prefix the module name.
  forward("/echarts", ECharts.Phoenix.Plug)

  scope "/", PhoenixDemoWeb do
    pipe_through(:browser)

    get("/", PageController, :home)
    get("/static", PageController, :static)
    live("/dashboard", DashboardLive)
  end

  # Other scopes may use custom stacks.
  # scope "/api", PhoenixDemoWeb do
  #   pipe_through :api
  # end
end
