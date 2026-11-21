// Preloader (first visit in a session) + belt page transition between pages.
// Faithful port of the original frame-driven animations (no GSAP here on purpose).
import { emit, on, state } from './state.js';
import { lockScroll } from './scroll.js';

const ORIGIN = '52% 52%';
const easeOutCubic = (t) => 1 - Math.pow(1 - t, 3);
const easeInOutQuad = (t) => (t < 0.5 ? 2 * t * t : -1 + (4 - 2 * t) * t);
const backOut = (t) => 1 + 2.70158 * Math.pow(t - 1, 3) + 1.70158 * Math.pow(t - 1, 2);
const PLUS_DIR = [1, -1, -1, 1];
const NAV_KEY = 'trionn-nav-label';

class RafGroup {
  ids = new Set();
  aborted = false;
  raf(fn) {
    if (this.aborted) return;
    let id = 0;
    id = requestAnimationFrame((t) => {
      this.ids.delete(id);
      if (!this.aborted) fn(t);
    });
    this.ids.add(id);
  }
  requestVisibleFrame(fn) {
    this.raf((t) => (document.hidden ? this.requestVisibleFrame(fn) : fn(t)));
  }
  abort() {
    this.aborted = true;
    this.ids.forEach((id) => cancelAnimationFrame(id));
    this.ids.clear();
  }
}

const group = new RafGroup();

// Visible-time tween: progress callback 0..1 over `duration` ms (pauses while tab hidden).
function tween(duration, onProgress, onDone) {
  let elapsed = 0;
  let last;
  group.requestVisibleFrame(function step(t) {
    if (last !== undefined) elapsed += t - last;
    last = t;
    const p = Math.min(elapsed / duration, 1);
    onProgress(p);
    p < 1 ? group.requestVisibleFrame(step) : onDone && onDone();
  });
}

// ---- Belt line paths drawn inside each T stroke ------------------------------
function wavePath(pos, seed, axis) {
  const freq = 1.2 + ((0.37 * seed) % 0.8);
  const amp = 8 + ((0.61 * seed) % 14);
  const phase = (1.7 * seed) % (2 * Math.PI);
  let d = axis === 'h' ? `M -10 ${pos.toFixed(1)}` : `M ${pos.toFixed(1)} -10`;
  for (let i = 1; i <= 60; i++) {
    if (axis === 'h') {
      const x = (i / 60) * 598 - 10;
      d += ` L ${x.toFixed(1)} ${(pos + amp * Math.sin((x / 578) * freq * Math.PI + phase)).toFixed(1)}`;
    } else {
      const y = (i / 60) * 606 - 10;
      d += ` L ${(pos + amp * Math.sin((y / 586) * freq * Math.PI + phase)).toFixed(1)} ${y.toFixed(1)}`;
    }
  }
  return d;
}

function buildStrokes(dir) {
  return Array.from({ length: 28 }, (_, r) => {
    const seed = 3.14159 * r + 1.618;
    if (dir === 'top-down') {
      const y = (r + 0.5) * 20.928571428571427;
      return { path: wavePath(y, seed, 'h'), delay: 0.028239 * r, fillX: -10, fillY: y - 10.464285714285714, fillW: 600, fillH: 21.928571428571427, axis: 'h' };
    }
    if (dir === 'bottom-up') {
      const y = 586 - (r + 0.5) * 20.928571428571427;
      return { path: wavePath(y, seed, 'h'), delay: 0.028239 * r, fillX: -10, fillY: y, fillW: 600, fillH: 21.928571428571427, axis: 'h' };
    }
    const x = (r + 0.5) * 20.642857142857142;
    return { path: wavePath(x, seed, 'v'), delay: 0.028239 * r, fillX: x - 10.321428571428571, fillY: -10, fillW: 21.642857142857142, fillH: 610, axis: 'v' };
  });
}

const STROKES = { bottomUp: buildStrokes('bottom-up'), leftRight: buildStrokes('left-right'), topDown: buildStrokes('top-down') };

function drawStrokes(lineG, fillG, strokes, p) {
  if (!lineG || !fillG) return;
  if (p <= 0) {
    lineG.innerHTML = '';
    fillG.innerHTML = '';
    return;
  }
  let lines = '';
  let fills = '';
  strokes.forEach((s) => {
    const t = Math.max(0, Math.min(1, (p - s.delay) / 0.154034));
    if (t <= 0) return;
    const f = easeInOutQuad(Math.min(1, (p - s.delay) / 0.2156476));
    if (f > 0) {
      fills +=
        s.axis === 'h'
          ? `<rect x="${s.fillX}" y="${s.fillY.toFixed(1)}" width="${s.fillW}" height="${(s.fillH * f + 2).toFixed(1)}" fill="#434343"/>`
          : `<rect x="${s.fillX.toFixed(1)}" y="-10" width="${(s.fillW * f + 2).toFixed(1)}" height="610" fill="#434343"/>`;
    }
    const a = Math.max(0, 1 - easeInOutQuad(Math.min(1, (p - s.delay) / 0.33887480000000003)));
    if (a > 0.01) {
      lines += `<path d="${s.path}" fill="none" stroke="#888" stroke-width="1.5" stroke-linecap="round" pathLength="1" stroke-dasharray="1" stroke-dashoffset="${(1 - easeInOutQuad(t)).toFixed(4)}" opacity="${a.toFixed(3)}"/>`;
    }
  });
  fillG.innerHTML = fills;
  lineG.innerHTML = lines;
}

// ---- DOM refs ------------------------------------------------------------------
const $ = (s, r = document) => r.querySelector(s);
const $$ = (s, r = document) => [...r.querySelectorAll(s)];

function refs() {
  const L = $('#pl-loader');
  const T = $('#pl-transition');
  return {
    white: $('.pl-white-overlay'),
    overlay: $('.pl-overlay'),
    belts: $$('.pl-overlay .pl-belt'),
    fly: $$('[data-pl-fly]'),
    center: $('.pl-overlay-center'),
    wrap: $('.pl-overlay-center .pl-overlay-logo-wrap'),
    box: $('.pl-logo-black-box'),
    borderSvg: $('.pl-border-svg'),
    borderRect: $('.pl-border-svg rect'),
    corners: ['tl', 'tr', 'bl', 'br'].map((c) => $(`.pl-overlay-center .pl-logo-corner-plus.${c}`)),
    tpaths: $$('.pl-overlay-center .pl-t-path'), // [T1(h), T2(m), T3(x)]
    label: $('.pl-overlay-center .pl-overlay-page-label'),
    tagWords: $$('.pl-tag-word'),
    tagDots: $$('.pl-tag-dot'),
    counter: $('.pl-overlay-counter'),
    strips: $$('.pl-slot-strip'),
    // transition
    tOverlay: $('.pl-trans-overlay'),
    tBelts: $$('.pl-trans-overlay .pl-belt'),
    tFly: $$('[data-pl-tfly]'),
    tCenter: $('.pl-trans-center'),
    tWrap: $('.pl-trans-center .pl-overlay-logo-wrap'),
    tCorners: ['tl', 'tr', 'bl', 'br'].map((c) => $(`.pl-trans-center .pl-logo-corner-plus.${c}`)),
    tLabel: $('.pl-trans-center .pl-overlay-page-label'),
    L,
    T,
  };
}

let R = null;
const content = () => document.getElementById('page-content');

function setContentVisible(v) {
  state.contentVisible = v;
  const c = content();
  if (!c) return;
  c.style.opacity = v ? '1' : '0';
  c.style.visibility = state.loaderComplete || v ? 'visible' : 'hidden';
  c.style.pointerEvents = v ? 'auto' : 'none';
}

let aboutTimer = 0;
let aboutHandler = null;
function cancelAboutReady() {
  if (aboutHandler) window.removeEventListener('trionn:intro-text-finished', aboutHandler);
  aboutHandler = null;
  clearTimeout(aboutTimer);
  delete document.documentElement.dataset.trionnIntroTextDone;
  delete document.documentElement.dataset.trionnLionStart;
}
// About page waits for its intro text before declaring "ready" (or 4.5 s fallback).
function scheduleAboutReady(kind, timeout = 4500) {
  cancelAboutReady();
  aboutHandler = () => {
    document.documentElement.dataset.trionnReady = 'true';
    emit(kind === 'loader' ? 'trionn-loader:complete' : 'trionn-transition:complete');
    cancelAboutReady();
  };
  window.addEventListener('trionn:intro-text-finished', aboutHandler, { once: true });
  aboutTimer = setTimeout(aboutHandler, timeout);
}

const isAbout = () => location.pathname.replace(/\/$/, '') === '/about';

function markLoaderComplete() {
  state.loaderComplete = true;
  setContentVisible(true);
  state.phase = 'idle';
  lockScroll(false);
  if (R.white) R.white.style.display = 'none';
  if (isAbout()) scheduleAboutReady('loader');
  else {
    document.documentElement.dataset.trionnReady = 'true';
    emit('trionn-loader:complete');
  }
}

// ---- Preloader -----------------------------------------------------------------
function flyOutT(el, dx, dy, rot, axis, delay, rotZ) {
  return new Promise((res) => {
    setTimeout(() => {
      tween(
        500,
        (p) => {
          const a = p * p * p;
          el.style.opacity = String(1 - a);
          el.style.transform = `translate(${dx * a}px,${dy * a}px) rotate${axis}(${rot * a}deg) rotateZ(${rotZ * a}deg) scale(${1 + 0.5 * a})`;
        },
        () => {
          el.style.opacity = '0';
          res();
        },
      );
    }, delay);
  });
}

// Stage 1: four "+" fly from screen corners to the center, the box pops, T strokes spin in.
function stageIntro(done) {
  const { fly, box, wrap, corners, tpaths } = R;
  corners.forEach((c) => (c.style.opacity = '0'));
  box.style.opacity = '0';
  box.style.transform = 'scale(0)';
  const cx = innerWidth / 2;
  const cy = innerHeight / 2;
  const d = wrap.getBoundingClientRect();
  const fin = {
    tl: { x: d.left - 12.5 + 6.5, y: d.top - 12.5 + 6.5 },
    tr: { x: d.right + 12.5 - 6.5, y: d.top - 12.5 + 6.5 },
    bl: { x: d.left - 12.5 + 6.5, y: d.bottom + 12.5 - 6.5 },
    br: { x: d.right + 12.5 - 6.5, y: d.bottom + 12.5 - 6.5 },
  };
  const P = [
    { el: fly[0], sx: 60, sy: 60, fx: fin.tl.x, fy: fin.tl.y },
    { el: fly[1], sx: innerWidth - 60, sy: 60, fx: fin.tr.x, fy: fin.tr.y },
    { el: fly[2], sx: 60, sy: innerHeight - 60, fx: fin.bl.x, fy: fin.bl.y },
    { el: fly[3], sx: innerWidth - 60, sy: innerHeight - 60, fx: fin.br.x, fy: fin.br.y },
  ];
  P.forEach(({ el, sx, sy }) => {
    el.style.left = sx + 'px';
    el.style.top = sy + 'px';
    el.style.opacity = '1';
  });
  let popped = false;
  const t0 = performance.now();
  group.requestVisibleFrame(function frame(now) {
    const dt = now - t0;
    if (dt <= 900) {
      const e = Math.min(dt / 900, 1);
      const r = 1 - Math.pow(1 - e, 5);
      P.forEach(({ el, sx, sy }, i) => {
        el.style.left = sx + (cx - sx) * r + 'px';
        el.style.top = sy + (cy - sy) * r + 'px';
        el.style.transform = `translate(-50%,-50%) rotate(${720 * PLUS_DIR[i] * (1 - easeOutCubic(e))}deg)`;
      });
      group.requestVisibleFrame(frame);
      return;
    }
    const n = Math.min((dt - 900) / 600, 1);
    const f = easeOutCubic(n);
    const h = 1 + 2.8 * Math.pow(n - 1, 3) + 1.8 * Math.pow(n - 1, 2);
    box.style.opacity = '1';
    box.style.transform = `scale(${f})`;
    if (!popped && f >= 0.4) {
      popped = true;
      const s0 = performance.now();
      (function spin(now2) {
        const n2 = now2 - s0;
        const anim = (el, delay, ry, rz) => {
          const i = Math.max(0, Math.min(1, (n2 - delay) / 700));
          if (i <= 0) return;
          const o = backOut(i);
          const u = 1 - Math.max(0, Math.min(1, easeOutCubic(i)));
          el.style.opacity = String(Math.min(1, 3 * i));
          el.style.transformOrigin = '52% 52%';
          el.style.transform = `rotateY(${ry * u}deg) rotateZ(${rz * u}deg) scale(${0.15 + 0.85 * o})`;
        };
        anim(tpaths[2], 0, -60, 28);
        anim(tpaths[0], 200, 60, -32);
        const u2 = Math.max(0, Math.min(1, (n2 - 400) / 700));
        if (u2 > 0) {
          const e2 = backOut(u2);
          const t2 = 1 - Math.max(0, Math.min(1, easeOutCubic(u2)));
          const el = tpaths[1];
          el.style.opacity = String(Math.min(1, 3 * u2));
          el.style.transformOrigin = '52% 52%';
          el.style.transform = `rotateX(${-50 * t2}deg) rotateZ(${-24 * t2}deg) scale(${0.15 + 0.85 * e2})`;
        }
        if (n2 < 1100) group.requestVisibleFrame(spin);
        else
          tpaths.forEach((el) => {
            el.style.opacity = '1';
            el.style.transformOrigin = ORIGIN;
            el.style.transform = 'scale(1)';
          });
      })(performance.now());
    }
    const m = 1 - easeOutCubic(n);
    P.forEach(({ el, fx, fy }, i) => {
      el.style.left = cx + (fx - cx) * h + 'px';
      el.style.top = cy + (fy - cy) * h + 'px';
      el.style.opacity = '1';
      el.style.transform = `translate(-50%,-50%) scale(1) rotate(${1080 * PLUS_DIR[i] * m}deg)`;
    });
    if (n < 1) group.requestVisibleFrame(frame);
    else {
      box.style.transform = 'scale(1)';
      corners.forEach((c) => (c.style.opacity = '1'));
      P.forEach(({ el }) => {
        el.style.opacity = '0';
        el.style.transform = 'translate(-50%,-50%) scale(1) rotate(0deg)';
      });
      done();
    }
  });
}

// Stage 2: 2 s count 0 -> 100, border draws, T strokes fill with wavy lines, corner "+" spin.
function stageCount(done) {
  const { center, label, counter, strips, tpaths, wrap, borderSvg, borderRect, corners, tagWords, tagDots } = R;
  center.style.visibility = 'visible';
  label.textContent = '';
  label.style.opacity = '0';
  counter.style.opacity = '1';
  tpaths.forEach((svg) => svg.querySelectorAll('g').forEach((g) => (g.innerHTML = '')));
  const tags = [tagWords[0], tagWords[1], tagWords[2], tagDots[0], tagDots[1]];
  tags.forEach((e) => e.classList.remove('visible'));
  strips[0].innerHTML = [0, 1].map((d) => `<div class="pl-slot-digit">${d}</div>`).join('');
  strips[1].innerHTML = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9].map((d) => `<div class="pl-slot-digit">${d}</div>`).join('');
  strips[2].innerHTML = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 0].map((d) => `<div class="pl-slot-digit">${d}</div>`).join('');
  tpaths.forEach((e) => {
    e.style.opacity = '1';
    e.style.transformOrigin = ORIGIN;
    e.style.transform = 'scale(1)';
  });
  const W = wrap.offsetWidth;
  const H = wrap.offsetHeight;
  borderRect.setAttribute('x', '0.75');
  borderRect.setAttribute('y', '0.75');
  borderRect.setAttribute('width', (W - 1.5).toFixed(2));
  borderRect.setAttribute('height', (H - 1.5).toFixed(2));
  borderSvg.style.opacity = '1';
  borderRect.style.strokeDashoffset = '1';
  const [tl, tr, bl, br] = corners;
  const rot = { tl: 0, tr: 0, br: 0, bl: 0 };
  let last = null;
  const per = 2 * W + 2 * H;
  const q1 = W / per;
  const q2 = (W + H) / per;
  const q3 = (2 * W + H) / per;
  let shown1 = false;
  let shown2 = false;
  tags[0].classList.add('visible');
  const groups = tpaths.map((svg) => svg.querySelectorAll('g[clip-path]'));
  const t0 = performance.now();
  (function frame(now) {
    const n = Math.min((now - t0) / 2000, 1);
    strips[0].style.transform = `translateY(${-n}rem)`;
    strips[1].style.transform = `translateY(${-(10 * n) % 10}rem)`;
    strips[2].style.transform = `translateY(${-(30 * n) % 10}rem)`;
    borderRect.style.strokeDashoffset = String(1 - n);
    const dt = last ? (now - last) / 1000 : 0;
    last = now;
    rot.tl += 360 * dt;
    if (n >= q1) rot.tr += 360 * dt;
    if (n >= q2) rot.br += 360 * dt;
    if (n >= q3) rot.bl += 360 * dt;
    tl.style.transform = `rotate(${rot.tl}deg)`;
    tr.style.transform = `rotate(${rot.tr}deg)`;
    br.style.transform = `rotate(${rot.br}deg)`;
    bl.style.transform = `rotate(${rot.bl}deg)`;
    if (!shown1 && n >= 0.05) {
      tags[3].classList.add('visible');
      tags[1].classList.add('visible');
      shown1 = true;
    }
    if (!shown2 && n >= 0.1) {
      tags[4].classList.add('visible');
      tags[2].classList.add('visible');
      shown2 = true;
    }
    // groups[i] = [fillsG, linesG]
    drawStrokes(groups[0][1], groups[0][0], STROKES.bottomUp, n);
    drawStrokes(groups[1][1], groups[1][0], STROKES.leftRight, n);
    drawStrokes(groups[2][1], groups[2][0], STROKES.topDown, n);
    if (n < 1) {
      group.requestVisibleFrame(frame);
      return;
    }
    strips[0].style.transform = 'translateY(-1rem)';
    strips[1].style.transform = 'translateY(0px)';
    strips[2].style.transform = 'translateY(0px)';
    borderRect.style.strokeDashoffset = '0';
    [tl, tr, br, bl].forEach((c) => (c.style.transform = 'rotate(0deg)'));
    tpaths.forEach((e) => {
      e.style.opacity = '1';
      e.style.transformOrigin = ORIGIN;
      e.style.transform = 'scale(1)';
    });
    tpaths.forEach((svg) => {
      const outline = svg.querySelector(':scope > path');
      if (outline) outline.style.display = 'none';
    });
    const f0 = performance.now();
    (function fade(now2) {
      const l = Math.min((now2 - f0) / 200, 1);
      borderSvg.style.opacity = String(1 - l);
      l < 1 ? group.raf(fade) : done();
    })(performance.now());
  })(performance.now());
}

// Stage 3: the grey box grows from the logo frame to full screen while fading to black.
function stageExpand(done) {
  const { box, wrap, corners, white } = R;
  const rect = wrap.getBoundingClientRect();
  const vw = innerWidth;
  const vh = innerHeight;
  const { left: x0, top: y0, width: w0, height: h0 } = rect;
  Object.assign(box.style, { position: 'fixed', inset: 'auto', left: x0 + 'px', top: y0 + 'px', width: w0 + 'px', height: h0 + 'px', transform: 'none', zIndex: '250' });
  corners.forEach((c) => (c.style.cssText += ';position:fixed;left:auto;top:auto;right:auto;bottom:auto;transform:translate(-50%,-50%);z-index:300;'));
  const t0 = performance.now();
  (function frame(now) {
    const p = Math.min((now - t0) / 900, 1);
    const y = p < 0.5 ? 4 * p * p * p : 1 - Math.pow(-2 * p + 2, 3) / 2;
    const L = x0 - x0 * y;
    const T = y0 - y0 * y;
    const W = w0 + (vw - w0) * y;
    const H = h0 + (vh - h0) * y;
    box.style.left = L + 'px';
    box.style.top = T + 'px';
    box.style.width = W + 'px';
    box.style.height = H + 'px';
    corners[0].style.left = L - 12.5 + 6.5 + 'px';
    corners[0].style.top = T - 12.5 + 6.5 + 'px';
    corners[1].style.left = L + W + 12.5 - 6.5 + 'px';
    corners[1].style.top = T - 12.5 + 6.5 + 'px';
    corners[2].style.left = L - 12.5 + 6.5 + 'px';
    corners[2].style.top = T + H + 12.5 - 6.5 + 'px';
    corners[3].style.left = L + W + 12.5 - 6.5 + 'px';
    corners[3].style.top = T + H + 12.5 - 6.5 + 'px';
    const g = Math.round(210 * (1 - y));
    box.style.background = `rgb(${g},${g},${g})`;
    if (p >= 0.8) {
      const w = Math.round(255 * (1 - (p - 0.8) / 0.19999999999999996));
      white.style.background = `rgb(${w},${w},${w})`;
    }
    if (p > 0.65) corners.forEach((c) => (c.style.opacity = String(1 - (p - 0.65) / 0.35)));
    if (p < 1) {
      group.requestVisibleFrame(frame);
      return;
    }
    corners.forEach((c) => (c.style.opacity = '0'));
    box.style.background = '#000';
    white.style.background = '#000';
    box.style.left = '0';
    box.style.top = '0';
    box.style.width = '100vw';
    box.style.height = '100dvh';
    done();
  })(performance.now());
}

function runPreloader() {
  const { overlay, center, box, belts, corners, tpaths, counter, tagWords, tagDots, white } = R;
  state.phase = 'loader';
  setContentVisible(false);
  belts.forEach((b) => {
    b.style.transform = 'scaleY(0)';
    b.style.opacity = '0';
  });
  overlay.classList.add('active');
  center.style.visibility = 'visible';
  corners.forEach((c) => (c.style.opacity = '0'));
  box.style.opacity = '0';
  tpaths.forEach((t) => (t.style.opacity = '0'));

  // keep the page pinned to top while loading
  const pin = () => {
    if (state.phase !== 'loader') return;
    window.scrollTo(0, 0);
    requestAnimationFrame(pin);
  };
  requestAnimationFrame(pin);

  stageIntro(() => {
    setTimeout(() => {
      stageCount(() => {
        box.style.opacity = '1';
        box.style.background = '#D2D2D2';
        flyOutT(tpaths[1], 0, 80, -50, 'X', 0, -24);
        flyOutT(tpaths[0], 120, 0, 60, 'Y', 100, -32);
        flyOutT(tpaths[2], -120, 0, -60, 'Y', 200, 28);
        [counter, ...tagWords, ...tagDots].forEach((e) => {
          e.style.transition = 'opacity 0.4s';
          e.style.opacity = '0';
        });
        stageExpand(() => {
          setContentVisible(true);
          if (isAbout()) {
            setTimeout(() => {
              document.documentElement.dataset.trionnEarlyStart = 'true';
              emit('trionn-transition:early-start');
            }, 200);
          }
          const t0 = performance.now();
          (function fade(now) {
            const a = Math.min((now - t0) / 700, 1);
            const o = String(1 - a);
            box.style.opacity = o;
            white.style.opacity = o;
            if (a < 1) {
              group.requestVisibleFrame(fade);
              return;
            }
            center.style.visibility = 'hidden';
            center.style.display = 'none';
            box.style.display = 'none';
            white.style.display = 'none';
            box.style.cssText = 'background:#D2D2D2;';
            corners.forEach((c) => (c.style.cssText = ''));
            overlay.classList.remove('active');
            setTimeout(() => (center.style.display = ''), 50);
            setTimeout(markLoaderComplete, 50);
          })(performance.now());
        });
      });
    }, 150);
  });
}

// ---- Page transition ---------------------------------------------------------------
function cornerTargets() {
  const e = R.tWrap.getBoundingClientRect();
  return {
    corners: [
      { x: e.left - 12.5 + 6.5, y: e.top - 12.5 + 6.5 },
      { x: e.right + 12.5 - 6.5, y: e.top - 12.5 + 6.5 },
      { x: e.left - 12.5 + 6.5, y: e.bottom + 12.5 - 6.5 },
      { x: e.right + 12.5 - 6.5, y: e.bottom + 12.5 - 6.5 },
    ],
    screen: [
      { x: 40, y: 40 },
      { x: innerWidth - 40, y: 40 },
      { x: 40, y: innerHeight - 40 },
      { x: innerWidth - 40, y: innerHeight - 40 },
    ],
  };
}

function beltsClose(done) {
  const belts = R.tBelts;
  belts.forEach((b) => {
    b.style.transform = 'scaleY(0.008)';
    b.style.transformOrigin = 'center center';
    b.style.opacity = '1';
  });
  group.raf(() =>
    group.raf(() => {
      R.tOverlay.classList.add('active');
      let n = 0;
      belts.forEach((b, i) => {
        setTimeout(() => {
          tween(
            500,
            (e) => (b.style.transform = `scaleY(${0.008 + 1.092 * easeOutCubic(e)})`),
            () => {
              b.style.transform = 'scaleY(1)';
              if (++n === 10) done();
            },
          );
        }, 38 * i);
      });
    }),
  );
}

function beltsOpen(done) {
  let n = 0;
  [...R.tBelts].reverse().forEach((b, i) => {
    setTimeout(() => {
      tween(
        420,
        (e) => (b.style.transform = `scaleY(${1 - e * e * e * 1.092})`),
        () => {
          b.style.transform = 'scaleY(0)';
          if (++n === 10) done();
        },
      );
    }, 38 * i);
  });
}

function plusIn(done) {
  const els = R.tFly;
  const { corners, screen } = cornerTargets();
  els.forEach((e, i) => {
    e.style.left = screen[i].x + 'px';
    e.style.top = screen[i].y + 'px';
    e.style.opacity = '1';
  });
  tween(
    840,
    (p) => {
      const l = easeOutCubic(p);
      els.forEach((e, i) => {
        e.style.left = screen[i].x + (corners[i].x - screen[i].x) * l + 'px';
        e.style.top = screen[i].y + (corners[i].y - screen[i].y) * l + 'px';
        e.style.transform = `translate(-50%,-50%) rotate(${720 * PLUS_DIR[i] * (1 - l)}deg)`;
      });
    },
    done,
  );
}

function plusOut() {
  const els = R.tFly;
  const { corners, screen } = cornerTargets();
  els.forEach((e, i) => {
    e.style.left = corners[i].x + 'px';
    e.style.top = corners[i].y + 'px';
    e.style.opacity = '1';
  });
  tween(
    760,
    (p) => {
      const l = p * p * p;
      els.forEach((e, i) => {
        e.style.left = corners[i].x + (screen[i].x - corners[i].x) * l + 'px';
        e.style.top = corners[i].y + (screen[i].y - corners[i].y) * l + 'px';
        if (p > 0.6) e.style.opacity = String(1 - (p - 0.6) / 0.4);
      });
    },
    () => els.forEach((e) => (e.style.opacity = '0')),
  );
}

function labelIn(text) {
  const t = R.tLabel;
  t.textContent = text;
  t.style.opacity = '0';
  t.style.transform = 'translate(-50%, calc(-50% + 100px))';
  tween(840, (p) => {
    const r = easeOutCubic(p);
    t.style.opacity = String(r);
    t.style.transform = `translate(-50%, calc(-50% + ${100 * (1 - r)}px))`;
  });
}

function labelOut(done) {
  const t = R.tLabel;
  tween(
    760,
    (p) => {
      const r = p * p * p;
      t.style.opacity = String(1 - r);
      t.style.transform = `translate(-50%, calc(-50% + ${-100 * r}px))`;
    },
    () => {
      t.textContent = '';
      t.style.opacity = '0';
      t.style.transform = 'translate(-50%,-50%)';
      done && done();
    },
  );
}

const normPath = (p) => p.replace(/\/index\.html$/, '/').replace(/\/+$/, '') || '/';

export function labelForHref(href, explicit) {
  if (explicit) return explicit;
  const p = normPath(new URL(href, location.href).pathname);
  const names = { '/': 'Home', '/about': 'About', '/work': 'Our Work', '/services': 'Services', '/trionn-story': 'Trionn Name Story', '/contact': 'Contact' };
  return names[p] || p.replace(/^\//, '').replace(/-/g, ' ') || 'Home';
}

// Sweep belts closed, then load the next page (which sweeps them open again).
export function navigate(href, label) {
  const url = new URL(href, location.href);
  if (normPath(url.pathname) === normPath(location.pathname) && !url.hash) return;
  if (state.phase !== 'idle') return;
  state.phase = 'sweep-in';
  emit('trionn-transition:start');
  document.documentElement.dataset.trionnReady = 'false';
  R.tCenter.style.visibility = 'visible';
  R.tCorners.forEach((c) => {
    c.style.opacity = '0';
    c.style.visibility = 'hidden';
  });
  const text = labelForHref(href, label);
  labelIn(text);
  beltsClose(() => {});
  plusIn(() => {
    setContentVisible(false);
    state.phase = 'label-show';
    setTimeout(() => {
      emit('trionn-transition:belts-closed');
      try {
        sessionStorage.setItem(NAV_KEY, text);
      } catch {}
      window.scrollTo(0, 0);
      location.href = url.href;
    }, 60);
  });
}

// Incoming page: belts start closed with the label shown, then sweep out.
function runSweepOut(label) {
  state.phase = 'sweep-out';
  state.loaderComplete = true;
  if (R.white) R.white.style.display = 'none';
  R.overlay.classList.remove('active');
  R.center.style.visibility = 'hidden';
  R.tOverlay.classList.add('active');
  R.tBelts.forEach((b) => {
    b.style.transform = 'scaleY(1)';
    b.style.transformOrigin = 'center center';
    b.style.opacity = '1';
  });
  R.tCenter.style.visibility = 'visible';
  R.tCorners.forEach((c) => {
    c.style.opacity = '0';
    c.style.visibility = 'hidden';
  });
  R.tLabel.textContent = label;
  R.tLabel.style.opacity = '1';
  R.tLabel.style.transform = 'translate(-50%,-50%)';
  const { corners } = cornerTargets();
  R.tFly.forEach((e, i) => {
    e.style.left = corners[i].x + 'px';
    e.style.top = corners[i].y + 'px';
    e.style.opacity = '1';
    e.style.transform = 'translate(-50%,-50%)';
  });
  setContentVisible(true);
  lockScroll(true);
  group.raf(() =>
    group.raf(() => {
      if (isAbout()) {
        setTimeout(() => {
          document.documentElement.dataset.trionnEarlyStart = 'true';
          emit('trionn-transition:early-start');
        }, 250);
      }
      beltsOpen(() => {
        R.tOverlay.classList.remove('active');
        R.tCenter.style.visibility = 'hidden';
        R.tCorners.forEach((c) => {
          c.style.opacity = '';
          c.style.visibility = '';
        });
        state.phase = 'idle';
        lockScroll(false);
        group.raf(() => {
          if (isAbout()) scheduleAboutReady('transition');
          else
            setTimeout(() => {
              document.documentElement.dataset.trionnReady = 'true';
              emit('trionn-transition:complete');
            }, 50);
        });
      });
      labelOut();
      plusOut();
    }),
  );
}

// Intercept internal links -> belt transition (TransitionLink behaviour).
function interceptLinks() {
  document.addEventListener('click', (e) => {
    const a = e.target.closest('a[href]');
    if (!a || e.defaultPrevented) return;
    if (e.metaKey || e.ctrlKey || e.shiftKey || e.altKey || e.button !== 0) return;
    const target = a.getAttribute('target');
    if ((target && target !== '_self') || a.hasAttribute('download') || a.hasAttribute('data-no-transition')) return;
    const href = a.getAttribute('href');
    if (!href || href.startsWith('#') || /^(mailto|tel|javascript):/i.test(href)) return;
    const url = new URL(href, location.href);
    if (url.origin !== location.origin) return;
    e.preventDefault();
    if (normPath(url.pathname) === normPath(location.pathname) || state.phase !== 'idle') return;
    navigate(url.href, a.dataset.transitionLabel);
  });
}

export function initLoader() {
  R = refs();
  document.documentElement.dataset.trionnReady = 'false';
  interceptLinks();
  window.addEventListener('pageshow', (e) => {
    // bfcache restore: make sure nothing stays covered
    if (e.persisted) location.reload();
  });
  let label = null;
  try {
    label = sessionStorage.getItem(NAV_KEY);
    sessionStorage.removeItem(NAV_KEY);
  } catch {}
  if (label) runSweepOut(label);
  else runPreloader();
}

on('trionn-transition:start', () => {
  delete document.documentElement.dataset.trionnIntroTextDone;
  delete document.documentElement.dataset.trionnLionStart;
});
