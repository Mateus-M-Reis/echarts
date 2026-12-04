import {test, expect} from "@playwright/test"

test("hook mounts, updates and disposes a chart", async ({page}) => {
  const errors = []
  page.on("pageerror", error => errors.push(String(error)))
  page.on("console", message => {
    if (message.type() === "error") errors.push(message.text())
  })

  await page.goto("/hook.html")
  await page.waitForFunction(() => window.__hook?.el?.__echartsState?.chart)

  const initial = await page.evaluate(() => {
    const root = document.getElementById("hook-chart")
    return {
      canvas: root.querySelectorAll("canvas").length,
      series: root.__echartsState.chart.getOption().series.map(series => series.type)
    }
  })

  expect(initial.canvas).toBeGreaterThan(0)
  expect(initial.series).toEqual(["line"])

  await page.evaluate(() => window.__updateChart(1))

  const updated = await page.evaluate(() => {
    const chart = document.getElementById("hook-chart").__echartsState.chart
    return chart.getOption().series.map(series => series.type)
  })

  expect(updated).toEqual(["bar"])

  await page.evaluate(() => window.__hook.destroyed())
  expect(await page.evaluate(() => document.getElementById("hook-chart").__echartsState)).toBeUndefined()

  expect(errors).toEqual([])
})

test("event serialization keeps JSON-safe fields", async ({page}) => {
  await page.goto("/hook.html")

  const payload = await page.evaluate(async () => {
    const {serializeEvent} = await import("/echarts/echarts_client.js")
    return serializeEvent("click", {
      seriesIndex: 2,
      seriesName: "Sales",
      name: "Feb",
      dataIndex: 1,
      data: {value: 55},
      value: 55,
      event: {offsetX: 12, offsetY: 34},
      unsupported: {circular: true}
    })
  })

  expect(payload).toEqual({
    seriesIndex: 2,
    seriesName: "Sales",
    name: "Feb",
    dataIndex: 1,
    data: {value: 55},
    value: 55,
    x: 12,
    y: 34
  })
})

test("JavaScript callbacks are revived from markers", async ({page}) => {
  await page.goto("/hook.html")

  const value = await page.evaluate(async () => {
    const {compileFunctions, reviveFunctions} = await import("/echarts/echarts_client.js")
    const functions = compileFunctions({doubler: "function (value) { return value * 2; }"})
    const option = reviveFunctions({series: [{renderItem: {"$function": "doubler"}}]}, functions)
    return option.series[0].renderItem(21)
  })

  expect(value).toBe(42)
})

test("theme event reinitializes the chart with the selected theme", async ({page}) => {
  await page.goto("/theme.html")
  await page.waitForFunction(() => window.__themeHook?.el?.__echartsState?.chart)

  const background = () =>
    page.evaluate(() => {
      const root = document.querySelector("#theme-chart")
      return {
        background: root.__echartsState.chart.getOption().backgroundColor,
        canvases: root.querySelectorAll("canvas").length
      }
    })

  const light = await background()
  expect(light.background).toBe("#ffffff")
  expect(light.canvases).toBe(1)

  await page.evaluate(() => {
    document.dispatchEvent(new CustomEvent("demo:theme", {detail: {theme: "dark"}}))
  })

  await page.waitForFunction(
    () =>
      document.querySelector("#theme-chart").__echartsState.chart.getOption().backgroundColor ===
      "#0b0f14"
  )

  const dark = await background()
  expect(dark.background).toBe("#0b0f14")
  expect(dark.canvases).toBe(1)
})
