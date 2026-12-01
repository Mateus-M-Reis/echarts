import {test, expect} from "@playwright/test"
import fs from "node:fs"

const manifest = JSON.parse(
  fs.readFileSync(new URL("../.generated/manifest.json", import.meta.url))
)

for (const chart of manifest) {
  test(`${String(chart.index).padStart(2, "0")} ${chart.name}`, async ({page}, testInfo) => {
    const browserErrors = []
    page.on("pageerror", error => browserErrors.push(String(error)))
    page.on("console", message => {
      if (message.type() === "error") browserErrors.push(message.text())
    })

    await page.goto(`/?chart=${chart.index}`)
    await page.waitForFunction(() => window.__ready === true || window.__error)

    expect(await page.evaluate(() => window.__error || null)).toBeNull()

    const rendered = await page.evaluate(() => {
      const root = document.getElementById("chart")
      const instance = root.__echartsState?.chart
      return {
        canvas: root.querySelectorAll("canvas").length,
        series: instance ? instance.getOption().series.map(series => series.type) : []
      }
    })

    expect(rendered.canvas).toBeGreaterThan(0)
    expect(rendered.series).toEqual(chart.series)
    expect(browserErrors).toEqual([])

    const shot = await page.locator("#chart").screenshot()
    expect(shot.byteLength).toBeGreaterThan(1000)
    await testInfo.attach(`${chart.index}-${chart.name}.png`, {
      body: shot,
      contentType: "image/png"
    })
  })
}
