// "How we work" 3-step process: line + spinning "+" per step while scrolling, pinned; optional closing stripes
// that bring the footer up (stripes > 0) or overlap the next section (stripes = 0).
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { whenReady } from '../core/state.js';

gsap.registerPlugin(ScrollTrigger);

export function initHowWeWork() {
  const sec = document.querySelector('[data-how-we-work]');
  if (!sec) return;
  const pinEl = sec.querySelector('[data-how-pin]');
  const steps = [...sec.querySelectorAll('[data-how-step]')];
  const mLines = [...sec.querySelectorAll('[data-how-mline]')];
  const stripes = [...sec.querySelectorAll('[data-how-stripe]')];
  const count = Number(sec.dataset.stripes ?? 5);
  const vh = Number(sec.dataset.entrance ?? 50);
  whenReady(() => {
    if (stripes.length) gsap.set(stripes, { scaleY: 0, transformOrigin: 'bottom' });
    const mm = gsap.matchMedia();
    mm.add('(min-width: 768px)', () => {
      steps.forEach((s, i) => {
        gsap.set([s.querySelector('.step-no'), s.querySelector('.work-title'), s.querySelector('.content')], { autoAlpha: 0, y: 20 });
        gsap.set([s.querySelector('.plus-follow'), s.querySelector('.plus')], { autoAlpha: 0 });
        gsap.set(s.querySelector('.plus'), { autoAlpha: +(i === 0) });
        gsap.set(s.querySelector('.line'), { scaleX: 0, transformOrigin: 'left' });
      });
      const enter = gsap.timeline({ scrollTrigger: { trigger: pinEl, start: 'top 25%', end: `top ${25 - vh}%`, scrub: true, invalidateOnRefresh: true }, defaults: { ease: 'none' } });
      steps.forEach((s, i) => {
        const follow = s.querySelector('.plus-follow');
        enter.addLabel(`card_${i}_start`, 0.5 * i);
        enter.set(follow, { autoAlpha: 1 }, i === 0 ? `card_${i}_start+=0.01` : `card_${i}_start`);
        enter
          .fromTo(follow, { rotation: 0 }, { rotation: 720, right: -6, duration: 0.4 }, `card_${i}_start`)
          .fromTo(s.querySelector('.line'), { scaleX: 0 }, { scaleX: 1, duration: 0.4 }, `card_${i}_start`)
          .fromTo(s.querySelector('.step-no'), { autoAlpha: 0, y: 20 }, { autoAlpha: 1, y: 0, duration: 0.2 }, `card_${i}_start`)
          .fromTo(s.querySelector('.work-title'), { autoAlpha: 0, y: 20 }, { autoAlpha: 1, y: 0, duration: 0.2 }, `card_${i}_start+=0.1`)
          .fromTo(s.querySelector('.content'), { autoAlpha: 0, y: 20 }, { autoAlpha: 0.6, y: 0, duration: 0.25 }, `card_${i}_start+=0.15`);
        const next = steps[i + 1]?.querySelector('.plus');
        if (next) enter.to(next, { autoAlpha: 1, duration: 0.05 }, `card_${i}_start+=0.4`);
      });
      const pin = gsap.timeline({ scrollTrigger: { trigger: pinEl, start: 'top top', end: count > 0 ? '+=300%' : '+=250%', pin: true, anticipatePin: 1, scrub: 0.6, pinSpacing: true, invalidateOnRefresh: true }, defaults: { ease: 'none' } });
      if (count === 0) {
        const next = sec.nextElementSibling;
        if (next) {
          pin.to({}, { duration: 1 });
          gsap.set(next, { marginTop: '-100dvh' });
        }
      }
      let stripeTL = null;
      let tick = null;
      if (count > 0) {
        tick = () => {
          const st = pin.scrollTrigger;
          if (!st) return;
          const len = st.end - st.start;
          const p = Math.max(0, Math.min(1, len > 0 ? (scrollY - st.start) / len : 0));
          if (!stripeTL && stripes.length) {
            const tl = gsap.timeline({ paused: true, defaults: { ease: 'none' } });
            const footer = document.querySelector('#site-footer');
            if (footer) gsap.set(footer, { marginTop: '-100dvh', yPercent: 100, willChange: 'transform', force3D: true });
            tl.addLabel('stripes_start');
            const n = stripes.length;
            for (let i = 0; i < n; i++) tl.to(stripes[i], { scaleY: 1, duration: 0.3, ease: 'none' }, `stripes_start+=${(0.3 * (n - 1 - i)) / (n - 1 || 1)}`);
            if (footer) tl.to(footer, { yPercent: 0, ease: 'none', duration: 0 }, 'stripes_start-=0.6');
            tl.to({}, { duration: 0.1 });
            stripeTL = tl;
          }
          stripeTL?.progress(p);
        };
        gsap.ticker.add(tick);
      }
      const refresh = () => {
        pin.scrollTrigger?.refresh();
        enter.scrollTrigger?.refresh();
      };
      requestAnimationFrame(refresh);
      let raf = 0;
      const ro = new ResizeObserver(() => {
        if (pin.scrollTrigger && pin.scrollTrigger.progress > 0) return ro.disconnect();
        cancelAnimationFrame(raf);
        raf = requestAnimationFrame(refresh);
      });
      ro.observe(document.body);
      return () => {
        ro.disconnect();
        enter.kill();
        pin.kill();
        stripeTL?.kill();
        if (tick) gsap.ticker.remove(tick);
      };
    });
    mm.add('(max-width: 767px)', () => {
      steps.forEach((s) => gsap.set([s.querySelector('.step-no'), s.querySelector('.work-title'), s.querySelector('.content')], { autoAlpha: 0, y: 30 }));
      mLines.forEach((l) => gsap.set(l, { scaleX: 0, transformOrigin: 'left', autoAlpha: 0 }));
      const enter = gsap.timeline({ scrollTrigger: { trigger: pinEl, start: 'top center', end: 'top top', scrub: true } });
      steps.forEach((s, i) => {
        const at = 0.3 * i;
        enter.to(s.querySelector('.step-no'), { autoAlpha: 1, y: 0, duration: 0.4 }, at).to(s.querySelector('.work-title'), { autoAlpha: 1, y: 0, duration: 0.4 }, at + 0.05).to(s.querySelector('.content'), { autoAlpha: 0.6, y: 0, duration: 0.4 }, at + 0.1);
        if (mLines[i]) enter.set(mLines[i], { autoAlpha: 1 }, at).to(mLines[i], { scaleX: 1, duration: 0.5 }, at);
      });
      let stripeTL = null;
      if (count > 0 && stripes.length) {
        const tl = gsap.timeline({ paused: true, defaults: { ease: 'none' } });
        tl.addLabel('stripes_start');
        const n = stripes.length;
        const offs = Array.from({ length: n }, (_, i) => (0.3 * (n - 1 - i)) / (n - 1 || 1));
        const min = Math.min(...offs);
        for (let i = 0; i < n; i++) tl.to(stripes[i], { scaleY: 1, duration: 0.3, ease: 'none' }, `stripes_start+=${offs[i] - min}`);
        const footer = document.querySelector('#site-footer');
        if (footer) {
          gsap.set(footer, { marginTop: '-100dvh', yPercent: 100, willChange: 'transform', force3D: true });
          tl.to(footer, { yPercent: 0, ease: 'none' }, 'stripes_start-=0.4');
        }
        tl.to({}, { duration: 0.1 });
        stripeTL = tl;
      }
      const pin = gsap.timeline({
        scrollTrigger: { trigger: pinEl, start: 'top top', end: `+=${count > 0 ? 230 : 150}%`, pin: true, scrub: true, pinSpacing: true, anticipatePin: 1, invalidateOnRefresh: true, onUpdate: (e) => stripeTL?.progress(e.progress) },
        defaults: { ease: 'none' },
      });
      if (count === 0) {
        const next = sec.nextElementSibling;
        if (next) gsap.set(next, { marginTop: '-100dvh' });
      }
      const refresh = () => {
        pin.scrollTrigger?.refresh();
        enter.scrollTrigger?.refresh();
      };
      window.addEventListener('trionn:about-hero-loaded', refresh);
      requestAnimationFrame(refresh);
      return () => {
        window.removeEventListener('trionn:about-hero-loaded', refresh);
        enter.kill();
        pin.kill();
        stripeTL?.kill();
      };
    });
  });
}
