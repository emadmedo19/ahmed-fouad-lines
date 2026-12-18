import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import { gzipSync } from 'node:zlib'
import fs from 'node:fs'
import path from 'node:path'

const compressLargeReactChunk = {
  name: 'compress-javascript-for-static-deployment',
  writeBundle(options, bundle) {
    const chunks = Object.values(bundle).filter(file => file.type === 'chunk')
    for (const chunk of chunks) {
      const absolutePath = path.join(options.dir, chunk.fileName)
      fs.writeFileSync(absolutePath, gzipSync(fs.readFileSync(absolutePath)))
    }
    if (chunks.length) {
      const config = {
        headers: chunks.map(chunk => ({ source: `/${chunk.fileName}`, headers: [{ key: 'Content-Encoding', value: 'gzip' }] })),
        rewrites: [{ source: '/quran', destination: '/index.html' }, { source: '/quran/(.*)', destination: '/index.html' }],
      }
      fs.writeFileSync(path.join(options.dir, 'vercel.json'), JSON.stringify(config))
    }
  },
}

export default defineConfig({
  plugins: [react(), compressLargeReactChunk],
  build: {
    rollupOptions: {
      output: {
        manualChunks(id) {
          if (!id.includes('node_modules')) return
          for (const pkg of ['supabase-js', 'auth-js', 'postgrest-js', 'realtime-js', 'storage-js', 'functions-js']) {
            if (id.includes(`/@supabase/${pkg}/`)) return `supabase-${pkg.replace('-js', '')}`
          }
          if (id.includes('lucide-react')) return 'icons'
          if (id.includes('/react-dom/')) return 'react-dom-vendor'
          if (id.includes('/react/')) return 'react-vendor'
        },
      },
    },
  },
})
