// Static-page renderer for ECharts.
//
// static_echarts/2 renders a container with data-echarts-static. This module
// mounts every static container on the page and observes DOM insertions, so
// charts rendered after load (for example by a LiveView patch) still mount.
//
// window.EChartsStatic.mount/1 and scan/1 are exposed for manual control.

import { browserLoader, mount } from "./echarts_client.js"

function mountOne(el) {
  if (!el || el.dataset.echartsMounted) return

  const json = el.dataset.echarts
  if (!json) return

  let payload
  try {
    payload = JSON.parse(json)
  } catch (error) {
    console.error("ECharts static: invalid data-echarts payload", error)
    return
  }

  el.dataset.echartsMounted = "pending"

  mount(
      el,
      payload,
      browserLoader(el.dataset.assetBase || "/echarts", el.dataset.assetVersion),
      {}
    )
    .then(() => {
      el.dataset.echartsMounted = "done"
    })
    .catch(error => {
      delete el.dataset.echartsMounted
      console.error("ECharts static: failed to render", error)
    })
}

function scan(root) {
  const scope = root && root.querySelectorAll ? root : document
  scope.querySelectorAll("[data-echarts-static]").forEach(mountOne)
}

window.EChartsStatic = {mount: mountOne, scan}

scan()

const observer = new MutationObserver(mutations => {
  for (const mutation of mutations) {
    for (const node of mutation.addedNodes) {
      if (node.nodeType !== 1) continue

      if (node.matches && node.matches("[data-echarts-static]")) {
        mountOne(node)
      } else if (node.querySelectorAll) {
        node.querySelectorAll("[data-echarts-static]").forEach(mountOne)
      }
    }
  }
})

observer.observe(document.documentElement, {childList: true, subtree: true})
