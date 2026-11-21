// About: awards (pill video expands to fullscreen, cards slide in, stripes) + brand showcase hover card.
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { initMarquee } from '../components/marquee.js';

gsap.registerPlugin(ScrollTrigger);

export function initAwards() {
  const sec = document.querySelector('[data-about-awards]');
  if (!sec) return;
  const pad = sec.querySelector('[data-aw-pad]');
  const clip = sec.querySelector('[data-aw-clip]');
  const top = sec.querySelector('[data-aw-top]');
  const mqWrap = sec.querySelector('[data-aw-marquee-wrap]');
  const trackWrap = sec.querySelector('[data-aw-track-wrap]');
  const track = sec.querySelector('[data-aw-track]');
  const tag = sec.querySelector('[data-aw-tag]');
  const cta = sec.querySelector('[data-aw-cta]');
  const stripes = [...sec.querySelectorAll('[data-aw-stripe]')];
  const video = sec.querySelector('[data-aw-video]');
  initMarquee(sec.querySelector('[data-marquee]'), { gap: 0, speed: 0.8 });
  const rem = () => parseFloat(getComputedStyle(document.documentElement).fontSize);
  const dist = track.scrollWidth - innerWidth + 40;
  gsap.set(stripes, { scaleY: 0, transformOrigin: 'bottom' });
  gsap.set(track, { xPercent: 100 });
  const tl = gsap.timeline({
    defaults: { ease: 'none' },
    scrollTrigger: { trigger: sec, start: 'top top', end: () => (innerWidth < 1024 ? '+=400%' : '+=600%'), scrub: innerWidth < 768 ? 1 : 0.6, pin: true, anticipatePin: 1, pinSpacing: true },
  });
  tl.addLabel('start_animation')
    .fromTo(
      clip,
      {
        width: () => Math.min(33.25 * rem(), innerWidth - (innerWidth < 1024 ? 5 * rem() : 3 * rem())),
        height: () => (innerWidth < 1024 ? 34 * rem() : 43.75 * rem()),
        y: () => (innerWidth >= 1024 ? 0 : 1.5625 * rem()),
        borderRadius: 999,
      },
      { width: '100vw', height: '100dvh', y: 0, borderRadius: 0, duration: 0.15 },
    )
    .to(pad, { paddingLeft: 0, paddingRight: 0, duration: 0.15 }, '<')
    .addLabel('reveal_clip_path')
    .to(top, { y: 0, duration: 0.15 }, 'reveal_clip_path')
    .to(mqWrap, { y: -innerHeight, duration: 0.15 }, '<')
    .to(track, { xPercent: 0, x: () => -dist, ease: 'none', duration: 0.8 }, innerWidth < 768 ? 'reveal_clip_path-=0.35' : 'reveal_clip_path-=0.25')
    .fromTo(tag, { autoAlpha: 0 }, { autoAlpha: 1, duration: 0.05 }, '<50%')
    .fromTo(cta, { autoAlpha: 0 }, { autoAlpha: 1, duration: 0.05 }, '<50%');
  const brand = document.querySelector('.brand-showcase');
  if (brand) gsap.set(brand, { marginTop: '-120dvh' });
  tl.addLabel('stripes_start');
  const k = innerWidth < 768 ? 0.8 : 0.4;
  for (let i = 0; i < 5; i++) {
    const s = ((0.3 * (4 - i)) / 4) * k;
    tl.to(stripes[i], { scaleY: 1, duration: 0.3 * k, ease: 'none' }, `stripes_start+=${s}`);
  }
  tl.to({}, { duration: 0.1 });
  const refresh = () => tl.scrollTrigger?.refresh();
  window.addEventListener('trionn:about-hero-loaded', refresh);
  requestAnimationFrame(refresh);
  let raf = 0;
  const ro = new ResizeObserver(() => {
    if (tl.scrollTrigger && tl.scrollTrigger.progress > 0) return ro.disconnect();
    cancelAnimationFrame(raf);
    raf = requestAnimationFrame(refresh);
  });
  ro.observe(document.body);
  video?.play()?.catch?.(() => {});
  // cards with several award images cross-fade them
  sec.querySelectorAll('[data-award-card]').forEach((card) => {
    const imgs = card.querySelectorAll('.awards-image-wrapper img');
    if (imgs.length <= 1) return;
    gsap.set(imgs, { opacity: 0 });
    gsap.set(imgs[0], { opacity: 1 });
    const t = gsap.timeline({ repeat: -1 });
    imgs.forEach((im, i) => t.to(im, { opacity: 0, duration: 1.2, ease: 'power1.inOut' }, '+=2').to(imgs[(i + 1) % imgs.length], { opacity: 1, duration: 1.2, ease: 'power1.inOut' }, '<'));
  });
}

const hideLayer = (l) => {
  gsap.killTweensOf(l);
  gsap.set(l, { visibility: 'hidden', opacity: 0, x: 0, y: 0, scale: 1, rotate: 0, zIndex: 'auto' });
};

export function initBrandShowcase() {
  const sec = document.querySelector('[data-brand-showcase]');
  if (!sec) return;
  const list = sec.querySelector('[data-brand-list]');
  const card = sec.querySelector('[data-brand-card]');
  const names = [...sec.querySelectorAll('[data-brand-name]')];
  const layers = () => card.querySelectorAll('.brand-image-layer');
  let active = 0;
  let shown = null;
  let busy = false;
  let queued = null;
  let swapTL = null;
  let moveTL = null;
  let inside = false;
  let hovered = false;
  const pointer = { x: -1, y: -1 };
  const setZ = () => names.forEach((n, i) => (n.classList.toggle('z-30', inside && i === active), n.classList.toggle('z-10', !(inside && i === active))));

  const flushQueue = (done) => {
    const q = queued;
    queued = null;
    if (q !== null && q !== done) swap(q);
  };
  function swap(idx) {
    if (innerWidth < 1024) return;
    if (idx === active && shown === idx) {
      queued = null;
      return;
    }
    if (busy) {
      queued = idx;
      return;
    }
    const L = layers();
    const prev = active;
    const a = L[prev];
    const b = L[idx];
    if (!a || !b) return;
    active = idx;
    setZ();
    busy = true;
    L.forEach((l, i) => i !== prev && i !== idx && hideLayer(l));
    gsap.set(a, { visibility: 'visible', opacity: 1, zIndex: 1 });
    gsap.set(b, { visibility: 'visible', opacity: 0, zIndex: 2 });
    const oa = names[prev]?.querySelector('.text-fill-overlay');
    const ob = names[idx]?.querySelector('.text-fill-overlay');
    swapTL?.kill();
    swapTL = gsap.timeline({
      onComplete: () => {
        swapTL = null;
        busy = false;
        L.forEach((l, i) => (i === idx ? gsap.set(l, { visibility: 'visible', opacity: 1, zIndex: 1 }) : hideLayer(l)));
        shown = idx;
        flushQueue(idx);
      },
    });
    if (oa) swapTL.to(oa, { clipPath: 'inset(0 100% 0 0)', duration: 0.1, ease: 'power2.out' }, 0);
    if (ob) {
      gsap.set(ob, { clipPath: 'inset(0 100% 0 0)' });
      swapTL.to(ob, { clipPath: 'inset(0 0% 0 0)', duration: 0.1, ease: 'power2.out' }, 0.08);
    }
    swapTL.to(a, { opacity: 0, duration: 0.36, ease: 'power2.out' }, 0).to(b, { opacity: 1, duration: 0.42, ease: 'power2.out' }, 0.04);
    if (hovered && inside) moveTo(names[idx]);
  }
  const reset = () => {
    if (innerWidth < 1024) return;
    swapTL?.kill();
    swapTL = null;
    busy = false;
    queued = null;
    shown = null;
    names.forEach((n) => {
      const o = n.querySelector('.text-fill-overlay');
      if (o) {
        gsap.killTweensOf(o);
        gsap.set(o, { clipPath: 'inset(0 100% 0 0)' });
      }
    });
    layers().forEach((l, i) => (i === active ? (gsap.killTweensOf(l), gsap.set(l, { visibility: 'visible', opacity: 1, zIndex: 1 })) : hideLayer(l)));
  };
  function moveTo(el) {
    const lr = list.getBoundingClientRect();
    const r = el.getBoundingClientRect();
    const x = r.left - lr.left + r.width / 2 - 112.5;
    const top = r.top - lr.top;
    const y = top - 140 + 8;
    const off = r.left + r.width / 2 - (lr.left + lr.width / 2);
    const centered = Math.abs(off) < 78.75;
    const tilt = off < 0 ? -16 : 16;
    const rest = centered ? 0 : tilt > 0 ? 5 : -5;
    const visible = Number(gsap.getProperty(card, 'opacity')) > 0.2;
    moveTL?.kill();
    gsap.killTweensOf(card);
    if (visible) {
      moveTL = gsap.timeline().to(card, { x, y, opacity: 1, scale: 1, rotate: rest, duration: 0.58, ease: 'power3.out', overwrite: 'auto' });
      return;
    }
    moveTL = gsap
      .timeline({ defaults: { overwrite: 'auto' } })
      .set(card, { x, y: top - 53.2, opacity: 0, scale: 0.9, rotate: tilt, transformOrigin: '50% 100%' })
      .to(card, { opacity: 1, duration: 0.18, ease: 'power1.out' })
      .to(card, { y, scale: 1, rotate: rest, duration: 0.82, ease: 'power3.out' }, 0.04);
  }
  const hideCard = () => {
    moveTL?.kill();
    gsap.killTweensOf(card);
    reset();
    gsap.to(card, { opacity: 0, y: '+=26', scale: 0.92, rotate: -5, duration: 0.44, ease: 'power2.inOut', overwrite: true });
  };
  gsap.set(card, { opacity: 0, scale: 0.9, rotate: -8, transformOrigin: '50% 100%' });
  reset();
  names.forEach((n, i) =>
    n.addEventListener('mouseenter', () => {
      if (innerWidth < 1024) return;
      hovered = true;
      if (i === active) moveTo(n);
      swap(i);
    }),
  );
  list.addEventListener('pointerenter', () => {
    inside = true;
    setZ();
  });
  list.addEventListener('pointerleave', () => {
    inside = false;
    setZ();
    hideCard();
  });
  window.addEventListener('pointermove', (e) => ((pointer.x = e.clientX), (pointer.y = e.clientY)), { passive: true });
  document.addEventListener(
    'scroll',
    () => {
      if (pointer.x < 0) return;
      const el = document.elementFromPoint(pointer.x, pointer.y);
      if (!(el && list.contains(el)) && inside) {
        inside = false;
        setZ();
        hideCard();
      }
    },
    { capture: true, passive: true },
  );
  new IntersectionObserver(([e]) => {
    if (!e.isIntersecting) {
      inside = false;
      setZ();
      hideCard();
    }
  }).observe(sec);
}
