// /work page lines: three wavy splines run from the logo through every project card down to the
// "Contact Us" button, drawn progressively with scroll (2D canvas). Cards fade in as the line tip
// reaches their dot (spark burst + sound). Hovering a line throws lightning bolts to the other
// lines (three.js additive glow, orthographic camera in page pixels).
import * as THREE from 'three';
import { soundEnabled } from '../core/state.js';

const CORE_COLORS = [0xffffff, 0x88ddff, 0x44aaff, 0x0066ff, 0x00ccff, 0xaaddff, 0x0044cc];
const GLOW_TUBES = [
  { color: 0x000d33, radius: 12, maxOpacity: 0.045 },
  { color: 0x001a66, radius: 7.8, maxOpacity: 0.09 },
  { color: 0x0033aa, radius: 4.8, maxOpacity: 0.14 },
  { color: 0x0055ee, radius: 2.6, maxOpacity: 0.23 },
  { color: 0x44aaff, radius: 1.2, maxOpacity: 0.43 },
  { color: 0xbbddff, radius: 0.4, maxOpacity: 0.63 },
];
const GLOW_LINES = [
  { color: 0x0033cc, maxOpacity: 0.13 },
  { color: 0x3399ff, maxOpacity: 0.27 },
  { color: 0x99ddff, maxOpacity: 0.49 },
];
const SEGS = 9;
const clamp01 = (v) => Math.max(0, Math.min(1, v));
const scrollTop = () => window.scrollY;

function lerpAt(x0, y0, x1, y1, t0, t1, t) {
  if (Math.abs(t1 - t0) < 1e-10) return [x0, y0];
  const a = (t - t0) / (t1 - t0);
  return [x0 + a * (x1 - x0), y0 + a * (y1 - y0)];
}

// Centripetal-style Catmull-Rom (Barry–Goldman) through the control points, 200 samples per span.
function spline(pts) {
  const out = [];
  const n = pts.length - 1;
  const d = [0];
  for (let i = 0; i < n; i++) d.push(d[i] + Math.hypot(pts[i + 1].x - pts[i].x, pts[i + 1].y - pts[i].y));
  for (let i = 0; i < n; i++) {
    const p0 = pts[Math.max(0, i - 1)];
    const p1 = pts[i];
    const p2 = pts[i + 1];
    const p3 = pts[Math.min(n, i + 2)];
    const t0 = d[Math.max(0, i - 1)];
    const t1 = d[i];
    const t2 = d[i + 1];
    const t3 = d[Math.min(n, i + 2)];
    for (let s = 0; s <= 200; s++) {
      if (s === 0 && out.length) continue;
      const t = t1 + (s / 200) * (t2 - t1);
      const [ax, ay] = lerpAt(p0.x, p0.y, p1.x, p1.y, t0, t1, t);
      const [bx, by] = lerpAt(p1.x, p1.y, p2.x, p2.y, t1, t2, t);
      const [cx, cy] = lerpAt(p2.x, p2.y, p3.x, p3.y, t2, t3, t);
      const [dx, dy] = lerpAt(ax, ay, bx, by, t0, t2, t);
      const [ex, ey] = lerpAt(bx, by, cx, cy, t1, t3, t);
      const [x, y] = lerpAt(dx, dy, ex, ey, t1, t2, t);
      out.push({ x, y, nx: 0, ny: 1, t: 0 });
    }
  }
  let len = 0;
  const acc = [0];
  for (let i = 1; i < out.length; i++) {
    len += Math.hypot(out[i].x - out[i - 1].x, out[i].y - out[i - 1].y);
    acc.push(len);
  }
  const L = len || 1;
  for (let i = 0; i < out.length; i++) out[i].t = acc[i] / L;
  for (let i = 0; i < out.length; i++) {
    const a = out[Math.max(0, i - 1)];
    const b = out[Math.min(out.length - 1, i + 1)];
    const dx = b.x - a.x;
    const dy = b.y - a.y;
    const l = Math.hypot(dx, dy) || 1;
    out[i].nx = -dy / l;
    out[i].ny = dx / l;
  }
  return out;
}

export function createPageLines() {
  let canvas = null;
  let ctx = null;
  let glCanvas = null;
  let W = 0;
  let H = 0;
  let renderer = null;
  let scene = null;
  let camera = null;
  let time = 0;
  let bolts = [];
  let clusters = [];
  let cooldown = 0;
  let burstLeft = 0;
  let hovering = false;
  let armed = true;
  let soundPlayed = false;
  let pathA = [];
  let pathB = [];
  let pathC = [];
  let dots = [];
  let startY = 0;
  let endY = 0;
  let anchors = [];
  let prog = 0;
  let progSmooth = 0;
  let flashes = [];
  let wA = [];
  let wB = [];
  let wC = [];
  let mouseX = -9999;
  let mouseY = -9999;
  let touch = false;
  let raf = 0;
  let lastT = 0;
  let cleared = false;
  let lastWidth = 0;

  // ---- spark sound (Web Audio buffer) ----
  let actx = null;
  let buf = null;
  let bufReady = false;
  let loading = false;
  let loopSrc = null;
  let loopGain = null;
  const loadAudio = () => {
    if (actx || loading) return;
    loading = true;
    try {
      actx = new (window.AudioContext || window.webkitAudioContext)();
      fetch('/assets/hero-spark.mp3')
        .then((r) => {
          if (!r.ok) throw Error('fetch failed');
          return r.arrayBuffer();
        })
        .then((b) => actx.decodeAudioData(b))
        .then((b) => {
          buf = b;
          bufReady = true;
        })
        .catch((e) => console.warn('spark audio buffer load failed:', e));
    } catch (e) {
      console.warn('AudioContext failed:', e);
    }
  };
  const stopLoop = (fade = 0.035) => {
    const src = loopSrc;
    const g = loopGain;
    loopSrc = null;
    loopGain = null;
    if (!src || !actx) return;
    try {
      if (g && fade > 0) {
        g.gain.cancelScheduledValues(actx.currentTime);
        g.gain.setValueAtTime(g.gain.value, actx.currentTime);
        g.gain.linearRampToValueAtTime(1e-4, actx.currentTime + fade);
      }
      setTimeout(() => {
        try {
          src.stop();
        } catch {}
      }, Math.max(20, 1000 * fade + 20));
    } catch {
      try {
        src.stop();
      } catch {}
    }
  };
  const withAudio = (fn) => {
    if (!soundEnabled()) return;
    loadAudio();
    const run = () => {
      if (bufReady && actx && buf)
        try {
          fn();
        } catch {}
    };
    actx && actx.state === 'suspended' ? actx.resume().then(run).catch(() => {}) : run();
  };
  const playTouch = () =>
    withAudio(() => {
      const g = actx.createGain();
      g.gain.setValueAtTime(0.22, actx.currentTime);
      const s = actx.createBufferSource();
      s.buffer = buf;
      s.connect(g);
      g.connect(actx.destination);
      s.start(0);
      setTimeout(() => {
        try {
          g.gain.cancelScheduledValues(actx.currentTime);
          g.gain.setValueAtTime(g.gain.value, actx.currentTime);
          g.gain.linearRampToValueAtTime(1e-4, actx.currentTime + 0.04);
          setTimeout(() => {
            try {
              s.stop();
            } catch {}
          }, 60);
        } catch {}
      }, 180);
    });
  const playHover = () =>
    withAudio(() => {
      stopLoop(0.015);
      const g = actx.createGain();
      g.gain.setValueAtTime(0.22, actx.currentTime);
      const s = actx.createBufferSource();
      s.buffer = buf;
      s.connect(g);
      g.connect(actx.destination);
      loopSrc = s;
      loopGain = g;
      s.start(0);
      s.onended = () => {
        if (loopSrc === s) {
          loopSrc = null;
          loopGain = null;
        }
      };
    });
  const unlock = () => {
    if (!soundEnabled()) return;
    loadAudio();
    if (actx && actx.state === 'suspended') actx.resume().catch(() => {});
    UNLOCK.forEach((n) => document.removeEventListener(n, unlock));
  };
  const UNLOCK = ['pointerdown', 'mousedown', 'click', 'wheel', 'keydown', 'touchstart'];
  UNLOCK.forEach((n) => document.addEventListener(n, unlock, { passive: true }));

  // ---- geometry ----
  const wobble = (path, k) => {
    const amp = 0.022 * W;
    const ph = 0.5 * time + 2.1 * k;
    return path.map((p) => {
      let damp = 1;
      for (let i = 0; i < anchors.length; i++) {
        const d = Math.abs(p.t - anchors[i]);
        if (d < 0.03) damp = Math.min(damp, d / 0.03);
      }
      const a = p.t * Math.PI * 32 + ph;
      const n = Math.cos(a) * amp * damp;
      const s = Math.sin(a) * amp * 0.35 * damp;
      return { x: p.x + p.nx * n + -p.ny * s, y: p.y + p.ny * n + p.nx * s, t: p.t };
    });
  };

  const rebuild = () => {
    const cards = [...document.querySelectorAll('.project-card')];
    if (!cards.length) return;
    const st = scrollTop();
    const mid = W / 2;
    const header = document.querySelector('#page-header');
    startY = (header ? Math.max(0, header.getBoundingClientRect().top + st + header.offsetHeight - innerHeight) : Math.max(0, innerHeight)) + 0.5 * H;
    dots = cards.map((el) => {
      const r = (el.querySelector('.card-thumb') || el).getBoundingClientRect();
      return { el, dotX: r.left + r.width / 2, dotY: r.top + st, opacity: 0, touched: false };
    });
    const btn = document.querySelector('#contact-btn');
    const br = btn ? btn.getBoundingClientRect() : null;
    const bx = br ? br.left + br.width / 2 : mid;
    endY = br ? br.top + st : dots[dots.length - 1].dotY + 0.4 * H;
    const rnd = (a, b) => a + Math.random() * (b - a);
    const spread = rnd(0.15, 0.28);
    const lanes = dots.map(() => {
      const c = rnd(0.25, 0.7);
      let [a, b, d] = [c + rnd(-spread, spread), c + rnd(-spread, spread), c + rnd(-spread, spread)].map((v) => Math.max(0.05, Math.min(0.9, v))).sort((x, y) => x - y);
      if (b - a < 0.12) b = a + 0.12;
      if (d - b < 0.12) d = b + 0.12;
      if (d > 0.92) {
        d = 0.92;
        b = Math.min(b, d - 0.12);
        a = Math.min(a, b - 0.12);
      }
      return [a, b, d];
    });
    const A = [{ x: mid, y: startY }];
    const B = [{ x: mid, y: startY }];
    const C = [{ x: mid, y: startY }];
    let prevY = startY;
    dots.forEach((dt, i) => {
      const lane = lanes[i % lanes.length];
      const y = prevY + (dt.dotY - prevY) * 0.5;
      const la = W * lane[0];
      const lb = W * lane[1];
      const lc = W * lane[2];
      A.push({ x: la + (dt.dotX - la) * 0.3, y });
      B.push({ x: lb + (dt.dotX - lb) * 0.3, y });
      C.push({ x: lc + (dt.dotX - lc) * 0.3, y });
      A.push({ x: dt.dotX, y: dt.dotY });
      B.push({ x: dt.dotX, y: dt.dotY });
      C.push({ x: dt.dotX, y: dt.dotY });
      prevY = dt.dotY;
    });
    const y1 = endY - 0.55 * H;
    const y2 = endY - 0.28 * H;
    A.push({ x: 0.08 * W, y: y1 });
    B.push({ x: 0.18 * W, y: y1 });
    C.push({ x: 0.3 * W, y: y1 });
    A.push({ x: 0.12 * W, y: y2 });
    B.push({ x: 0.22 * W, y: y2 });
    C.push({ x: 0.34 * W, y: y2 });
    const y3 = endY - 0.07 * H;
    A.push({ x: bx - 40, y: y3 });
    B.push({ x: bx, y: y3 });
    C.push({ x: bx + 40, y: y3 });
    A.push({ x: bx, y: endY });
    B.push({ x: bx, y: endY });
    C.push({ x: bx, y: endY });
    pathA = spline(A);
    pathB = spline(B);
    pathC = spline(C);
    // Re-map each path's arc-length t so that every card dot is reached at the same scroll progress.
    const ys = dots.map((d) => d.dotY).concat([endY]);
    const span = Math.max(1, endY - startY);
    const map = [{ y: startY, t: 0 }];
    ys.forEach((y) => map.push({ y, t: clamp01((y - startY) / span) }));
    map.push({ y: endY + 1, t: 1 });
    const remap = (path) => {
      let k = 0;
      for (const p of path) {
        while (k < map.length - 2 && p.y > map[k + 1].y) k++;
        const a = map[k];
        const b = map[k + 1];
        const d = b.y - a.y;
        const f = d < 1 ? 0 : clamp01((p.y - a.y) / d);
        p.t = a.t + f * (b.t - a.t);
      }
    };
    remap(pathA);
    remap(pathB);
    remap(pathC);
    anchors = [0, ...ys.map((y) => clamp01((y - startY) / span)), 1];
  };

  const stroke = (path, upto, st) => {
    if (!path.length || upto <= 0 || !ctx) return;
    ctx.save();
    ctx.strokeStyle = 'rgba(48,54,64,1)';
    ctx.lineWidth = 1;
    ctx.lineCap = 'round';
    ctx.lineJoin = 'round';
    ctx.globalAlpha = 1;
    ctx.beginPath();
    let open = false;
    for (let i = 0; i < path.length && !(path[i].t > upto); i++) {
      const x = path[i].x;
      const y = path[i].y - st;
      if (x < -10 || x > W + 10) {
        open = false;
        continue;
      }
      open ? ctx.lineTo(x, y) : (ctx.moveTo(x, y), (open = true));
    }
    if (open) ctx.stroke();
    ctx.restore();
  };

  // ---- three.js bolts ----
  const makeTubes = (layer) => {
    const mat = new THREE.MeshBasicMaterial({ color: layer.color, transparent: true, opacity: 0, depthTest: false, depthWrite: false, blending: THREE.AdditiveBlending });
    const geo = new THREE.CylinderGeometry(layer.radius, layer.radius, 1, 8, 1, true);
    const group = new THREE.Group();
    group.renderOrder = 996;
    group.visible = false;
    const segments = [];
    for (let i = 0; i < SEGS; i++) {
      const m = new THREE.Mesh(geo, mat);
      m.renderOrder = 996;
      m.visible = false;
      group.add(m);
      segments.push(m);
    }
    scene.add(group);
    return { group, segments, material: mat, layer };
  };
  const makeBolt = (isCluster) => {
    const glowTubes = GLOW_TUBES.map(makeTubes);
    const glowLines = GLOW_LINES.map((l) => {
      const pts = new Float32Array(30);
      const geo = new THREE.BufferGeometry();
      geo.setAttribute('position', new THREE.BufferAttribute(pts, 3));
      geo.setDrawRange(0, 10);
      const line = new THREE.Line(geo, new THREE.LineBasicMaterial({ color: l.color, transparent: true, opacity: 0, depthTest: false, depthWrite: false, blending: THREE.AdditiveBlending }));
      line.renderOrder = 998;
      scene.add(line);
      return { line, pts, maxOpacity: l.maxOpacity };
    });
    const geo = new THREE.BufferGeometry();
    geo.setAttribute('position', new THREE.BufferAttribute(new Float32Array(30), 3));
    geo.setDrawRange(0, 10);
    const coreLine = new THREE.Line(geo, new THREE.LineBasicMaterial({ color: 0x88ccff, transparent: true, opacity: 0, depthTest: false, depthWrite: false, blending: THREE.AdditiveBlending, toneMapped: false }));
    coreLine.renderOrder = 999;
    scene.add(coreLine);
    return { pts: [], glowTubes, glowLines, coreLine, life: 0, max: 0, on: false, isCluster };
  };
  const _a = new THREE.Vector3();
  const _b = new THREE.Vector3();
  const _m = new THREE.Vector3();
  const _d = new THREE.Vector3();
  const _q = new THREE.Quaternion();
  const UP = new THREE.Vector3(0, 1, 0);
  const fire = (b, x0, y0, x1, y1) => {
    const dx = x1 - x0;
    const dy = y1 - y0;
    const len = Math.hypot(dx, dy) || 0.001;
    const px = -dy / len;
    const py = dx / len;
    const side = Math.random() > 0.5 ? 1 : -1;
    const pts = [{ x: x0, y: y0 }];
    for (let i = 1; i <= 9; i++) {
      const r = i / 9;
      const j = Math.min(0.18 * len, 10) * (0.5 + 0.8 * Math.random()) * Math.sin(r * Math.PI);
      const bow = Math.min(0.08 * len, 5) * Math.sin(r * Math.PI) * side;
      pts.push({ x: x0 + dx * r + (Math.random() - 0.5) * j * 1.4 + px * bow, y: y0 + dy * r + (Math.random() - 0.5) * j + py * bow * (0.6 + 0.8 * Math.random()) });
    }
    pts.push({ x: x1, y: y1 });
    b.pts = pts;
    b.max = 0.07 + 0.08 * Math.random();
    b.life = b.max;
    b.on = true;
    b.coreLine.material.color.setHex(CORE_COLORS[Math.floor(Math.random() * CORE_COLORS.length)]);
    b.glowTubes.forEach((t) => {
      t.group.visible = true;
      for (let i = 0; i < SEGS; i++) {
        _a.set(pts[i].x, -pts[i].y, 0);
        _b.set(pts[i + 1].x, -pts[i + 1].y, 0);
        const d = _a.distanceTo(_b);
        const seg = t.segments[i];
        if (d < 1e-4) {
          seg.visible = false;
          continue;
        }
        _m.copy(_a).lerp(_b, 0.5);
        _d.copy(_b).sub(_a).normalize();
        _q.setFromUnitVectors(UP, _d);
        seg.position.copy(_m);
        seg.quaternion.copy(_q);
        seg.scale.set(1, d, 1);
        seg.visible = true;
      }
    });
    b.glowLines.forEach((l) => {
      const attr = l.line.geometry.attributes.position;
      for (let i = 0; i <= 9; i++) {
        l.pts[3 * i] = pts[i].x;
        l.pts[3 * i + 1] = -pts[i].y;
        l.pts[3 * i + 2] = 0;
      }
      attr.array.set(l.pts);
      attr.needsUpdate = true;
    });
  };
  const hideBolt = (b) => {
    b.glowTubes.forEach((t) => {
      t.group.visible = false;
      t.material.opacity = 0;
    });
    b.glowLines.forEach((l) => (l.line.material.opacity = 0));
    b.coreLine.material.opacity = 0;
  };
  const drawBolt = (b, st) => {
    const k = b.life / b.max;
    const flick = 0.7 + 0.3 * Math.random();
    const boost = b.isCluster ? 1 : 1.5;
    b.glowTubes.forEach((t) => {
      t.group.position.y = st;
      t.material.opacity = t.layer.maxOpacity * k * flick * (0.9 + 0.1 * Math.random()) * boost;
    });
    b.glowLines.forEach((l) => {
      l.line.position.y = st;
      l.line.material.opacity = l.maxOpacity * k * flick * (0.9 + 0.1 * Math.random()) * boost;
    });
    b.coreLine.material.opacity = Math.min(1, 1.5 * k * flick);
    const attr = b.coreLine.geometry.getAttribute('position');
    const n = Math.min(b.pts.length, attr.count);
    for (let i = 0; i < n; i++) attr.setXYZ(i, b.pts[i].x, -(b.pts[i].y - st), 0);
    b.coreLine.geometry.setDrawRange(0, n);
    attr.needsUpdate = true;
  };
  const stepBolts = (list, dt, st) =>
    list.forEach((b) => {
      if (!b.on) return hideBolt(b);
      b.life -= dt;
      if (b.life <= 0) {
        b.on = false;
        return hideBolt(b);
      }
      drawBolt(b, st);
    });

  const burst = (x, y) => {
    const n = Math.random() > 0.5 ? 1 : 2;
    for (let i = 0; i < n; i++) {
      const a = Math.random() * Math.PI * 2;
      const r = 30 + 30 * Math.random();
      const tx = x + Math.cos(a) * r;
      const ty = y + Math.sin(a) * r;
      for (let k = 0; k < 5; k++) {
        const b = clusters.find((c) => !c.on) || clusters[Math.floor(8 * Math.random())];
        fire(b, x, y, tx, ty);
        b.life += 0.03 * Math.random();
        b.max = b.life;
      }
    }
    flashes.push({ x, y, life: 0.1, maxLife: 0.1 });
  };

  const nearest = (path, mx, my, st) => {
    let best = null;
    let bd = 324;
    for (let i = 0; i < path.length && !(path[i].t > prog); i++) {
      const dy = path[i].y - st - my;
      const dx = path[i].x - mx;
      const d = dx * dx + dy * dy;
      if (d < bd) {
        bd = d;
        best = path[i];
      }
    }
    return best;
  };

  const hover = (st) => {
    if (prog < 0.01) return;
    const paths = [wA, wB, wC];
    let hit = -1;
    let p = null;
    for (let i = 0; i < 3; i++) {
      const n = nearest(paths[i], mouseX, mouseY, st);
      if (n) {
        hit = i;
        p = n;
        break;
      }
    }
    if (p) {
      if (!hovering && armed) {
        hovering = true;
        burstLeft = 5 + Math.floor(2 * Math.random());
        soundPlayed = false;
        armed = false;
      }
      if (cooldown <= 0 && burstLeft > 0) {
        const others = [0, 1, 2].filter((i) => i !== hit).map((i) => paths[i]);
        bolts.forEach((b) => {
          const path = others[Math.floor(Math.random() * others.length)];
          let best = null;
          let bd = Infinity;
          for (let i = 0; i < path.length && !(path[i].t > prog); i++) {
            const d = (path[i].x - p.x) ** 2 + (path[i].y - p.y) ** 2;
            if (d < bd) {
              bd = d;
              best = path[i];
            }
          }
          if (best) fire(b, p.x, p.y, best.x, best.y);
        });
        if (!soundPlayed) {
          playHover();
          soundPlayed = true;
        }
        if (--burstLeft <= 0) stopLoop(0.05);
        cooldown = 0.04 + 0.06 * Math.random();
      }
    } else {
      const was = hovering;
      hovering = false;
      armed = true;
      if (!touch) {
        if (was) stopLoop(0.05);
        burstLeft = 0;
        soundPlayed = false;
      }
    }
  };

  const updateProgress = () => {
    const st = scrollTop();
    if (!pathA.length) {
      prog = 0;
      progSmooth = 0;
      return;
    }
    const a = Math.max(0, startY - 0.5 * H);
    const b = Math.max(a + 1, endY - 0.5 * H);
    const r = clamp01((st - a) / (b - a));
    progSmooth += (r - progSmooth) * 0.14;
    if (r === 0) progSmooth = 0;
    prog = progSmooth;
  };

  const frame = (now) => {
    raf = requestAnimationFrame(frame);
    const dt = Math.min((now - lastT) / 1000, 0.05);
    lastT = now;
    time += dt;
    updateProgress();
    const st = scrollTop();
    const active = bolts.some((b) => b.on) || clusters.some((b) => b.on);
    if (!(prog > 5e-4 || active || flashes.length > 0 || dots.some((d) => d.opacity > 0.001))) {
      if (!cleared && ctx) {
        ctx.clearRect(0, 0, W, H);
        renderer?.clear();
        cleared = true;
      }
      return;
    }
    cleared = false;
    wA = wobble(pathA, 1);
    wB = wobble(pathB, 2.3);
    wC = wobble(pathC, 3.7);
    if (!ctx) return;
    ctx.clearRect(0, 0, W, H);
    ctx.save();
    ctx.beginPath();
    ctx.rect(0, 0, W, H);
    ctx.clip();
    stroke(wA, prog, st);
    stroke(wB, prog, st);
    stroke(wC, prog, st);
    dots.forEach((d) => {
      const y = d.dotY - st;
      if (y < -20 || y > H + 20) return;
      ctx.save();
      ctx.fillStyle = 'rgba(215,215,205,1)';
      ctx.globalAlpha = 0.55;
      ctx.beginPath();
      ctx.arc(d.dotX, y, 1.5, 0, 2 * Math.PI);
      ctx.fill();
      ctx.restore();
    });
    if (prog > 0.005)
      [wA, wB, wC].forEach((path) => {
        if (!path.length) return;
        let tip = path[0];
        for (let i = path.length - 1; i >= 0; i--)
          if (path[i].t <= prog) {
            tip = path[i];
            break;
          }
        const y = tip.y - st;
        if (y < -10 || y > H + 10 || tip.x < 0 || tip.x > W) return;
        ctx.save();
        ctx.fillStyle = 'rgba(200,200,200,1)';
        ctx.globalAlpha = 0.85;
        ctx.beginPath();
        ctx.arc(tip.x, y, 1.5, 0, 2 * Math.PI);
        ctx.fill();
        ctx.restore();
      });
    ctx.restore();
    let reach = startY;
    [wA, wB, wC].forEach((path) => {
      for (let i = path.length - 1; i >= 0; i--)
        if (path[i].t <= prog) {
          if (path[i].y > reach) reach = path[i].y;
          break;
        }
    });
    dots.forEach((d) => {
      const hit = +(reach >= d.dotY);
      if (!d.touched && hit === 1) {
        d.touched = true;
        burst(d.dotX, d.dotY);
        playTouch();
      }
      if (hit === 0) d.touched = false;
      d.opacity += (hit - d.opacity) * 0.09;
      d.el.style.opacity = clamp01(d.opacity).toFixed(3);
    });
    hover(st);
    cooldown = Math.max(0, cooldown - dt);
    stepBolts(bolts, dt, st);
    flashes = flashes.filter((f) => {
      f.life -= dt;
      if (f.life <= 0) return false;
      const k = f.life / f.maxLife;
      const r = Math.max(0.1, 13 * (1 - k));
      const a = 0.75 * k;
      ctx.save();
      const g = ctx.createRadialGradient(f.x, f.y - st, 0, f.x, f.y - st, r);
      g.addColorStop(0, `rgba(200,230,255,${a})`);
      g.addColorStop(0.5, `rgba(40,120,255,${0.5 * a})`);
      g.addColorStop(1, 'rgba(0,0,0,0)');
      ctx.fillStyle = g;
      ctx.beginPath();
      ctx.arc(f.x, f.y - st, r, 0, 2 * Math.PI);
      ctx.fill();
      ctx.restore();
      return true;
    });
    stepBolts(clusters, dt, st);
    renderer.render(scene, camera);
  };

  const resize = () => {
    W = innerWidth;
    H = innerHeight;
    if (canvas) {
      canvas.width = W;
      canvas.height = H;
    }
    if (renderer) {
      renderer.setSize(W, H);
      camera.left = 0;
      camera.right = W;
      camera.top = 0;
      camera.bottom = -H;
      camera.updateProjectionMatrix();
    }
    rebuild();
  };

  document.addEventListener('mousemove', (e) => {
    mouseX = e.clientX;
    mouseY = e.clientY;
    touch = false;
  });
  document.addEventListener('pointerdown', (e) => {
    if (e.pointerType !== 'touch') return;
    mouseX = e.clientX;
    mouseY = e.clientY;
    touch = true;
    hovering = false;
  });
  document.addEventListener('pointermove', (e) => {
    if (e.pointerType !== 'touch') return;
    mouseX = e.clientX;
    mouseY = e.clientY;
    touch = true;
  });
  const up = (e) => {
    if (e.pointerType !== 'touch') return;
    mouseX = -9999;
    mouseY = -9999;
  };
  document.addEventListener('pointerup', up);
  document.addEventListener('pointercancel', up);

  let resizeTimer = 0;
  const init = () => {
    canvas = document.querySelector('#line-canvas');
    glCanvas = document.querySelector('#spark-webgl-canvas');
    if (!canvas || !glCanvas) return;
    if (canvas.parentNode !== document.body) document.body.appendChild(canvas);
    if (glCanvas.parentNode !== document.body) document.body.appendChild(glCanvas);
    if (!renderer) {
      renderer = new THREE.WebGLRenderer({ canvas: glCanvas, antialias: true, alpha: true, powerPreference: 'high-performance' });
      renderer.setPixelRatio(Math.min(devicePixelRatio, 1.5));
      renderer.toneMapping = THREE.ACESFilmicToneMapping;
      renderer.toneMappingExposure = 1.1;
      scene = new THREE.Scene();
      camera = new THREE.OrthographicCamera(0, innerWidth, 0, -innerHeight, 0.1, 100);
      camera.position.z = 10;
      clusters = Array.from({ length: 8 }, () => makeBolt(true));
      bolts = Array.from({ length: 6 }, () => makeBolt(false));
    }
    ctx = canvas.getContext('2d');
    cancelAnimationFrame(raf);
    document.querySelectorAll('.project-card').forEach((c) => {
      c.style.opacity = '0';
      c.style.transition = 'none';
    });
    lastWidth = innerWidth;
    resize();
    if (!init.bound) {
      init.bound = true;
      window.addEventListener('resize', () => {
        clearTimeout(resizeTimer);
        resizeTimer = setTimeout(() => {
          if (innerWidth !== lastWidth) {
            lastWidth = innerWidth;
            resize();
          }
        }, 200);
      });
    }
    raf = requestAnimationFrame((t) => {
      lastT = t;
      raf = requestAnimationFrame(frame);
    });
  };

  return {
    init,
    rebuild,
    resetProg() {
      prog = 0;
      progSmooth = 0;
    },
  };
}
