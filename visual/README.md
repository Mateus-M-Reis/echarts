# Visual smoke

This folder renders every `ChartGallery` fixture in a real Chromium/WebGL
session. The Elixir generator writes one payload per chart, then Playwright
checks that the client:

- loads ECharts (plus GL/plugins when requested);
- renders at least one canvas;
- exposes the expected series type;
- produces no page or console errors;
- captures a screenshot attachment for review.

Run it locally:

```bash
mix run visual/generate.exs
cd visual
npm ci --include=dev
npx playwright install chromium
npx playwright test
```

The generated payloads and browser artifacts are git-ignored. CI runs the same
steps in `.github/workflows/visual.yml`.
