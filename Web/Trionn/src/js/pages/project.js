import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { boot } from '../main.js';
import { whenReady } from '../core/state.js';

gsap.registerPlugin(ScrollTrigger);

// Project detail: left column pinned (desktop) while the image grid scrolls; the tab follows
// the scroll position (grid split into equal parts per tab); tabs also switch on click.
function initProject() {
  const sec = document.querySelector('[data-project]');
  if (!sec) return;
  const left = sec.querySelector('[data-project-left]');
  const right = sec.querySelector('[data-project-right]');
  const tabsEl = sec.querySelector('[data-tabs]');
  const buttons = tabsEl ? [...tabsEl.querySelectorAll('[data-tab]')] : [];
  const panels = tabsEl ? [...tabsEl.querySelectorAll('[data-tab-panel]')] : [];
  const setTab = (id) => {
    buttons.forEach((b) => {
      const on = b.dataset.tab === id;
      b.classList.toggle('opacity-100', on);
      b.classList.toggle('active', on);
      b.classList.toggle('opacity-40', !on);
      b.classList.toggle('hover:opacity-100', !on);
    });
    panels.forEach((p) => {
      const on = p.dataset.tabPanel === id;
      p.classList.toggle('opacity-100', on);
      p.classList.toggle('visible', on);
      p.classList.toggle('opacity-0', !on);
      p.classList.toggle('invisible', !on);
      p.classList.toggle('pointer-events-none', !on);
    });
  };
  buttons.forEach((b) => b.addEventListener('click', () => setTab(b.dataset.tab)));
  whenReady(() => {
    const mm = gsap.matchMedia();
    mm.add('(min-width: 1024px)', () => {
      ScrollTrigger.create({ trigger: sec, start: 'top top', end: 'bottom bottom', pin: left, pinSpacing: false, anticipatePin: 1 });
      const n = buttons.length;
      buttons.forEach((b, i) =>
        ScrollTrigger.create({
          trigger: right,
          start: () => `top+=${(i * (right.offsetHeight || 0)) / n} top`,
          end: () => `top+=${((i + 1) * (right.offsetHeight || 0)) / n} top`,
          onToggle: (s) => s.isActive && setTab(b.dataset.tab),
        }),
      );
    });
    gsap.fromTo(right, { opacity: 0, y: 20 }, { opacity: 1, y: 0, duration: 0.8, ease: 'power2.out', delay: 0.6 });
    // Images load lazily in height; keep pin/tab ranges in sync.
    let raf = 0;
    new ResizeObserver(() => {
      cancelAnimationFrame(raf);
      raf = requestAnimationFrame(() => ScrollTrigger.refresh());
    }).observe(right);
  });
}

boot(initProject);
