// Scroll-driven text effects shared by every page:
//   [data-blur-reveal]  BlurTextReveal   (words/lines/chars fade in from blur)
//   [data-fill-text]    ScrollFillText   (chars light up while scrolling)
//   [data-fade-in]      FadeInOnScroll   (y + opacity once visible)
//   [data-line-plus]    LinePlusBlock    (line draws in, "+" follows the mouse)
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { SplitText } from 'gsap/SplitText';
import { whenReady } from '../core/state.js';

gsap.registerPlugin(ScrollTrigger, SplitText);

const num = (v, d) => (v === undefined || v === '' ? d : Number(v));
const bool = (el, name) => el.hasAttribute(`data-${name}`) && el.getAttribute(`data-${name}`) !== 'false';

function flickerLoop(targets, { every = 2, count = 2, blur = 8, fade = 0.4, duration = 0.3, ease = 'power2.out' } = {}) {
  return gsap.timeline({ repeat: -1, repeatDelay: every }).call(() => {
    const pick = gsap.utils.shuffle([...targets]).slice(0, count);
    gsap.fromTo(pick, { autoAlpha: fade, filter: `blur(${blur}px)` }, { autoAlpha: 1, filter: 'blur(0px)', duration, stagger: 0.05, ease });
  });
}

export function blurReveal(el, overrides = {}) {
  if (el.__br) return el.__br;
  const d = el.dataset;
  const o = {
    type: d.type || 'words',
    stagger: num(d.stagger, 0.05),
    duration: num(d.duration, 0.8),
    ease: d.ease || 'power2.out',
    delay: num(d.delay, 0),
    from: d.from || 'random',
    start: d.start || 'top 90%',
    end: d.end || 'bottom 10%',
    once: bool(el, 'once'),
    scrub: d.scrub ? (d.scrub === 'true' ? true : Number(d.scrub)) : false,
    flicker: bool(el, 'flicker'),
    manual: bool(el, 'manual'),
    waitForTransition: d.wait !== 'false',
    onComplete: null,
    ...overrides,
  };
  const api = { tl: null, play: () => api.tl?.restart() };
  el.__br = api;
  const build = () => {
    const split = new SplitText(el, { type: 'chars,words,lines', smartWrap: true, wordsClass: 'words', charsClass: 'chars', linesClass: 'lines' });
    el.removeAttribute('aria-label');
    const targets = o.type === 'lines' ? split.lines : o.type === 'chars' ? split.chars : split.words;
    gsap.set([el, targets], { autoAlpha: 0, filter: 'blur(12px)', force3D: true, willChange: 'filter, opacity' });
    let flick = null;
    const vars = {
      paused: o.manual,
      onComplete: () => {
        o.onComplete?.();
        if (o.flicker) flick = flickerLoop(targets);
        else if (!o.scrub) gsap.set([el, targets], { willChange: 'auto', filter: 'none' });
      },
    };
    if (!o.manual) vars.scrollTrigger = { trigger: el, start: o.start, end: o.end, scrub: o.scrub, once: o.once, invalidateOnRefresh: true };
    const tl = gsap.timeline(vars);
    tl.to(el, { autoAlpha: 1, filter: 'blur(0px)', duration: 0.5, ease: o.ease }, o.delay).to(
      targets,
      { autoAlpha: 1, filter: 'blur(0px)', duration: o.duration, stagger: { each: o.stagger, from: o.from }, ease: o.ease },
      o.delay,
    );
    api.tl = tl;
    if (!o.manual && tl.scrollTrigger) {
      const refresh = () => tl.progress() > 0 || tl.scrollTrigger?.refresh();
      requestAnimationFrame(refresh);
      let raf = 0;
      const ro = new ResizeObserver(() => {
        if (tl.progress() > 0) return ro.disconnect();
        cancelAnimationFrame(raf);
        raf = requestAnimationFrame(refresh);
      });
      ro.observe(document.body);
    }
    api.kill = () => {
      flick?.kill();
      tl.scrollTrigger?.kill();
      tl.kill();
      split.revert();
    };
  };
  if (o.waitForTransition) whenReady(build);
  else build();
  return api;
}

export function fillText(el) {
  if (el.__ft) return;
  el.__ft = true;
  const color = el.dataset.color || '#d8d8d8';
  whenReady(() => {
    const split = new SplitText(el, { type: 'chars', aria: 'none', charsClass: 'chars', smartWrap: true });
    let entered = false;
    const tw = gsap.to(split.chars, {
      color,
      stagger: num(el.dataset.stagger, 0.03),
      scrollTrigger: {
        trigger: el,
        endTrigger: split.chars[split.chars.length - 1],
        scrub: el.dataset.scrub ? Number(el.dataset.scrub) : true,
        start: el.dataset.start || 'top 80%',
        end: el.dataset.end || 'bottom center',
        invalidateOnRefresh: true,
        onToggle: (s) => s.isActive && (entered = true),
      },
    });
    const refresh = () => tw.scrollTrigger?.refresh();
    requestAnimationFrame(refresh);
    let raf = 0;
    const ro = new ResizeObserver(() => {
      if (entered) return ro.disconnect();
      cancelAnimationFrame(raf);
      raf = requestAnimationFrame(refresh);
    });
    ro.observe(document.body);
    document.addEventListener('visibilitychange', () => document.hidden || requestAnimationFrame(refresh));
  });
}

export function fadeIn(el) {
  if (el.__fi) return;
  el.__fi = true;
  const d = el.dataset;
  const y = num(d.y, 20);
  const duration = num(d.duration, 0.8);
  const delay = num(d.delay, 0);
  const ease = d.ease || 'power2.out';
  const start = d.start || 'top 90%';
  const once = d.once !== 'false';
  gsap.set(el, { opacity: 0, y, force3D: true });
  whenReady(() => {
    const m = start.match(/top\s+(\d+)%/);
    const pct = m ? parseInt(m[1], 10) : 100;
    const margin = m ? `${-(100 - pct)}%` : '0%';
    let io = null;
    const play = () => {
      gsap.to(el, { opacity: 1, y: 0, duration, delay, ease, force3D: true });
      if (once) io?.disconnect();
    };
    io = new IntersectionObserver(([e]) => e.isIntersecting && play(), { threshold: 0, rootMargin: `0px 0px ${margin} 0px` });
    io.observe(el);
    const r = el.getBoundingClientRect();
    if (r.top <= (pct / 100) * innerHeight && r.bottom > 0) play();
  });
}

export function linePlus(block) {
  if (block.__lp) return;
  block.__lp = true;
  const line = block.querySelector('.line');
  const plus = block.querySelector('svg');
  if (!line || !plus) return;
  const d = block.dataset;
  const off = d.offset ? ` ${d.offset}` : '';
  const scrub = d.noScrub === undefined;
  const once = d.once !== undefined;
  const duration = d.duration ? Number(d.duration) : 0;
  let drawn = false;
  if (d.static !== undefined) drawn = true;
  else {
    const tw = gsap.to(line, {
      width: '100%',
      ease: 'none',
      ...(duration ? { duration } : {}),
      scrollTrigger: {
        trigger: line,
        start: `top bottom${off}`,
        end: `top center${off}`,
        scrub: !duration && !once && scrub,
        once,
        invalidateOnRefresh: true,
        onLeave: () => (drawn = true),
        onEnterBack: once ? undefined : () => (drawn = false),
      },
    });
    let spin = null;
    if (scrub)
      spin = gsap.to(plus, {
        rotation: 360,
        ease: 'none',
        scrollTrigger: { trigger: line, start: `top bottom${off}`, end: `top center${off}`, scrub: true, invalidateOnRefresh: true },
      });
    const refresh = () => {
      tw.scrollTrigger?.refresh();
      spin?.scrollTrigger?.refresh();
    };
    requestAnimationFrame(refresh);
    let raf = 0;
    const ro = new ResizeObserver(() => {
      if (tw.scrollTrigger && tw.scrollTrigger.progress > 0) return ro.disconnect();
      cancelAnimationFrame(raf);
      raf = requestAnimationFrame(refresh);
    });
    ro.observe(document.body);
  }
  let home = null;
  block.addEventListener('mousemove', (e) => {
    if (!drawn) return;
    const b = block.getBoundingClientRect();
    if (home === null) {
      const p = plus.getBoundingClientRect();
      home = p.left - b.left + p.width / 2;
    }
    const x = e.clientX - b.left;
    const l = line.getBoundingClientRect();
    const lo = l.left - b.left;
    const hi = l.right - b.left;
    const half = plus.getBoundingClientRect().width / 2;
    const min = lo + half;
    const max = hi - half;
    const target = max >= min ? Math.min(Math.max(x, min), max) : (lo + hi) / 2;
    gsap.to(plus, { x: target - home, duration: 0.3, ease: 'power2.out', overwrite: 'auto' });
  });
  block.addEventListener('mouseleave', () => {
    if (!drawn) return;
    home = null;
    gsap.to(plus, { x: 0, duration: 0.6, ease: 'power2.out', overwrite: 'auto' });
  });
}

// LineDraw: a plain line that draws to full width once it scrolls into view.
export function lineDraw(block) {
  if (block.__ld) return;
  block.__ld = true;
  const line = block.querySelector('.line');
  const duration = Number(block.dataset.duration ?? 1);
  whenReady(() => gsap.to(line, { width: '100%', ease: 'none', duration, scrollTrigger: { trigger: line, start: 'top 80%', once: true } }));
}

export function initTextEffects(root = document) {
  root.querySelectorAll('[data-blur-reveal]').forEach((el) => blurReveal(el));
  root.querySelectorAll('[data-fill-text]').forEach(fillText);
  root.querySelectorAll('[data-fade-in]').forEach(fadeIn);
  root.querySelectorAll('[data-line-plus]').forEach(linePlus);
  root.querySelectorAll('[data-line-draw]').forEach(lineDraw);
}
