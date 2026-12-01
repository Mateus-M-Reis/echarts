defmodule ECharts.Theme do
  @moduledoc """
  Ready-made ECharts theme maps.

  An ECharts theme is a map of component styles. The maps below match the
  palettes used by the bundled examples and work in every integration:

      chart = ECharts.new(option, theme: ECharts.Theme.dark())

  For the two built-in presets you can also pass `theme: :dark` (the ECharts
  dark theme) or `theme: :light` (the default palette). A theme map is
  useful when you want a specific background and palette that follow your
  application instead of ECharts' built-ins.
  """

  @light_palette [
    "#2563eb",
    "#f59e0b",
    "#10b981",
    "#8b5cf6",
    "#ec4899",
    "#ef4444",
    "#14b8a6",
    "#6366f1"
  ]

  @dark_palette [
    "#38bdf8",
    "#f59e0b",
    "#34d399",
    "#a78bfa",
    "#f472b6",
    "#f87171",
    "#2dd4bf",
    "#818cf8"
  ]

  @light %{
    "backgroundColor" => "#ffffff",
    "color" => @light_palette,
    "textStyle" => %{"color" => "#0f172a"},
    "title" => %{
      "textStyle" => %{"color" => "#0f172a"},
      "subtextStyle" => %{"color" => "#475569"}
    },
    "legend" => %{
      "textStyle" => %{"color" => "#334155"},
      "pageTextStyle" => %{"color" => "#334155"}
    },
    "tooltip" => %{
      "backgroundColor" => "#ffffff",
      "borderColor" => "#e2e8f0",
      "textStyle" => %{"color" => "#0f172a"},
      "axisPointer" => %{"lineStyle" => %{"color" => "#94a3b8"}}
    },
    "categoryAxis" => %{
      "axisLine" => %{"lineStyle" => %{"color" => "#cbd5e1"}},
      "axisTick" => %{"lineStyle" => %{"color" => "#cbd5e1"}},
      "axisLabel" => %{"color" => "#475569"},
      "splitLine" => %{"lineStyle" => %{"color" => "#e2e8f0"}}
    },
    "valueAxis" => %{
      "axisLine" => %{"lineStyle" => %{"color" => "#cbd5e1"}},
      "axisTick" => %{"lineStyle" => %{"color" => "#cbd5e1"}},
      "axisLabel" => %{"color" => "#475569"},
      "splitLine" => %{"lineStyle" => %{"color" => "#e2e8f0"}}
    },
    "timeAxis" => %{
      "axisLine" => %{"lineStyle" => %{"color" => "#cbd5e1"}},
      "axisLabel" => %{"color" => "#475569"},
      "splitLine" => %{"lineStyle" => %{"color" => "#e2e8f0"}}
    },
    "logAxis" => %{
      "axisLine" => %{"lineStyle" => %{"color" => "#cbd5e1"}},
      "axisLabel" => %{"color" => "#475569"},
      "splitLine" => %{"lineStyle" => %{"color" => "#e2e8f0"}}
    }
  }

  @dark %{
    "backgroundColor" => "#0b0f14",
    "color" => @dark_palette,
    "textStyle" => %{"color" => "#cbd5e1"},
    "title" => %{
      "textStyle" => %{"color" => "#e2e8f0"},
      "subtextStyle" => %{"color" => "#94a3b8"}
    },
    "legend" => %{
      "textStyle" => %{"color" => "#cbd5e1"},
      "pageTextStyle" => %{"color" => "#cbd5e1"}
    },
    "tooltip" => %{
      "backgroundColor" => "#111827",
      "borderColor" => "#334155",
      "textStyle" => %{"color" => "#e2e8f0"},
      "axisPointer" => %{"lineStyle" => %{"color" => "#64748b"}}
    },
    "categoryAxis" => %{
      "axisLine" => %{"lineStyle" => %{"color" => "#334155"}},
      "axisTick" => %{"lineStyle" => %{"color" => "#334155"}},
      "axisLabel" => %{"color" => "#94a3b8"},
      "splitLine" => %{"lineStyle" => %{"color" => "#1e293b"}}
    },
    "valueAxis" => %{
      "axisLine" => %{"lineStyle" => %{"color" => "#334155"}},
      "axisTick" => %{"lineStyle" => %{"color" => "#334155"}},
      "axisLabel" => %{"color" => "#94a3b8"},
      "splitLine" => %{"lineStyle" => %{"color" => "#1e293b"}}
    },
    "timeAxis" => %{
      "axisLine" => %{"lineStyle" => %{"color" => "#334155"}},
      "axisLabel" => %{"color" => "#94a3b8"},
      "splitLine" => %{"lineStyle" => %{"color" => "#1e293b"}}
    },
    "logAxis" => %{
      "axisLine" => %{"lineStyle" => %{"color" => "#334155"}},
      "axisLabel" => %{"color" => "#94a3b8"},
      "splitLine" => %{"lineStyle" => %{"color" => "#1e293b"}}
    }
  }

  @doc "A light theme map with a slate background and a blue-led palette."
  @spec light() :: map()
  def light, do: @light

  @doc "A dark theme map with a near-black background and a cyan-led palette."
  @spec dark() :: map()
  def dark, do: @dark

  @doc "Returns the palette used by `light/0`."
  @spec light_palette() :: [String.t()]
  def light_palette, do: @light_palette

  @doc "Returns the palette used by `dark/0`."
  @spec dark_palette() :: [String.t()]
  def dark_palette, do: @dark_palette
end
