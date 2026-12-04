import {defineConfig} from "@playwright/test"

export default defineConfig({
  testDir: "./tests",
  timeout: 60_000,
  retries: 0,
  workers: 1,
  use: {
    baseURL: "http://127.0.0.1:4173",
    viewport: {width: 1000, height: 620},
    screenshot: "only-on-failure"
  },
  webServer: [
    {
      command: "node server.mjs",
      port: 4173,
      reuseExistingServer: !process.env.CI
    },
    {
      // The runnable Phoenix demo. Assets must be built before Playwright
      // starts, see .github/workflows/visual.yml.
      command: "mix phx.server",
      cwd: "../examples/phoenix_demo",
      url: "http://127.0.0.1:4000/dashboard",
      reuseExistingServer: !process.env.CI,
      timeout: 120_000
    }
  ]
})
