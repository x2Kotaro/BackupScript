// Home "Selected work" horizontal track + "Our services" stone sequence (one pinned section).
// Timeline (desktop, % of viewport pinned): 200 work scroll | 150 services slide in | 800 stone sequence | 200 stripes.
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { DrawSVGPlugin } from 'gsap/DrawSVGPlugin';
import { getCanvasManager } from '../lib/canvas-manager.js';
import { on, soundEnabled, whenReady } from '../core/state.js';

gsap.registerPlugin(ScrollTrigger, DrawSVGPlugin);

const SEQ = (m) => (m ? 600 : 800);
const SLIDE = (m) => (m ? 60 : 150);
const isMobile = () => innerWidth < 768;
const TOTAL = (m) => 200 + SLIDE(m) + SEQ(m) + 200;
const FRAMES = 371;
const rand = (a, b) => a + Math.random() * (b - a);
const randInt = (a, b) => Math.floor(rand(a, b + 1));

// Each work panel fades title/sub/button in once it nears the viewport.
function panelTimeline(panel) {
  const t = panel.querySelector('[data-wp-title]');
  const s = panel.querySelector('[data-wp-sub]');
  const b = panel.querySelector('[data-wp-btn]');
  gsap.set([t, s, b], { autoAlpha: 0 });
  return gsap
    .timeline({ paused: true, defaults: { ease: 'power3.out' } })
    .to(t, { autoAlpha: 1, ease: 'sine', duration: 0.7 }, '<35%')
    .to(s, { autoAlpha: 1, ease: 'sine', duration: 0.6 }, '<')
    .to(b, { autoAlpha: 1, duration: 0.4 }, '<50%');
}

function initWorkTrack(root) {
  const track = root.querySelector('[data-work-track]');
  const last = root.querySelector('[data-work-last]');
  const line = root.querySelector('[data-end-line]');
  const plus = root.querySelector('[data-end-plus]');
  const panels = [...root.querySelectorAll('[data-work-panel]')].map(panelTimeline);
  gsap.set(line, { scaleY: 0, transformOrigin: 'center center' });
  gsap.set(plus, { rotation: 0, xPercent: -50, yPercent: -50, autoAlpha: 0 });
  let hidden = true;
  const rot = gsap.quickTo(plus, 'rotation', { duration: 0.1, ease: 'none' });
  const update = () => {
    const w = innerWidth;
    const h = innerHeight;
    if (w < 768) {
      const r = track.getBoundingClientRect();
      const span = Math.max(0, r.height - h);
      const p = gsap.utils.clamp(0, 1, span > 0 ? -r.top / span : 0);
      rot(360 * p);
      gsap.set(line, { scaleY: p, transformOrigin: 'center center' });
      const hid = p >= 0.99;
      if (hid !== hidden) {
        hidden = hid;
        gsap.to(plus, { autoAlpha: +!hid, duration: 0.3, ease: 'power2.out' });
      }
    } else {
      const r = last.getBoundingClientRect();
      const p = r.right <= w ? gsap.utils.clamp(0, 1, (w - r.right) / w) : 0;
      rot(360 * p);
      gsap.set(line, { scaleY: p, transformOrigin: 'center center' });
      const hid = p <= 0.01 || r.right < 0;
      if (hid !== hidden) {
        hidden = hid;
        gsap.to(plus, { autoAlpha: +!hid, duration: 0.15, ease: 'power2.out' });
      }
    }
  };
  ScrollTrigger.create({ onUpdate: update });
  const loop = () => {
    update();
    requestAnimationFrame(loop);
  };
  requestAnimationFrame(loop);
  return { track, playPanel: (i) => panels[i]?.play() };
}

function initServices(stage, progressRef) {
  const img = stage.querySelector('[data-svc-stone]');
  const vidD = stage.querySelector('[data-svc-video-d]');
  const vidM = stage.querySelector('[data-svc-video-m]');
  const audio = stage.querySelector('[data-svc-audio]');
  const white = stage.querySelector('[data-svc-white]');
  const copy = stage.querySelector('[data-svc-copy]');
  const linesBox = stage.querySelector('[data-svc-lines]');
  const tagA = stage.querySelector('[data-svc-tag-a]');
  const tagB = stage.querySelector('[data-svc-tag-b]');
  const stripes = [...stage.querySelectorAll('[data-svc-stripe]')];
  const cards = Object.fromEntries([...stage.querySelectorAll('[data-svc-card]')].map((c) => [c.dataset.svcCard, c]));
  audio.addEventListener('timeupdate', () => audio.currentTime >= 14 && (audio.currentTime = 0));
  let soundOn = soundEnabled();
  on('trionn-sound:change', ({ detail }) => (soundOn = detail.enabled));

  const S = { imgs: Array(FRAMES), loaded: 0, preloading: false, videoIdx: 0, scrollT: 0, cardsT: 0, particles: [], prevInZone: false, particleContainer: null, gsapTL: null, cardsTL: null, svgFired: new Set(), pairCenterTimes: [] };
  const stripeTL = { tl: null };

  // Measure each visible glyph of "A.I. DESIGN DEVELOPMENT BRANDING" so it can be exploded.
  const measureGlyphs = () => {
    const out = [];
    linesBox.querySelectorAll('[data-line]').forEach((el) => {
      const cs = getComputedStyle(el);
      const node = el.firstChild;
      if (!node || node.nodeType !== Node.TEXT_NODE) return;
      const raw = node.textContent || '';
      const tt = cs.textTransform;
      const shown = tt === 'uppercase' ? raw.toUpperCase() : tt === 'lowercase' ? raw.toLowerCase() : tt === 'capitalize' ? raw.replace(/\S+/g, (w) => w[0].toUpperCase() + w.slice(1).toLowerCase()) : raw;
      if (shown.length !== raw.length) return;
      const range = document.createRange();
      for (let i = 0; i < raw.length; i++) {
        range.setStart(node, i);
        range.setEnd(node, i + 1);
        const r = range.getBoundingClientRect();
        if (r.width !== 0 || r.height !== 0)
          out.push({ ch: shown[i], x: r.left + r.width / 2, y: r.top + r.height / 2, fontSize: parseFloat(cs.fontSize), fontFamily: cs.fontFamily, fontWeight: cs.fontWeight, fontStyle: cs.fontStyle, color: cs.color });
      }
    });
    return out;
  };

  const buildParticles = () => {
    if (S.gsapTL) S.gsapTL.kill();
    S.particleContainer?.remove();
    S.particles = [];
    const box = document.createElement('div');
    box.style.cssText = 'position:fixed;inset:0;pointer-events:none;z-index:999;overflow:visible;isolation:isolate;mix-blend-mode:difference;';
    document.body.appendChild(box);
    S.particleContainer = box;
    const glyphs = measureGlyphs();
    const far = Math.max(innerWidth, innerHeight);
    const W = innerWidth;
    const H = innerHeight;
    const heroes = new Set();
    const want = randInt(2, 3);
    while (heroes.size < Math.min(want, glyphs.length)) heroes.add(randInt(0, glyphs.length - 1));
    glyphs.forEach((g, i) => {
      const hero = heroes.has(i);
      const el = document.createElement('span');
      el.textContent = g.ch;
      el.style.cssText = `position:absolute;top:0;left:0;font-family:${g.fontFamily};font-style:${g.fontStyle};font-weight:${g.fontWeight};font-size:${g.fontSize}px;color:${g.color};font-synthesis:none;transform-origin:center center;will-change:transform,opacity;white-space:nowrap;line-height:1;-webkit-font-smoothing:antialiased;`;
      box.appendChild(el);
      const r = el.getBoundingClientRect();
      const offX = -(r.width / 2);
      const offY = -(r.height / 2);
      gsap.set(el, { x: g.x + offX, y: g.y + offY, opacity: 1 });
      const ang = rand(-Math.PI, Math.PI);
      S.particles.push({
        el, ox: g.x, oy: g.y, fontSize: g.fontSize, isHero: hero, offX, offY,
        tx: hero ? W / 2 + rand(-0.15 * W, 0.15 * W) : null,
        ty: hero ? H / 2 + rand(-0.15 * H, 0.15 * H) : null,
        heroScale: hero ? rand(6, 10) : 1,
        dirX: Math.cos(ang), dirY: Math.sin(ang) * rand(-1, 0.18),
        speed: hero ? rand(0.05, 0.15) * far : rand(0.4, 0.9) * far,
        rotX: rand(-360, 360), rotY: rand(-360, 360), rotZ: hero ? rand(-15, 15) : rand(-180, 180), fadeOffset: rand(0, 0.3),
      });
    });
    const tl = gsap.timeline({ paused: true });
    tl.to(
      { _p: 0 },
      {
        _p: 1,
        duration: 1,
        ease: 'none',
        onUpdate() {
          const t = this.progress();
          S.particles.forEach((p) => {
            const x = p.isHero ? p.ox + (p.tx - p.ox) * t : p.ox + p.dirX * p.speed * t;
            const y = p.isHero ? p.oy + (p.ty - p.oy) * t : p.oy + p.dirY * p.speed * t;
            const o = p.isHero ? (t < 0.15 ? t / 0.15 : t > 0.7 ? 1 - (t - 0.7) / 0.3 : 1) : t < p.fadeOffset + 0.3 ? 1 : Math.max(0, 1 - (t - p.fadeOffset - 0.3) / 0.35);
            const fs = p.isHero ? p.fontSize * (1 + (p.heroScale - 1) * Math.min(1, t / 0.5)) : p.fontSize;
            gsap.set(p.el, {
              x: x + p.offX,
              y: y + p.offY,
              fontSize: fs,
              rotation: p.rotZ * t,
              scaleX: Math.cos((p.rotY * t * Math.PI) / 180),
              scaleY: p.isHero ? 1 : Math.cos((p.rotX * t * Math.PI) / 180),
              opacity: Math.max(0, o),
            });
          });
        },
      },
    );
    S.gsapTL = tl;
  };
  const destroyParticles = () => {
    S.gsapTL?.kill();
    S.gsapTL = null;
    S.particleContainer?.remove();
    S.particleContainer = null;
    S.particles = [];
  };

  // Service cards fly past the stone in pairs (desktop) or one by one (mobile).
  const buildCards = () => {
    S.cardsTL?.kill();
    const W = innerWidth;
    const H = innerHeight;
    const mob = W < 768;
    const mid = W >= 768 && W < 1512;
    const pad = mob ? 24 : 40;
    let cw;
    let ch;
    if (mob) {
      cw = W - 2 * pad;
      ch = Math.round(0.55 * cw);
    } else {
      cw = mid ? Math.round(0.42 * W) : Math.round(0.28 * W);
      ch = Math.round(0.32 * H);
    }
    const all = Object.values(cards);
    all.forEach((c) => {
      c.style.width = cw + 'px';
      c.style.height = ch + 'px';
    });
    gsap.set(all, { opacity: 0, x: 0, y: 0 });
    const tl = gsap.timeline({ paused: true });
    if (mob) {
      const order = ['card-L0', 'card-R0', 'card-L1', 'card-R1', 'card-L2', 'card-R2'];
      S.svgFired = new Set();
      S.pairCenterTimes = order.map((k, i) => ({ lk: k, rk: '', centerTime: 0.12 * i + 0.09 }));
      order.forEach((k, i) => {
        const el = cards[k];
        if (!el) return;
        const frames = [];
        for (let r = 0; r <= 12; r++) {
          const a = r / 12;
          frames.push({ x: (W - cw) / 2, y: H + a * (-ch - H), opacity: a < 0.15 ? a / 0.15 : a > 0.85 ? 1 - (a - 0.85) / 0.15 : 1 });
        }
        tl.to(el, { keyframes: frames, duration: 0.3, ease: 'none' }, 0.12 * i);
        const paths = [...el.querySelectorAll('.svg-path')];
        if (paths.length) gsap.set(paths, { drawSVG: '0%' });
      });
    } else {
      const pairs = [
        ['card-L0', 'card-R0'],
        ['card-L1', 'card-R1'],
        ['card-L2', 'card-R2'],
      ];
      S.svgFired = new Set();
      S.pairCenterTimes = pairs.map(([l, r], i) => ({ lk: l, rk: r, centerTime: 0.2 * i + 0.135 }));
      pairs.forEach(([lk, rk], i) => {
        const at = 0.2 * i;
        const le = cards[lk];
        const re = cards[rk];
        if (!le || !re) return;
        const lf = [];
        const rf = [];
        for (let r = 0; r <= 12; r++) {
          const a = r / 12;
          const lx0 = -(0.7 * cw);
          const ly = H + a * (-ch - H);
          const k = a <= 0.5 ? Math.sin(a * Math.PI) : 1;
          const lx = lx0 + k * ((mid ? pad : 0.1 * W) - lx0);
          const rx0 = W - 0.3 * cw;
          const ry = -ch + a * (H + ch);
          const rx = rx0 + k * ((mid ? W - pad - cw : 0.9 * W - cw) - rx0);
          const op = a < 0.15 ? a / 0.15 : a > 0.85 ? 1 - (a - 0.85) / 0.15 : 1;
          lf.push({ x: lx, y: ly, opacity: op });
          rf.push({ x: rx, y: ry, opacity: op });
        }
        tl.to(le, { keyframes: lf, duration: 0.45, ease: 'none' }, at);
        tl.to(re, { keyframes: rf, duration: 0.45, ease: 'none' }, at);
        [le, re].forEach((c) => {
          const paths = [...c.querySelectorAll('.svg-path')];
          if (paths.length) gsap.set(paths, { drawSVG: '0%' });
        });
      });
    }
    S.cardsTL = tl;
  };

  const updateCards = (t) => {
    if (!S.cardsTL) buildCards();
    const all = Object.values(cards);
    if (t < 0.56) return void gsap.set(all, { opacity: 0, x: 0, y: 0 });
    S.cardsTL?.progress(Math.min(1, (t - 0.56) / 0.44));
    const time = S.cardsTL?.time() ?? 0;
    S.pairCenterTimes.forEach(({ lk, rk, centerTime }) => {
      if (S.svgFired.has(lk) || time < centerTime) return;
      S.svgFired.add(lk);
      [cards[lk], cards[rk]].forEach((c) => {
        if (!c) return;
        const paths = [...c.querySelectorAll('.svg-path')];
        if (paths.length) gsap.fromTo(paths, { drawSVG: '0%' }, { drawSVG: '100%', duration: 1.5, ease: 'none', stagger: 0.04 });
      });
    });
  };

  const showFrame = (idx) => {
    const im = S.imgs[Math.round(idx)];
    if (im && im.complete && img.src !== im.src) img.src = im.src;
  };
  const sizeStone = () => {
    let w;
    let h;
    const vh = Math.round(window.visualViewport?.height ?? innerHeight);
    if (matchMedia('(max-width: 677px)').matches || matchMedia('(max-width: 767px)').matches) {
      w = 999;
      h = 594;
    } else if (matchMedia('(min-width: 768px) and (max-width: 1023px)').matches) {
      h = Math.round(0.75 * vh);
      w = Math.round((16 / 9) * h);
    } else {
      h = vh;
      w = Math.round((16 / 9) * h);
    }
    img.style.width = w + 'px';
    img.style.height = h + 'px';
    S.cardsTL = null;
    showFrame(S.videoIdx);
  };
  const showLines = (v) => {
    linesBox.style.transition = 'none';
    linesBox.style.opacity = v ? '1' : '0';
  };
  const preload = () => {
    if (S.preloading || S.loaded > 0) return;
    S.preloading = true;
    const idle = typeof requestIdleCallback !== 'undefined' ? requestIdleCallback : (f) => setTimeout(f, 0);
    const batch = (from) => {
      const to = Math.min(from + 20, FRAMES);
      let done = 0;
      const n = to - from;
      const tick = () => {
        done++;
        S.loaded++;
        if (S.loaded === FRAMES) showFrame(0);
        if (done === n && to < FRAMES) idle(() => batch(to));
      };
      for (let i = from; i < to; i++) {
        const im = new Image();
        im.decoding = 'async';
        im.src = `/images/stone/frame_${String(i + 1).padStart(4, '0')}.webp`;
        im.decode().then(tick, tick);
        S.imgs[i] = im;
      }
    };
    batch(0);
  };

  whenReady(() => {
    sizeStone();
    (typeof requestIdleCallback !== 'undefined' ? requestIdleCallback : (f) => setTimeout(f, 200))(preload);
    buildCards();
    gsap.set(Object.values(cards), { opacity: 0, x: 0, y: 0 });
    window.addEventListener('resize', sizeStone);
    const cm = getCanvasManager();
    const id = cm.register(() => {
      if (!S.loaded) return;
      const R = progressRef.current;
      const m = isMobile();
      const total = TOTAL(m);
      const a = (200 + SLIDE(m)) / total;
      const b = (200 + SLIDE(m) + SEQ(m)) / total;
      S.scrollT = R < a ? 0 : R > b ? 1 : (R - a) / (b - a);
      // closing white stripes (and testimonials overlap)
      const sp = Math.max(0, Math.min(1, (R - b) / (1 - b)));
      if (stripes.length) {
        if (!stripeTL.tl) {
          const tl = gsap.timeline({ paused: true, defaults: { ease: 'none' } });
          tl.addLabel('stripes_start');
          const n = stripes.length;
          for (let i = 0; i < n; i++) {
            const s = (0.3 * (n - 1 - i)) / (n - 1 || 1);
            tl.to(stripes[i], { scaleY: 1, duration: 0.3, ease: 'none' }, `stripes_start+=${s}`);
          }
          const testi = document.getElementById('testimonials');
          if (testi) tl.to(testi, { yPercent: 0, ease: 'none' }, innerWidth <= 768 ? 'stripes_start-=0.16' : 'stripes_start-=0.4');
          tl.to({}, { duration: 0.1 });
          stripeTL.tl = tl;
        }
        stripeTL.tl.progress(sp);
      }
      const t = S.scrollT;
      white.style.opacity = String(t <= 0 ? 1 : t >= 0.12 ? 0 : 1 - t / 0.12);
      S.cardsT += (t - S.cardsT) * 0.08;
      copy.style.mixBlendMode = 'difference';
      const e = gsap.utils.clamp(0, 1, (t - 0.01) / 0.12);
      const col = gsap.utils.interpolate('rgba(216,216,216,1)', 'rgba(255,255,255,1)', e);
      copy.querySelectorAll('[data-services-copy], [data-services-copy] *').forEach((n) => n.style.setProperty('color', col, 'important'));
      tagA.style.opacity = String(gsap.utils.clamp(0, 1, 1 - (e - 0.3) / 0.2));
      tagB.style.opacity = String(gsap.utils.clamp(0, 1, (e - 0.5) / 0.2));
      const ca = tagA.querySelectorAll('.chars');
      const cb = tagB.querySelectorAll('.chars');
      ca.forEach((c, i) => {
        const k = gsap.utils.clamp(0, 1, (e - (i / ca.length) * 0.3) / 0.2);
        c.style.opacity = String(1 - k);
        c.style.filter = `blur(${12 * k}px)`;
      });
      cb.forEach((c, i) => {
        const k = gsap.utils.clamp(0, 1, (e - (0.5 + (i / cb.length) * 0.3)) / 0.2);
        c.style.opacity = String(k);
        c.style.filter = `blur(${(1 - k) * 12}px)`;
      });
      img.style.opacity = String(gsap.utils.clamp(0, 1, t / 0.08));
      const vOn = innerWidth >= 768 ? vidD : vidM;
      const vOff = innerWidth >= 768 ? vidM : vidD;
      vOn.style.opacity = String(0.5 * gsap.utils.clamp(0, 1, (t - 0.04) / 0.08));
      if (t >= 0.04 && vOn.paused && !vOn.dataset.playPending) {
        vOn.dataset.playPending = '1';
        vOn.play().then(() => delete vOn.dataset.playPending).catch(() => {});
      } else if (t < 0.04) {
        delete vOn.dataset.playPending;
        if (!vOn.paused) vOn.pause();
      }
      vOff.style.opacity = '0';
      if (!vOff.paused) vOff.pause();
      const play = soundOn && t >= 0.04 && R < 0.95;
      if (play && audio.paused) audio.play().catch(() => {});
      else if (!play && !audio.paused) audio.pause();
      if (play) audio.volume = gsap.utils.clamp(0, 1, (t - 0.04) / 0.16) * (1 - gsap.utils.clamp(0, 1, (R - 0.85) / 0.1));

      S.videoIdx += (370 * t - S.videoIdx) * 0.12;
      const inZone = t >= 0.35 && t <= 0.53;
      const past = t > 0.53;
      const zp = inZone ? (t - 0.35) / 0.18000000000000005 : 0;
      if (inZone && !S.prevInZone) buildParticles();
      if (!inZone && S.prevInZone) destroyParticles();
      S.prevInZone = inZone;
      showFrame(S.videoIdx);
      if (inZone && S.gsapTL) {
        S.gsapTL.progress(zp);
        showLines(false);
      } else showLines(!past);
      updateCards(S.cardsT);
    }, false);
    new IntersectionObserver(
      ([e]) => {
        cm.setActive(id, e.isIntersecting);
        if (e.isIntersecting) preload();
        else [vidD, vidM, audio].forEach((m) => !m.paused && m.pause());
      },
      { threshold: 0, rootMargin: '128px 0px' },
    ).observe(stage);
  });
}

export function initWorkServices() {
  const root = document.getElementById('work-section');
  if (!root) return;
  const workWrap = root.querySelector('[data-work-wrap]');
  const svcWrap = root.querySelector('[data-services-wrap]');
  const progress = { current: 0 };
  // testimonials slide up under the closing stripes (set up-front so trigger positions include it)
  const testi = document.getElementById('testimonials');
  if (testi) gsap.set(testi, { marginTop: '-100dvh', willChange: 'transform', force3D: true });
  const work = initWorkTrack(root);
  const track = work.track;
  initServices(root.querySelector('[data-svc-stage]'), progress);

  whenReady(() => {
    if (isMobile()) {
      gsap.set([track, workWrap], { clearProps: 'transform' });
      gsap.set(svcWrap, { clearProps: 'transform', autoAlpha: 1 });
      root.querySelectorAll('.js-work-card-inner').forEach((e) => gsap.set(e, { y: 0, opacity: 1 }));
      root.querySelectorAll('.js-card-line').forEach((e) => gsap.set(e, { scaleY: 1 }));
      root.querySelectorAll('.js-card-line-horizontal').forEach((e) => gsap.set(e, { scaleX: 1 }));
      requestAnimationFrame(() => root.querySelectorAll('.js-work-card').forEach((_, i) => work.playPanel(i)));
      const len = 100 + (SEQ(true) + 100);
      const lead = 100 / len;
      const base = (200 + SLIDE(true)) / TOTAL(true);
      gsap.set(svcWrap, { marginTop: '-100vh', zIndex: 1 });
      ScrollTrigger.create({
        trigger: svcWrap,
        start: 'top top',
        end: `+=${len}%`,
        pin: true,
        pinSpacing: true,
        anticipatePin: 1,
        onUpdate: (e) => (progress.current = base + (lead >= 1 ? 0 : Math.max(0, (e.progress - lead) / (1 - lead))) * (1 - base)),
      });
      return;
    }
    const revealed = new Set();
    const panelsPlayed = new Set();
    const st = { p: 0 };
    const render = () => {
      const s = st.p;
      progress.current = s;
      gsap.set(svcWrap, { autoAlpha: +(s >= 0.15) });
      const overX = Math.max(0, track.scrollWidth - workWrap.clientWidth);
      const overY = Math.max(0, track.scrollHeight - workWrap.clientHeight);
      const W = innerWidth;
      const H = innerHeight;
      const m = W < 768;
      const k1 = 200 / TOTAL(m);
      const k = s <= 0 ? 0 : s >= k1 ? 1 : s / k1;
      const l = 200 / TOTAL(m);
      const a = (200 + SLIDE(m)) / TOTAL(m);
      const M = s <= l ? 0 : s >= a ? 1 : (s - l) / (a - l);
      let X = 0;
      let Y = 0;
      if (m) {
        Y = k * overY;
        gsap.to(track, { x: 0, y: -Y, duration: 0, ease: 'none', overwrite: true, force3D: true });
        gsap.to(svcWrap, { xPercent: 0, yPercent: 0, duration: 0, ease: 'none', overwrite: true, force3D: true });
        gsap.to(workWrap, { x: 0, y: -H * M, duration: 0, ease: 'none', overwrite: true, force3D: true });
      } else {
        X = k * overX;
        gsap.to(track, { x: -X, y: 0 });
        gsap.to(svcWrap, { xPercent: 0, yPercent: 0 });
        gsap.to(workWrap, { x: -W * M, y: 0 });
      }
      const cardsEls = root.querySelectorAll('.js-work-card');
      const startX = m ? W : 0.5 * W;
      const step = m ? 0.85 * W : 0.5 * W;
      cardsEls.forEach((card, i) => {
        const inner = card.querySelector('.js-work-card-inner');
        const lines = card.querySelectorAll('.js-card-line');
        if (!inner) return;
        const pos = m ? (card.offsetTop + card.offsetHeight / 2 - Y) / H : (startX + i * step + step / 2 - X) / W;
        const y = m ? 0 : pos > 1.2 ? 550 : pos > 0.5 ? 550 * (1 - (1 - Math.pow(1 - (1.2 - pos) / 0.7, 3))) : 0;
        gsap.set(inner, { y, force3D: true });
        if (pos < 1.05 && !panelsPlayed.has(i)) {
          panelsPlayed.add(i);
          work.playPanel(i);
        }
        if (pos < 1 && !revealed.has(i)) {
          revealed.add(i);
          const hz = card.querySelectorAll('.js-card-line-horizontal');
          if (lines.length) gsap.to(lines, { scaleY: 1, duration: 1.2, ease: 'power2.out', delay: 0.1 * i });
          if (hz.length) gsap.to(hz, { scaleX: 1, duration: 1.2, ease: 'power2.out', delay: 0.1 * i });
        }
      });
    };
    root.querySelectorAll('.js-work-card').forEach((card) => {
      const inner = card.querySelector('.js-work-card-inner');
      if (inner) gsap.set(inner, { y: 550, opacity: 1, force3D: true });
    });
    root.querySelectorAll('.js-card-line').forEach((e) => gsap.set(e, { scaleY: 0, transformOrigin: 'top', force3D: true }));
    gsap.set(svcWrap, { xPercent: 0, autoAlpha: 0 });
    const trig = ScrollTrigger.create({
      trigger: root,
      start: 'top top',
      end: `+=${TOTAL(isMobile())}%`,
      pin: true,
      pinSpacing: true,
      anticipatePin: 1,
      onUpdate: (e) => {
        st.p = e.progress;
        render();
      },
    });
    render();
    const refresh = () => trig.refresh();
    requestAnimationFrame(refresh);
    document.readyState === 'complete' ? requestAnimationFrame(refresh) : window.addEventListener('load', () => (refresh(), requestAnimationFrame(refresh)), { once: true });
    let raf = 0;
    new ResizeObserver(() => {
      cancelAnimationFrame(raf);
      raf = requestAnimationFrame(refresh);
    }).observe(document.body);
  });
}
