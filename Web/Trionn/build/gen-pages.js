// Generates data-driven markup from src/data/site.json:
//   partials/work/grid.html  — /work project cards
// Run: node build/gen-pages.js  (also runs automatically before dev/build)
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const site = JSON.parse(readFileSync(resolve(root, 'src/data/site.json'), 'utf8'));
const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/"/g, '&quot;').replace(/</g, '&lt;');
const write = (rel, text) => {
  const file = resolve(root, rel);
  mkdirSync(dirname(file), { recursive: true });
  writeFileSync(file, text);
  console.log('gen', rel);
};

function workGrid() {
  const cards = site.projects.map((p) => {
    const sub = Array.isArray(p.subTitle) ? p.subTitle.join('') : p.subTitle;
    return `<article class="project-card" data-pos="${p.pos}" data-size="${p.size}">
  <div class="card-thumb overflow-hidden mb-6 rounded-sm relative"><a class="thumb-link" aria-label="Open ${esc(p.title)}" href="/work/${p.slug}/" data-transition-label="${esc(p.title)}"><img src="${p.image}" alt="${esc(p.title)}" class="rounded-sm"></a></div>
  <div class="card-info flex flex-col gap-4">
    <div class="flex justify-between"><h2 class="h3 w-7/12">${p.title}</h2></div>
    <div class="flex flex-col sm:flex-row justify-between gap-10">
      <p class="text-light-font/60 w-full sm:w-7/12 small max-w-80 4xl:max-w-75">${sub}</p>
      <div class="w-full sm:w-5/12 flex sm:justify-end"><x-btn text="EXPLORE PROJECT" label="${esc(p.slug)}" href="/work/${p.slug}/" color="#D8D8D8"></x-btn></div>
    </div>
  </div>
</article>`;
  });
  return `<main id="projects-grid" class="relative py-10 lg:py-20 z-10 flex flex-col gap-20">\n${cards.join('\n')}\n</main>\n`;
}

const PROJECT_HEAD = {
  title: 'Projects | AI-Powered Digital Experiences &amp; Creative Technology | TRIONN',
  description:
    'TRIONN is an independent AI-powered digital studio showcasing premium websites, immersive digital experiences, branding, WebGL interactions, UI/UX systems, and creative technology projects crafted through strategy, design, and innovation.',
};

const navLink = (href, label, text, extra = '') =>
  `<a class="navigation-link title block text-light-font${extra}" href="${href}" data-transition-label="${esc(label)}"><x-hover>${text}</x-hover></a>`;

function projectPage(p, prev, next) {
  const sub = Array.isArray(p.subTitle) ? p.subTitle.join('') : p.subTitle;
  const tabs = p.tabs?.length
    ? `<div data-fade-in data-delay="0.7"><div class="lg:max-w-148 4xl:max-w-135" data-tabs>
            <div class="flex gap-5 lg:gap-8 pb-4 lg:mb-2">${p.tabs
              .map((t, i) => `<button type="button" data-tab="${t.id}" class="pb-2 title link cursor-pointer transition-all ${i === 0 ? 'opacity-100 active' : 'opacity-40 hover:opacity-100'}">${t.label}</button>`)
              .join('')}</div>
            <div class="grid">${p.tabs
              .map(
                (t, i) =>
                  `<div data-tab-panel="${t.id}" class="col-start-1 row-start-1 transition-all duration-500 ${i === 0 ? 'opacity-100 visible' : 'opacity-0 invisible pointer-events-none'}"><div class="small tab-content">${Array.isArray(t.content) ? t.content.join('') : t.content}</div></div>`,
              )
              .join('')}</div>
          </div></div>`
    : '';
  const button = p.buttonUrl
    ? `<div data-fade-in data-delay="1"><x-btn target="_blank" text="${esc(p.buttonText)}" href="${esc(p.buttonUrl)}" color="#D8D8D8"></x-btn></div>`
    : '';
  const images = p.content
    .map((c, i) => `<div class="${c.layout === 'single' ? 'col-span-2' : 'col-span-2 sm:col-span-1'}"><img src="${c.image}" alt="${esc(p.title)} - ${i}" class="w-full h-auto object-cover rounded-lg"></div>`)
    .join('\n          ');
  return `<!doctype html>
<html lang="en">
  <head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <meta name="theme-color" content="#040508" />
    <title>${PROJECT_HEAD.title}</title>
    <meta name="description" content="${PROJECT_HEAD.description}" />
    <link rel="icon" href="/images/favicon.svg" type="image/svg+xml" />
    <link rel="icon" href="/images/favicon-32x32.png" sizes="32x32" type="image/png" />
    <link rel="apple-touch-icon" href="/images/apple-touch-icon.png" />
    <link rel="preload" href="/fonts/FamiljenGroteskVariable_Regular.woff2" as="font" type="font/woff2" crossorigin />
    <link rel="preload" href="/fonts/MartianMono_Light.woff2" as="font" type="font/woff2" crossorigin />
    <link rel="preload" href="/fonts/NeueHaasDisplay_Roman.woff2" as="font" type="font/woff2" crossorigin />
    <link rel="preload" href="/fonts/PPEditorialNew_Ultralight.woff2" as="font" type="font/woff2" crossorigin />
    <script type="module" src="/src/js/pages/project.js"></script>
  </head>
  <body>
    <!-- @include loader -->
    <!-- @include header -->
    <div id="page-content" style="opacity:0;visibility:hidden;pointer-events:none">
      <main class="relative z-1 overflow-x-clip">
<section class="relative w-full bg-[#171717] z-3 overflow-hidden text-light-font" data-project>
  <div class="tr__container grid grid-cols-12 gap-6 relative">
    <div class="grid grid-cols-12 gap-10 col-span-12">
      <div class="col-span-12 lg:col-span-5 xl:col-span-4 pt-30 lg:pt-37.5 pb-10 lg:pb-44 flex flex-col justify-between gap-16 lg:gap-10 min-h-auto lg:min-h-dvh lg:max-h-dvh left-block project-detail-content" data-project-left>
        <div class="title-block flex flex-col relative">
          <div class="absolute left-0 top-0 -translate-y-full w-full lg:px-0 z-2"><div class="flex justify-between">${navLink('/work/', 'Work', 'Back to work', ' mb-4')}</div></div>
          <x-line line-class="bg-cream-line/20" plus-class="hidden"></x-line>
          <div class="flex flex-row justify-between mt-6 lg:mt-10 mb-4 gap-2"><h1 class="text-4xl! leading-none! -tracking-[0.04em]!" data-blur-reveal data-type="chars" data-stagger="0.05">${p.title}</h1></div>
          <div data-fade-in data-delay="0.3"><p class="small text-light-font/60 lg:max-w-84 4xl:max-w-75">${sub}</p></div>
          <div data-fade-in data-delay="0.5"><ul class="mt-6 lg:mt-10">${p.category.map((c) => `<li>${c}</li>`).join('')}</ul></div>
        </div>
        ${tabs}
        <div>${button}</div>
        <div class="fixed lg:absolute left-0 max-lg:bottom-16 lg:bottom-16 w-full px-6 md:px-10 lg:px-0 z-2 project-navigation border-t-cream-line/20 lg:border-t lg:pt-4">
          <div class="flex justify-between">${prev ? navLink(`/work/${prev.slug}/`, prev.title, 'Previous') : navLink('/work/', 'Work', 'Back to work')}${next ? navLink(`/work/${next.slug}/`, next.title, 'Next', ' ml-auto') : ''}</div>
        </div>
      </div>
      <div class="col-span-12 lg:col-span-7 xl:col-span-8 pt-0 lg:pt-37.5 pb-20 lg:pb-25 grid grid-cols-2 gap-6 right-block" data-project-right style="opacity:0">
          ${images}
      </div>
    </div>
  </div>
</section>
      </main>
      <!-- @include footer -->
    </div>
    <!-- @include contact-popup -->
  </body>
</html>
`;
}

write('partials/work/grid.html', workGrid());
site.projects.forEach((p, i) => write(`work/${p.slug}/index.html`, projectPage(p, site.projects[i - 1], site.projects[i + 1])));
