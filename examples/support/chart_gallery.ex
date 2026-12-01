defmodule ChartGallery do
  @moduledoc """
  Option fixtures for the Livebook gallery.

  Every chart is a plain ECharts option map. The gallery notebook renders them
  through `ECharts.Kino`, so the module doubles as a copy-paste reference for
  each built-in chart family.
  """

  @colors ["#38bdf8", "#f59e0b", "#34d399", "#a78bfa", "#f472b6", "#f87171"]

  # One fixture per ECharts family. Options stay theme-neutral: the gallery
  # applies only the background/text palette when it builds the kino.
  def charts do
    [
      chart("Line", "Cartesian", "Smooth line with an area fill.", line()),
      chart("Bar", "Cartesian", "Grouped bars with rounded tops.", bar()),
      chart("Scatter", "Cartesian", "Two-dimensional points.", scatter()),
      chart("Effect scatter", "Cartesian", "Scatter with a ripple effect.", effect_scatter()),
      chart("Heatmap", "Cartesian", "Matrix of values on two category axes.", heatmap()),
      chart("Pictorial bar", "Cartesian", "Bars drawn with repeated symbols.", pictorial_bar()),
      chart("Lines", "Cartesian", "Trajectories on a cartesian plane.", lines()),
      chart("Theme river", "Cartesian", "Stacked streams over time.", theme_river()),
      chart("Candlestick", "Financial", "OHLC candles with a moving average.", candlestick()),
      chart("Boxplot", "Financial", "Distribution summaries for four groups.", boxplot()),
      chart("Calendar heatmap", "Financial", "Daily values on a calendar.", calendar()),
      chart("Pie", "Circular", "Donut chart with a legend.", pie()),
      chart("Radar", "Circular", "Multivariate comparison.", radar()),
      chart("Gauge", "Circular", "Single-value gauge.", gauge()),
      chart("Funnel", "Circular", "Conversion funnel.", funnel()),
      chart("Chord", "Circular", "Directed flows between categories.", chord()),
      chart("Tree", "Hierarchy and flow", "Collapsible tree with curved edges.", tree()),
      chart("Treemap", "Hierarchy and flow", "Nested rectangles sized by value.", treemap()),
      chart("Sunburst", "Hierarchy and flow", "Radial hierarchy.", sunburst()),
      chart("Graph", "Hierarchy and flow", "Force-directed network.", graph()),
      chart("Sankey", "Hierarchy and flow", "Weighted flows between nodes.", sankey()),
      chart(
        "Parallel",
        "Hierarchy and flow",
        "Parallel coordinates for several rows.",
        parallel()
      ),
      chart(
        "Map",
        "Geo and matrix",
        "GeoJSON map registered at runtime.",
        map(),
        maps: %{"gallery-map" => map_geo_json()}
      ),
      chart("Matrix", "Geo and matrix", "ECharts 6 matrix coordinate system.", matrix()),
      chart(
        "3D bar",
        "3D",
        "Bars on a WebGL grid, powered by echarts-gl.",
        bar_3d(),
        gl: true,
        height: 420
      ),
      chart(
        "3D scatter",
        "3D",
        "WebGL points in a three-dimensional grid.",
        scatter_3d(),
        gl: true,
        height: 420
      ),
      chart(
        "3D line",
        "3D",
        "A polyline traced through a 3D grid.",
        line_3d(),
        gl: true,
        height: 420
      ),
      chart(
        "3D surface",
        "3D",
        "A parametric surface rendered with echarts-gl.",
        surface_3d(),
        gl: true,
        height: 420
      ),
      chart(
        "Globe",
        "3D",
        "A WebGL globe with 3D scatter points.",
        globe(),
        gl: true,
        height: 420
      ),
      chart(
        "3D map",
        "3D",
        "GeoJSON regions extruded by the WebGL renderer.",
        map_3d(),
        gl: true,
        height: 420,
        maps: %{"gallery-map" => map_geo_json()}
      ),
      chart(
        "3D lines",
        "3D",
        "Flight-style trajectories over a 3D map.",
        lines_3d(),
        gl: true,
        height: 420,
        maps: %{"gallery-map" => map_geo_json()}
      ),
      chart(
        "3D polygons",
        "3D",
        "Polygon regions drawn on the 3D geo coordinate system.",
        polygons_3d(),
        gl: true,
        height: 420,
        maps: %{"gallery-map" => map_geo_json()}
      ),
      chart(
        "Scatter GL",
        "3D",
        "Large point cloud rendered on the GPU.",
        scatter_gl(),
        gl: true,
        height: 420
      ),
      chart(
        "Graph GL",
        "3D",
        "Force-directed network rendered with WebGL.",
        graph_gl(),
        gl: true,
        height: 420
      ),
      chart(
        "Lines GL",
        "3D",
        "GPU-rendered polylines on a geo coordinate system.",
        lines_gl(),
        gl: true,
        height: 420,
        maps: %{"gallery-map" => map_geo_json()}
      ),
      chart(
        "Flow GL",
        "3D",
        "Vector field on a cartesian plane.",
        flow_gl(),
        gl: true,
        height: 420
      ),
      chart(
        "Word cloud",
        "Extensions",
        "Weighted words laid out by echarts-wordcloud.",
        word_cloud(),
        plugins: ["wordcloud"],
        height: 400
      ),
      chart(
        "Liquid fill",
        "Extensions",
        "Animated liquid gauge from echarts-liquidfill.",
        liquid_fill(),
        plugins: ["liquidfill"],
        height: 400
      ),
      chart(
        "Custom",
        "Extensibility",
        "Custom series rendered by a JavaScript callback.",
        custom(),
        functions: %{"renderItem" => custom_renderer()}
      )
    ]
  end

  def get!(name) do
    Enum.find(charts(), &(&1.name == name)) ||
      raise ArgumentError, "unknown gallery chart: #{inspect(name)}"
  end

  def kino(name, opts \\ []) do
    chart = get!(name)
    theme = Keyword.get(opts, :theme, :light)
    option = Map.merge(chart.option, theme_overrides(theme))

    kino_opts = [
      height: chart.height,
      theme: theme,
      gl: chart.gl,
      maps: chart.maps,
      functions: chart.functions
    ]

    kino_opts =
      if chart.plugins == [], do: kino_opts, else: Keyword.put(kino_opts, :plugins, chart.plugins)

    ECharts.Kino.new(option, kino_opts)
  end

  # Small synthetic GeoJSON so map, map3D, lines3D and polygons3D examples work
  # offline and do not depend on a world-atlas download.
  def map_geo_json do
    %{
      "type" => "FeatureCollection",
      "features" => [
        feature("Noroeste", 0, 10, 10, 20),
        feature("Nordeste", 10, 10, 20, 20),
        feature("Sudoeste", 0, 0, 10, 10),
        feature("Sudeste", 10, 0, 20, 10)
      ]
    }
  end

  defp chart(name, category, description, option, attrs \\ []) do
    %{
      name: name,
      category: category,
      description: description,
      option: option,
      height: Keyword.get(attrs, :height, 340),
      gl: Keyword.get(attrs, :gl, false),
      plugins: Keyword.get(attrs, :plugins, []),
      maps: Keyword.get(attrs, :maps, %{}),
      functions: Keyword.get(attrs, :functions, %{})
    }
  end

  # Keep fixtures free of dark/light backgrounds; ECharts.Kino.new/2 receives the
  # theme and `theme_overrides/1` supplies only the contrast-critical text.
  defp base(option) do
    Map.merge(
      %{
        "color" => @colors,
        "aria" => %{"enabled" => true}
      },
      option
    )
  end

  defp tooltip(extra), do: extra

  defp theme_overrides(theme) when theme in [:light, "light"] do
    %{"backgroundColor" => "#ffffff", "textStyle" => %{"color" => "#0f172a"}}
  end

  defp theme_overrides(theme) when theme in [:dark, "dark"] do
    %{"backgroundColor" => "#0b0f14", "textStyle" => %{"color" => "#cbd5e1"}}
  end

  defp theme_overrides(_theme), do: %{}

  defp feature(name, x0, y0, x1, y1) do
    %{
      "type" => "Feature",
      "properties" => %{"name" => name},
      "geometry" => %{
        "type" => "Polygon",
        "coordinates" => [
          [[x0, y0], [x1, y0], [x1, y1], [x0, y1], [x0, y0]]
        ]
      }
    }
  end

  defp line do
    base(%{
      "tooltip" => tooltip(%{"trigger" => "axis"}),
      "grid" => %{
        "left" => 48,
        "right" => 24,
        "top" => 36,
        "bottom" => 36,
        "containLabel" => true
      },
      "xAxis" => %{
        "type" => "category",
        "boundaryGap" => false,
        "data" => ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
      },
      "yAxis" => %{"type" => "value", "scale" => true},
      "series" => [
        %{
          "name" => "Requests",
          "type" => "line",
          "smooth" => true,
          "symbol" => "circle",
          "symbolSize" => 7,
          "data" => [120, 180, 150, 240, 210, 320, 360],
          "lineStyle" => %{"width" => 2.5},
          "areaStyle" => %{"opacity" => 0.18}
        }
      ]
    })
  end

  defp bar do
    base(%{
      "tooltip" => tooltip(%{"trigger" => "axis"}),
      "grid" => %{
        "left" => 48,
        "right" => 24,
        "top" => 36,
        "bottom" => 36,
        "containLabel" => true
      },
      "xAxis" => %{
        "type" => "category",
        "data" => ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
      },
      "yAxis" => %{"type" => "value"},
      "series" => [
        %{
          "name" => "Signups",
          "type" => "bar",
          "barWidth" => "46%",
          "data" => [32, 48, 41, 64, 58, 76, 69],
          "itemStyle" => %{"borderRadius" => [6, 6, 0, 0]}
        }
      ]
    })
  end

  defp scatter do
    base(%{
      "tooltip" => tooltip(%{"trigger" => "item"}),
      "grid" => %{
        "left" => 48,
        "right" => 24,
        "top" => 36,
        "bottom" => 60,
        "containLabel" => true
      },
      "xAxis" => %{
        "type" => "value",
        "name" => "Risk",
        "nameLocation" => "middle",
        "nameGap" => 28,
        "min" => 0,
        "max" => 100
      },
      "yAxis" => %{"type" => "value", "name" => "Return", "min" => 0, "max" => 100},
      "series" => [
        %{
          "name" => "Strategies",
          "type" => "scatter",
          "symbolSize" => 14,
          "data" => [
            [12, 22],
            [24, 38],
            [31, 26],
            [44, 61],
            [52, 44],
            [61, 72],
            [73, 58],
            [82, 84],
            [91, 76]
          ],
          "itemStyle" => %{"opacity" => 0.85}
        }
      ]
    })
  end

  defp effect_scatter do
    base(%{
      "tooltip" => tooltip(%{"trigger" => "item"}),
      "grid" => %{
        "left" => 48,
        "right" => 24,
        "top" => 36,
        "bottom" => 60,
        "containLabel" => true
      },
      "xAxis" => %{
        "type" => "value",
        "name" => "Latency",
        "nameLocation" => "middle",
        "nameGap" => 28,
        "min" => 0,
        "max" => 100
      },
      "yAxis" => %{"type" => "value", "name" => "Throughput", "min" => 0, "max" => 100},
      "series" => [
        %{
          "name" => "Nodes",
          "type" => "effectScatter",
          "symbolSize" => 18,
          "rippleEffect" => %{"brushType" => "stroke", "scale" => 3},
          "data" => [[20, 30], [38, 48], [55, 36], [68, 72], [84, 62]],
          "itemStyle" => %{"shadowBlur" => 8}
        }
      ]
    })
  end

  defp heatmap do
    values =
      for x <- 0..6, y <- 0..3 do
        [x, y, rem(x * 7 + y * 5, 10) + 1]
      end

    base(%{
      "tooltip" => tooltip(%{"position" => "top"}),
      "grid" => %{
        "left" => 72,
        "right" => 24,
        "top" => 24,
        "bottom" => 76,
        "containLabel" => true
      },
      "xAxis" => %{
        "type" => "category",
        "data" => ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"],
        "splitArea" => %{"show" => true}
      },
      "yAxis" => %{
        "type" => "category",
        "data" => ["00-06", "06-12", "12-18", "18-24"],
        "splitArea" => %{"show" => true}
      },
      "visualMap" => %{
        "min" => 0,
        "max" => 10,
        "calculable" => true,
        "orient" => "horizontal",
        "left" => "center",
        "bottom" => 0,
        "inRange" => %{"color" => ["#0f172a", "#38bdf8", "#f59e0b"]}
      },
      "series" => [
        %{
          "name" => "Load",
          "type" => "heatmap",
          "data" => values,
          "label" => %{"show" => true},
          "emphasis" => %{"itemStyle" => %{"shadowBlur" => 10}}
        }
      ]
    })
  end

  defp pictorial_bar do
    base(%{
      "tooltip" => tooltip(%{"trigger" => "axis"}),
      "grid" => %{
        "left" => 48,
        "right" => 24,
        "top" => 36,
        "bottom" => 36,
        "containLabel" => true
      },
      "xAxis" => %{
        "type" => "category",
        "data" => ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
      },
      "yAxis" => %{"type" => "value"},
      "series" => [
        %{
          "name" => "Orders",
          "type" => "pictorialBar",
          "symbol" => "roundRect",
          "symbolSize" => [16, 8],
          "symbolMargin" => 2,
          "symbolRepeat" => true,
          "symbolBoundingData" => 40,
          "data" => [18, 26, 22, 34, 29, 40, 36],
          "itemStyle" => %{"opacity" => 0.9}
        }
      ]
    })
  end

  defp lines do
    base(%{
      "tooltip" => tooltip(%{"trigger" => "item"}),
      "grid" => %{
        "left" => 48,
        "right" => 24,
        "top" => 36,
        "bottom" => 48,
        "containLabel" => true
      },
      "xAxis" => %{"type" => "value", "min" => 0, "max" => 100},
      "yAxis" => %{"type" => "value", "min" => 0, "max" => 100},
      "series" => [
        %{
          "name" => "Routes",
          "type" => "lines",
          "coordinateSystem" => "cartesian2d",
          "polyline" => true,
          "data" => [
            [[10, 20], [35, 60], [55, 40], [70, 76]],
            [[20, 80], [44, 54], [62, 70], [84, 30]],
            [[8, 42], [28, 28], [48, 52], [68, 48]]
          ],
          "lineStyle" => %{"width" => 2, "opacity" => 0.8},
          "effect" => %{"show" => true, "period" => 3, "trailLength" => 0.5, "symbolSize" => 4}
        }
      ]
    })
  end

  defp theme_river do
    days = for day <- 1..10, do: "2026-01-#{String.pad_leading(to_string(day), 2, "0")}"

    data =
      for {day, index} <- Enum.with_index(days),
          {name, offset} <- [{"Alpha", 10}, {"Beta", 6}, {"Gamma", 4}] do
        value = offset + rem(index * (offset + 3), 9) + 2
        [day, value, name]
      end

    base(%{
      "tooltip" => tooltip(%{"trigger" => "axis"}),
      "legend" => %{"bottom" => 0},
      "singleAxis" => %{
        "type" => "time",
        "top" => 40,
        "bottom" => 60,
        "axisLabel" => %{"color" => "#94a3b8"},
        "axisLine" => %{"lineStyle" => %{"color" => "#334155"}}
      },
      "series" => [
        %{
          "type" => "themeRiver",
          "data" => data,
          "label" => %{"show" => false},
          "emphasis" => %{"itemStyle" => %{"shadowBlur" => 12}}
        }
      ]
    })
  end

  defp candlestick do
    data =
      for index <- 0..29 do
        close = 100.0 + :math.sin(index / 3) * 4.0 + index * 0.4
        open = close - :math.cos(index / 2) * 1.4
        high = max(open, close) + 1.1
        low = min(open, close) - 1.1
        [Float.round(open, 2), Float.round(close, 2), Float.round(low, 2), Float.round(high, 2)]
      end

    closes = Enum.map(data, &Enum.at(&1, 1))

    average =
      closes
      |> Enum.with_index()
      |> Enum.map(fn {_value, index} ->
        if index < 4 do
          nil
        else
          closes |> Enum.slice(index - 3, 4) |> Enum.sum() |> Kernel./(4)
        end
      end)

    labels = Enum.map(0..29, &"D#{String.pad_leading(to_string(&1 + 1), 2, "0")}")

    base(%{
      "tooltip" => tooltip(%{"trigger" => "axis"}),
      "grid" => %{
        "left" => 48,
        "right" => 24,
        "top" => 36,
        "bottom" => 36,
        "containLabel" => true
      },
      "xAxis" => %{"type" => "category", "data" => labels, "boundaryGap" => true},
      "yAxis" => %{"type" => "value", "scale" => true},
      "series" => [
        %{
          "name" => "Price",
          "type" => "candlestick",
          "data" => data,
          "itemStyle" => %{
            "color" => "#26a69a",
            "color0" => "#ef5350",
            "borderColor" => "#26a69a",
            "borderColor0" => "#ef5350"
          }
        },
        %{
          "name" => "SMA 4",
          "type" => "line",
          "data" => average,
          "showSymbol" => false,
          "connectNulls" => false,
          "lineStyle" => %{"width" => 1.5, "color" => "#f59e0b"}
        }
      ]
    })
  end

  defp boxplot do
    base(%{
      "tooltip" => tooltip(%{"trigger" => "item"}),
      "grid" => %{
        "left" => 48,
        "right" => 24,
        "top" => 36,
        "bottom" => 36,
        "containLabel" => true
      },
      "xAxis" => %{"type" => "category", "data" => ["A", "B", "C", "D"]},
      "yAxis" => %{"type" => "value", "scale" => true},
      "series" => [
        %{
          "name" => "Spread",
          "type" => "boxplot",
          "data" => [
            [12, 24, 31, 42, 55],
            [18, 30, 38, 48, 62],
            [9, 20, 27, 36, 49],
            [22, 35, 44, 53, 68]
          ],
          "itemStyle" => %{"borderWidth" => 2}
        }
      ]
    })
  end

  defp calendar do
    data =
      for day <- 1..30 do
        date = "2026-11-#{String.pad_leading(to_string(day), 2, "0")}"
        [date, rem(day * 7, 100)]
      end

    base(%{
      "tooltip" => tooltip(%{"position" => "top"}),
      "calendar" => %{
        "range" => "2026-11",
        "cellSize" => ["auto", 22],
        "top" => 40,
        "left" => 40,
        "right" => 20,
        "bottom" => 20,
        "itemStyle" => %{"borderWidth" => 1, "borderColor" => "#1e293b", "color" => "transparent"},
        "dayLabel" => %{"color" => "#94a3b8"},
        "monthLabel" => %{"color" => "#94a3b8"},
        "yearLabel" => %{"color" => "#94a3b8"}
      },
      "visualMap" => %{
        "min" => 0,
        "max" => 100,
        "calculable" => true,
        "orient" => "horizontal",
        "left" => "center",
        "bottom" => 0,
        "inRange" => %{"color" => ["#0f172a", "#38bdf8", "#f59e0b"]}
      },
      "series" => [
        %{
          "name" => "Activity",
          "type" => "heatmap",
          "coordinateSystem" => "calendar",
          "data" => data
        }
      ]
    })
  end

  defp pie do
    base(%{
      "tooltip" => tooltip(%{"trigger" => "item"}),
      "legend" => %{"bottom" => 0},
      "series" => [
        %{
          "name" => "Traffic",
          "type" => "pie",
          "radius" => ["42%", "68%"],
          "center" => ["50%", "46%"],
          "avoidLabelOverlap" => true,
          "itemStyle" => %{"borderColor" => "#0b0f14", "borderWidth" => 3},
          "label" => %{"formatter" => "{b}\n{d}%"},
          "data" => [
            %{"name" => "Direct", "value" => 335},
            %{"name" => "Search", "value" => 548},
            %{"name" => "Social", "value" => 310},
            %{"name" => "Referral", "value" => 234}
          ]
        }
      ]
    })
  end

  defp radar do
    base(%{
      "tooltip" => tooltip(%{"trigger" => "item"}),
      "radar" => %{
        "radius" => "62%",
        "center" => ["50%", "54%"],
        "indicator" => [
          %{"name" => "Speed", "max" => 100},
          %{"name" => "Accuracy", "max" => 100},
          %{"name" => "Robustness", "max" => 100},
          %{"name" => "Cost", "max" => 100},
          %{"name" => "Liquidity", "max" => 100}
        ],
        "axisName" => %{"color" => "#cbd5e1"}
      },
      "series" => [
        %{
          "type" => "radar",
          "data" => [
            %{
              "name" => "Strategy A",
              "value" => [82, 71, 64, 58, 77],
              "areaStyle" => %{"opacity" => 0.25}
            },
            %{
              "name" => "Strategy B",
              "value" => [64, 84, 78, 72, 61],
              "areaStyle" => %{"opacity" => 0.18}
            }
          ]
        }
      ]
    })
  end

  defp gauge do
    base(%{
      "series" => [
        %{
          "type" => "gauge",
          "startAngle" => 220,
          "endAngle" => -40,
          "progress" => %{"show" => true, "width" => 12},
          "axisLine" => %{"lineStyle" => %{"width" => 12}},
          "axisTick" => %{"show" => false},
          "splitLine" => %{"length" => 10, "lineStyle" => %{"width" => 2}},
          "pointer" => %{"width" => 4},
          "detail" => %{
            "valueAnimation" => true,
            "formatter" => "{value}%",
            "color" => "#e2e8f0"
          },
          "data" => [%{"value" => 72, "name" => "Usage"}]
        }
      ]
    })
  end

  defp funnel do
    base(%{
      "tooltip" => tooltip(%{"trigger" => "item", "formatter" => "{b}: {c}"}),
      "series" => [
        %{
          "type" => "funnel",
          "left" => "10%",
          "width" => "80%",
          "top" => 24,
          "bottom" => 24,
          "gap" => 2,
          "sort" => "descending",
          "label" => %{"show" => true, "position" => "inside"},
          "data" => [
            %{"name" => "Visitors", "value" => 100},
            %{"name" => "Signups", "value" => 62},
            %{"name" => "Activated", "value" => 38},
            %{"name" => "Paid", "value" => 18}
          ]
        }
      ]
    })
  end

  defp chord do
    base(%{
      "tooltip" => %{},
      "legend" => %{},
      "series" => [
        %{
          "type" => "chord",
          "clockwise" => false,
          "label" => %{"show" => true},
          "lineStyle" => %{"color" => "target"},
          "data" => [%{"name" => "A"}, %{"name" => "B"}, %{"name" => "C"}, %{"name" => "D"}],
          "links" => [
            %{"source" => "A", "target" => "B", "value" => 40},
            %{"source" => "A", "target" => "C", "value" => 20},
            %{"source" => "B", "target" => "D", "value" => 20},
            %{"source" => "C", "target" => "D", "value" => 12}
          ]
        }
      ]
    })
  end

  defp tree do
    base(%{
      "tooltip" => tooltip(%{"trigger" => "item"}),
      "series" => [
        %{
          "type" => "tree",
          "data" => [
            %{
              "name" => "Root",
              "children" => [
                %{
                  "name" => "Research",
                  "children" => [%{"name" => "Data"}, %{"name" => "Backtests"}]
                },
                %{
                  "name" => "Product",
                  "children" => [%{"name" => "LiveView"}, %{"name" => "Billing"}]
                }
              ]
            }
          ],
          "top" => "4%",
          "left" => "10%",
          "bottom" => "4%",
          "right" => "18%",
          "symbolSize" => 10,
          "edgeShape" => "curve",
          "initialTreeDepth" => 2,
          "label" => %{
            "position" => "left",
            "verticalAlign" => "middle",
            "align" => "right",
            "color" => "#cbd5e1"
          },
          "leaves" => %{"label" => %{"position" => "right", "align" => "left"}},
          "lineStyle" => %{"color" => "#475569", "width" => 1.5},
          "emphasis" => %{"focus" => "descendant"}
        }
      ]
    })
  end

  defp treemap do
    base(%{
      "tooltip" => tooltip(%{"trigger" => "item"}),
      "series" => [
        %{
          "type" => "treemap",
          "roam" => false,
          "nodeClick" => false,
          "breadcrumb" => %{"show" => false},
          "top" => 10,
          "left" => 10,
          "right" => 10,
          "bottom" => 10,
          "data" => [
            %{
              "name" => "Backtest",
              "value" => 40,
              "children" => [
                %{"name" => "Metrics", "value" => 22},
                %{"name" => "Curve", "value" => 18}
              ]
            },
            %{
              "name" => "Paper",
              "value" => 32,
              "children" => [
                %{"name" => "Runs", "value" => 18},
                %{"name" => "Alerts", "value" => 14}
              ]
            },
            %{"name" => "Billing", "value" => 28}
          ],
          "label" => %{"show" => true, "formatter" => "{b}"},
          "levels" => [
            %{"itemStyle" => %{"borderColor" => "#0b0f14", "borderWidth" => 3}}
          ]
        }
      ]
    })
  end

  defp sunburst do
    base(%{
      "tooltip" => tooltip(%{"trigger" => "item"}),
      "series" => [
        %{
          "type" => "sunburst",
          "radius" => [0, "92%"],
          "center" => ["50%", "52%"],
          "data" => [
            %{
              "name" => "Market",
              "children" => [
                %{"name" => "Spot", "value" => 30},
                %{"name" => "Perp", "value" => 26}
              ]
            },
            %{
              "name" => "Research",
              "children" => [
                %{"name" => "Data", "value" => 22},
                %{"name" => "Signals", "value" => 18}
              ]
            }
          ],
          "label" => %{"rotate" => "radial", "color" => "#e2e8f0"},
          "itemStyle" => %{"borderColor" => "#0b0f14", "borderWidth" => 2}
        }
      ]
    })
  end

  defp graph do
    base(%{
      "tooltip" => tooltip(%{"trigger" => "item"}),
      "series" => [
        %{
          "type" => "graph",
          "layout" => "force",
          "force" => %{"repulsion" => 130, "edgeLength" => 76},
          "roam" => false,
          "label" => %{"show" => true, "color" => "#e2e8f0"},
          "data" => [
            %{"name" => "Hedgehog", "symbolSize" => 42},
            %{"name" => "Candles", "symbolSize" => 28},
            %{"name" => "Backtest", "symbolSize" => 30},
            %{"name" => "Paper", "symbolSize" => 30},
            %{"name" => "Billing", "symbolSize" => 26},
            %{"name" => "Users", "symbolSize" => 26}
          ],
          "links" => [
            %{"source" => "Hedgehog", "target" => "Candles"},
            %{"source" => "Hedgehog", "target" => "Backtest"},
            %{"source" => "Hedgehog", "target" => "Paper"},
            %{"source" => "Hedgehog", "target" => "Billing"},
            %{"source" => "Billing", "target" => "Users"},
            %{"source" => "Paper", "target" => "Backtest"}
          ],
          "lineStyle" => %{"color" => "#475569", "width" => 1.5, "curveness" => 0.1},
          "itemStyle" => %{"color" => "#38bdf8"},
          "emphasis" => %{"focus" => "adjacency"}
        }
      ]
    })
  end

  defp sankey do
    base(%{
      "tooltip" => tooltip(%{"trigger" => "item", "triggerOn" => "mousemove"}),
      "series" => [
        %{
          "type" => "sankey",
          "left" => 10,
          "right" => 10,
          "top" => 20,
          "bottom" => 20,
          "nodeWidth" => 14,
          "nodeGap" => 12,
          "data" => [
            %{"name" => "Visitors"},
            %{"name" => "Signups"},
            %{"name" => "Trials"},
            %{"name" => "Paid"},
            %{"name" => "Churn"}
          ],
          "links" => [
            %{"source" => "Visitors", "target" => "Signups", "value" => 60},
            %{"source" => "Visitors", "target" => "Churn", "value" => 40},
            %{"source" => "Signups", "target" => "Trials", "value" => 42},
            %{"source" => "Trials", "target" => "Paid", "value" => 24},
            %{"source" => "Trials", "target" => "Churn", "value" => 18}
          ],
          "lineStyle" => %{"color" => "gradient", "curveness" => 0.5},
          "label" => %{"color" => "#e2e8f0"},
          "itemStyle" => %{"borderWidth" => 0}
        }
      ]
    })
  end

  defp parallel do
    base(%{
      "tooltip" => tooltip(%{"trigger" => "item"}),
      "parallelAxis" => [
        %{"dim" => 0, "name" => "Return"},
        %{"dim" => 1, "name" => "Drawdown"},
        %{"dim" => 2, "name" => "Sharpe"},
        %{"dim" => 3, "name" => "Trades"}
      ],
      "parallel" => %{"left" => 50, "right" => 50, "top" => 50, "bottom" => 40},
      "series" => [
        %{
          "type" => "parallel",
          "lineStyle" => %{"width" => 2, "opacity" => 0.85},
          "data" => [
            [12, -8, 1.4, 22],
            [18, -12, 1.7, 31],
            [7, -5, 1.1, 14],
            [24, -16, 2.0, 48]
          ]
        }
      ]
    })
  end

  defp map do
    base(%{
      "tooltip" => tooltip(%{"trigger" => "item", "formatter" => "{b}: {c}"}),
      "visualMap" => %{
        "min" => 0,
        "max" => 100,
        "left" => 20,
        "bottom" => 20,
        "calculable" => true,
        "inRange" => %{"color" => ["#0f172a", "#38bdf8", "#f59e0b"]}
      },
      "series" => [
        %{
          "type" => "map",
          "map" => "gallery-map",
          "roam" => false,
          "label" => %{"show" => true, "color" => "#e2e8f0"},
          "itemStyle" => %{"borderColor" => "#334155", "areaColor" => "#1e293b"},
          "emphasis" => %{"itemStyle" => %{"areaColor" => "#f59e0b"}},
          "data" => [
            %{"name" => "Noroeste", "value" => 84},
            %{"name" => "Nordeste", "value" => 62},
            %{"name" => "Sudoeste", "value" => 41},
            %{"name" => "Sudeste", "value" => 73}
          ]
        }
      ]
    })
  end

  defp matrix do
    base(%{
      "matrix" => %{
        "x" => %{
          "data" => [
            %{
              "value" => "A",
              "children" => [
                "A1",
                "A2",
                %{"value" => "A3", "children" => ["A31", "A32"]}
              ]
            },
            %{"value" => "B", "children" => ["B1", "B2"]}
          ]
        },
        "y" => %{"data" => ["U", "V"]},
        "top" => 40,
        "bottom" => 40,
        "left" => 80,
        "right" => 40
      },
      "visualMap" => %{
        "type" => "continuous",
        "min" => 0,
        "max" => 80,
        "top" => "middle",
        "right" => 0,
        "dimension" => 2,
        "calculable" => true,
        "inRange" => %{"color" => ["#0f172a", "#38bdf8", "#f59e0b"]}
      },
      "series" => [
        %{
          "type" => "heatmap",
          "coordinateSystem" => "matrix",
          "data" => [
            ["A1", "U", 10],
            ["A1", "V", 20],
            ["A2", "U", 30],
            ["A2", "V", 40],
            ["A31", "U", 50],
            ["A3", "V", 60],
            ["B1", "U", 25],
            ["B2", "V", 70]
          ],
          "label" => %{"show" => true}
        }
      ]
    })
  end

  # The GL fixtures use the three ECharts GL coordinate systems:
  # grid3D (bar/scatter/line/surface), geo3D (map/lines/polygons) and globe.
  # Every chart entry below sets gl: true so the client loads echarts-gl.
  defp bar_3d do
    base(%{
      "tooltip" => %{},
      "xAxis3D" => %{"type" => "category", "data" => ["A", "B", "C", "D"]},
      "yAxis3D" => %{"type" => "category", "data" => ["2024", "2025"]},
      "zAxis3D" => %{"type" => "value"},
      "grid3D" => %{
        "boxWidth" => 100,
        "boxDepth" => 60,
        "boxHeight" => 60,
        "viewControl" => %{"distance" => 190, "autoRotate" => false}
      },
      "series" => [
        %{
          "type" => "bar3D",
          "data" => [
            [0, 0, 10],
            [1, 0, 18],
            [2, 0, 14],
            [3, 0, 22],
            [0, 1, 15],
            [1, 1, 12],
            [2, 1, 20],
            [3, 1, 16]
          ],
          "shading" => "lambert",
          "itemStyle" => %{"opacity" => 0.9},
          "label" => %{"show" => false}
        }
      ]
    })
  end

  defp scatter_3d do
    data =
      for x <- 0..9, y <- 0..9 do
        [x, y, :math.sin(x / 2) + :math.cos(y / 2) + 2]
      end

    base(%{
      "tooltip" => %{},
      "xAxis3D" => %{"type" => "value"},
      "yAxis3D" => %{"type" => "value"},
      "zAxis3D" => %{"type" => "value"},
      "grid3D" => %{
        "boxWidth" => 100,
        "boxDepth" => 80,
        "boxHeight" => 70,
        "viewControl" => %{"distance" => 200, "autoRotate" => false}
      },
      "series" => [
        %{
          "type" => "scatter3D",
          "data" => data,
          "symbolSize" => 7,
          "shading" => "lambert",
          "itemStyle" => %{"opacity" => 0.9}
        }
      ]
    })
  end

  defp line_3d do
    data =
      for i <- 0..40 do
        [i / 4, :math.sin(i / 4) * 5, i / 8]
      end

    base(%{
      "tooltip" => %{},
      "xAxis3D" => %{"type" => "value"},
      "yAxis3D" => %{"type" => "value"},
      "zAxis3D" => %{"type" => "value"},
      "grid3D" => %{
        "boxWidth" => 100,
        "boxDepth" => 70,
        "boxHeight" => 70,
        "viewControl" => %{"distance" => 190, "autoRotate" => false}
      },
      "series" => [
        %{
          "type" => "line3D",
          "data" => data,
          "lineStyle" => %{"width" => 4, "color" => "#38bdf8"}
        }
      ]
    })
  end

  defp surface_3d do
    data =
      for x <- -5..5, y <- -5..5 do
        [x, y, :math.sin(:math.sqrt(x * x + y * y)) * 3]
      end

    base(%{
      "tooltip" => %{},
      "xAxis3D" => %{"type" => "value"},
      "yAxis3D" => %{"type" => "value"},
      "zAxis3D" => %{"type" => "value"},
      "grid3D" => %{
        "boxWidth" => 100,
        "boxDepth" => 100,
        "boxHeight" => 70,
        "viewControl" => %{"distance" => 210, "autoRotate" => false}
      },
      "series" => [
        %{
          "type" => "surface",
          "data" => data,
          "shading" => "lambert",
          "wireframe" => %{"show" => false}
        }
      ]
    })
  end

  defp globe do
    base(%{
      "tooltip" => %{},
      "globe" => %{
        "baseColor" => "#1e3a5f",
        "environment" => "#0b0f14",
        "shading" => "color",
        "viewControl" => %{"autoRotate" => false, "distance" => 180}
      },
      "series" => [
        %{
          "type" => "scatter3D",
          "coordinateSystem" => "globe",
          "data" => [
            [0, 0, 10],
            [30, 20, 8],
            [-40, 10, 12],
            [120, -20, 9]
          ],
          "symbolSize" => 9,
          "itemStyle" => %{"color" => "#f59e0b"}
        }
      ]
    })
  end

  defp map_3d do
    base(%{
      "tooltip" => %{},
      "geo3D" => %{
        "map" => "gallery-map",
        "boxHeight" => 12,
        "regionHeight" => 4,
        "itemStyle" => %{"color" => "#1e3a5f", "opacity" => 0.95, "borderWidth" => 1},
        "viewControl" => %{"distance" => 130, "alpha" => 35, "beta" => 20, "autoRotate" => false}
      },
      "visualMap" => %{
        "show" => false,
        "min" => 0,
        "max" => 25,
        "inRange" => %{"color" => ["#1e3a5f", "#38bdf8", "#f59e0b"]}
      },
      "series" => [
        %{
          "type" => "map3D",
          "map" => "gallery-map",
          "regionHeight" => 4,
          "itemStyle" => %{"color" => "#1e3a5f", "opacity" => 0.9, "borderWidth" => 1},
          "viewControl" => %{
            "distance" => 130,
            "alpha" => 35,
            "beta" => 20,
            "autoRotate" => false
          },
          "data" => [
            %{"name" => "Noroeste", "value" => 10},
            %{"name" => "Nordeste", "value" => 18},
            %{"name" => "Sudoeste", "value" => 14},
            %{"name" => "Sudeste", "value" => 22}
          ]
        }
      ]
    })
  end

  defp lines_3d do
    base(%{
      "tooltip" => %{},
      "geo3D" => %{
        "map" => "gallery-map",
        "regionHeight" => 1,
        "itemStyle" => %{"opacity" => 0.35, "borderWidth" => 1},
        "viewControl" => %{"distance" => 120, "autoRotate" => false}
      },
      "series" => [
        %{
          "type" => "lines3D",
          "coordinateSystem" => "geo3D",
          "data" => [
            %{"coords" => [[0, 0, 4], [10, 10, 8]]},
            %{"coords" => [[10, 10, 4], [0, 20, 9]]},
            %{"coords" => [[0, 20, 4], [10, 0, 7]]}
          ],
          "lineStyle" => %{"width" => 2, "color" => "#38bdf8", "opacity" => 0.9},
          "effect" => %{"show" => true, "trailWidth" => 2, "constantSpeed" => 18}
        }
      ]
    })
  end

  defp polygons_3d do
    polygon = fn name, value, coords ->
      %{"name" => name, "value" => value, "coords" => [coords]}
    end

    base(%{
      "tooltip" => %{},
      "geo3D" => %{
        "map" => "gallery-map",
        "boxHeight" => 10,
        "regionHeight" => 1,
        "itemStyle" => %{"color" => "#1e3a5f", "opacity" => 0.35},
        "viewControl" => %{"distance" => 130, "alpha" => 35, "beta" => 20, "autoRotate" => false}
      },
      "visualMap" => %{
        "show" => false,
        "min" => 0,
        "max" => 25,
        "inRange" => %{"color" => ["#1e3a5f", "#38bdf8", "#f59e0b"]}
      },
      "series" => [
        %{
          "type" => "polygons3D",
          "coordinateSystem" => "geo3D",
          "data" => [
            polygon.("Noroeste", 10, [[0, 10], [10, 10], [10, 20], [0, 20], [0, 10]]),
            polygon.("Nordeste", 18, [[10, 10], [20, 10], [20, 20], [10, 20], [10, 10]]),
            polygon.("Sudoeste", 14, [[0, 0], [10, 0], [10, 10], [0, 10], [0, 0]]),
            polygon.("Sudeste", 22, [[10, 0], [20, 0], [20, 10], [10, 10], [10, 0]])
          ]
        }
      ]
    })
  end

  defp scatter_gl do
    data =
      for i <- 0..700 do
        x = :math.sin(i / 11) * 42 + 50
        y = :math.cos(i / 17) * 42 + 50
        [x, y]
      end

    base(%{
      "tooltip" => %{},
      "grid" => %{
        "left" => 48,
        "right" => 24,
        "top" => 30,
        "bottom" => 42,
        "containLabel" => true
      },
      "xAxis" => %{"type" => "value", "min" => 0, "max" => 100},
      "yAxis" => %{"type" => "value", "min" => 0, "max" => 100},
      "series" => [
        %{
          "type" => "scatterGL",
          "data" => data,
          "symbolSize" => 3,
          "itemStyle" => %{"opacity" => 0.55}
        }
      ]
    })
  end

  defp graph_gl do
    nodes =
      for i <- 0..24 do
        angle = i / 25 * :math.pi() * 2

        %{
          "id" => "n#{i}",
          "name" => "N#{i}",
          "x" => :math.cos(angle) * (5 + rem(i, 4)),
          "y" => :math.sin(angle) * (5 + rem(i, 4)),
          "value" => i + 1
        }
      end

    links =
      for i <- 1..24 do
        %{"source" => "n0", "target" => "n#{i}"}
      end

    base(%{
      "tooltip" => %{},
      "series" => [
        %{
          "type" => "graphGL",
          "data" => nodes,
          "links" => links,
          "force" => %{"repulsion" => 120, "edgeLength" => 24},
          "symbol" => "circle",
          "symbolSize" => 12,
          "itemStyle" => %{"color" => "#f59e0b", "opacity" => 0.95},
          "lineStyle" => %{"width" => 1.5, "color" => "rgba(56,189,248,0.45)"}
        }
      ]
    })
  end

  defp lines_gl do
    base(%{
      "tooltip" => %{},
      "geo" => %{
        "map" => "gallery-map",
        "roam" => false,
        "silent" => true,
        "itemStyle" => %{"color" => "#1e293b", "borderColor" => "#334155", "opacity" => 0.5}
      },
      "series" => [
        %{
          "type" => "linesGL",
          "coordinateSystem" => "geo",
          "polyline" => true,
          "blendMode" => "lighter",
          "data" => [
            %{"coords" => [[0, 0], [5, 5], [10, 10]]},
            %{"coords" => [[10, 10], [15, 5], [20, 10]]},
            %{"coords" => [[0, 20], [5, 15], [10, 20], [15, 15], [20, 20]]}
          ],
          "lineStyle" => %{"width" => 4, "color" => "#38bdf8", "opacity" => 0.9}
        }
      ]
    })
  end

  defp flow_gl do
    data =
      for x <- 0..10, y <- 0..10 do
        [x, y, :math.sin(y / 2), :math.cos(x / 2)]
      end

    base(%{
      "tooltip" => %{},
      "grid" => %{
        "left" => 48,
        "right" => 24,
        "top" => 30,
        "bottom" => 42,
        "containLabel" => true
      },
      "xAxis" => %{"type" => "value", "min" => 0, "max" => 10},
      "yAxis" => %{"type" => "value", "min" => 0, "max" => 10},
      "series" => [
        %{
          "type" => "flowGL",
          "coordinateSystem" => "cartesian2d",
          "data" => data,
          "particleDensity" => 3,
          "particleSize" => 4,
          "particleSpeed" => 2,
          "particleColor" => "#38bdf8"
        }
      ]
    })
  end

  defp word_cloud do
    base(%{
      "tooltip" => %{},
      "series" => [
        %{
          "type" => "wordCloud",
          "shape" => "circle",
          "sizeRange" => [14, 52],
          "rotationRange" => [-45, 45],
          "rotationStep" => 45,
          "gridSize" => 8,
          "textStyle" => %{"color" => "#38bdf8", "fontWeight" => "600"},
          "emphasis" => %{"textStyle" => %{"color" => "#f59e0b"}},
          "data" => [
            %{"name" => "backtest", "value" => 100},
            %{"name" => "Livebook", "value" => 82},
            %{"name" => "ECharts", "value" => 78},
            %{"name" => "paper trading", "value" => 64},
            %{"name" => "drawdown", "value" => 52},
            %{"name" => "risk", "value" => 48},
            %{"name" => "funding", "value" => 38},
            %{"name" => "Sharpe", "value" => 34},
            %{"name" => "Elixir", "value" => 30},
            %{"name" => "research", "value" => 26}
          ]
        }
      ]
    })
  end

  defp liquid_fill do
    base(%{
      "tooltip" => %{},
      "series" => [
        %{
          "type" => "liquidFill",
          "data" => [0.72, 0.62, 0.52],
          "radius" => "72%",
          "label" => %{
            "fontSize" => 38,
            "color" => "#94a3b8",
            "insideColor" => "#0f172a"
          },
          "outline" => %{
            "borderDistance" => 6,
            "itemStyle" => %{"borderColor" => "#38bdf8", "borderWidth" => 3}
          },
          "backgroundStyle" => %{"color" => "rgba(148, 163, 184, 0.08)"},
          "color" => ["#38bdf8", "#34d399", "#a78bfa"],
          "itemStyle" => %{"opacity" => 0.72}
        }
      ]
    })
  end

  defp custom do
    base(%{
      "tooltip" => tooltip(%{"trigger" => "item"}),
      "grid" => %{
        "left" => 48,
        "right" => 24,
        "top" => 36,
        "bottom" => 36,
        "containLabel" => true
      },
      "xAxis" => %{"type" => "category", "data" => ["A", "B", "C", "D", "E"]},
      "yAxis" => %{"type" => "value"},
      "series" => [
        %{
          "type" => "custom",
          "renderItem" => %{"$function" => "renderItem"},
          "data" => [[0, 8], [1, 14], [2, 10], [3, 18], [4, 16]],
          "itemStyle" => %{"color" => "#38bdf8"}
        }
      ]
    })
  end

  # `renderItem` travels as source text and is compiled by the browser through
  # the :functions option; it is never eval'd on the server.
  defp custom_renderer do
    """
    function (params, api) {
      const x = api.value(0);
      const y = api.value(1);
      const base = api.coord([x, 0]);
      const top = api.coord([x, y]);
      const width = 26;

      return {
        type: "rect",
        shape: {
          x: top[0] - width / 2,
          y: top[1],
          width: width,
          height: base[1] - top[1],
          r: 5
        },
        style: api.style()
      };
    }
    """
  end
end
