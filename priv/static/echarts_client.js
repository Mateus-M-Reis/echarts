// Shared ECharts client used by the Phoenix hook, the static renderer and
// the Livebook kino.
//
// The Elixir side sends a raw ECharts option plus the rendering options. This
// module loads the required bundles (through a caller-provided loader),
// registers maps, revives JavaScript callbacks and manages the chart
// instance and its resize observer.
//
// The asset is public, so never put secrets in the option map.

const PLUGIN_FILES = {
  wordcloud: "echarts-wordcloud.min.js",
  liquidfill: "echarts-liquidfill.min.js"
}

const EVENT_KEYS = [
  "componentType",
  "seriesType",
  "seriesIndex",
  "seriesName",
  "name",
  "dataIndex",
  "data",
  "value",
  "percent",
  "color",
  "legendName",
  "start",
  "end",
  "startValue",
  "endValue",
  "batch",
  "selected",
  "currentIndex",
  "timestamp",
  "brush",
  "areas"
]

export function pluginFile(name) {
  return PLUGIN_FILES[name]
}

// Renders (or updates) a chart inside `root`.
//
// `loader` must provide `core()`, `plugin(file)` and `gl()`, each returning a
// promise. `options.onEvent(type, data)` receives browser events.
export async function mount(root, payload, loader, options = {}) {
  if (!payload) return null

  await loader.core()

  for (const plugin of payload.plugins || []) {
    const file = pluginFile(plugin)
    if (!file) throw new Error(`unknown ECharts plugin: ${plugin}`)
    await loader.plugin(file)
  }

  if (payload.gl) await loader.gl()

  const config = configKey(payload)
  let state = root.__echartsState

  // LiveView patches an empty container and can detach the chart canvas while
  // the ECharts instance is still alive. Re-initialize in that case instead
  // of calling setOption on an instance without a DOM.
  const domDetached =
    state && !root.querySelector("canvas") && !root.querySelector("svg")

  if (state && (state.config !== config || state.chart.isDisposed() || domDetached)) {
    dispose(root)
    state = null
  }

  const option = reviveFunctions(payload.option, compileFunctions(payload.functions))

  if (!state) {
    state = initChart(root, payload, config, option)
    if (!state) return null
  } else {
    root.style.height = `${payload.height || 420}px`
    registerMaps(payload.maps)
    state.chart.setOption(option, {replaceMerge: ["series"]})
  }

  root.__echartsState = state
  registerEvents(root, state, payload, options)
  return state.chart
}

// Disposes the chart and the resize observer attached to `root`.
export function dispose(root) {
  const state = root.__echartsState
  if (!state) return

  state.observer.disconnect()

  if (!state.chart.isDisposed()) {
    for (const [name, handler] of state.handlers || []) {
      state.chart.off(name, handler)
    }

    state.chart.dispose()
  }

  delete root.__echartsState
}

// Compiles callback sources sent from Elixir. This is intentionally limited
// to trusted code: the notebook or application author already runs arbitrary
// code. Do not pass untrusted sources here.
export function compileFunctions(sources) {
  const functions = {}

  for (const [name, source] of Object.entries(sources || {})) {
    if (typeof source !== "string") {
      throw new Error(`function ${name} must be a JavaScript source string`)
    }

    try {
      functions[name] = new Function(`return (${source});`)()
    } catch (error) {
      throw new Error(`invalid function ${name}: ${error.message}`)
    }

    if (typeof functions[name] !== "function") {
      throw new Error(`function ${name} did not evaluate to a function`)
    }
  }

  return functions
}

// Replaces {"$function": "name"} markers with the compiled functions.
export function reviveFunctions(value, functions) {
  if (Array.isArray(value)) {
    return value.map(item => reviveFunctions(item, functions))
  }

  if (value && typeof value === "object") {
    if (typeof value["$function"] === "string") {
      const name = value["$function"]
      if (!(name in functions)) throw new Error(`unknown function: ${name}`)
      return functions[name]
    }

    const result = {}
    for (const [key, item] of Object.entries(value)) {
      result[key] = reviveFunctions(item, functions)
    }
    return result
  }

  return value
}

// Keeps the useful parts of an ECharts event payload and makes sure it can
// travel as JSON. DOM events and other circular objects are dropped.
export function serializeEvent(name, params) {
  const data = {}

  if (params && typeof params === "object") {
    for (const key of EVENT_KEYS) {
      if (params[key] !== undefined) data[key] = params[key]
    }

    const event = params.event
    if (event && typeof event === "object") {
      if (typeof event.offsetX === "number") data.x = event.offsetX
      if (typeof event.offsetY === "number") data.y = event.offsetY
    }
  }

  data.name = data.name ?? name
  return data
}

// Loads a classic script once and caches the promise.
const scriptPromises = new Map()

export function loadScript(url) {
  if (scriptPromises.has(url)) return scriptPromises.get(url)

  const promise = new Promise((resolve, reject) => {
    const script = document.createElement("script")
    script.src = url
    script.async = true
    script.onload = () => resolve()
    script.onerror = () => {
      scriptPromises.delete(url)
      reject(new Error(`ECharts: failed to load ${url}`))
    }
    document.head.appendChild(script)
  })

  scriptPromises.set(url, promise)
  return promise
}

// Loader for Phoenix pages: loads the bundles from `base` and falls back to
// jsDelivr when the asset plug is not mounted. A bundler that exposes
// `window.echarts` skips the core bundle entirely.
export function browserLoader(base, version) {
  const local = file => versioned(`${base}/${file}`, version)

  return {
    core: () =>
      window.echarts
        ? Promise.resolve()
        : loadWithFallback([local("echarts.min.js"), cdnUrl("echarts.min.js", version)]),
    plugin: file => loadWithFallback([local(file), cdnUrl(file, version)]),
    gl: () => loadWithFallback([local("echarts-gl.min.js"), cdnUrl("echarts-gl.min.js", version)])
  }
}

const CDN_VERSIONS = {
  "echarts.min.js": "6.1.0",
  "echarts-gl.min.js": "2.1.0",
  "echarts-wordcloud.min.js": "2.1.0",
  "echarts-liquidfill.min.js": "3.1.0"
}

function cdnUrl(file, version) {
  const resolved = file === "echarts.min.js" ? version || CDN_VERSIONS[file] : CDN_VERSIONS[file]
  if (!resolved) return null

  const packageName = file.replace(/\.min\.js$/, "")
  return `https://cdn.jsdelivr.net/npm/${packageName}@${resolved}/dist/${file}`
}

async function loadWithFallback(urls) {
  const candidates = urls.filter(Boolean)
  let lastError = null

  for (let index = 0; index < candidates.length; index++) {
    try {
      await loadScript(candidates[index])
      if (index > 0) {
        console.warn(
          `ECharts: the local bundle was unavailable; loaded ${candidates[index]}. ` +
            "Mount ECharts.Phoenix.Plug for offline charts."
        )
      }
      return
    } catch (error) {
      lastError = error
    }
  }

  throw lastError || new Error("ECharts: no bundle sources available")
}

// The asset URLs are stable across releases, so the version query keeps the
// immutable browser cache from serving an old bundle after an upgrade.
function versioned(url, version) {
  if (!version) return url
  return `${url}${url.includes("?") ? "&" : "?"}v=${encodeURIComponent(version)}`
}

function initChart(root, payload, config, option) {
  root.replaceChildren()
  root.style.width = "100%"
  root.style.height = `${payload.height || 420}px`
  root.style.minHeight = "120px"
  root.style.background = "transparent"

  try {
    registerMaps(payload.maps)

    const chart = window.echarts.init(root, payload.theme || null, {
      renderer: payload.renderer || "canvas"
    })

    chart.setOption(option, {notMerge: true})

    const observer = new ResizeObserver(() => chart.resize())
    observer.observe(root)

    return {chart, observer, config, handlers: []}
  } catch (error) {
    renderError(root, error)
    return null
  }
}

function registerMaps(maps) {
  for (const [name, geoJson] of Object.entries(maps || {})) {
    window.echarts.registerMap(name, geoJson)
  }
}

function registerEvents(root, state, payload, options) {
  for (const [name, handler] of state.handlers) {
    state.chart.off(name, handler)
  }

  state.handlers = []

  for (const name of payload.events || []) {
    const handler = params => {
      if (options.onEvent) options.onEvent(name, serializeEvent(name, params))
    }

    state.chart.on(name, handler)
    state.handlers.push([name, handler])
  }
}

// Elements that force a fresh chart instance. Data can change freely; these
// options cannot be merged into an existing instance.
function configKey(payload) {
  return JSON.stringify({
    theme: payload.theme || null,
    renderer: payload.renderer || "canvas",
    gl: Boolean(payload.gl),
    plugins: payload.plugins || [],
    maps: Object.keys(payload.maps || {}).sort(),
    xAxis: axisShape(payload.option && payload.option.xAxis),
    yAxis: axisShape(payload.option && payload.option.yAxis),
    grid: axisShape(payload.option && payload.option.grid),
    dataZoom: axisShape(payload.option && payload.option.dataZoom)
  })
}

function axisShape(value) {
  if (Array.isArray(value)) return value.length
  return value == null ? 0 : 1
}

function renderError(root, error) {
  console.error("ECharts failed to render", error)

  const message = document.createElement("pre")
  message.style.color = "#f87171"
  message.style.whiteSpace = "pre-wrap"
  message.style.fontSize = "12px"
  message.textContent = `ECharts error: ${error.message || error}`
  root.replaceChildren(message)
}
