// Animated "scroll down" circle arrow; fades out over the first 100px of scroll.
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { whenReady } from '../core/state.js';

gsap.registerPlugin(ScrollTrigger);

export function initScrollIcon(el) {
  const delay = Number(el.dataset.delay ?? 0);
  const arrow = el.querySelector('path[data-arrow]');
  whenReady(() => {
    gsap
      .timeline({ repeat: -1, repeatDelay: 0.08 })
      .set(arrow, { y: -15, opacity: 0 })
      .to(arrow, { y: 0, opacity: 1, duration: 0.62, ease: 'power3.out' })
      .to(arrow, { y: 0, opacity: 1, duration: 0.36, ease: 'none' })
      .to(arrow, { y: 15, opacity: 0, duration: 0.5, ease: 'power2.in' });
    gsap.to(el, { autoAlpha: 1, duration: 0.62, ease: 'power3.out', delay });
    const host = el.closest('.banner-scroll');
    if (host) gsap.to(host, { autoAlpha: 0, ease: 'none', scrollTrigger: { start: 0, end: 100, scrub: true } });
  });
}

export function initAllScrollIcons(root = document) {
  root.querySelectorAll('[data-scroll-icon]').forEach(initScrollIcon);
}
