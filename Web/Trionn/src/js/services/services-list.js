// Services list: each service slides up over the previous one while pinned (desktop).
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { blurReveal } from '../components/text-effects.js';
import { whenReady } from '../core/state.js';

gsap.registerPlugin(ScrollTrigger);

export function initServicesList() {
  const sec = document.querySelector('[data-services-list]');
  if (!sec) return;
  const pinEl = sec.querySelector('[data-svc-pin]');
  const items = [...sec.querySelectorAll('[data-svc-item]')];
  const endLine = sec.querySelector('[data-svc-endline]');
  const subs = items.map((it) => it.querySelector('[data-svc-sub]'));
  whenReady(() => {
    const mm = gsap.matchMedia();
    mm.add('(min-width: 768px)', () => {
      endLine.hidden = true;
      blurReveal(subs[0], { stagger: 0.08 });
      const manual = subs.map((s, i) => (i > 0 ? blurReveal(s, { stagger: 0.08, manual: true }) : null));
      gsap.set(items[0], { yPercent: 0 });
      items.slice(1).forEach((it) => gsap.set(it, { yPercent: 100 }));
      const played = Array(items.length).fill(false);
      const tl = gsap.timeline({
        onComplete: () => (endLine.hidden = false),
        scrollTrigger: { trigger: sec, start: 'top top', end: () => `+=${1.2 * innerHeight * items.length}`, scrub: 0.6, pin: pinEl, pinSpacing: true, anticipatePin: 0.5 },
        defaults: { ease: 'none' },
      });
      tl.to({}, { duration: 0.5 });
      items.forEach((it, i) => {
        if (i === 0) return;
        const lines = it.querySelectorAll('.service-info-list .line');
        const plus = it.querySelectorAll('.plus-icon');
        const prev = items[i - 1].querySelector('.content-block');
        gsap.set(lines, { scaleX: 0, transformOrigin: 'left' });
        tl.to(it, { yPercent: 0, duration: 1 })
          .to(plus, { rotation: '+=360', duration: 1 }, '<')
          .to(prev, { yPercent: -100, duration: 1 }, '<')
          .call(() => {
            if (played[i]) return;
            played[i] = true;
            manual[i]?.play();
          }, undefined, '<0.2')
          .call(() => gsap.to(lines, { scaleX: 1, stagger: 0.08 }), undefined, '<0.2');
        tl.to({}, { duration: 0.5 });
      });
      return () => (endLine.hidden = false);
    });
    mm.add('(max-width: 767px)', () => {
      endLine.hidden = false;
      subs.forEach((s) => blurReveal(s, { stagger: 0.08 }));
    });
  });
}
