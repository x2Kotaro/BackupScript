// Tiny HTML "component" expander used at dev + build time.
//   <!-- @include header -->              -> partials/header.html (recursive)
//   <x-hover class="...">Text</x-hover>    -> HoverBlur markup (char-split original + clone layers)
//   <x-btn text="" href="" ...></x-btn>    -> WordShiftButton markup
//   <x-line class="" line-class="" plus-class="" color="" ...></x-line> -> LinePlusBlock markup
import { readFileSync, existsSync } from 'node:fs';
import { resolve } from 'node:path';

import { hoverText, wordShiftButton, linePlus, parseAttrs } from '../src/js/lib/markup.js';

export function expand(html, partialsDir, depth = 0) {
  if (depth > 10) return html;
  html = html.replace(/<!--\s*@include\s+([\w./-]+)\s*-->/g, (_, name) => {
    const file = resolve(partialsDir, name.endsWith('.html') ? name : name + '.html');
    if (!existsSync(file)) return `<!-- missing partial ${name} -->`;
    return expand(readFileSync(file, 'utf8'), partialsDir, depth + 1);
  });
  html = html.replace(/<x-hover\b([^>]*)>([\s\S]*?)<\/x-hover>/g, (_, attrs, text) => hoverText(text.trim(), parseAttrs(attrs).class));
  html = html.replace(/<x-btn\b([^>]*)>\s*<\/x-btn>/g, (_, attrs) => wordShiftButton(parseAttrs(attrs)));
  html = html.replace(/<x-line\b([^>]*)>\s*<\/x-line>/g, (_, attrs) => linePlus(parseAttrs(attrs)));
  return html;
}

export default function htmlComponents({ partialsDir }) {
  return {
    name: 'trionn-html-components',
    enforce: 'pre',
    transformIndexHtml: { order: 'pre', handler: (html) => expand(html, partialsDir) },
    configureServer(server) {
      server.watcher.add(partialsDir);
      server.watcher.on('change', (f) => {
        if (f.startsWith(partialsDir)) server.ws.send({ type: 'full-reload' });
      });
    },
  };
}
