import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'
import pwaPlugin from './build/pwaPlugin.js'

// 개발·빌드 미리보기 모두 같은 주소로 API를 호출하고 Spring으로 전달
const apiProxy = {
  '/api': {
    target: 'http://localhost:8080',
    changeOrigin: true,
  },
}

const portfolioDemo = process.env.VITE_PORTFOLIO_DEMO === 'true';
const demoHtml = {
  name: 'portfolio-demo-html',
  transformIndexHtml(html) {
    return html.replace(/<link rel="stylesheet" href="https:\/\/cdnjs[^"]+" \/>\n?/, '')
      .replace(/<link rel="manifest"[^>]+>\n?/, '');
  },
};

export default defineConfig({
  plugins: [react(), ...(portfolioDemo ? [demoHtml] : [pwaPlugin()])],
  server: { proxy: apiProxy,
            allowedHosts: true,
            host: true},
  preview: { proxy: apiProxy,
              allowedHosts: true,
              host: true},
})
