import { createReadStream, existsSync, statSync } from 'node:fs'
import { defineConfig, loadEnv, type Plugin } from 'vite'
import react from '@vitejs/plugin-react'
import path from 'path'

// mathviz 专题实验的静态构建产物目录（相对 frontend 目录）
const MATHVIZ_DIST = path.resolve(__dirname, "../mathviz-master/mathviz-master/client/dist")

const MATHVIZ_MIME: Record<string, string> = {
  ".html": "text/html; charset=utf-8",
  ".js": "text/javascript; charset=utf-8",
  ".mjs": "text/javascript; charset=utf-8",
  ".css": "text/css; charset=utf-8",
  ".json": "application/json; charset=utf-8",
  ".svg": "image/svg+xml",
  ".png": "image/png",
  ".jpg": "image/jpeg",
  ".jpeg": "image/jpeg",
  ".gif": "image/gif",
  ".webp": "image/webp",
  ".ico": "image/x-icon",
  ".mp3": "audio/mpeg",
  ".wav": "audio/wav",
  ".ogg": "audio/ogg",
  ".woff": "font/woff",
  ".woff2": "font/woff2",
  ".ttf": "font/ttf",
  ".map": "application/json",
  ".br": "application/octet-stream",
  ".gz": "application/octet-stream",
}

/**
 * 原生开发模式下（无 nginx）由 Vite 直接托管 mathviz 静态构建产物。
 * 生产/Docker 里由 nginx 的 `location /mathviz/` 提供；
 * 本地直跑时若不挂载，`/mathviz/*` 会被 Vite SPA 回退吞掉，iframe 里只剩 StuAI 白屏。
 */
function serveMathvizStatic(): Plugin {
  return {
    name: "serve-mathviz-static",
    configureServer(server) {
      server.middlewares.use((req, res, next) => {
        const url = req.url || ""
        const pathname = decodeURIComponent(url.split("?")[0])
        if (pathname !== "/mathviz" && !pathname.startsWith("/mathviz/")) {
          return next()
        }
        if (!existsSync(MATHVIZ_DIST)) {
          res.statusCode = 404
          res.end("mathviz dist not found")
          return
        }
        const rel = pathname.slice("/mathviz".length).replace(/^\/+/, "") || "index.html"
        const filePath = path.resolve(MATHVIZ_DIST, rel)
        // 防止路径穿越
        if (filePath !== MATHVIZ_DIST && !filePath.startsWith(MATHVIZ_DIST + path.sep)) {
          res.statusCode = 403
          res.end("Forbidden")
          return
        }
        let target = filePath
        if (!existsSync(target) || !statSync(target).isFile()) {
          // SPA 回退：任意子路由（如 /fractions）返回 index.html，由前端路由接管
          target = path.join(MATHVIZ_DIST, "index.html")
        }
        const ext = path.extname(target).toLowerCase()
        res.setHeader("Content-Type", MATHVIZ_MIME[ext] || "application/octet-stream")
        res.setHeader("Cache-Control", "no-cache")
        createReadStream(target).pipe(res)
      })
    },
  }
}

// https://vitejs.dev/config/
export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, path.resolve(__dirname, ".."), "")
  const backendPort = env.BACKEND_PORT || "8010"
  const backendTarget = env.VITE_BACKEND_TARGET || `http://localhost:${backendPort}`

  return {
    plugins: [react(), serveMathvizStatic()],
    envDir: "..",
    resolve: {
      alias: {
        "@": path.resolve(__dirname, "./src"),
      },
    },
    server: {
      host: "0.0.0.0",
      allowedHosts: [
        "localhost",
        "127.0.0.1",
        "frontend",
        "nginx",
      ],
      // Docker volume mount 在 Windows 上不触发原生文件事件，
      // 必须用 polling 才能让 HMR 热更新生效。
      // 但轮询过密 + 监听 dist/测试产物会误触发整页刷新，故拉长间隔并排除噪声路径。
      watch: {
        usePolling: true,
        interval: 2000,
        ignored: [
          "**/.git/**",
          "**/node_modules/**",
          "**/dist/**",
          "**/coverage/**",
          "**/__tests__/**",
          "**/*.{test,spec}.{ts,tsx}",
          "**/*.log",
          "**/codex-vite.*",
        ],
      },
      proxy: {
        "/api": {
          target: backendTarget,
          changeOrigin: true,
          // 教材重新提取 / MinerU 可能超过默认代理超时
          timeout: 900_000,
          proxyTimeout: 900_000,
        },
        "/uploads": {
          target: backendTarget,
          changeOrigin: true,
        },
      },
    },
  }
})
