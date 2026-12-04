import {test, expect} from "@playwright/test"

const demo = "http://127.0.0.1:4000"

test.describe("Phoenix demo", () => {
  test("LiveView updates, events and theme switching", async ({page}) => {
    const errors = []
    page.on("pageerror", error => errors.push(String(error)))
    page.on("console", message => {
      if (message.type() === "error") errors.push(message.text())
    })

    await page.goto(`${demo}/dashboard`)
    await page.waitForFunction(() => document.querySelector("#sales")?.__echartsState?.chart)

    const chartState = () =>
      page.evaluate(() => {
        const root = document.querySelector("#sales")
        const chart = root.__echartsState.chart
        return {
          canvases: root.querySelectorAll("canvas").length,
          data: chart.getOption().series[0].data,
          background: chart.getOption().backgroundColor
        }
      })

    const initial = await chartState()
    expect(initial.canvases).toBe(1)

    await page.click("#randomize")
    await page.waitForTimeout(400)
    const randomized = await chartState()
    expect(randomized.canvases).toBe(1)
    expect(randomized.data).not.toEqual(initial.data)

    await page.click("#push-update")
    await page.waitForTimeout(1200)
    const pushed = await chartState()
    expect(pushed.canvases).toBe(1)
    expect(pushed.data).not.toEqual(randomized.data)

    // Let the update animation finish before clicking a bar.
    await page.waitForTimeout(1200)
    const box = await page.locator("#sales canvas").first().boundingBox()
    const point = await page.evaluate(() => {
      const chart = document.querySelector("#sales").__echartsState.chart
      const data = chart.getOption().series[0].data
      const index = data.reduce((best, value, current) => (value > data[best] ? current : best), 0)
      // Click the middle of the tallest bar, not its top edge.
      return chart.convertToPixel({seriesIndex: 0}, [index, data[index] / 2])
    })
    await page.mouse.click(box.x + point[0], box.y + point[1])
    await page.waitForTimeout(400)
    await expect(page.locator("section").first()).toContainText("click")

    await page.click("#toggle-theme")
    await page.waitForTimeout(400)
    const dark = await chartState()
    expect(dark.background).not.toEqual(initial.background)

    expect(errors).toEqual([])
  })

  test("controller-rendered static page mounts", async ({page}) => {
    const errors = []
    page.on("pageerror", error => errors.push(String(error)))

    await page.goto(`${demo}/static`)
    await page.waitForFunction(() => document.querySelector("#static-pie")?.__echartsState?.chart)

    const canvases = await page.evaluate(
      () => document.querySelector("#static-pie").querySelectorAll("canvas").length
    )

    expect(canvases).toBe(1)
    expect(errors).toEqual([])
  })
})
