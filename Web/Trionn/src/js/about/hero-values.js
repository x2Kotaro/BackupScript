// About hero intro timing (headline -> lion -> sub copy) and the "Our values" paper-fold cards.
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { SplitText } from 'gsap/SplitText';
import { emit, on } from '../core/state.js';
import { blurReveal } from '../components/text-effects.js';
import { initMarquee } from '../components/marquee.js';
import { initLion } from './lion.js';

gsap.registerPlugin(ScrollTrigger, SplitText);

// Manually played blur text (AboutHeroBlurText).
function manualBlur(el) {
  const type = el.dataset.type || 'words';
  const stagger = Number(el.dataset.stagger ?? 0.05);
  gsap.set(el, { autoAlpha: 0, filter: 'blur(12px)' });
  let tl = null;
  return {
    play() {
      if (!tl) {
        const s = new SplitText(el, { type: 'chars,words,lines', smartWrap: true, wordsClass: 'words', charsClass: 'chars', linesClass: 'lines' });
        el.removeAttribute('aria-label');
        const t = type === 'lines' ? s.lines : type === 'chars' ? s.chars : s.words;
        gsap.set([el, t], { autoAlpha: 0, filter: 'blur(12px)', force3D: true });
        tl = gsap
          .timeline({ paused: true })
          .to(el, { autoAlpha: 1, filter: 'blur(0px)', duration: 0.5, ease: 'power2.out' }, 0)
          .to(t, { autoAlpha: 1, filter: 'blur(0px)', duration: 0.8, stagger: { each: stagger, from: 'random' }, ease: 'power2.out' }, 0);
      }
      tl.restart();
    },
  };
}

export function initAboutHero() {
  const sec = document.querySelector('[data-about-hero]');
  if (!sec) return;
  const h1 = manualBlur(sec.querySelector('[data-hero-text="h1"]'));
  const subM = manualBlur(sec.querySelector('[data-hero-text="sub-mobile"]'));
  const sub = manualBlur(sec.querySelector('[data-hero-text="sub"]'));
  const lionOuter = sec.querySelector('[data-lion-outer]');
  const lionInner = sec.querySelector('[data-lion-inner]');
  const marquee = sec.querySelector('[data-lion-marquee]');
  const design = sec.querySelector('[data-hero-design]');
  initMarquee(marquee.querySelector('[data-marquee]'), { gap: 0, speed: 0.8 });

  // mobile: pull the lion up under the copy
  if (innerWidth <= 768) {
    const full = Math.round(0.272 * Math.round((Math.min(innerWidth, 660) / 660) * 1434));
    const part = Math.min(full, Math.round(12 * parseFloat(getComputedStyle(document.documentElement).fontSize)));
    lionOuter.style.marginTop = `-${part}px`;
    lionInner.style.marginTop = `-${full - part}px`;
  }

  initLion(sec, {
    onLoad: () => {
      marquee.classList.replace('opacity-0', 'opacity-100');
      emit('trionn:about-hero-loaded');
    },
  });

  let started = false;
  const begin = () => {
    if (started) return;
    started = true;
    const small = innerWidth <= 1024;
    const t = Math.round(900) + 800;
    h1.play();
    setTimeout(() => {
      document.documentElement.dataset.trionnLionStart = 'true';
      emit('trionn:about-lion-start');
      lionOuter.classList.replace('opacity-0', 'opacity-100');
    }, t);
    setTimeout(() => (small ? subM.play() : sub.play()), t + 700);
    setTimeout(() => {
      document.documentElement.dataset.trionnIntroTextDone = 'true';
      emit('trionn:intro-text-finished');
      design.hidden = false;
      blurReveal(design.querySelector('span'), { stagger: 0.08 });
    }, t + 600);
  };
  if (document.documentElement.dataset.trionnEarlyStart === 'true' || document.documentElement.dataset.trionnReady === 'true') begin();
  on('trionn-transition:early-start', begin);
  on('trionn-loader:complete', begin);
  on('trionn-transition:complete', begin);

  const sizeTop = () => {
    const tb = sec.querySelector('.title-block');
    const tc = sec.querySelector('.top-content');
    if (tb && tc && innerWidth >= 768) gsap.set(tc, { height: innerHeight - tb.offsetHeight });
  };
  on('trionn:intro-text-finished', sizeTop);
}

export function initValues() {
  const sec = document.querySelector('[data-values]');
  if (!sec) return;
  const cards = sec.querySelectorAll('.paperfold-card');
  const shadows = sec.querySelectorAll('.paperfold-shadow');
  const stack = sec.querySelector('.paperfold-stack');
  cards.forEach((c) => gsap.set(c, { rotateX: -90, transformOrigin: 'top center', visibility: 'hidden', opacity: 0 }));
  shadows.forEach((s) => gsap.set(s, { opacity: 0 }));
  const n = cards.length;
  const mob = matchMedia('(max-width: 767px)').matches;
  const tab = matchMedia('(min-width: 768px) and (max-width: 1024px)').matches;
  const tl = gsap.timeline({ scrollTrigger: { trigger: stack, start: mob ? 'top 65%' : tab ? 'top 70%' : 'top 80%', end: `+=${mob ? 180 * n : tab ? 200 * n : 150 * n}`, scrub: true } });
  for (let i = 0; i < n; i++) {
    const c = cards[i];
    const inner = c.querySelector('.paperfold-card-inner');
    const at = 0.5 * i;
    tl.set(c, { visibility: 'visible', opacity: 1 }, at);
    tl.to(c, { rotateX: 0, duration: 0.6, ease: 'power2.out' }, at);
    if (inner) tl.fromTo(inner, { opacity: 0 }, { opacity: 1, duration: 0.36, ease: 'power1.in' }, at + 0.09);
    if (shadows[i]) tl.fromTo(shadows[i], { opacity: 0.08 }, { opacity: 0, duration: 0.42, ease: 'power1.out' }, at + 0.18);
  }
  const mm = gsap.matchMedia();
  mm.add('(min-width: 1024px)', () => {
    ScrollTrigger.create({
      trigger: sec,
      start: 'top top',
      end: () => {
        const block = document.querySelector('.velue-block');
        const bottom = document.querySelector('.bottom-text');
        if (!block) return 'bottom center';
        const pad = parseFloat(getComputedStyle(block).paddingBottom);
        const head = document.querySelector('.site-header')?.clientHeight || 100;
        return `bottom ${head + bottom.clientHeight + 2 * pad}px`;
      },
      pin: sec.querySelector('[data-values-title]'),
      pinSpacing: false,
      invalidateOnRefresh: true,
    });
    const r = () => ScrollTrigger.refresh();
    window.addEventListener('trionn:about-hero-loaded', r);
    return () => window.removeEventListener('trionn:about-hero-loaded', r);
  });
}
