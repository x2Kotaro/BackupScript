// Shared bootstrap for every page: smooth scroll, loader/transition, header, popup, footer, text effects.
import '../css/main.css';
import { initScroll } from './core/scroll.js';
import { initLoader } from './core/loader.js';
import { initHeader } from './components/header.js';
import { initContactPopup } from './components/contact-popup.js';
import { initFooter } from './components/footer.js';
import { initAllHoverBlur } from './components/hover-blur.js';
import { initAllWordShiftButtons } from './components/word-shift-button.js';
import { initTextEffects } from './components/text-effects.js';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { whenReady } from './core/state.js';

export function boot(pageInit) {
  const start = () => {
    initScroll();
    initHeader();
    initContactPopup();
    initFooter();
    initAllHoverBlur();
    initAllWordShiftButtons();
    pageInit?.();
    initTextEffects();
    // Page sections create their (pinned) triggers once ready, possibly out of DOM order:
    // re-sort by position and refresh so pin spacing is accounted for.
    whenReady(() =>
      requestAnimationFrame(() => {
        ScrollTrigger.sort();
        ScrollTrigger.refresh();
      }),
    );
    initLoader();
  };
  document.readyState === 'loading' ? document.addEventListener('DOMContentLoaded', start, { once: true }) : start();
}
