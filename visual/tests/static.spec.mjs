import {test, expect} from "@playwright/test"

test("static renderer mounts charts on load and on insertion", async ({page}) => {
  const errors = []
  page.on("pageerror", error => errors.push(String(error)))
  page.on("console", message => {
    if (message.type() === "error") errors.push(message.text())
  })

  await page.goto("/static.html")
  await page.waitForFunction(() => document.getElementById("static-chart")?.__echartsState?.chart)

  const initial = await page.evaluate(() => {
    const root = document.getElementById("static-chart")
    return {
      canvas: root.querySelectorAll("canvas").length,
      series: root.__echartsState.chart.getOption().series.map(series => series.type)
    }
  })

  expect(initial.canvas).toBeGreaterThan(0)
  expect(initial.series).toEqual(["line"])

  await page.evaluate(() => window.__insertChart("late-chart", 11))
  await page.waitForFunction(() => document.getElementById("late-chart")?.__echartsState?.chart)

  const late = await page.evaluate(() => {
    const chart = document.getElementById("late-chart").__echartsState.chart
    return chart.getOption().series.map(series => series.type)
  })

  expect(late).toEqual(["pie"])
  expect(errors).toEqual([])
})
