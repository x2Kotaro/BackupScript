import { defineConfig } from 'vite';
import tailwindcss from '@tailwindcss/vite';
import { resolve } from 'node:path';
import { readdirSync, statSync } from 'node:fs';
import htmlComponents from './build/html-components.js';

const root = __dirname;

// Every index.html under the project (except node_modules/dist/public) is a page.
function collectPages(dir, out = {}) {
  for (const name of readdirSync(dir)) {
    if (['node_modules', 'dist', 'public', 'src', 'partials', 'build', 'templates', '.git'].includes(name)) continue;
    const full = resolve(dir, name);
    if (statSync(full).isDirectory()) collectPages(full, out);
    else if (name === 'index.html' || name === '404.html') {
      const rel = full.slice(root.length + 1).replace(/\\/g, '/');
      out[rel.replace(/\/?index\.html$/, '') || 'home'] = full;
    }
  }
  return out;
}

export default defineConfig({
  plugins: [htmlComponents({ partialsDir: resolve(root, 'partials') }), tailwindcss()],
  appType: 'mpa',
  build: {
    rollupOptions: { input: collectPages(root) },
    assetsInlineLimit: 0,
  },
  server: { port: 5173, host: true },
});

