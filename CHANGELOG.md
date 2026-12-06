# Changelog

## 0.4.0 - 2026-12-05

- Add `ECharts.Finance.candlestick/2`: multi-pane candlesticks with volume,
  moving averages, Bollinger bands, Donchian channels, RSI and MACD.
- Add `ECharts.Technicals` with SMA, EMA, RSI, MACD, Bollinger, Donchian and
  ATR indicators (aligned lists with `nil` warm-up values).
- Extract shared tabular data access into `ECharts.Data`.
- Add the `examples/finance.livemd` notebook.

## 0.3.0 - 2026-12-02

- Add runtime theme switching: `:themes` plus a `:theme_event` DOM event.
  The Phoenix hook reinitializes the chart with the selected theme map.
- Add the theme-switching browser test.

## 0.2.0 - 2026-12-01

- Add `ECharts.Express.histogram/2`, `boxplot/2` and `heatmap/2`.
- Add `ECharts.Chart.merge/2` and `ECharts.merge/2` for layered charts.
- Type the browser event payload (`ECharts.Events`).
- Use Hex workload identity in the release workflow (no long-lived key),
  add Dependabot and a two-version CI matrix.

## 0.1.2 - 2026-12-01

- Reinitialize the chart when LiveView patches the container and detaches the
  canvas. Assign-based updates stay visible after the first re-render.
- Raise a clear error when `static_echarts/2` is called as a component instead
  of a function.
- Add `examples/phoenix_demo`, a runnable Phoenix LiveView demo with updates,
  events and a static page.

## 0.1.1 - 2026-12-01

- Avoid a compile-time warning about `Kino.SmartCell.register/1` in apps that
  do not depend on Kino.
- Ship the gallery screenshot with the HexDocs build.

## 0.1.0 - 2026-12-01

- Initial release, extracted from the `kino_echarts` package.
- Core `ECharts.Chart` with validation, `to_map/1`, `to_json/1` and themes.
- `ECharts.Express` builders for line, bar, area, scatter, pie and
  candlestick charts from lists of maps, columnar maps and
  `Explorer.DataFrame`.
- `ECharts.Theme` light and dark theme maps, plus `ECharts.Events` with the
  forwardable browser event names.
- `ECharts.Kino` with live updates (`push/2`), event subscriptions
  (`subscribe/3,4`) and `render/2`.
- `ECharts.Kino.SmartCell`, a no-code chart builder for Livebook.
- `ECharts.Phoenix.Component` with a LiveView hook, live updates through
  `ECharts.Phoenix.push_update/3`, event forwarding, and `static_echarts/2`
  for controller-rendered pages.
- `ECharts.Phoenix.Plug` for serving the vendored bundles and clients.
- Vendored Apache ECharts 6.1.0, echarts-gl 2.1.0, echarts-wordcloud 2.1.0
  and echarts-liquidfill 3.1.0.
- Gallery with 39 chart fixtures covering every built-in series type, plus a
  Playwright visual smoke suite.
