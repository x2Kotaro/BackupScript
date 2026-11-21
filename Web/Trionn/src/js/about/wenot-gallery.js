// About: "Who we're not for" reveal + "Work hard. Play loud." pinned photo-drop gallery (bg tints to clicked photo).
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { whenReady } from '../core/state.js';

gsap.registerPlugin(ScrollTrigger);

export function initWeNot() {
  const sec = document.querySelector('[data-wenot]');
  if (!sec) return;
  const items = [...sec.querySelectorAll('[data-wenot-item]')];
  const tl = gsap.timeline({ scrollTrigger: { trigger: sec, start: 'top 90%' } });
  items.forEach((it, i) => {
    const content = it.querySelector('.content');
    const icon = it.querySelector('.svg-icon');
    const line = it.querySelector('.line');
    gsap.set(line, { scaleX: 0, transformOrigin: 'left' });
    gsap.set(icon, { autoAlpha: 0 });
    gsap.set(content, { autoAlpha: 0 });
    tl.addLabel(`start_${i}_animation`);
    tl.to(icon, { autoAlpha: 1, ...(i !== items.length - 1 && { rotation: 360 }), duration: 0.4, ease: 'none' }, '>');
    tl.to(line, { scaleX: 1, ease: 'sine' }, '<');
    tl.to(content, { autoAlpha: 1, ease: 'sine' }, '<50%');
    tl.addLabel(`end_${i}_animation`);
  });
  window.addEventListener('trionn:about-hero-loaded', () => tl.scrollTrigger?.refresh());
}

const BASE = '#C3C3C3';

// Dominant (saturated) colour of an image, lightened into a soft background tone.
function toneOf(img) {
  const c = document.createElement('canvas');
  const ctx = c.getContext('2d', { willReadFrequently: true });
  c.width = 72;
  c.height = 72;
  if (!ctx) return { r: 195, g: 195, b: 195 };
  ctx.drawImage(img, 0, 0, 72, 72);
  const d = ctx.getImageData(0, 0, 72, 72).data;
  const buckets = new Map();
  for (let i = 0; i < d.length; i += 4) {
    const r = d[i];
    const g = d[i + 1];
    const b = d[i + 2];
    if (d[i + 3] < 220) continue;
    const mx = Math.max(r, g, b);
    const mn = Math.min(r, g, b);
    const avg = (r + g + b) / 3;
    const sat = mx - mn;
    if (avg < 25 || avg > 245 || sat < 12) continue;
    const key = `${22 * Math.round(r / 22)},${22 * Math.round(g / 22)},${22 * Math.round(b / 22)}`;
    const e = buckets.get(key) || { count: 0, r: 0, g: 0, b: 0, score: 0 };
    e.count++;
    e.r += r;
    e.g += g;
    e.b += b;
    e.score += 1.9 * sat + 0.1 * Math.abs(150 - avg);
    buckets.set(key, e);
  }
  let best = null;
  let bestScore = -Infinity;
  buckets.forEach((e) => {
    const s = 2 * e.count + 0.12 * e.score;
    if (s > bestScore) {
      best = e;
      bestScore = s;
    }
  });
  if (!best) return { r: 195, g: 195, b: 195 };
  return { r: Math.round(best.r / best.count), g: Math.round(best.g / best.count), b: Math.round(best.b / best.count) };
}

export function initGallery() {
  const sec = document.querySelector('[data-gallery]');
  if (!sec) return;
  const stage = sec.querySelector('[data-gal-stage]');
  const stripes = [...sec.querySelectorAll('[data-gal-stripe]')];
  const items = gsap.utils.toArray(stage.querySelectorAll('.gallery-item'));
  whenReady(() => {
    let topZ = 50;
    let busy = false;
    let tl = null;
    let stripeTL = null;
    let timer = 0;
    const tint = (color, dur = 1.15) => gsap.to([document.body, sec, stage], { backgroundColor: color, duration: dur, ease: 'power2.inOut', overwrite: 'auto' });
    const measureTone = async (fig) => {
      const img = fig.querySelector('img');
      if (!img) return;
      try {
        if (!img.complete || img.naturalWidth === 0) await img.decode();
        const t = toneOf(img);
        const L = (v) => Math.min(246, Math.round(0.24 * v + 185.44));
        fig.dataset.bgTone = `rgb(${L(t.r)}, ${L(t.g)}, ${L(t.b)})`;
      } catch {
        fig.dataset.bgTone = BASE;
      }
    };
    const clamp = (v, a, b) => Math.min(Math.max(v, a), b);
    const rand = (a, b) => a + Math.random() * (b - a);
    const resetInner = (fig) => {
      const inner = fig.querySelector('.gallery-card-inner');
      if (inner) gsap.set(inner, { x: 0, y: 0, rotation: 0, scale: 1, opacity: 1 });
    };
    const build = () => {
      if (tl) {
        tl.scrollTrigger?.kill();
        tl.kill();
      }
      gsap.set(items, { xPercent: -50, yPercent: -50, opacity: 1, scale: 0.9 });
      const W = innerWidth;
      const H = innerHeight;
      const mob = W <= 768;
      const pad = mob ? 14 : 28;
      const cells = items.map((f) => (mob ? f.dataset.posM : f.dataset.pos).split(',').map(Number)).map((cell) => ({ cell, sort: Math.random() })).sort((a, b) => a.sort - b.sort).map((c) => c.cell);
      const targets = items.map((f, i) => {
        const r = f.getBoundingClientRect();
        const rot = rand(-4, 4);
        const a = (Math.abs(rot) * Math.PI) / 180;
        const bw = Math.abs(r.width * Math.cos(a)) + Math.abs(r.height * Math.sin(a));
        const bh = Math.abs(r.width * Math.sin(a)) + Math.abs(r.height * Math.cos(a));
        const c = cells[i];
        const jx = mob ? rand(-12, 12) : rand(-36, 36);
        const jy = mob ? rand(-10, 10) : rand(-24, 24);
        return { x: clamp(c[0] * W - W / 2 + jx, -W / 2 + bw / 2 + pad, W / 2 - bw / 2 - pad), y: clamp(c[1] * H - H / 2 + jy, -H / 2 + bh / 2 + 100, H / 2 - bh / 2 - 100), r: rot, s: 1 };
      });
      items.forEach((f, i) => {
        const far = 0.72 * Math.max(W, H);
        const starts = [
          { x: -W / 2 - far, y: -H / 2 - 80 },
          { x: W / 2 + far, y: -H / 2 + 30 },
          { x: -W / 2 - far, y: H / 2 + 70 },
          { x: W / 2 + far, y: H / 2 + 20 },
          { x: -80, y: -H / 2 - far },
          { x: 130, y: H / 2 + far },
          { x: -W / 2 - far, y: 20 },
          { x: W / 2 + far, y: -100 },
          { x: -220, y: H / 2 + far },
          { x: 260, y: -H / 2 - far },
        ];
        const s = starts[i % starts.length];
        gsap.set(f, { xPercent: -50, yPercent: -50, x: s.x, y: s.y, rotate: 1.5 * targets[i].r, scale: 0.92, opacity: 1, zIndex: i + 3 });
        const img = f.querySelector('img');
        if (img) gsap.set(img, { scale: 1.04 });
        resetInner(f);
      });
      stripeTL?.kill();
      stripeTL = null;
      if (stripes.length) {
        const st = gsap.timeline({ paused: true, defaults: { ease: 'none' } });
        st.addLabel('stripes_start');
        const n = stripes.length;
        for (let i = 0; i < n; i++) st.to(stripes[i], { scaleY: 1, duration: 0.3, ease: 'none' }, `stripes_start+=${(0.3 * (n - 1 - i)) / (n - 1 || 1)}`);
        const footer = document.getElementById('site-footer');
        if (footer) {
          gsap.set(footer, { marginTop: '-100dvh', yPercent: 100, willChange: 'transform', force3D: true });
          st.to(footer, { yPercent: 0, ease: 'none' }, mob ? 'stripes_start-=1.4' : 'stripes_start-=1.2');
        }
        st.to({}, { duration: 0.1 });
        stripeTL = st;
      }
      const OUTRO = 0.42857142857142855;
      tl = gsap.timeline({
        defaults: { ease: 'power3.out' },
        scrollTrigger: {
          trigger: sec,
          start: 'top top',
          end: '+=700%',
          scrub: 0.6,
          pin: true,
          pinSpacing: true,
          anticipatePin: 1,
          onUpdate: (e) => {
            if (e.progress < 0.02) {
              items.forEach((f, i) => {
                resetInner(f);
                gsap.set(f, { zIndex: i + 3 });
              });
              topZ = 50;
              tint(BASE, 1.25);
            }
            stripeTL?.progress(Math.max(0, Math.min(1, (e.progress - OUTRO) / (1 - OUTRO))));
          },
          onLeave: () => tint(BASE, 1.35),
          onLeaveBack: () => tint(BASE, 1.35),
        },
      });
      items.forEach((f, i) => {
        const t = targets[i];
        tl.to(f, { x: t.x, y: t.y, rotate: t.r, scale: t.s, duration: 1.2 }, 0.34 * i);
        const img = f.querySelector('img');
        if (img) tl.to(img, { scale: 1, duration: 1.2 }, 0.34 * i);
      });
      tl.to(items, { duration: 0.8 });
    };
    items.forEach((f) => measureTone(f));
    items.forEach((f) => {
      const inner = f.querySelector('.gallery-card-inner');
      if (!inner) return;
      f.addEventListener('mouseenter', () => busy || gsap.to(inner, { scale: 1.025, duration: 0.22, ease: 'power2.out', overwrite: 'auto' }));
      f.addEventListener('mouseleave', () => busy || gsap.to(inner, { scale: 1, duration: 0.26, ease: 'power2.out', overwrite: 'auto' }));
      f.addEventListener('click', () => {
        if (busy) return;
        busy = true;
        topZ += 1;
        const dir = gsap.getProperty(f, 'x') < 0 ? 1 : -1;
        const dx = 38 * dir;
        const tone = f.dataset.bgTone;
        tone && tone !== BASE ? tint(tone, 0.95) : measureTone(f).then(() => tint(f.dataset.bgTone || BASE, 0.95));
        const r = f.getBoundingClientRect();
        const cx = r.left + r.width / 2;
        const cy = r.top + r.height / 2;
        items.forEach((o) => {
          if (o === f) return;
          const or = o.getBoundingClientRect();
          if (r.right < or.left || r.left > or.right || r.bottom < or.top || r.top > or.bottom) return;
          const oi = o.querySelector('.gallery-card-inner');
          if (!oi) return;
          const sx = or.left + or.width / 2 >= cx ? 1 : -1;
          const sy = or.top + or.height / 2 >= cy ? 1 : -1;
          gsap.killTweensOf(oi);
          gsap
            .timeline({ defaults: { overwrite: 'auto' } })
            .to(oi, { x: sx * gsap.utils.random(18, 34), y: sy * gsap.utils.random(12, 24), rotation: sx * gsap.utils.random(1.4, 2.8), scale: 0.992, duration: 0.34, ease: 'power3.out' })
            .to(oi, { x: 0, y: 0, rotation: 0, scale: 1, duration: 0.52, ease: 'power3.out' });
        });
        gsap
          .timeline({
            defaults: { overwrite: 'auto' },
            onComplete: () => {
              resetInner(f);
              busy = false;
            },
          })
          .to(inner, { x: dx, y: -30, rotation: 4.5 * dir, scale: 1.035, opacity: 0.18, duration: 0.34, ease: 'power3.out' })
          .set(f, { zIndex: topZ })
          .set(inner, { x: 0.42 * dx, y: -12.6, rotation: 1.6 * dir, scale: 1.02 })
          .to(inner, { x: 0, y: 0, rotation: 0, scale: 1, opacity: 1, duration: 0.56, ease: 'power3.out' });
      });
    });
    build();
    window.addEventListener('resize', () => {
      clearTimeout(timer);
      timer = setTimeout(build, 180);
    });
    window.addEventListener('trionn:about-hero-loaded', () => tl?.scrollTrigger?.refresh());
  });
}
