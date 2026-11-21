// About "Our team": floating member cards connected to a center frame; drag one in to "identify"
// (scan line, grid, glitch, robotic voice, typewriter name). Pinned with closing stripes.
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { getCanvasManager } from '../lib/canvas-manager.js';
import { on, soundEnabled, whenReady } from '../core/state.js';
import { cancelRoboticSpeech, speakRobotic } from '../components/robotic-speech.js';

gsap.registerPlugin(ScrollTrigger);

export const TEAM = [
  { name: 'PRABHATSINH MAKA', file: 'prabhat', role: 'Backend Developer' },
  { name: 'GAURAV JOSHI', file: 'gaurav', role: 'Backend Developer' },
  { name: 'RUSHI VASANI', file: 'rushi', role: 'Backend Developer' },
  { name: 'DHRUV SOLANKI', file: 'dhruv', role: 'Backend Developer' },
  { name: 'SANDIP RATHOD', file: 'sandip', role: 'Backend Developer' },
  { name: 'HARDIK VATUKIYA', file: 'hardik', role: 'Backend Developer' },
  { name: 'VIRAL MARU', file: 'viral', role: 'Frontend Developer' },
  { name: 'UMANG VAGHAMSHI', file: 'umang', role: 'Frontend Developer' },
  { name: 'RAHUL SOLANKI', file: 'rahul', role: 'Frontend Developer' },
  { name: 'BHAGIRATHSINH JADEJA', file: 'bhagirath', role: 'Designer' },
  { name: 'AYAZ KADRI', file: 'ayaz', role: 'Designer' },
  { name: 'DHAVAL BHADUKIYA', file: 'dhaval', role: 'Designer' },
  { name: 'VAISHNAVI KACHA', file: 'vaishnavi', role: 'Designer' },
  { name: 'NILESH GUJARATI', file: 'nilesh', role: 'Designer' },
];

export function initTeam() {
  const pinEl = document.querySelector('[data-team-pin]');
  if (!pinEl) return;
  const $ = (s) => pinEl.querySelector(s);
  const scene = $('.ts-scene');
  const crt = $('.ts-crt');
  const vignette = $('.ts-vignette');
  const center = $('.ts-center-frame');
  const outer = $('.ts-frame-outer');
  const arc = $('.ts-arc-canvas');
  const inner = $('.ts-center-frame-inner');
  const hint = $('.ts-frame-hint');
  const still = $('[data-ts-still]');
  const video = $('[data-ts-video]');
  const flash = $('[data-ts-flash]');
  const scan = $('.ts-scan-line');
  const detect = $('.ts-frame-detection');
  const identifying = $('[data-ts-identifying]');
  const detected = $('[data-ts-detected]');
  const hud = $('[data-ts-hud]');
  const hudText = $('[data-ts-hud-text]');
  const bar = $('[data-ts-bar]');
  const caption = $('.ts-frame-caption');
  const nameEl = $('.ts-frame-name');
  const roleEl = $('.ts-frame-role');
  const stripes = [...pinEl.querySelectorAll('[data-team-stripe]')];
  let sound = soundEnabled();
  on('trionn-sound:change', ({ detail }) => {
    sound = detail.enabled;
    if (!sound) cancelRoboticSpeech();
  });
  let loops = null;
  let suspended = false;

  // closing stripes + pin
  gsap.set(stripes, { scaleY: 0, transformOrigin: 'bottom' });
  const hook = { fn: null };
  const tl = gsap.timeline({
    scrollTrigger: { trigger: pinEl, start: 'top top', pin: true, end: innerWidth < 768 ? '+=180%' : '+=300%', scrub: 0.6, anticipatePin: 1, pinSpacing: true, onUpdate: (e) => hook.fn?.(e.progress) },
    defaults: { ease: 'none' },
  });
  const weNot = document.querySelector('.we-not-section');
  if (weNot) {
    tl.to({}, { duration: innerWidth < 768 ? 0.1 : 0.5 });
    gsap.set(weNot, { marginTop: '-100vh' });
  }
  tl.addLabel('stripes_start');
  for (let i = 0; i < 5; i++) tl.to(stripes[i], { scaleY: 1, duration: 0.3, ease: 'none' }, `stripes_start+=${(0.3 * (4 - i)) / 4}`);
  const cut = ((tl.labels.stripes_start ?? 0) + (innerWidth < 768 ? 0.3 : 0.5)) / tl.duration();
  hook.fn = (p) => {
    const s = p >= cut;
    if (s === suspended || !loops) return;
    suspended = s;
    loops.ids.forEach((id) => (s ? loops.manager.suspend(id, 'stripes-80') : loops.manager.resume(id, 'stripes-80')));
    scene.querySelectorAll('.vcard').forEach((c) => (s ? (c.style.pointerEvents = 'none') : c.style.opacity !== '0' && (c.style.pointerEvents = '')));
  };
  const refresh = () => tl.scrollTrigger?.refresh();
  requestAnimationFrame(refresh);
  let raf0 = 0;
  const ro = new ResizeObserver(() => {
    if (tl.scrollTrigger && tl.scrollTrigger.progress > 0) return ro.disconnect();
    cancelAnimationFrame(raf0);
    raf0 = requestAnimationFrame(refresh);
  });
  ro.observe(document.body);

  whenReady(() => {
    vignette.classList.add('visible');
    crt.classList.add('visible');
    const RATIO = 705 / 573;
    const PHONE = innerWidth <= 600;
    const img = (f) => `/images/team/${f}${PHONE ? '_m' : ''}.webp`;
    const TAB = innerWidth > 600 && innerWidth <= 1024;
    const LAP = innerWidth > 1024 && innerWidth <= 1500;
    const SCAN_H = Math.round((PHONE ? 260 : TAB ? 310 : LAP ? 345 : 400) * RATIO);
    const SIZES = PHONE ? [68, 68, 68, 68] : TAB ? [80, 95, 110, 125] : LAP ? [105, 120, 138, 155] : [130, 150, 170, 195];
    const FRAME_W = PHONE ? 214 : TAB ? 280 : LAP ? 300 : 352;
    const FRAME_H = PHONE ? 261 : TAB ? 338 : LAP ? 363 : 426;
    let z = 10;
    const SPOTS = PHONE
      ? [[0.18, 0.13], [0.5, 0.13], [0.82, 0.13], [0.12, 0.26], [0.37, 0.26], [0.63, 0.26], [0.88, 0.26], [0.12, 0.62], [0.37, 0.62], [0.63, 0.62], [0.88, 0.62], [0.18, 0.76], [0.5, 0.76], [0.82, 0.76]]
      : [[0.72, 0.08], [0.28, 0.2], [0.88, 0.46], [0.06, 0.59], [0.64, 0.72], [0.36, 0.86], [0.92, 0.2], [0.14, 0.08], [0.78, 0.59], [0.22, 0.72], [0.68, 0.86], [0.04, 0.33], [0.84, 0.33], [0.18, 0.46]];
    const fx = { gridAlpha: 0, glitchAlpha: 0 };
    const glitches = [];
    if (PHONE) hint.textContent = 'TAP A MEMBER TO IDENTIFY';
    const M = TEAM.map((_, i) => {
      const w = SIZES[Math.floor(Math.random() * SIZES.length)];
      const h = Math.round(w * RATIO);
      return { i, w, h, baseW: w, baseH: h, ox: 0, oy: 0, x: 0, y: 0, angle: Math.random() * Math.PI * 2, phaseY: Math.random() * Math.PI * 2, speed: 28e-5 + 2e-4 * Math.random(), rx: 35 + 50 * Math.random(), ry: 25 + 40 * Math.random(), floating: true, dragging: false };
    });
    let phoneH = 0;
    let introDone = false;
    const cards = [];

    const keepOut = (w, h) => {
      const vw = innerWidth;
      const vh = innerHeight;
      const px = 40 + (w || 0) / 2;
      const py = (PHONE ? 40 : 120) + (h || 0) / 2;
      const cy = vh / 2;
      return { l: vw / 2 - FRAME_W / 2 - px, r: vw / 2 + FRAME_W / 2 + px, t: cy - FRAME_H / 2 - py, b: cy + FRAME_H / 2 + py, cx: vw / 2, cy };
    };
    const clampVP = (x, y, w, h) => ({ x: Math.max(w / 2 + 40, Math.min(innerWidth - w / 2 - 40, x)), y: Math.max(h / 2 + 80, Math.min(innerHeight - h / 2 - 96, y)) });
    const pushOut = (x, y, w, h, px, py) => {
      const k = keepOut(w, h);
      if (!(x > k.l && x < k.r && y > k.t && y < k.b)) return { x, y };
      let nx = x;
      let ny = y;
      const dx = x - k.cx;
      const dy = y - k.cy;
      if (Math.abs(dx) / Math.max(1, k.r - k.l) > Math.abs(dy) / Math.max(1, k.b - k.t)) nx = dx >= 0 ? k.r : k.l;
      else ny = dy >= 0 ? k.b : k.t;
      if (typeof px === 'number' && typeof py === 'number') {
        nx = px + (nx - px) * 0.14;
        ny = py + (ny - py) * 0.14;
      }
      return clampVP(nx, ny, w, h);
    };
    const homeOf = (m, px, py) => {
      const x = m.ox + Math.cos(m.angle) * m.rx;
      const y = m.oy + Math.sin(0.73 * m.angle + m.phaseY) * m.ry;
      if (PHONE)
        return {
          x: Math.max(m.baseW / 2 + 4, Math.min(innerWidth - m.baseW / 2 - 4, x)),
          y: Math.max(m.baseH / 2, Math.min((phoneH > 0 ? phoneH : m.oy + m.ry) - m.baseH / 2, Math.max(m.oy - m.ry, Math.min(m.oy + m.ry, y)))),
        };
      const c = clampVP(x, y, m.baseW, m.baseH);
      return pushOut(c.x, c.y, m.baseW, m.baseH, px, py);
    };
    const sceneOff = () => {
      const r = scene.getBoundingClientRect();
      return { dx: r.left, dy: r.top };
    };
    const overFrame = (x, y) => {
      const r = center.getBoundingClientRect();
      return x > r.left && x < r.right && y > r.top && y < r.bottom;
    };
    const frameCenter = () => {
      const r = center.getBoundingClientRect();
      const o = sceneOff();
      return { x: r.left + r.width / 2 - o.dx, y: r.top + r.height / 2 - o.dy };
    };

    function layout() {
      const vw = innerWidth;
      const vh = innerHeight;
      if (PHONE) {
        const h = Math.round(68 * RATIO);
        const step = h + 14;
        const top = Math.round(vh / 2 - 127);
        const bottom = top + 254;
        Object.assign(center.style, { position: 'absolute', top: top + 'px', left: '50%', transform: 'translateX(-50%)', right: 'auto', bottom: 'auto' });
        Object.assign(caption.style, { top: 'auto', bottom: '14px', left: '50%', transform: 'translateX(-50%)', width: '100%', position: 'absolute' });
        Object.assign(outer.style, { width: '214px', height: '261px', top: '-3px', left: '50%', transform: 'translateX(-50%)' });
        Object.assign(arc.style, { width: '214px', height: '261px', top: '-4px', left: '50%', transform: 'translateX(-50%)' });
        Object.assign(inner.style, { width: '208px', height: '254px', margin: '0 auto' });
        const place = (rows, yAt) =>
          rows.forEach((row, ri) => {
            const y = yAt(ri);
            const x0 = (vw - (68 * row.length + (row.length - 1) * 14)) / 2 + 34;
            row.forEach((idx, k) => {
              const m = M[idx];
              Object.assign(m, { baseW: 68, baseH: h, w: 68, h, ox: x0 + 82 * k, oy: y, rx: 5 + 5 * Math.random(), ry: 5 + 5 * Math.random() });
              m.x = m.ox;
              m.y = m.oy;
              if (cards[idx]) {
                cards[idx].style.width = '68px';
                cards[idx].style.height = h + 'px';
              }
            });
          });
        place([[3, 4, 5, 6], [0, 1, 2]], (ri) => top - 40 - h / 2 - ri * step);
        place([[7, 8, 9, 10], [11, 12, 13]], (ri) => bottom + 40 + h / 2 + ri * step);
        phoneH = vh;
        scene.style.minHeight = vh + 'px';
        scene.style.height = vh + 'px';
        return;
      }
      M.forEach((m, i) => {
        m.ox = SPOTS[i][0] * vw;
        m.oy = SPOTS[i][1] * vh;
        const px = m.w / 2 + 40;
        const py = m.h / 2 + 150;
        m.rx = Math.max(5, Math.min(m.rx, m.ox - px, vw - m.ox - px));
        m.ry = Math.max(5, Math.min(m.ry, m.oy - py, vh - m.oy - py));
        m.x = m.ox;
        m.y = m.oy;
      });
      for (let pass = 0; pass < 80; pass++) {
        let moved = false;
        for (let a = 0; a < M.length; a++)
          for (let b = a + 1; b < M.length; b++) {
            const A = M[a];
            const B = M[b];
            const dx = A.ox - B.ox;
            const dy = A.oy - B.oy;
            const d = Math.sqrt(dx * dx + dy * dy) || 0.001;
            const min = (A.w + B.w) / 2 + 18;
            if (d < min) {
              const push = (min - d) / 2;
              const ux = (dx / d) * push;
              const uy = (dy / d) * push;
              A.ox += ux;
              A.oy += uy;
              B.ox -= ux;
              B.oy -= uy;
              const ra = Math.max(A.w, A.h) / 2 + 4;
              const rb = Math.max(B.w, B.h) / 2 + 4;
              A.ox = Math.max(ra, Math.min(vw - ra, A.ox));
              A.oy = Math.max(ra, Math.min(vh - ra, A.oy));
              B.ox = Math.max(rb, Math.min(vw - rb, B.ox));
              B.oy = Math.max(rb, Math.min(vh - rb, B.oy));
              moved = true;
            }
          }
        if (!moved) break;
      }
      M.forEach((m) => {
        const k = keepOut(m.baseW, m.baseH);
        if (m.ox > k.l && m.ox < k.r && m.oy > k.t && m.oy < k.b) {
          const dx = m.ox - k.cx;
          const dy = m.oy - k.cy;
          if (Math.abs(dx) / (k.r - k.l) > Math.abs(dy) / (k.b - k.t)) m.ox = dx >= 0 ? k.r : k.l;
          else m.oy = dy >= 0 ? k.b : k.t;
          m.ox = Math.max(m.baseW / 2 + 40, Math.min(vw - m.baseW / 2 - 40, m.ox));
          m.oy = Math.max(m.baseH / 2 + 80, Math.min(vh - m.baseH / 2 - 80, m.oy));
        }
      });
      M.forEach((m) => {
        m.x = m.ox + Math.cos(m.angle) * m.rx;
        m.y = m.oy + Math.sin(0.73 * m.angle + m.phaseY) * m.ry;
      });
    }

    TEAM.forEach((t, i) => {
      const m = M[i];
      const card = document.createElement('div');
      card.className = 'vcard';
      card.style.cssText = 'position:absolute;left:0;top:0;z-index:5;will-change:transform;overflow:visible;cursor:grab;user-select:none;';
      card.style.width = m.w + 'px';
      card.style.height = m.h + 'px';
      const box = document.createElement('div');
      box.className = 'card-inner';
      box.style.cssText = 'position:relative;width:100%;height:100%;border-radius:8px;overflow:hidden;background:#0c0c10;';
      const im = document.createElement('img');
      im.src = img(t.file);
      im.alt = t.name;
      im.draggable = false;
      im.style.cssText = 'position:absolute;inset:0;width:100%;height:100%;object-fit:cover;display:block;pointer-events:none;z-index:2;opacity:1;transition:opacity .32s ease;';
      const vd = document.createElement('video');
      vd.src = `/video/team/${t.file}.mp4`;
      vd.muted = true;
      vd.playsInline = true;
      vd.preload = 'none';
      vd.style.cssText = 'position:absolute;inset:0;width:100%;height:100%;object-fit:cover;display:block;pointer-events:none;z-index:1;opacity:0;';
      box.append(im, vd);
      card.appendChild(box);
      scene.appendChild(card);
      cards.push(card);
    });

    const cm = getCanvasManager();
    let lastT = null;
    const floatId = cm.register((now) => {
      if (PHONE) return;
      if (lastT === null) lastT = now;
      const dt = Math.min(now - lastT, 50);
      lastT = now;
      M.forEach((m, i) => {
        if (!m.floating || m.dragging || m.flyingBack) return;
        m.angle += m.speed * dt;
        const tx = m.ox + Math.cos(m.angle) * m.rx;
        const ty = m.oy + Math.sin(0.73 * m.angle + m.phaseY) * m.ry;
        const c = clampVP(tx, ty, m.baseW, m.baseH);
        const cx = c.x !== tx;
        const cy = c.y !== ty;
        const p = pushOut(cx ? m.x + (c.x - m.x) * 0.09 : c.x, cy ? m.y + (c.y - m.y) * 0.09 : c.y, m.baseW, m.baseH, m.x, m.y);
        m.x += (p.x - m.x) * (cx ? 0.09 : 0.1);
        m.y += (p.y - m.y) * (cy ? 0.09 : 0.1);
        cards[i].style.transform = `translate(${m.x - m.baseW / 2}px,${m.y - m.baseH / 2}px)`;
      });
    }, false);
    new IntersectionObserver(([e]) => cm.setActive(floatId, e.isIntersecting), { rootMargin: '64px 0px' }).observe(scene);
    layout();
    [...M].sort((a, b) => b.baseW - a.baseW).forEach((m) => (cards[m.i].style.zIndex = String(++z)));
    window.addEventListener('resize', layout);

    // intro: cards burst out of the center once the scene is 30% visible
    cards.forEach((c, i) => {
      c.style.zIndex = '3';
      gsap.set(c, { x: innerWidth / 2 - M[i].baseW / 2, y: innerHeight / 2 - M[i].baseH / 2, opacity: 0 });
    });
    let introStarted = false;
    const introIO = new IntersectionObserver(
      (es) => {
        if (introStarted || !es[0].isIntersecting) return;
        introStarted = true;
        introIO.disconnect();
        const zs = cards.map(() => ++z);
        let n = 0;
        cards.forEach((c, i) => {
          const m = M[i];
          m.floating = false;
          c.style.zIndex = '2';
          gsap.to(c, {
            x: m.x - m.baseW / 2,
            y: m.y - m.baseH / 2,
            opacity: 1,
            duration: 0.9,
            delay: 0.05 + 0.055 * i,
            ease: 'power3.out',
            onComplete() {
              gsap.set(c, { clearProps: 'x,y' });
              c.style.transform = `translate(${m.x - m.baseW / 2}px,${m.y - m.baseH / 2}px)`;
              m.floating = true;
              if (++n === cards.length) {
                cards.forEach((cc, k) => (cc.style.zIndex = String(zs[k])));
                introDone = true;
              }
            },
          });
        });
      },
      { threshold: 0.3 },
    );
    introIO.observe(scene);

    // ---- identify sequence
    let seqTL = null;
    let current = -1;
    let stopFlicker = null;
    let linesDrawnOnce = false;
    function identify(idx) {
      linesDrawnOnce = false;
      if (current >= 0 && current !== idx) {
        const prev = current;
        const c = cards[prev];
        const m = M[prev];
        gsap.killTweensOf(c);
        gsap.killTweensOf(m);
        m.flyingBack = true;
        m.floating = false;
        const home = homeOf(m, m.x, m.y);
        const fc = frameCenter();
        const box = { l: fc.x - FRAME_W / 2, r: fc.x + FRAME_W / 2, t: fc.y - FRAME_H / 2, b: fc.y + FRAME_H / 2 };
        m.x = fc.x;
        m.y = fc.y;
        const zz = ++z;
        c.style.zIndex = '2';
        c.style.opacity = '0';
        c.style.width = m.baseW + 'px';
        c.style.height = m.baseH + 'px';
        c.style.transform = `translate(${m.x - m.baseW / 2}px,${m.y - m.baseH / 2}px)`;
        let out = false;
        const p = { x: fc.x, y: fc.y };
        gsap.to(p, {
          x: home.x,
          y: home.y,
          duration: 1.2,
          ease: 'power2.out',
          onUpdate: () => {
            m.x = p.x;
            m.y = p.y;
            c.style.transform = `translate(${m.x - m.baseW / 2}px,${m.y - m.baseH / 2}px)`;
            linesDrawnOnce = false;
            if (!out && (m.x < box.l || m.x > box.r || m.y < box.t || m.y > box.b)) {
              out = true;
              c.style.zIndex = String(zz);
              c.style.pointerEvents = '';
              gsap.to(c, { opacity: 1, duration: 0.25 });
            }
          },
          onComplete: () => {
            m.x = home.x;
            m.y = home.y;
            c.style.opacity = '1';
            m.flyingBack = false;
            m.floating = true;
          },
        });
      }
      seqTL?.kill();
      seqTL = null;
      stopFlicker?.();
      stopFlicker = null;
      [scan, detect, identifying, detected, caption, flash].forEach((e) => gsap.killTweensOf(e));
      Object.assign(scan.style, { opacity: '0', filter: '', top: '0px' });
      flash.style.opacity = '0';
      detect.style.opacity = '0';
      detect.classList.remove('detected', 'brackets-in');
      detected.style.opacity = '0';
      identifying.style.opacity = '0';
      gsap.set(caption, { opacity: 0 });
      gsap.set(roleEl, { opacity: 0 });
      gsap.set(hud, { opacity: 0 });
      gsap.killTweensOf(fx);
      gsap.set(fx, { gridAlpha: 0, glitchAlpha: 0 });
      glitches.length = 0;
      const idBar = pinEl.querySelector('.scan-id-bar');
      if (idBar) gsap.set(idBar, { opacity: 1 });
      vignette.classList.remove('intense');
      vignette.classList.add('visible');
      if (nameEl._twAbort) {
        nameEl._twAbort();
        nameEl._twAbort = null;
      }
      nameEl.textContent = '';
      roleEl.textContent = '';
      current = idx;
      const t = TEAM[idx];
      const say = (k, cb) => speakRobotic(k, sound, { onEnd: cb });
      say('identifying');
      const actx = window._trionn_ac || (window._trionn_ac = new (window.AudioContext || window.webkitAudioContext)());
      still.src = img(t.file);
      still.style.opacity = '0';
      video.style.opacity = '0';
      const pre = new Image();
      pre.onload = () => (still.style.opacity = '0.22');
      pre.src = img(t.file);
      video.src = `/video/team/${t.file}.mp4`;
      video.load();
      let flick = null;
      const endFlicker = () => {
        clearTimeout(flick);
        flick = null;
        scan.style.filter = '';
      };
      stopFlicker = endFlicker;
      const h = gsap.timeline();
      seqTL = h;
      vignette.classList.add('intense');
      Object.assign(scan.style, { top: '0px', left: '0', opacity: '0' });
      h.to(fx, { gridAlpha: 1, duration: 0.3 });
      h.to(scan, {
        opacity: 1,
        duration: 0.18,
        onComplete: () => {
          const f = () => {
            if (!flick) return;
            scan.style.filter = `brightness(${(0.78 + 0.22 * Math.random()).toFixed(2)})`;
            flick = setTimeout(() => requestAnimationFrame(f), 25 + 55 * Math.random());
          };
          flick = setTimeout(() => requestAnimationFrame(f), 0);
        },
      }, '<+=0.1');
      h.to(flash, { opacity: 1, duration: 0.25 }, '<');
      h.to(detect, { opacity: 1, duration: 0.2 }, '<');
      h.to(identifying, { opacity: 1, duration: 0.28 }, '<+=0.08');
      h.add(() => {
        hudText.textContent = '';
        gsap.to(bar, { width: '0%', duration: 0 });
        gsap.to(bar, { width: '100%', duration: 1.6, ease: 'power1.inOut' });
      });
      h.to(hud, { opacity: 1, duration: 0.3 }, '<');
      h.to(scan, { top: SCAN_H + 'px', duration: 0.85, ease: 'power1.inOut' });
      h.to(scan, { top: '0px', duration: 0.85, ease: 'power1.inOut' });
      h.add(endFlicker);
      h.to(scan, { opacity: 0, duration: 0.18 });
      h.to(flash, { opacity: 0, duration: 0.22 }, '<');
      h.to(identifying, { opacity: 0, duration: 0.18 }, '<');
      if (idBar) h.to(idBar, { opacity: 0, duration: 0.18 }, '<');
      h.to(fx, { gridAlpha: 0, duration: 0.3 }, '<');
      h.add(() => {
        let n = 0;
        (function burst() {
          if (n >= 6) {
            glitches.length = 0;
            fx.glitchAlpha = 0;
            return;
          }
          glitches.length = 0;
          for (let k = 0; k < 4; k++) glitches.push({ x: (Math.random() - 0.5) * 16, y: Math.random(), w: 1, h: 1 + 3 * Math.random(), alpha: 0.12 + 0.15 * Math.random() });
          if (Math.random() > 0.4) glitches.push({ x: 0, y: Math.random(), w: 1, h: 1, alpha: 0.06 });
          fx.glitchAlpha = 0.55 + 0.35 * Math.random();
          n++;
          setTimeout(burst, 50);
        })();
      });
      h.to(still, { opacity: 1, duration: 0.28, ease: 'power2.out' }, '+=0.25');
      h.add(() => {
        detected.textContent = 'DETECTED...';
        detect.classList.add('detected');
        setTimeout(() => detect.classList.add('brackets-in'), 50);
        if (sound) {
          const t0 = actx.currentTime;
          [0, 0.09].forEach((dt, k) => {
            const o = actx.createOscillator();
            const g = actx.createGain();
            o.type = 'sine';
            o.frequency.value = k === 0 ? 880 : 1100;
            g.gain.setValueAtTime(0, t0 + dt);
            g.gain.linearRampToValueAtTime(0.07, t0 + dt + 0.01);
            g.gain.linearRampToValueAtTime(0, t0 + dt + 0.07);
            o.connect(g);
            g.connect(actx.destination);
            o.start(t0 + dt);
            o.stop(t0 + dt + 0.1);
          });
        }
        say('detected');
      }, '<+=0.1');
      h.to(detected, { opacity: 1, duration: 0.4, ease: 'power2.out' }, '<');
      h.add(() => {
        roleEl.textContent = t.role;
        roleEl.style.opacity = '0';
        gsap.set(caption, { opacity: 1 });
        nameEl.textContent = '';
        flash.style.opacity = '0';
        video.currentTime = 0;
        video.style.opacity = '1';
        video.play().catch(() => {});
        still.style.opacity = '0';
        gsap.to(detect, { opacity: 0, duration: 0.4, ease: 'power1.in' });
        gsap.to(hud, { opacity: 0, duration: 0.5, delay: 0.2 });
        vignette.classList.remove('intense');
        vignette.classList.add('visible');
        typewriter(nameEl, t.name, () => gsap.to(roleEl, { opacity: 1, duration: 0.5, ease: 'power2.out' }));
      }, '+=0.3');
      h.add(() => (seqTL = null));
    }
    function typewriter(el, text, done) {
      let i = 0;
      let step = null;
      let blink = null;
      let paused = false;
      let stopped = false;
      const cursor = (s) => {
        clearInterval(blink);
        let on = true;
        blink = setInterval(() => {
          if (stopped) return clearInterval(blink);
          el.textContent = s + ((on = !on) ? '|' : '');
        }, 300);
      };
      el._twAbort = () => {
        clearTimeout(step);
        clearInterval(blink);
        stopped = true;
        el.textContent = text;
      };
      el.textContent = '|';
      cursor('');
      step = setTimeout(function next() {
        clearInterval(blink);
        if (stopped) return;
        if (i >= text.length) {
          stopped = true;
          el.textContent = text;
          done?.();
          return;
        }
        const ch = text[i++];
        const s = text.slice(0, i);
        el.textContent = s + '|';
        let d = 90 + (10 * Math.random() - 5);
        if (ch === ' ' && !paused) {
          paused = true;
          d = 360;
        }
        cursor(s);
        step = setTimeout(next, d);
      }, 300);
    }

    // ---- dragging
    let drag = -1;
    let gx = 0;
    let gy = 0;
    let ox = 0;
    let oy = 0;
    const lift = (c) => {
      z++;
      c.style.zIndex = '10000';
    };
    const grab = (e, idx, x, y) => {
      e.preventDefault();
      if (drag >= 0) return;
      drag = idx;
      const m = M[idx];
      const c = cards[idx];
      const r = c.getBoundingClientRect();
      const o = sceneOff();
      ox = o.dx;
      oy = o.dy;
      m.x = r.left + r.width / 2 - ox;
      m.y = r.top + r.height / 2 - oy;
      gx = x - ox - m.x;
      gy = y - oy - m.y;
      m.floating = false;
      m.flyingBack = false;
      m.dragging = true;
      c.classList.add('dragging');
      lift(c);
      m._flyTween?.kill();
      m._flyTween = null;
      gsap.killTweensOf(m);
    };
    const dragTo = (x, y) => {
      if (drag < 0) return;
      const m = M[drag];
      m.x = x - ox - gx;
      m.y = y - oy - gy;
      cards[drag].style.transform = `translate(${m.x - m.baseW / 2}px,${m.y - m.baseH / 2}px)`;
      center.classList.toggle('over', overFrame(x, y));
    };
    const drop = (x, y) => {
      if (drag < 0) return;
      const idx = drag;
      const m = M[idx];
      const c = cards[idx];
      drag = -1;
      m.dragging = false;
      center.classList.remove('over');
      if (overFrame(x, y)) {
        const fc = frameCenter();
        gsap.to(hint, { opacity: 0, duration: 0.2 });
        [still, video, caption, nameEl, roleEl].forEach((e) => gsap.killTweensOf(e));
        video.pause();
        gsap.to(still, { opacity: 0, duration: 0.35, ease: 'power1.in' });
        gsap.to(video, { opacity: 0, duration: 0.35, ease: 'power1.in' });
        gsap.to(caption, { opacity: 0, duration: 0.35, ease: 'power1.in' });
        nameEl.querySelector('.tw-cursor')?.remove();
        gsap.killTweensOf('__proxy__');
        const ir = inner.getBoundingClientRect();
        const p = { x: m.x, y: m.y, w: m.baseW, h: m.baseH };
        gsap.to(c, { opacity: 0.35, duration: 0.5, ease: 'power1.in' });
        const finish = () => {
          c.classList.remove('dragging');
          c.style.width = m.baseW + 'px';
          c.style.height = m.baseH + 'px';
          m.x = m.ox;
          m.y = m.oy;
          c.style.transform = `translate(${m.x - m.baseW / 2}px,${m.y - m.baseH / 2}px)`;
          c.style.opacity = '0';
          c.style.pointerEvents = 'none';
          m.floating = false;
          identify(idx);
        };
        if (PHONE)
          gsap.to(p, {
            x: fc.x,
            y: fc.y,
            duration: 0.35,
            ease: 'power2.inOut',
            onUpdate: () => {
              m.x = p.x;
              m.y = p.y;
              c.style.transform = `translate(${p.x - p.w / 2}px,${p.y - p.h / 2}px)`;
            },
            onComplete: () =>
              gsap.to(p, {
                w: ir.width,
                h: ir.height,
                duration: 0.3,
                ease: 'power2.inOut',
                onUpdate: () => {
                  c.style.width = p.w + 'px';
                  c.style.height = p.h + 'px';
                  c.style.transform = `translate(${p.x - p.w / 2}px,${p.y - p.h / 2}px)`;
                },
                onComplete: finish,
              }),
          });
        else
          gsap.to(p, {
            id: '__proxy__',
            x: fc.x,
            y: fc.y,
            w: ir.width,
            h: ir.height,
            duration: 0.5,
            ease: 'power2.inOut',
            onUpdate: () => {
              m.x = p.x;
              m.y = p.y;
              c.style.width = p.w + 'px';
              c.style.height = p.h + 'px';
              c.style.transform = `translate(${p.x - p.w / 2}px,${p.y - p.h / 2}px)`;
            },
            onComplete: finish,
          });
      } else {
        c.classList.remove('dragging');
        c.style.zIndex = String(z);
        m.flyingBack = true;
        m.floating = false;
        const home = homeOf(m, m.x, m.y);
        const p = { x: m.x, y: m.y };
        m._flyTween = gsap.to(p, {
          x: home.x,
          y: home.y,
          duration: 2.2,
          ease: 'power3.out',
          onUpdate: () => {
            m.x = p.x;
            m.y = p.y;
            c.style.transform = `translate(${m.x - m.baseW / 2}px,${m.y - m.baseH / 2}px)`;
          },
          onComplete: () => {
            m.x = home.x;
            m.y = home.y;
            m.flyingBack = false;
            m.floating = true;
            m._flyTween = null;
          },
        });
      }
    };
    cards.forEach((c, idx) => {
      if (PHONE) {
        c.addEventListener('click', (e) => {
          e.preventDefault();
          if (current === idx || drag >= 0) return;
          const m = M[idx];
          m.x = m.ox + Math.cos(m.angle) * m.rx;
          m.y = m.oy + Math.sin(0.73 * m.angle + m.phaseY) * m.ry;
          c.style.transform = `translate(${m.x - m.baseW / 2}px,${m.y - m.baseH / 2}px)`;
          drag = idx;
          gx = 0;
          gy = 0;
          m.floating = false;
          m.dragging = true;
          c.classList.add('dragging');
          lift(c);
          const r = center.getBoundingClientRect();
          drop(r.left + r.width / 2, r.top + r.height / 2);
        });
      } else {
        c.addEventListener('mousedown', (e) => grab(e, idx, e.clientX, e.clientY));
        c.addEventListener('touchstart', (e) => grab(e, idx, e.touches[0].clientX, e.touches[0].clientY), { passive: false });
      }
    });
    if (!PHONE) {
      document.addEventListener('mousemove', (e) => dragTo(e.clientX, e.clientY));
      document.addEventListener('touchmove', (e) => drag >= 0 && (e.preventDefault(), dragTo(e.touches[0].clientX, e.touches[0].clientY)), { passive: false });
      document.addEventListener('mouseup', (e) => drop(e.clientX, e.clientY));
      document.addEventListener('touchend', (e) => drop(e.changedTouches[0].clientX, e.changedTouches[0].clientY));
    }

    // ---- frame border comet + grid/glitch overlay
    const ctx = arc.getContext('2d');
    const thumbW = Math.min(170, Math.floor(0.55 * innerWidth));
    const thumbH = Math.round(thumbW * RATIO);
    const AW = PHONE ? thumbW + 8 : TAB ? 280 : LAP ? 300 : 352;
    const AH = PHONE ? thumbH + 8 : TAB ? 338 : LAP ? 363 : 426;
    arc.width = AW;
    arc.height = AH;
    const ring = (() => {
      const pts = [];
      const step = (2 * (AW - 16) + 2 * (AH - 16) + 2 * Math.PI * 8) / 400;
      const corner = (cx, cy, a0, a1) => {
        const n = Math.max(2, Math.round((8 * Math.abs(a1 - a0)) / step));
        for (let k = 0; k <= n; k++) {
          const a = a0 + (k / n) * (a1 - a0);
          pts.push({ x: cx + 8 * Math.cos(a), y: cy + 8 * Math.sin(a) });
        }
      };
      const edge = (x0, y0, x1, y1) => {
        const n = Math.max(2, Math.round(Math.hypot(x1 - x0, y1 - y0) / step));
        for (let k = 0; k <= n; k++) {
          const t = k / n;
          pts.push({ x: x0 + (x1 - x0) * t, y: y0 + (y1 - y0) * t });
        }
      };
      corner(8, 8, Math.PI, 1.5 * Math.PI);
      edge(8, 0, AW - 8, 0);
      corner(AW - 8, 8, -Math.PI / 2, 0);
      edge(AW, 8, AW, AH - 8);
      corner(AW - 8, AH - 8, 0, Math.PI / 2);
      edge(AW - 8, AH, 8, AH);
      corner(8, AH - 8, Math.PI / 2, Math.PI);
      edge(0, AH - 8, 0, 8);
      return pts;
    })();
    const N = ring.length;
    const jit = ring.map(() => (Math.random() - 0.5) * 1.2);
    let head = 0;
    const PX = PHONE ? 2.5 : TAB || LAP ? 14 : 16;
    const PY = PHONE ? 2.9 : TAB || LAP ? 14 : 16;
    const GW = AW - 2 * PX;
    const GH = AH - 2 * PY;
    const arcId = cm.register(() => {
      ctx.clearRect(0, 0, AW, AH);
      head = (head + 0.55) % N;
      const seg = [];
      for (let t = -5; t <= 17; t++) {
        const f = (head + t + N) % N;
        const a = Math.floor(f) % N;
        const b = (a + 1) % N;
        const r = f - Math.floor(f);
        const p = { x: ring[a].x + (ring[b].x - ring[a].x) * r, y: ring[a].y + (ring[b].y - ring[a].y) * r, j: jit[a] + (jit[b] - jit[a]) * r };
        const s = Math.sin(Math.max(0, Math.min(1, t / 12)) * Math.PI);
        const fade = s * (t < 0 ? (t + 5) / 5 : t > 12 ? (5 - (t - 12)) / 5 : 1);
        seg.push({ x: p.x + p.j * Math.max(0, s), y: p.y + p.j * Math.max(0, s), fade });
      }
      const stroke = (style, lw, alphaK) => {
        for (let t = 0; t < seg.length - 1; t++) {
          ctx.beginPath();
          ctx.moveTo(seg[t].x, seg[t].y);
          ctx.lineTo(seg[t + 1].x, seg[t + 1].y);
          ctx.strokeStyle = style(seg[t].fade * alphaK);
          ctx.lineWidth = lw;
          ctx.lineCap = 'round';
          ctx.lineJoin = 'round';
          ctx.stroke();
        }
      };
      stroke((a) => `rgba(160,190,220,${a.toFixed(3)})`, 5, 0.18);
      stroke((a) => `rgba(180,210,240,${a.toFixed(3)})`, 1.8, 0.4);
      stroke((a) => `rgba(230,240,255,${a.toFixed(2)})`, 0.9, 0.95);
      if (fx.gridAlpha > 0.001) {
        ctx.save();
        ctx.beginPath();
        ctx.rect(PX, PY, GW, GH);
        ctx.clip();
        ctx.strokeStyle = `rgba(220,220,220,${(0.07 * fx.gridAlpha).toFixed(3)})`;
        ctx.lineWidth = 0.4;
        for (let k = 0; k <= 12; k++) {
          const x = PX + (k / 12) * GW;
          ctx.beginPath();
          ctx.moveTo(x, PY);
          ctx.lineTo(x, PY + GH);
          ctx.stroke();
        }
        for (let k = 0; k <= 15; k++) {
          const y = PY + (k / 15) * GH;
          ctx.beginPath();
          ctx.moveTo(PX, y);
          ctx.lineTo(PX + GW, y);
          ctx.stroke();
        }
        ctx.restore();
      }
      if (fx.glitchAlpha > 0.001 && glitches.length) {
        ctx.save();
        ctx.beginPath();
        ctx.rect(PX, PY, GW, GH);
        ctx.clip();
        glitches.forEach((g) => {
          ctx.fillStyle = `rgba(255,255,255,${(g.alpha * fx.glitchAlpha).toFixed(3)})`;
          ctx.fillRect(PX + g.x, PY + g.y * GH, g.w * GW, g.h);
        });
        ctx.restore();
      }
    });
    new IntersectionObserver(([e]) => cm.setActive(arcId, e.isIntersecting), { rootMargin: '64px 0px' }).observe(scene);

    // proximity pulse while dragging near the frame
    let mx = innerWidth / 2;
    let my = innerHeight / 2;
    document.addEventListener('mousemove', (e) => ((mx = e.clientX), (my = e.clientY)));
    const proxId = cm.register(() => {
      if (drag >= 0) {
        const k = keepOut(0, 0);
        outer.classList.toggle('proximity', mx > k.l - 60 && mx < k.r + 60 && my > k.t - 60 && my < k.b + 60);
      } else outer.classList.remove('proximity');
    });

    // connector lines + electric pulse
    const svgs = [];
    const lines = [];
    TEAM.forEach(() => {
      const s = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
      s.style.cssText = 'position:absolute;top:0;left:0;width:100%;height:100%;pointer-events:none;overflow:visible;';
      s.style.zIndex = '2';
      scene.appendChild(s);
      svgs.push(s);
      const l = document.createElementNS('http://www.w3.org/2000/svg', 'line');
      l.setAttribute('stroke', 'rgba(255,255,255,0.1)');
      l.setAttribute('stroke-width', '1');
      s.appendChild(l);
      lines.push(l);
    });
    const pulse = document.createElementNS('http://www.w3.org/2000/svg', 'polyline');
    ['fill:none', 'stroke-linecap:round', 'stroke-linejoin:round', 'opacity:0'].forEach((kv) => {
      const [k, v] = kv.split(':');
      pulse.setAttribute(k, v);
    });
    svgs[0].appendChild(pulse);
    const P = { el: pulse, active: false, t: 0, lineIdx: -1, speed: 0, jitter: [] };
    let lastPulse = 0;
    let visible = false;
    new IntersectionObserver(([e]) => (visible = e.isIntersecting), { threshold: 0 }).observe(scene);
    const hidden = (c) => parseFloat(c.style.opacity) === 0 || c.style.opacity === '0';
    const lineId = cm.register((now) => {
      const sr = scene.getBoundingClientRect();
      const fr = center.getBoundingClientRect();
      const cx = fr.left + fr.width / 2 - sr.left;
      const cy = fr.top + fr.height / 2 - sr.top;
      if (!visible) {
        lines.forEach((l) => l.setAttribute('opacity', '0'));
        P.active = false;
        pulse.setAttribute('opacity', '0');
        linesDrawnOnce = false;
        return;
      }
      if (PHONE && introDone && linesDrawnOnce) return;
      M.forEach((_, i) => {
        const c = cards[i];
        const zi = parseInt(c.style.zIndex) || 5;
        svgs[i].style.zIndex = String(Math.min(zi - 1, 9998));
        if (hidden(c)) return void lines[i].setAttribute('opacity', '0');
        const r = c.getBoundingClientRect();
        lines[i].setAttribute('opacity', '1');
        lines[i].setAttribute('x1', String(r.left + r.width / 2 - sr.left));
        lines[i].setAttribute('y1', String(r.top + r.height / 2 - sr.top));
        lines[i].setAttribute('x2', String(cx));
        lines[i].setAttribute('y2', String(cy));
      });
      if (PHONE && introDone) linesDrawnOnce = true;
      if (!PHONE && now - lastPulse > 800 + 1600 * Math.random()) {
        if (!P.active) {
          const pool = lines.map((_, i) => i).filter((i) => !hidden(cards[i]));
          if (pool.length) {
            P.active = true;
            P.t = 0.02;
            P.lineIdx = pool[Math.floor(Math.random() * pool.length)];
            P.speed = 0.012 + 0.006 * Math.random();
          }
        }
        lastPulse = now;
      }
      if (!P.active) return;
      P.t += P.speed;
      if (P.t >= 1 || hidden(cards[P.lineIdx])) {
        P.active = false;
        pulse.setAttribute('opacity', '0');
        return;
      }
      const fade = P.t < 0.05 ? P.t / 0.05 : P.t > 0.95 ? (1 - P.t) / 0.05 : 1;
      P.jitter = Array.from({ length: 12 }, () => (Math.random() - 0.5) * 1);
      const r = cards[P.lineIdx].getBoundingClientRect();
      const x1 = r.left + r.width / 2 - sr.left;
      const y1 = r.top + r.height / 2 - sr.top;
      const dx = x1 - cx;
      const dy = y1 - cy;
      const len = Math.sqrt(dx * dx + dy * dy);
      const half = (24 / len) * 0.5;
      const a = Math.max(0, P.t - half);
      const b = Math.min(1, P.t + half);
      const nx = -dy / len;
      const ny = dx / len;
      const pts = [];
      for (let k = 0; k <= 6; k++) {
        const t = a + (k / 6) * (b - a);
        const s = Math.sin(((t - a) / (b - a)) * Math.PI);
        const j = 1.5 * P.jitter[k % P.jitter.length] * s;
        pts.push((cx + dx * t + nx * j).toFixed(1) + ',' + (cy + dy * t + ny * j).toFixed(1));
      }
      pulse.setAttribute('points', pts.join(' '));
      pulse.setAttribute('stroke', 'rgba(160,190,220,0.55)');
      pulse.setAttribute('stroke-width', '0.9');
      pulse.setAttribute('opacity', String((0.95 * fade).toFixed(2)));
    });
    loops = { manager: cm, ids: [floatId, arcId, proxId, lineId] };
  });
}
