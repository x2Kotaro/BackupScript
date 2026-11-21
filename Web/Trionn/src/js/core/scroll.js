// Lenis smooth scroll wired to GSAP ScrollTrigger (port of the site's LenisProvider).
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import Lenis from 'lenis';
import { on, state } from './state.js';

gsap.registerPlugin(ScrollTrigger);

let lenis = null;
let spaceHeld = false;

const isTouch = () => 'ontouchstart' in window || navigator.maxTouchPoints > 0;
const isMac = () => /Mac|iPhone|iPad|iPod/.test(navigator.platform);

export function getLenis() {
  return lenis;
}

function blockScroll(e) {
  if (e.type === 'keydown' && ![' ', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'PageUp', 'PageDown', 'Home', 'End'].includes(e.key)) return;
  if (e.cancelable) e.preventDefault();
}

// Lock page scroll while the loader / transition runs.
export function lockScroll(locked) {
  const de = document.documentElement;
  if (locked) {
    de.style.overflow = 'hidden';
    document.body.style.overflow = 'hidden';
    lenis?.stop();
    window.addEventListener('wheel', blockScroll, { passive: false });
    window.addEventListener('touchmove', blockScroll, { passive: false });
    window.addEventListener('keydown', blockScroll, { passive: false });
  } else {
    de.style.overflow = '';
    document.body.style.overflow = '';
    window.removeEventListener('wheel', blockScroll);
    window.removeEventListener('touchmove', blockScroll);
    window.removeEventListener('keydown', blockScroll);
    if (lenis) {
      lenis.start();
      lenis.scrollTo(0, { immediate: true });
    }
    window.scrollTo(0, 0);
  }
}

export function initScroll() {
  if ('scrollRestoration' in history) history.scrollRestoration = 'manual';
  const touch = isTouch();
  const easing = (t) => 1 - Math.pow(1 - t, 3);
  const opts = touch
    ? { easing, autoRaf: false, duration: 1.05, smoothWheel: true, wheelMultiplier: 0.6, touchMultiplier: 1.2, syncTouch: true, lerp: 0.105 }
    : { easing, autoRaf: false, duration: 1.05, lerp: 0.105, orientation: 'vertical', smoothWheel: true, wheelMultiplier: isMac() ? 0.6 : 0.85, touchMultiplier: 1.1, syncTouch: true, infinite: false };
  lenis = new Lenis(opts);
  window.lenis = lenis;
  lenis.on('scroll', ScrollTrigger.update);

  gsap.ticker.add((time) => {
    lenis.raf(time * 1000);
    if (spaceHeld) lenis.scrollTo(lenis.scroll + 15, { immediate: true });
  });
  gsap.ticker.lagSmoothing(500, 33);

  // Holding space bar scrolls continuously (original behaviour).
  const isTyping = () => {
    const el = document.activeElement;
    return el && (el.tagName === 'INPUT' || el.tagName === 'TEXTAREA' || el.isContentEditable);
  };
  window.addEventListener('keydown', (e) => {
    if (e.code !== 'Space' || isTyping()) return;
    e.preventDefault();
    spaceHeld = true;
  });
  window.addEventListener('keyup', (e) => {
    if (e.code === 'Space') spaceHeld = false;
  });

  document.addEventListener('visibilitychange', () => {
    if (document.visibilityState !== 'visible' || !lenis) return;
    lenis.scrollTo(lenis.scroll, { immediate: true, force: true });
    ScrollTrigger.update();
  });

  const start = () => {
    if (!lenis) return;
    lenis.start();
    document.documentElement.style.overflow = '';
    ScrollTrigger.refresh();
  };
  const stop = () => {
    if (!lenis) return;
    lenis.stop();
    document.documentElement.style.overflow = 'hidden';
  };
  on('trionn-loader:complete', start);
  on('trionn-transition:complete', start);
  on('trionn-transition:start', stop);
  on('trionn-transition:belts-closed', stop);
  on('trionn-modal:open', stop);
  on('trionn-modal:close', start);

  on('trionn-scroll-to', (e) => {
    const { target, offset } = e.detail ?? {};
    const el = target && document.querySelector(target);
    if (!el) return;
    lenis ? lenis.scrollTo(el, { offset: offset ?? 0, duration: 1.4 }) : el.scrollIntoView({ behavior: 'smooth', block: 'start' });
  });

  window.addEventListener('beforeunload', () => {
    lenis?.scrollTo(0, { immediate: true });
    window.scrollTo(0, 0);
  });

  // Width change (or height change on desktop) -> jump to top + full refresh, like the original remount.
  let w = innerWidth;
  let h = innerHeight;
  let t = null;
  window.addEventListener('resize', () => {
    clearTimeout(t);
    t = setTimeout(() => {
      const wc = innerWidth !== w;
      const hc = !touch && innerHeight !== h;
      if (!wc && !hc) return;
      w = innerWidth;
      h = innerHeight;
      lenis?.scrollTo(0, { immediate: true });
      window.scrollTo(0, 0);
      ScrollTrigger.refresh();
    }, 200);
  });

  if (state.phase !== 'idle') lockScroll(true);
  return lenis;
}
