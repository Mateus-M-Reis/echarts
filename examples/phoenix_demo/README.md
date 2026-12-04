# ECharts Phoenix LiveView demo

A small, runnable Phoenix application that exercises the Phoenix integration
end to end:

- `/dashboard` — a LiveView with a bar chart, assign-based updates,
  `ECharts.Phoenix.push_update/3`, theme switching and `"echarts_event"`
  handling.
- `/static` — a controller-rendered page using `static_echarts/2` and the
  static mount module.
- `/echarts/*` — the asset plug serving the vendored bundle and clients.

![ECharts Phoenix demo](../../docs/images/phoenix-demo.gif)

## Run it

```bash
cd examples/phoenix_demo
mix deps.get
mix assets.setup
mix assets.build
mix phx.server
```

Open <http://localhost:4000/dashboard>.

The app uses the package from this checkout:

```elixir
{:echarts, path: "../.."}
```

The hook is imported from the package source in `assets/js/app.js`:

```javascript
import {EChartsHook} from "../../../../priv/static/echarts_hook.js"
```

In an application that depends on the Hex package, the import is:

```javascript
import {EChartsHook} from "../../deps/echarts/priv/static/echarts_hook.js"
```

## Tests

```bash
mix test
```

The LiveView test asserts the component renders, updates the chart on
`randomize`, sends `"echarts:update"` on `push_update`, switches the theme and
forwards `"echarts_event"`. The controller test asserts the static page mounts
a chart.

## What to look at

- `lib/phoenix_demo_web/router.ex` — `forward "/echarts"` and the routes.
- `assets/js/app.js` — hook registration.
- `lib/phoenix_demo_web/live/dashboard_live.ex` — chart, updates, events.
- `lib/phoenix_demo_web/controllers/page_controller.ex` — static chart.
- `lib/phoenix_demo_web/controllers/page_html/static.html.heex` — the
  `static_echarts/2` call.
