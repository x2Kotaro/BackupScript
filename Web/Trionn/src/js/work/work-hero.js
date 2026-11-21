// /work hero: floating project thumbnails drift around, then converge into the "T" logo while the
// header is pinned (+100%). The three logo strokes fly in, then fill stripe-by-stripe with scroll.
// When the pin finishes the page lines (work-lines.js) take over.
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';

gsap.registerPlugin(ScrollTrigger);

const IMAGES = [
  'loftloom/loftloom', 'pulse-studio/pulse-studio', 'myworker/myworker', 'dfz/dfz', 'domus/domus', 'revnet/revnet',
  'finora/finora', 'crowd-mouth/crowd-mouth', 'technis/technis', 'enterra/enterra', '8octa/8octa', 'onedot/onedot',
  'imusic/imusic', 'techno/techno', 'z1-flux-solar/z1-flux-solar', 'novaglam/novaglam', 'reyden/reyden', 'shore/shore',
  'stuffosome/stuffosome', 'first-ground/first-ground', 'reelix/reelix',
].map((p) => `/images/projects/${p}.jpg`);

const POS = { left: { ml: '4%', mr: 'auto' }, right: { ml: 'auto', mr: '4%' }, center: { ml: 'auto', mr: 'auto' } };
const SIZE = { small: '29%', medium: '36%', large: '41%', xlarge: '46%' };

const clamp01 = (v) => Math.max(0, Math.min(1, v));
const easeOut3 = (v) => 1 - Math.pow(1 - v, 3);
const easeInOut2 = (v) => (v < 0.5 ? 2 * v * v : 1 - Math.pow(-2 * v + 2, 2) / 2);

export function layoutProjectCards() {
  document.querySelectorAll('.project-card').forEach((card) => {
    card.removeAttribute('style');
    const p = POS[card.dataset.pos || 'left'] || POS.left;
    card.style.marginLeft = p.ml;
    card.style.marginRight = p.mr;
    card.style.width = SIZE[card.dataset.size || 'medium'] || SIZE.medium;
    const img = card.querySelector('.card-thumb img');
    if (img) img.style.aspectRatio = '812/568';
  });
}

// Wavy stripe path across the 578×586 logo viewBox (horizontal or vertical).
function wavePath(pos, seed, vertical) {
  const freq = 1.2 + ((0.37 * seed) % 0.8);
  const amp = 8 + ((0.61 * seed) % 14);
  const phase = (1.7 * seed) % (2 * Math.PI);
  const len = vertical ? 606 : 598;
  const span = vertical ? 586 : 578;
  let d = vertical ? `M ${pos.toFixed(1)} -10` : `M -10 ${pos.toFixed(1)}`;
  for (let i = 1; i <= 60; i++) {
    const s = (i / 60) * len - 10;
    const w = amp * Math.sin((s / span) * freq * Math.PI + phase);
    d += vertical ? ` L ${(pos + w).toFixed(1)} ${s.toFixed(1)}` : ` L ${s.toFixed(1)} ${(pos + w).toFixed(1)}`;
  }
  return d;
}

function stripes(mode) {
  const DELAY = 0.030370370370370374;
  return Array.from({ length: 28 }, (_, i) => {
    const seed = 3.14159 * i + 1.618;
    if (mode === 'top-down') {
      const y = (i + 0.5) * 20.928571428571427;
      return { path: wavePath(y, seed, false), delay: DELAY * i, fillX: -10, fillY: y - 10.464285714285714, fillW: 600, fillH: 21.928571428571427, axis: 'h' };
    }
    if (mode === 'bottom-up') {
      const y = 586 - (i + 0.5) * 20.928571428571427;
      return { path: wavePath(y, seed, false), delay: DELAY * i, fillX: -10, fillY: y, fillW: 600, fillH: 21.928571428571427, axis: 'h' };
    }
    const x = (i + 0.5) * 20.642857142857142;
    return { path: wavePath(x, seed, true), delay: DELAY * i, fillX: x - 10.321428571428571, fillY: -10, fillW: 21.642857142857142, fillH: 610, axis: 'v' };
  });
}

function drawStripes(lightning, particles, list, p) {
  if (!lightning || !particles) return;
  if (p <= 0) {
    lightning.innerHTML = '';
    particles.innerHTML = '';
    return;
  }
  let strokes = '';
  let fills = '';
  list.forEach((s) => {
    const draw = clamp01((p - s.delay) / 0.18);
    if (draw <= 0) return;
    const fill = easeInOut2(clamp01((p - s.delay) / 0.252));
    if (fill > 0)
      fills +=
        s.axis === 'h'
          ? `<rect x="${s.fillX}" y="${s.fillY.toFixed(1)}" width="${s.fillW}" height="${(s.fillH * fill).toFixed(1)}" fill="#D0D0D0"/>`
          : `<rect x="${s.fillX.toFixed(1)}" y="-10" width="${(s.fillW * fill).toFixed(1)}" height="610" fill="#D0D0D0"/>`;
    const fade = Math.max(0, 1 - easeInOut2(clamp01((p - s.delay) / 0.396)));
    if (fade > 0.01)
      strokes += `<path d="${s.path}" fill="none" stroke="#303640" stroke-width="1.5" stroke-opacity="0.7" stroke-linecap="round" pathLength="1" stroke-dasharray="1" stroke-dashoffset="${(1 - easeInOut2(draw)).toFixed(4)}" opacity="${fade.toFixed(3)}"/>`;
  });
  particles.innerHTML = fills;
  lightning.innerHTML = strokes;
}

export function initWorkHero({ onDone, onUndone } = {}) {
  const header = document.querySelector('#page-header');
  const pinEl = document.querySelector('#page-header-pin');
  if (!header || !pinEl) return;
  const $ = (s) => document.querySelector(s);
  const T = {
    t1: $('#t1'), t2: $('#t2'), t3: $('#t3'),
    pg1: $('#particles1'), pg2: $('#particles2'), pg3: $('#particles3'),
    lg1: $('#lightning1'), lg2: $('#lightning2'), lg3: $('#lightning3'),
  };
  const logoCircle = $('#logo-circle');
  const headerDot = $('#header-dot');
  const tilt = (window._mouseTilt = { mx: innerWidth / 2, my: innerHeight / 2 });
  document.addEventListener('mousemove', (e) => {
    tilt.mx = e.clientX;
    tilt.my = e.clientY;
  });

  let R = 220;
  const radius = () => {
    R = Math.floor(0.26 * innerWidth);
    const h = 0.36 * innerHeight;
    if (0.49757104789172696 * R > h) R = Math.floor(h / 0.49757104789172696);
    if (R < 80) R = 80;
  };

  let items = [];
  let cx = 0;
  let cy = 0;
  let cur = 0; // smoothed convergence (0..1600)
  let target = 0;
  let last = 0;
  let conv = 0;
  let holdUntil = 0;
  let prevConv = 0;
  let locked = false;
  let win = 0;
  let offsets = [];
  let tiltX = 0;
  let tiltY = 0;
  let tStart = 0;
  let stripesReady = false;
  let S1 = null;
  let S2 = null;
  let S3 = null;

  const logo = () => {
    if (!T.t1 || !T.t2 || !T.t3) return null;
    if (!stripesReady) {
      [T.lg1, T.lg2, T.lg3].forEach((g) => g && (g.style.display = 'block'));
      [T.t1, T.t2, T.t3].forEach((t) => {
        t.style.opacity = '0';
        t.style.transformOrigin = '50% 50%';
      });
      S1 = stripes('bottom-up');
      S2 = stripes('left-right');
      S3 = stripes('top-down');
      stripesReady = true;
    }
    return T;
  };

  let lastP = -1;
  let introDone = false;
  const flyIn = (now) => {
    if (!logo()) return true;
    const from = tStart || now;
    [
      { el: T.t3, delay: 0, x: -120, y: 0, rot: -60, axis: 'Y', z: 28 },
      { el: T.t1, delay: 200, x: 120, y: 0, rot: 60, axis: 'Y', z: -32 },
      { el: T.t2, delay: 400, x: 0, y: 80, rot: -50, axis: 'X', z: -24 },
    ].forEach((s) => {
      const k = easeOut3(clamp01((now - from - s.delay) / 700));
      const r = 1 - k;
      s.el.style.opacity = k.toFixed(3);
      s.el.style.transform = `translate(${(s.x * r).toFixed(2)}px,${(s.y * r).toFixed(2)}px) rotate${s.axis}(${(s.rot * r).toFixed(2)}deg) rotateZ(${(s.z * r).toFixed(2)}deg) scale(${(1.5 - 0.5 * k).toFixed(4)})`;
    });
    return now - from >= 1100;
  };

  const updateLogo = (p, now) => {
    if (!logo()) return;
    if (!tStart && now) tStart = now;
    if (p <= 0.001) {
      if (lastP > 0.001) [T.pg1, T.pg2, T.pg3, T.lg1, T.lg2, T.lg3].forEach((g) => g && (g.innerHTML = ''));
      if (!introDone) introDone = flyIn(now ?? performance.now());
      lastP = p;
      return;
    }
    introDone = false;
    if (Math.abs(p - lastP) < 5e-4) return;
    lastP = p;
    [T.t1, T.t2, T.t3].forEach((t) => {
      t.style.opacity = '1';
      t.style.transform = 'translate(0,0) scale(1)';
    });
    drawStripes(T.lg1, T.pg1, S1, p);
    drawStripes(T.lg2, T.pg2, S2, p);
    drawStripes(T.lg3, T.pg3, S3, p);
  };

  const respawn = (it) => {
    const w = innerWidth;
    const h = innerHeight;
    it.floatX = Math.random() * (w + it.TW) - it.TW;
    it.floatY = Math.random() * (h + it.TH) - it.TH;
    const speed = 18 + 28 * Math.random();
    const a = Math.random() * Math.PI * 2;
    it.floatVX = Math.cos(a) * speed;
    it.floatVY = Math.sin(a) * speed;
    it.floatScale = 0.35 + 0.65 * Math.random();
    it.floatAlpha = 0;
    it.floatAge = 0;
    it.floatLife = 6 + 6 * Math.random();
  };

  const buildItems = () => {
    radius();
    const els = [...header.querySelectorAll('.ft')];
    const pics = [...IMAGES, ...IMAGES, ...IMAGES, ...IMAGES].slice(0, els.length);
    for (let i = pics.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      [pics[i], pics[j]] = [pics[j], pics[i]];
    }
    items = els.map((el, i) => {
      el.style.cssText = 'position:absolute;width:170px;height:114px;opacity:0;visibility:visible;left:0px;top:0px;transform-origin:center center;border-radius:8px;overflow:hidden;will-change:transform,opacity,left,top;box-shadow:none;';
      const img = el.querySelector('img');
      if (img) {
        img.src = pics[i % pics.length];
        img.style.cssText = 'width:100%;height:100%;object-fit:cover;display:block;';
      }
      const it = { el, TW: 170, TH: 114, R, curRotX: 0, curRotY: 0, _introStart: performance.now() + 70 * i, _introDone: false };
      respawn(it);
      it.floatAge = 0.9 + (i / Math.max(1, els.length)) * 0.15;
      return it;
    });
    win = 1 / (1 + (items.length - 1) * 0.19999999999999996);
    const step = 0.19999999999999996 * win;
    offsets = items.map((_, i) => i * step);
  };

  const measureCenter = () => {
    cx = innerWidth / 2;
    cy = innerHeight / 2;
    const r = header.getBoundingClientRect();
    cx -= r.left;
    cy -= r.top;
  };

  const intro = (it, now) => {
    if (it._introDone) return { alpha: 1, scale: 1, y: 0 };
    const k = clamp01((now - (it._introStart || 0)) / 760);
    const e = easeOut3(k);
    if (k >= 1) it._introDone = true;
    return { alpha: e, scale: 0.86 + 0.14 * e, y: (1 - e) * 22 };
  };

  let raf = 0;
  const loop = (now) => {
    raf = requestAnimationFrame(loop);
    const dt = Math.min((now - last) / 1000, 0.05);
    last = now;
    cur += (target - cur) * (1 - Math.pow(0.001, dt));
    if (Math.abs(target - cur) < 0.5) cur = target;
    conv = Math.min(1, cur / 1600);
    if (conv < 1e-4) conv = cur = target = 0;
    if (conv > 1e-4) holdUntil = Math.max(holdUntil, now + 1);
    const startConv = conv > 1e-4 && !locked;
    const endConv = conv <= 1e-4 && locked;
    const fade = conv * conv * conv;
    if (headerDot) {
      headerDot.style.visibility = 'visible';
      headerDot.style.transition = '';
      headerDot.style.opacity = fade >= 0.999 ? '0' : '1';
    }
    const nx = (tilt.mx - innerWidth / 2) / (innerWidth / 2);
    const ny = (tilt.my - innerHeight / 2) / (innerHeight / 2);
    tiltX += (-(13 * ny) - tiltX) * 0.07;
    tiltY += (18 * nx - tiltY) * 0.07;
    if (logoCircle) {
      logoCircle.style.opacity = '1';
      logoCircle.style.transform = `perspective(800px) rotateX(${tiltX.toFixed(2)}deg) rotateY(${tiltY.toFixed(2)}deg)`;
    }
    if (headerDot) headerDot.style.transform = `translate3d(-50%, -50%, 0) scale(1) perspective(800px) rotateX(${tiltX.toFixed(2)}deg) rotateY(${tiltY.toFixed(2)}deg)`;
    updateLogo(conv, now);

    const hr = header.getBoundingClientRect();
    const orbX = innerWidth / 2 - hr.left;
    const orbY = innerHeight / 2 - hr.top - 0.16 * innerHeight;

    for (const it of items) {
      it.floatX += it.floatVX * dt;
      it.floatY += it.floatVY * dt;
      it.floatAge += dt;
      const w = innerWidth;
      const h = innerHeight;
      const out = it.floatX < -(2 * it.TW) || it.floatX > w + 2 * it.TW || it.floatY < -(2 * it.TH) || it.floatY > h + 2 * it.TH;
      if ((conv <= 0.001 && now >= holdUntil && (it.floatAge >= it.floatLife || out)) || it._respawn) {
        if (!it._respawn) it._respawn = { phase: 'out', start: now, from: typeof it._lastA === 'number' ? it._lastA : 1 };
        const st = it._respawn;
        if (st.phase === 'out') {
          const k = clamp01((now - st.start) / 420);
          it._alphaOverride = st.from * (1 - easeInOut2(k));
          if (k >= 1) {
            it.el.style.opacity = '0';
            it._lastA = 0;
            respawn(it);
            it.floatAge = 0;
            it._respawn = { phase: 'in', start: now };
            it._alphaOverride = 0;
          }
        } else {
          const k = clamp01((now - st.start) / 720);
          it._alphaOverride = easeOut3(k);
          if (k >= 1) {
            delete it._respawn;
            delete it._alphaOverride;
          }
        }
      } else {
        delete it._alphaOverride;
        if (it.floatX < -(2 * it.TW)) it.floatX = w + it.TW;
        else if (it.floatX > w + 2 * it.TW) it.floatX = -it.TW;
        if (it.floatY < -(2 * it.TH)) it.floatY = h + it.TH;
        else if (it.floatY > h + 2 * it.TH) it.floatY = -it.TH;
      }
    }

    const base = items.map((it) => {
      const scale = it.floatScale || 0.7;
      const age = it.floatAge || 0;
      const life = it.floatLife || 8;
      const lifeA = performance.now() < holdUntil ? 1 : age < 0.8 ? age / 0.8 : age > life - 1.2 ? Math.max(0, (life - age) / 1.2) : 1;
      const alpha = typeof it._alphaOverride === 'number' ? clamp01(it._alphaOverride) : lifeA;
      return { x: it.floatX || 0, y: it.floatY || 0, sx: (it.floatX || 0) + it.TW / 2, sy: (it.floatY || 0) + it.TH / 2, depth: scale, scale, alpha };
    });

    if (startConv) {
      items.forEach((it, i) => {
        const b = base[i];
        it._from = { x: b.x, y: b.y, scale: b.scale, alpha: b.alpha, depth: b.depth, lockX: it.floatX, lockY: it.floatY };
      });
      locked = true;
    }
    if (endConv) {
      holdUntil = now + 1400;
      const n = Math.max(1, items.length);
      items.forEach((it, i) => {
        it.floatAge = (i / n) * (it.floatLife || 8) * 0.72;
        delete it._from;
        delete it._respawn;
        delete it._alphaOverride;
      });
      locked = false;
    }

    items.forEach((it, i) => {
      if (it.el.style.visibility === 'hidden') {
        it.el.style.visibility = 'visible';
        it.el.style.transition = '';
      }
      const b = base[i];
      if (conv > 0) {
        const k = easeInOut2(clamp01((conv - offsets[i]) / win));
        const tx = cx - it.TW / 2;
        const ty = cy - it.TH / 2;
        const f = it._from;
        const fx = f ? f.x + (it.floatX - f.lockX) : b.x;
        const fy = f ? f.y + (it.floatY - f.lockY) : b.y;
        const fs = f ? f.scale : b.scale;
        const fa = f ? f.alpha : b.alpha;
        const fd = f ? f.depth : b.depth;
        const x = fx + (tx - fx) * k;
        const y = fy + (ty - fy) * k;
        const rem = 1 - k;
        const ox = (b.sx - orbX) / it.R;
        const oy = (b.sy - orbY) / it.R;
        const mx = (tilt.mx - (x + it.TW / 2)) / (innerWidth / 2);
        const my = (tilt.my - (y + it.TH / 2)) / (innerHeight / 2);
        it.curRotY += (-(32 * ox) * rem * 0.4 + 14 * mx * 0.6 * rem - it.curRotY) * 0.1;
        it.curRotX += (22 * oy * rem * 0.4 + -(10 * my * 0.6) * rem - it.curRotX) * 0.1;
        const sc = fs * (1 - 0.92 * k);
        it.el.style.transform = `translate3d(${x}px,${y}px,0) scale(${Math.max(0.01, sc)}) perspective(600px) rotateY(${it.curRotY.toFixed(3)}deg) rotateX(${it.curRotX.toFixed(3)}deg)`;
        const a = Math.max(0, fa * (k > 0.85 ? 1 - (k - 0.85) / 0.15 : 1));
        if (it._lastA !== a) {
          it.el.style.opacity = String(a);
          it._lastA = a;
        }
        const z = Math.round(20 * fd + 1);
        if (it._lastZ !== z) {
          it.el.style.zIndex = String(z);
          it._lastZ = z;
        }
        return;
      }
      const io = intro(it, now);
      const y = b.y + io.y;
      const sc = b.depth * io.scale;
      const al = clamp01(b.alpha * io.alpha);
      const sp = Math.sqrt((it.floatVX || 0) ** 2 + (it.floatVY || 0) ** 2);
      const vx = sp > 0 ? (-(it.floatVX || 0) / sp) * 8 : 0;
      const vy = sp > 0 ? ((it.floatVY || 0) / sp) * 5 : 0;
      const mx = (tilt.mx - (b.x + it.TW / 2)) / (innerWidth / 2);
      const my = (tilt.my - (y + it.TH / 2)) / (innerHeight / 2);
      it.curRotY += (0.3 * vx + 14 * mx * 0.7 - it.curRotY) * 0.06;
      it.curRotX += (0.3 * vy + -(10 * my * 0.7) - it.curRotX) * 0.06;
      it.el.style.transform = `translate3d(${b.x}px,${y}px,0) scale(${Math.max(0.01, sc)}) perspective(600px) rotateY(${it.curRotY.toFixed(3)}deg) rotateX(${it.curRotX.toFixed(3)}deg)`;
      if (it._lastA !== al) {
        it.el.style.opacity = String(al);
        it._lastA = al;
      }
      const z = Math.round(15 * b.depth + 1);
      if (it._lastZ !== z) {
        it.el.style.zIndex = String(z);
        it._lastZ = z;
      }
    });
    prevConv = conv;
  };

  let started = false;
  const setProgress = (p) => {
    p = clamp01(p);
    target = 1600 * p;
    const was = window._thumbAnimDone;
    if (p >= 0.9995) window._thumbAnimDone = true;
    else if (p <= 0.985) window._thumbAnimDone = false;
    if (window._thumbAnimDone && !was && !started) {
      started = true;
      onDone?.();
    }
    if (!window._thumbAnimDone && was) {
      logoCircle?.classList.remove('lines-started');
      if (logoCircle) logoCircle.style.top = '';
      onUndone?.();
    }
  };

  const start = () => {
    document.body.style.backgroundColor = '#040508';
    logo();
    radius();
    updateLogo(0);
    tStart = performance.now();
    if (logoCircle) {
      logoCircle.style.opacity = '1';
      logoCircle.style.visibility = 'visible';
      logoCircle.style.transform = 'perspective(800px)';
    }
    window._thumbAnimReady = true;
    window._thumbAnimDone = false;
    measureCenter();
    buildItems();
    requestAnimationFrame((t) => {
      last = t;
      raf = requestAnimationFrame(loop);
    });
    let refreshRaf = 0;
    ScrollTrigger.create({
      trigger: pinEl,
      start: 'top top',
      end: '+=100%',
      pin: true,
      pinSpacing: true,
      scrub: true,
      invalidateOnRefresh: true,
      onUpdate: (s) => setProgress(s.progress),
      onRefresh: (s) => {
        cancelAnimationFrame(refreshRaf);
        refreshRaf = requestAnimationFrame(() => setProgress(s.progress));
      },
    }).refresh();
  };
  if (document.readyState === 'complete') start();
  else window.addEventListener('load', start, { once: true });
}
