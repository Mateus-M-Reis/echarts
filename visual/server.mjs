import {createServer} from "node:http"
import {createReadStream, existsSync, statSync} from "node:fs"
import {extname, join, normalize} from "node:path"
import {fileURLToPath} from "node:url"

const here = fileURLToPath(new URL(".", import.meta.url))
const repo = normalize(join(here, ".."))
const port = Number(process.env.PORT || 4173)

const types = {
  ".html": "text/html; charset=utf-8",
  ".js": "text/javascript; charset=utf-8",
  ".json": "application/json; charset=utf-8",
  ".css": "text/css; charset=utf-8",
  ".png": "image/png"
}

function resolve(url) {
  const path = decodeURIComponent(new URL(url, "http://localhost").pathname)
  if (path === "/" || path === "/index.html") return join(here, "index.html")
  if (path === "/hook.html") return join(here, "hook.html")
  if (path === "/static.html") return join(here, "static.html")
  if (path === "/theme.html") return join(here, "theme.html")
  if (path.startsWith("/vendor/") || path.startsWith("/echarts/")) {
    const name = path.slice(path.indexOf("/", 1) + 1)
    if (name.includes("..") || name.includes("/")) return null
    return join(repo, "priv/static", name)
  }
  if (path === "/data/manifest.json") return join(here, ".generated/manifest.json")
  if (/^\/data\/\d+\.json$/.test(path)) return join(here, ".generated", path.slice("/data/".length))
  return null
}

createServer((req, res) => {
  const file = resolve(req.url)
  if (!file || !existsSync(file) || !statSync(file).isFile()) {
    res.writeHead(404)
    res.end("not found")
    return
  }

  res.writeHead(200, {"content-type": types[extname(file)] || "application/octet-stream"})
  createReadStream(file).pipe(res)
}).listen(port, "127.0.0.1", () => {
  console.log(`visual server on http://127.0.0.1:${port}`)
})
