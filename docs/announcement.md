# ECharts for Elixir: Livebook and Phoenix LiveView

`echarts` brings Apache ECharts 6 to Elixir. It renders raw ECharts option
maps, so you keep the full ECharts surface — candlesticks, `dataZoom`,
multi-grid financial layouts, maps and 3D — without a Vega-Lite layer.

It works in three places:

- **Livebook** via `ECharts.Kino`, with live updates (`push/2`), browser
  events (`subscribe/3`) and a no-code SmartCell.
- **Phoenix LiveView** via a function component and a hook with live updates,
  event forwarding and runtime light/dark switching.
- **Static HTML** via `static_echarts/2`.

The ECharts bundle is vendored, so charts work offline.

## Try it in Livebook

```elixir
Mix.install([{:echarts, "~> 0.3"}, {:kino, "~> 0.19"}])

ECharts.Express.candlestick(candles,
  x: "date",
  open: "open",
  high: "high",
  low: "low",
  close: "close",
  volume: "volume",
  height: 480
)
|> ECharts.Kino.render()
```

There are also `line`, `bar`, `area`, `scatter`, `pie`, `histogram`, `boxplot`
and `heatmap` builders. They accept lists of maps, columnar maps or
`Explorer.DataFrame`.

## Phoenix in three steps

```elixir
# router.ex
forward "/echarts", ECharts.Phoenix.Plug
```

```javascript
// assets/js/app.js
import {EChartsHook} from "../../deps/echarts/priv/static/echarts_hook.js"
let liveSocket = new LiveSocket("/live", Socket, {hooks: {EChartsHook}})
```

```elixir
<ECharts.Phoenix.Component.echarts id="sales" chart={@chart} class="h-96 w-full" />
```

Assigning a new chart updates it in place. For large series, use
`ECharts.Phoenix.push_update/3`. Browser events arrive as `"echarts_event"`.

A complete demo lives in `examples/phoenix_demo`.

## Links

- Hex: https://hex.pm/packages/echarts
- Docs: https://hexdocs.pm/echarts
- Gallery: https://github.com/Mateus-M-Reis/echarts/blob/main/examples/gallery.livemd
- Phoenix demo: https://github.com/Mateus-M-Reis/echarts/tree/main/examples/phoenix_demo
- Compatibility package: https://hex.pm/packages/kino_echarts

## Short version for chat

`echarts` is Apache ECharts 6 for Elixir: raw options, offline bundles,
Livebook kinos with live updates/events and a SmartCell, plus a Phoenix
LiveView component with runtime light/dark switching. Pre-1.0, docs and a
runnable Phoenix demo: https://hex.pm/packages/echarts
