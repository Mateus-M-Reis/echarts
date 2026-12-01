// Livebook kino client for Apache ECharts.
//
// Assets are public, so never put secrets in the option map.

import { mount } from "./echarts_client.js"

export function init(ctx, payload) {
  const loader = {
    core: () => ctx.importJS("echarts.min.js"),
    plugin: file => ctx.importJS(file),
    gl: () => ctx.importJS("echarts-gl.min.js")
  }

  const onEvent = (type, data) => ctx.pushEvent("echarts_event", {type, data})

  const render = data => {
    if (!data) return Promise.resolve(null)

    return mount(ctx.root, data, loader, {onEvent}).catch(error => {
      console.error("ECharts kino failed to render", error)
      return null
    })
  }

  ctx.handleEvent("update", render)

  return render(payload)
}
