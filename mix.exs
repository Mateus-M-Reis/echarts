defmodule ECharts.MixProject do
  use Mix.Project

  @version "0.4.0"
  @source_url "https://github.com/Mateus-M-Reis/echarts"

  def project do
    [
      app: :echarts,
      version: @version,
      elixir: "~> 1.15",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      description: "Apache ECharts charts for Elixir, Livebook and Phoenix LiveView",
      package: package(),
      source_url: @source_url,
      homepage_url: @source_url,
      docs: docs()
    ]
  end

  def application do
    [
      mod: {ECharts.Application, []},
      extra_applications: [:logger]
    ]
  end

  defp deps do
    [
      {:jason, "~> 1.4"},
      {:kino, "~> 0.19", optional: true},
      {:phoenix_live_view, "~> 1.0", optional: true},
      {:plug, "~> 1.0", optional: true},
      {:lazy_html, ">= 0.1.0", only: :test},
      {:ex_doc, "~> 0.34", only: :dev, runtime: false}
    ]
  end

  defp package do
    [
      licenses: ["MIT"],
      files:
        ~w(lib priv docs guides README.md LICENSE NOTICE CHANGELOG.md .formatter.exs mix.exs),
      links: %{"GitHub" => @source_url}
    ]
  end

  defp docs do
    [
      main: "readme",
      assets: %{"docs/images" => "docs/images"},
      extras: [
        "README.md",
        "CHANGELOG.md",
        "NOTICE",
        "examples/basic.livemd",
        "examples/finance.livemd",
        "examples/gallery.livemd",
        "guides/phoenix.md"
      ],
      groups_for_extras: [
        Guides: ["guides/phoenix.md"]
      ],
      groups_for_modules: [
        Core: [
          ECharts,
          ECharts.Chart,
          ECharts.Express,
          ECharts.Finance,
          ECharts.Technicals,
          ECharts.Data,
          ECharts.Theme,
          ECharts.Events
        ],
        Assets: [ECharts.Assets, ECharts.Phoenix.Plug],
        Phoenix: [ECharts.Phoenix.Component, ECharts.Phoenix],
        "Livebook (Kino)": [ECharts.Kino, ECharts.Kino.SmartCell]
      ],
      source_url: @source_url,
      homepage_url: "https://hexdocs.pm/echarts"
    ]
  end
end
