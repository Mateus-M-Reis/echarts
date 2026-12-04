// ECharts LiveView hook.
//
// Usage in assets/js/app.js:
//
//   import { EChartsHook } from "../../deps/echarts/priv/static/echarts_hook.js"
//   let liveSocket = new LiveSocket("/live", Socket, { hooks: { EChartsHook } })
//
// Browser events are forwarded to the LiveView as handle_event("echarts_event", ...).
// Charts can also be updated from the server with ECharts.Phoenix.push_update/3.

import { browserLoader, dispose, mount } from "./echarts_client.js"

export const EChartsHook = {
  mounted() {
    this._loader = browserLoader(
      this.el.dataset.assetBase || "/echarts",
      this.el.dataset.assetVersion
    )
    this._onEvent = (type, data) => this.pushEvent("echarts_event", {type, data})
    this._queue = Promise.resolve()
    this._lastJson = null
    this._payload = null
    this._themeEvent = null
    this._themeHandler = null

    this.handleEvent("echarts:update", payload => {
      if (!payload || payload.id !== this.el.id || !payload.chart) return
      this._render(payload.chart)
    })

    this._renderFromDataset()
  },

  updated() {
    if (this.el.dataset.echarts !== this._lastJson) {
      this._renderFromDataset()
    }
  },

  destroyed() {
    this._unbindThemeEvent()
    dispose(this.el)
  },

  _renderFromDataset() {
    const json = this.el.dataset.echarts
    this._lastJson = json
    if (!json) return

    let payload
    try {
      payload = JSON.parse(json)
    } catch (error) {
      console.error("ECharts hook: invalid data-echarts payload", error)
      return
    }

    this._render(payload)
  },

  _render(payload) {
    this._payload = payload
    this._bindThemeEvent(payload)

    this._queue = this._queue
      .then(() => mount(this.el, payload, this._loader, {onEvent: this._onEvent}))
      .catch(error => console.error("ECharts hook failed to render", error))

    return this._queue
  },

  // Re-themes the chart when the application dispatches a DOM event such as
  // `hedgehog:theme` with `{detail: {theme: "light" | "dark"}}`. The payload
  // carries the available `themes` map.
  _bindThemeEvent(payload) {
    if (payload.theme_event === this._themeEvent) return

    this._unbindThemeEvent()
    if (!payload.theme_event) return

    this._themeEvent = payload.theme_event
    this._themeHandler = event => {
      const name = event.detail && event.detail.theme
      const themes = (this._payload && this._payload.themes) || {}
      if (!themes[name]) return
      this._render({...this._payload, theme: themes[name]})
    }

    document.addEventListener(this._themeEvent, this._themeHandler)
  },

  _unbindThemeEvent() {
    if (this._themeEvent && this._themeHandler) {
      document.removeEventListener(this._themeEvent, this._themeHandler)
    }

    this._themeEvent = null
    this._themeHandler = null
  }
}
