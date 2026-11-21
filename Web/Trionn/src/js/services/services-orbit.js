// Services hero: six extruded service icons orbit on tilted ellipses, park to the sides, then form a grid
// while scrolling; lines show travelling sparks and weld lightning when touched.
import * as THREE from 'three';
import { SVGLoader } from 'three/examples/jsm/loaders/SVGLoader.js';
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { on, soundEnabled, whenReady } from '../core/state.js';
import { initMarquee } from '../components/marquee.js';

gsap.registerPlugin(ScrollTrigger);

const BOLT_COLORS = [0xffffff, 0x88ddff, 0x44aaff, 0x0066ff, 0x00ccff, 0xaaddff, 0x0044cc];
const GLOW_LINES = [
  { color: 0x0033cc, maxOpacity: 0.07 },
  { color: 0x3399ff, maxOpacity: 0.15 },
  { color: 0x99ddff, maxOpacity: 0.27 },
];
const GLOW_TUBES = [
  { color: 0x000d33, radius: 0.55, maxOpacity: 0.025 },
  { color: 0x001a66, radius: 0.36, maxOpacity: 0.05 },
  { color: 0x0033aa, radius: 0.22, maxOpacity: 0.08 },
  { color: 0x0055ee, radius: 0.12, maxOpacity: 0.13 },
  { color: 0x44aaff, radius: 0.055, maxOpacity: 0.24 },
  { color: 0xbbddff, radius: 0.02, maxOpacity: 0.35 },
];
const ICONS = ['/services-orbit/vector-shape.svg', '/services-orbit/2.svg', '/services-orbit/3.svg', '/services-orbit/4.svg', '/services-orbit/5.svg', '/services-orbit/6.svg'];
const SPINS = [
  { x: 0.12, y: 0.19, z: 0.07 },
  { x: 0.16, y: -0.12, z: 0.09 },
  { x: -0.1, y: 0.15, z: 0.12 },
  { x: 0.14, y: -0.17, z: -0.08 },
  { x: -0.15, y: 0.11, z: 0.14 },
  { x: 0.13, y: -0.16, z: -0.1 },
];
const EXTRUDE = { depth: 0.55, bevelEnabled: true, bevelThickness: 0.008, bevelSize: 0.006, bevelSegments: 1 };
const smooth = (a, b, x) => {
  const t = Math.max(0, Math.min(1, (x - a) / (b - a)));
  return t * t * (3 - 2 * t);
};
const tilt = (x, y, z, ix, iz) => {
  const c = Math.cos(ix);
  const s = Math.sin(ix);
  const y1 = y * c - z * s;
  const z1 = y * s + z * c;
  const c2 = Math.cos(iz);
  const s2 = Math.sin(iz);
  return { x: x * c2 - y1 * s2, y: x * s2 + y1 * c2, z: z1 };
};
const ellipse = (a, rx, ry) => ({ x: Math.cos(a) * rx, y: Math.sin(a) * ry });
const vA = new THREE.Vector3();
const vB = new THREE.Vector3();
const vM = new THREE.Vector3();
const vD = new THREE.Vector3();
const q = new THREE.Quaternion();
const UP = new THREE.Vector3(0, 1, 0);

function createWeld(isSound) {
  let scene = null;
  const bolts = [];
  let cooldown = 0;
  let ctx = null;
  let buf = null;
  let gain = null;
  let ready = false;
  let soundCd = 0;
  let src = null;
  let holdUntil = 0;
  const prime = () => {
    if (ctx) return;
    ctx = new (window.AudioContext || window.webkitAudioContext)();
    gain = ctx.createGain();
    gain.gain.value = 0.12;
    gain.connect(ctx.destination);
    fetch('/services-orbit/spark.mp3')
      .then((r) => r.arrayBuffer())
      .then((b) => ctx.decodeAudioData(b))
      .then((b) => {
        buf = b;
        ready = true;
      })
      .catch(() => {});
  };
  const stopSrc = (force = false) => {
    if ((!force && performance.now() < holdUntil) || !src) return;
    try {
      src.stop(0);
    } catch {}
    try {
      src.disconnect();
    } catch {}
    src = null;
  };
  const canPlay = (force = false) => {
    if (!ctx) prime();
    return !!isSound() && ready && !!buf && !!gain && (force || !(soundCd > 0));
  };
  ['mousedown', 'touchstart', 'pointerdown', 'mousemove'].forEach((ev) => {
    const f = () => {
      prime();
      document.removeEventListener(ev, f);
    };
    document.addEventListener(ev, f);
  });
  const off = (b) => {
    b.line.material.opacity = 0;
    b.glowLines.forEach((g) => (g.line.material.opacity = 0));
    b.glowTubes.forEach((g) => {
      g.group.visible = false;
      g.material.opacity = 0;
    });
    b.travelLight.intensity = 0;
  };
  return {
    init(s) {
      scene = s;
      for (let k = 0; k < 5; k++) {
        const pts = new Float32Array(30);
        const geo = new THREE.BufferGeometry();
        geo.setAttribute('position', new THREE.BufferAttribute(pts, 3));
        geo.setDrawRange(0, 10);
        const line = new THREE.Line(geo, new THREE.LineBasicMaterial({ color: 0x88ccff, transparent: true, opacity: 0, depthTest: false, depthWrite: false, blending: THREE.AdditiveBlending }));
        line.renderOrder = 999;
        s.add(line);
        const glowLines = GLOW_LINES.map((g) => {
          const p = new Float32Array(30);
          const gg = new THREE.BufferGeometry();
          gg.setAttribute('position', new THREE.BufferAttribute(p, 3));
          gg.setDrawRange(0, 10);
          const l = new THREE.Line(gg, new THREE.LineBasicMaterial({ color: g.color, transparent: true, opacity: 0, depthTest: false, depthWrite: false, blending: THREE.AdditiveBlending }));
          l.renderOrder = 998;
          s.add(l);
          return { line: l, pts: p };
        });
        const glowTubes = GLOW_TUBES.map((layer) => {
          const material = new THREE.MeshBasicMaterial({ color: layer.color, transparent: true, opacity: 0, depthTest: false, depthWrite: false, blending: THREE.AdditiveBlending });
          const cyl = new THREE.CylinderGeometry(layer.radius, layer.radius, 1, 8, 1, true);
          const group = new THREE.Group();
          group.renderOrder = 996;
          group.visible = false;
          const segments = [];
          for (let i = 0; i < 9; i++) {
            const m = new THREE.Mesh(cyl, material);
            m.renderOrder = 996;
            m.visible = false;
            group.add(m);
            segments.push(m);
          }
          s.add(group);
          return { group, segments, material, layer };
        });
        const travelLight = new THREE.PointLight(0xaaccff, 0, 14);
        s.add(travelLight);
        bolts.push({ line, pts, glowLines, glowTubes, travelLight, life: 0, maxLife: 0, active: false });
      }
    },
    update(dt) {
      soundCd -= dt;
      cooldown -= dt;
      bolts.forEach((b) => {
        if (!b.active) return off(b);
        b.life -= dt;
        if (b.life <= 0) {
          b.active = false;
          return off(b);
        }
        const k = b.life / b.maxLife;
        const f = 0.7 + 0.3 * Math.random();
        b.line.material.opacity = k * f;
        b.glowLines.forEach((g, n) => (g.line.material.opacity = GLOW_LINES[n].maxOpacity * k * f));
        b.glowTubes.forEach((g) => {
          g.group.visible = true;
          g.material.opacity = g.layer.maxOpacity * k * f * (0.9 + 0.1 * Math.random());
        });
        const idx = 3 * Math.floor((1 - k) * 9);
        b.travelLight.position.set(b.pts[idx], b.pts[idx + 1], b.pts[idx + 2]);
        b.travelLight.intensity = (12 + 8 * Math.random()) * k;
      });
      if (!bolts.some((b) => b.active)) stopSrc();
    },
    triggerAt(from, targets, withSound = true) {
      if (cooldown > 0 || !targets.length || (withSound && isSound() && !canPlay(true))) return false;
      bolts.forEach((b) => {
        const t = targets[Math.floor(Math.random() * targets.length)];
        const to = { x: t.x + (Math.random() - 0.5) * 0.04, y: t.y + (Math.random() - 0.5) * 0.04, z: t.z + 0.06 + 0.08 * Math.random() };
        const dx = to.x - from.x;
        const dy = to.y - from.y;
        const dz = to.z - from.z;
        const len = Math.sqrt(dx * dx + dy * dy + dz * dz) || 0.001;
        b.pts[0] = from.x;
        b.pts[1] = from.y;
        b.pts[2] = from.z;
        const px = -dy / len;
        const py = dx / len;
        const side = Math.random() > 0.5 ? 1 : -1;
        for (let r = 1; r <= 9; r++) {
          const u = r / 9;
          const jit = Math.min(0.65 * len, 0.22) * Math.sin(u * Math.PI);
          const bow = Math.min(0.28 * len, 0.1) * Math.sin(u * Math.PI) * side;
          b.pts[3 * r] = from.x + dx * u + (Math.random() - 0.5) * jit + px * bow;
          b.pts[3 * r + 1] = from.y + dy * u + (Math.random() - 0.5) * jit + py * bow;
          b.pts[3 * r + 2] = from.z + dz * u + (Math.random() - 0.5) * jit * 0.3;
        }
        b.pts[27] = to.x;
        b.pts[28] = to.y;
        b.pts[29] = to.z;
        const pa = b.line.geometry.attributes.position;
        pa.array.set(b.pts);
        pa.needsUpdate = true;
        b.line.material.color.setHex(BOLT_COLORS[Math.floor(Math.random() * BOLT_COLORS.length)]);
        b.glowLines.forEach((g) => {
          const ga = g.line.geometry.attributes.position;
          ga.array.set(b.pts);
          ga.needsUpdate = true;
        });
        b.glowTubes.forEach((tube) => {
          tube.group.visible = true;
          tube.material.opacity = 0;
          for (let r = 0; r < 9; r++) {
            vA.set(b.pts[3 * r], b.pts[3 * r + 1], b.pts[3 * r + 2]);
            vB.set(b.pts[(r + 1) * 3], b.pts[(r + 1) * 3 + 1], b.pts[(r + 1) * 3 + 2]);
            const d = vA.distanceTo(vB);
            const seg = tube.segments[r];
            if (d < 1e-4) {
              seg.visible = false;
              continue;
            }
            vM.copy(vA).lerp(vB, 0.5);
            vD.copy(vB).sub(vA).normalize();
            q.setFromUnitVectors(UP, vD);
            seg.position.copy(vM);
            seg.quaternion.copy(q);
            seg.scale.set(1, d, 1);
            seg.visible = true;
          }
        });
        b.maxLife = 0.05 + 0.09 * Math.random();
        b.life = b.maxLife;
        b.active = true;
      });
      let played = false;
      if (withSound && canPlay(true)) {
        if (ctx.state === 'suspended') ctx.resume().catch(() => {});
        else
          try {
            stopSrc(true);
            const s = ctx.createBufferSource();
            s.buffer = buf;
            s.playbackRate.value = 0.75 + 0.5 * Math.random();
            s.connect(gain);
            s.onended = () => src === s && (src = null);
            src = s;
            s.start(0);
            soundCd = 0.25;
            holdUntil = performance.now() + 360;
            played = true;
          } catch {
            src = null;
          }
      }
      cooldown = 0.04 + 0.06 * Math.random();
      return !withSound || played || !isSound();
    },
    stopAll() {
      stopSrc(true);
      bolts.forEach((b) => {
        b.active = false;
        b.life = 0;
        off(b);
      });
      cooldown = 0;
    },
    primeAudio() {
      prime();
      if (ctx?.state === 'suspended') ctx.resume().catch(() => {});
    },
  };
}

export function initServicesOrbit() {
  const scope = document.getElementById('services-orbit-scope-v2');
  if (!scope) return;
  const canvas = scope.querySelector('#main-canvas-services-v2');
  const canvasWrap = scope.querySelector('[data-orbit-canvas-wrap]');
  const sec3 = scope.querySelector('#sec3-v2');
  const sec4 = scope.querySelector('#sec4-v2');
  const list = scope.querySelector('.srv-list');
  const stripes = [...sec3.querySelectorAll('[data-orbit-stripe]')];
  initMarquee(sec3.querySelector('[data-marquee]'), { gap: 0, speed: 0.8 });
  let sound = soundEnabled();
  let paused = false;
  const api = { primeWoosh: () => {}, muteWoosh: () => {} };
  on('trionn-sound:change', ({ detail }) => {
    sound = detail.enabled;
    sound ? api.primeWoosh() : api.muteWoosh();
  });
  // list label hover colour
  const lis = [...list.querySelectorAll('li')];
  lis.forEach((li) => {
    const set = (v) => lis.forEach((o) => (o.style.color = v && o === li ? '#e8e8e8' : '#666666'));
    li.addEventListener('mouseenter', () => set(true));
    li.addEventListener('mouseleave', () => set(false));
    li.addEventListener('focus', () => set(true));
    li.addEventListener('blur', () => set(false));
  });

  whenReady(() => {
    let W = innerWidth;
    let H = innerHeight;
    let mobile = W <= 768 || W < H;
    const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: false, powerPreference: 'low-power' });
    renderer.setSize(W, H);
    renderer.setPixelRatio(innerWidth < 768 ? 1 : Math.min(window.devicePixelRatio, 1.5));
    renderer.setClearColor(0x0a0a0a, 1);
    renderer.toneMapping = THREE.ACESFilmicToneMapping;
    renderer.toneMappingExposure = 1.1;
    const scene = new THREE.Scene();
    scene.background = new THREE.Color(0x0a0a0a);
    scene.fog = new THREE.Fog(0x0a0a0a, 40, 80);
    const camera = new THREE.PerspectiveCamera(42, W / H, 0.1, 200);
    camera.position.set(0, 0, mobile ? 18 : 28);
    const tweens = new Set();
    let tweensPaused = false;
    const track = (t) => {
      tweens.add(t);
      const done = () => tweens.delete(t);
      t.eventCallback('onComplete', done);
      t.eventCallback('onInterrupt', done);
      if (tweensPaused) t.pause();
      return t;
    };
    const ambient = new THREE.AmbientLight(0x2a3040, 1.8);
    scene.add(ambient);
    const key = new THREE.DirectionalLight(0xffffff, 1.4);
    key.position.set(4, 5, 4);
    scene.add(key);
    [
      [0x8899aa, 0.6, -4, 1, -2],
      [0xccddee, 0.9, 0, -3, -5],
      [0x8899aa, 0.6, -3, 2, 6],
      [0xaabbcc, 0.6, 0, 8, 2],
      [0x6677aa, 0.7, 0, 0, -8],
      [0x6677aa, 0.6, -8, 0, 0],
      [0x6677aa, 0.6, 8, 0, 0],
      [0x6677aa, 0.6, 0, -8, 0],
    ].forEach(([c, i, x, y, z]) => {
      const l = new THREE.DirectionalLight(c, i);
      l.position.set(x, y, z);
      scene.add(l);
    });
    const p1 = new THREE.PointLight(0xff3300, 4, 55);
    const p2 = new THREE.PointLight(0xff2200, 3, 50);
    const p3 = new THREE.PointLight(0xff5500, 2, 40);
    scene.add(p1, p2, p3);
    const cubeRT = new THREE.WebGLCubeRenderTarget(128, { format: THREE.RGBFormat, generateMipmaps: true, minFilter: THREE.LinearMipmapLinearFilter });
    const cubeCam = new THREE.CubeCamera(0.1, 200, cubeRT);
    scene.add(cubeCam);
    const metal = (c) => new THREE.MeshPhysicalMaterial({ color: c, emissive: 0x0a0c10, emissiveIntensity: 0.08, metalness: 1, roughness: 0.12, clearcoat: 1, clearcoatRoughness: 0.06, envMap: cubeRT.texture, envMapIntensity: 1.8, side: THREE.DoubleSide });
    const mats = [metal(0x3a3d42), metal(0x2e3136), metal(0x44474c)];
    const tune = () => {
      if (mobile) {
        ambient.intensity = 3.8;
        key.intensity = 2.8;
        mats.forEach((m) => Object.assign(m, { emissiveIntensity: 0.35, roughness: 0.11, envMapIntensity: 3.4 }));
      } else if (W <= 1440) {
        ambient.intensity = 3.5;
        key.intensity = 2.6;
        mats.forEach((m) => Object.assign(m, { emissiveIntensity: 0.32, roughness: 0.12, envMapIntensity: 3.2 }));
      } else {
        ambient.intensity = 3;
        key.intensity = 2.2;
        mats.forEach((m) => Object.assign(m, { emissiveIntensity: 0.25, roughness: 0.12, envMapIntensity: 2.8 }));
      }
    };
    tune();
    const hoverMat = new THREE.MeshPhysicalMaterial({ color: 0x7a5f55, emissive: 0x0a0c10, emissiveIntensity: 0.08, metalness: 1, roughness: 0.1, clearcoat: 1, clearcoatRoughness: 0.05, envMap: cubeRT.texture, envMapIntensity: 2.4, side: THREE.DoubleSide });
    const edgeA = new THREE.LineBasicMaterial({ color: 0x444444, transparent: true, opacity: 0.1 });
    const edgeB = new THREE.LineBasicMaterial({ color: 0x555555, transparent: true, opacity: 0.06 });
    const ORBIT_BASE = { incX: -0.18, incZ: 0, speed: -0.25 };
    let orbit = { rx: mobile ? 4 : W <= 1440 ? 13 : 19, ry: mobile ? 1.4 : W <= 1440 ? 4.5 : 6.5, ...ORBIT_BASE };
    let gap = mobile ? 0.45 : 1.3;
    let grid = {};
    const measure = () => {
      orbit = { rx: mobile ? 4 : W <= 1440 ? 13 : 19, ry: mobile ? 1.4 : W <= 1440 ? 4.5 : 6.5, ...ORBIT_BASE };
      gap = mobile ? 0.45 : 1.3;
      const halfH = 28 * Math.tan((42 * Math.PI) / 180 / 2);
      const halfW = (W / H) * halfH;
      const px = halfH / (H / 2);
      const gg = mobile ? 16 * px : W <= 1440 ? 0.576 : 1.68;
      grid = {
        SIDE_STEP: mobile ? 1.8239999999999998 : 5.28,
        GRID_STEP: mobile ? 1.44 + gg : 4.8 + gg,
        ROW_TOP_Y: mobile ? 0.792 : 3.84,
        ROW_BOTTOM_Y: mobile ? -0.792 : -3.84,
        PARK_LEFT: mobile ? -(0.55 * halfW) : -(halfW - 4.08),
        PARK_RIGHT: mobile ? 0.55 * halfW : halfW - 4.08,
      };
    };
    measure();
    const root = new THREE.Group();
    scene.add(root);
    const ringPts = (yOff, rev) => {
      const pts = [];
      for (let i = 0; i < 361; i++) {
        const e = ellipse(Math.PI + (i / 360) * Math.PI * 2 * (rev ? -1 : 1), orbit.rx, orbit.ry);
        const p = tilt(e.x, e.y + yOff, 0, orbit.incX, orbit.incZ);
        pts.push(new THREE.Vector3(p.x, p.y, p.z));
      }
      return pts;
    };
    const ring = (yOff, rev) => {
      const g = new THREE.BufferGeometry().setFromPoints(ringPts(yOff, rev));
      g.setDrawRange(0, 0);
      const l = new THREE.Line(g, new THREE.LineBasicMaterial({ color: 0x3a4658, transparent: true, opacity: 0 }));
      root.add(l);
      return l;
    };
    const sparkLayers = (yOff, rev) => {
      const pts = ringPts(yOff, rev);
      return [
        { color: 0x1133cc, opacity: 0.55, lenMult: 1 },
        { color: 0xcc3300, opacity: 0.75, lenMult: 0.65 },
        { color: 0xff7722, opacity: 0.9, lenMult: 0.3 },
      ].map((c) => {
        const g = new THREE.BufferGeometry().setFromPoints(pts);
        g.setDrawRange(0, 0);
        const l = new THREE.Line(g, new THREE.LineBasicMaterial({ color: c.color, transparent: true, opacity: 0 }));
        l._maxOp = c.opacity;
        l._lenMult = c.lenMult;
        return l;
      });
    };
    let rA = ring(gap, false);
    let rB = ring(-gap, true);
    let rC = ring(0, false);
    const sparks = [
      { layers: sparkLayers(gap, false), refLine: null, progress: 0, active: false, timer: 4 * Math.random(), startPt: 0 },
      { layers: sparkLayers(-gap, true), refLine: null, progress: 0, active: false, timer: 4 * Math.random() + 1.5, startPt: 0 },
      { layers: sparkLayers(0, false), refLine: null, progress: 0, active: false, timer: 4 * Math.random() + 0.8, startPt: 0 },
    ];
    const linkSparks = () =>
      sparks.forEach((s, i) => {
        s.refLine = [rA, rB, rC][i];
        s.layers.forEach((l) => root.add(l));
      });
    linkSparks();
    const icons = ICONS.map((_, i) => {
      const group = new THREE.Group();
      group.visible = false;
      root.add(group);
      const side = Math.floor(4 * Math.random());
      const introPos =
        side === 0
          ? new THREE.Vector3((Math.random() - 0.5) * 30, 28, (Math.random() - 0.5) * 10)
          : side === 1
            ? new THREE.Vector3((Math.random() - 0.5) * 30, -28, (Math.random() - 0.5) * 10)
            : side === 2
              ? new THREE.Vector3(28, (Math.random() - 0.5) * 20, (Math.random() - 0.5) * 10)
              : new THREE.Vector3(-28, (Math.random() - 0.5) * 20, (Math.random() - 0.5) * 10);
      return {
        group, phase: (i / 6) * Math.PI * 2, spin: SPINS[i], spinBoost: 1, accRot: { x: 0, y: 0, z: 0 },
        rotOffset: { x: Math.random() * Math.PI * 2, y: Math.random() * Math.PI * 2, z: Math.random() * Math.PI * 2 },
        ready: false, isHovered: false, returning: false, lerpT: 1, introPos, introDelay: 0.28 * i, introDone: false,
        parkSide: 0, parkSideSet: false, parkSlot: 0, parkOrbitX: 0, parkOrbitY: 0, parkOrbitZ: 0,
      };
    });
    const loader = new SVGLoader();
    ICONS.forEach((url, idx) =>
      fetch(url)
        .then((r) => r.text())
        .then((txt) => {
          const data = loader.parse(txt);
          const shapes = [];
          data.paths.forEach((p) => shapes.push(...(SVGLoader.createShapes(p) || [])));
          if (!shapes.length) return;
          let minX = Infinity;
          let minY = Infinity;
          let maxX = -Infinity;
          let maxY = -Infinity;
          shapes.forEach((s) =>
            s.getPoints(40).forEach((p) => {
              minX = Math.min(minX, p.x);
              minY = Math.min(minY, p.y);
              maxX = Math.max(maxX, p.x);
              maxY = Math.max(maxY, p.y);
            }),
          );
          const h = maxY - minY || 1;
          const cx = (minX + maxX) / 2;
          const cy = (minY + maxY) / 2;
          const k = 4.8 / h;
          const m3 = new THREE.Matrix3().set(k, 0, -cx * k, 0, -k, cy * k, 0, 0, 1);
          const icon = icons[idx];
          const mat = mats[idx % mats.length];
          const xform = (shape, m) => {
            const c = shape.clone();
            c.curves.forEach((cv) => {
              cv.v0 && cv.v0.applyMatrix3(m);
              cv.v1 && cv.v1.applyMatrix3(m);
              cv.v2 && cv.v2.applyMatrix3(m);
              cv.v3 && cv.v3.applyMatrix3(m);
              if (cv.aX !== undefined || cv.aY !== undefined) {
                const v = new THREE.Vector3(cv.aX || 0, cv.aY || 0, 1).applyMatrix3(m);
                cv.aX = v.x;
                cv.aY = v.y;
                if (cv.xRadius !== undefined) cv.xRadius *= Math.abs(m.elements[0]);
                if (cv.yRadius !== undefined) cv.yRadius *= Math.abs(m.elements[4]);
              }
            });
            c.currentPoint && c.currentPoint.applyMatrix3(m);
            if (c.holes?.length) c.holes = c.holes.map((hh) => xform(hh, m));
            return c;
          };
          shapes.forEach((shape) => {
            const geo = new THREE.ExtrudeGeometry(xform(shape, m3), EXTRUDE);
            geo.computeBoundingBox();
            const pos = geo.attributes.position.array;
            const nor = geo.attributes.normal.array;
            const tris = pos.length / 9;
            const buckets = {};
            for (let t = 0; t < tris; t++) {
              const o = 9 * t;
              const key = `${Math.round(10 * nor[o]) / 10},${Math.round(10 * nor[o + 1]) / 10},${Math.round(10 * nor[o + 2]) / 10}`;
              (buckets[key] ||= { tris: [] }).tris.push(t);
            }
            const parts = [];
            Object.values(buckets).forEach((b) => {
              if (!b.tris.length) return;
              const P = [];
              const N = [];
              b.tris.forEach((t) => {
                const o = 9 * t;
                for (let k2 = 0; k2 < 9; k2++) {
                  P.push(pos[o + k2]);
                  N.push(nor[o + k2]);
                }
              });
              const g = new THREE.BufferGeometry();
              g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(P), 3));
              g.setAttribute('normal', new THREE.BufferAttribute(new Float32Array(N), 3));
              parts.push(g);
            });
            if (parts.length === 1) icon.group.add(new THREE.Mesh(parts[0], mat));
            else if (parts.length > 1) {
              let total = 0;
              parts.forEach((g) => (total += 3 * g.attributes.position.count));
              const P = new Float32Array(total);
              const N = new Float32Array(total);
              let off = 0;
              parts.forEach((g) => {
                P.set(g.attributes.position.array, off);
                N.set(g.attributes.normal.array, off);
                off += g.attributes.position.array.length;
              });
              const merged = new THREE.BufferGeometry();
              merged.setAttribute('position', new THREE.BufferAttribute(P, 3));
              merged.setAttribute('normal', new THREE.BufferAttribute(N, 3));
              parts.forEach((g) => g.dispose());
              icon.group.add(new THREE.Mesh(merged, mat));
            }
            const edges = new THREE.EdgesGeometry(geo, 8);
            geo.dispose();
            icon.group.add(new THREE.LineSegments(edges, edgeA));
            const e2 = new THREE.LineSegments(edges, edgeB);
            e2.scale.set(1.004, 1.004, 1.004);
            icon.group.add(e2);
          });
          icon.ready = true;
        })
        .catch((e) => console.warn('SVG fail', url, e)),
    );

    const clock = new THREE.Clock();
    const ray = new THREE.Raycaster();
    const setMat = (icon, m) => icon.group.traverse((o) => o.isMesh && (o.material = m));
    let grabbing = false;
    let grabIdx = -1;
    let mxN = 0;
    let myN = 0;
    let rotZ = 0;
    let rotX = 0;
    let px = -9999;
    let py = -9999;
    let moved = false;
    let moveAt = 0;
    let touch = false;
    document.addEventListener('mousedown', (e) => {
      ray.setFromCamera(new THREE.Vector2((e.clientX / W) * 2 - 1, -((e.clientY / H) * 2 - 1)), camera);
      const meshes = [];
      icons.forEach((ic, i) => ic.group.traverse((o) => o.isMesh && meshes.push({ obj: o, idx: i })));
      const hit = ray.intersectObjects(meshes.map((m) => m.obj), false);
      if (hit.length) {
        const f = meshes.find((m) => m.obj === hit[0].object);
        if (f) {
          grabbing = true;
          grabIdx = f.idx;
          icons[f.idx].spinBoost = 12;
        }
      }
    });
    document.addEventListener('mousemove', (e) => {
      if (grabbing && grabIdx >= 0) icons[grabIdx].spinBoost = 12;
      mxN = (e.clientX / W - 0.5) * 2;
      myN = (e.clientY / H - 0.5) * 2;
      px = e.clientX;
      py = e.clientY;
      moved = true;
      moveAt = performance.now();
    });
    document.addEventListener('mouseup', () => {
      grabbing = false;
      grabIdx = -1;
    });
    lis.forEach((li, i) => {
      li.addEventListener('mouseenter', () => {
        if (!icons[i]?.ready) return;
        const ic = icons[i];
        const s = matchMedia('(max-width: 767px)').matches ? 0.6 : 1.5;
        ic.isHovered = true;
        ic.returning = false;
        ic.spinBoost = 8;
        gsap.killTweensOf(ic.group.position);
        gsap.killTweensOf(ic.group.scale);
        track(gsap.to(ic.group.position, { x: 0, y: 0, z: 0, duration: 0.7, ease: 'power3.out' }));
        track(gsap.to(ic.group.scale, { x: s, y: s, z: s, duration: 0.7, ease: 'power3.out' }));
        setMat(ic, hoverMat);
      });
      li.addEventListener('mouseleave', () => {
        if (!icons[i]?.ready) return;
        const ic = icons[i];
        ic.isHovered = false;
        ic.returning = true;
        ic.lerpT = 0;
        gsap.killTweensOf(ic.group.scale);
        track(gsap.to(ic.group.scale, { x: 1, y: 1, z: 1, duration: 0.5, ease: 'power3.out' }));
        setMat(ic, mats[i % mats.length]);
      });
    });
    const weld = createWeld(() => sound);
    weld.init(scene);
    // woosh ambience
    let wctx = null;
    let wbuf = null;
    let wsrc = null;
    let wgain = null;
    let wready = false;
    let wplaying = false;
    const wInit = () => {
      if (wctx) return;
      wctx = new (window.AudioContext || window.webkitAudioContext)();
      wgain = wctx.createGain();
      wgain.gain.value = 0;
      wgain.connect(wctx.destination);
      fetch('/services-orbit/woosh.mp3')
        .then((r) => r.arrayBuffer())
        .then((b) => wctx.decodeAudioData(b))
        .then((b) => {
          wbuf = b;
          wready = true;
          if (sound) wStart();
        })
        .catch(() => {});
    };
    const wStart = () => {
      if (!sound || !wready || wplaying || !wctx || !wgain || !wbuf) return;
      if (wctx.state === 'suspended') wctx.resume();
      wsrc = wctx.createBufferSource();
      wsrc.buffer = wbuf;
      wsrc.loop = true;
      wsrc.connect(wgain);
      wsrc.start(0);
      wplaying = true;
    };
    api.primeWoosh = () => {
      wInit();
      weld.primeAudio();
      if (wctx && wready && sound && !wplaying) wStart();
    };
    api.muteWoosh = () => {
      if (wgain && wctx) wgain.gain.setTargetAtTime(0, wctx.currentTime, 0.2);
      const s = wsrc;
      wsrc = null;
      wplaying = false;
      setTimeout(() => {
        try {
          s?.stop();
        } catch {}
      }, 400);
    };
    if (sound) api.primeWoosh();
    ['mousedown', 'touchstart', 'pointerdown'].forEach((ev) => {
      const f = () => {
        if (sound) wInit();
        document.removeEventListener(ev, f);
      };
      document.addEventListener(ev, f);
    });
    setTimeout(() => {
      icons.forEach((ic) => (ic.group.visible = false));
      cubeCam.update(renderer, scene);
      icons.forEach((ic) => (ic.group.visible = true));
    }, 500);

    let welding = false;
    let burstLeft = 0;
    let burstGap = 0;
    let weldFrom = null;
    let weldTo = null;
    let weldSoundDone = false;
    let weldCd = 0;
    let stopped = false;
    let lastT = 0;
    let dt = 0.016;
    let lastProg = 0;
    const screenPts = (line, n) => {
      const pa = line.geometry.attributes.position;
      if (!pa) return [];
      const cnt = line.geometry.drawRange.count;
      if (cnt < 2) return [];
      const step = Math.max(1, Math.floor(cnt / n));
      const out = [];
      const v = new THREE.Vector3();
      for (let i = 0; i < cnt; i += step) {
        v.set(pa.getX(i), pa.getY(i), pa.getZ(i)).applyMatrix4(line.matrixWorld);
        const p = v.clone().project(camera);
        out.push({ sx: (0.5 * p.x + 0.5) * W, sy: (-(0.5 * p.y) + 0.5) * H, wx: v.x, wy: v.y, wz: v.z });
      }
      return out;
    };
    document.addEventListener('pointermove', (e) => {
      if (e.pointerType === 'touch') {
        px = e.clientX;
        py = e.clientY;
        moved = true;
        moveAt = performance.now();
        touch = true;
        return;
      }
      px = e.clientX;
      py = e.clientY;
      moved = true;
      moveAt = performance.now();
      touch = false;
    });
    document.addEventListener('pointerleave', (e) => {
      if (e.pointerType === 'touch') return;
      px = -9999;
      py = -9999;
      moved = false;
      touch = false;
      if (welding) {
        welding = false;
        burstLeft = 0;
        burstGap = 0;
        weldFrom = null;
        weldTo = null;
        weldSoundDone = false;
        weld.stopAll();
      }
    });
    document.addEventListener('pointerdown', (e) => {
      if (e.pointerType !== 'touch') return;
      px = e.clientX;
      py = e.clientY;
      moved = true;
      moveAt = performance.now();
      touch = true;
      welding = false;
    });
    const touchEnd = (e) => {
      if (e.pointerType !== 'touch') return;
      px = -9999;
      py = -9999;
      moved = false;
    };
    document.addEventListener('pointerup', touchEnd);
    document.addEventListener('pointercancel', touchEnd);

    const frame = () => {
      if (document.hidden || paused) {
        if (!tweensPaused) {
          tweensPaused = true;
          tweens.forEach((t) => t.pause());
        }
        if (!stopped) {
          stopped = true;
          weld.stopAll();
          if (wgain && wctx) wgain.gain.setTargetAtTime(0, wctx.currentTime, 0.15);
        }
        return;
      }
      if (tweensPaused) {
        tweensPaused = false;
        tweens.forEach((t) => t.resume());
      }
      stopped = false;
      const scroll = scrollY;
      const t = clock.getElapsedTime();
      const step = t - lastT;
      lastT = t;
      dt += (Math.min(step, 0.033) - dt) * 0.1;
      const anchorTop = Math.max(sec4.getBoundingClientRect().top + scroll, 1e-6);
      const g = Math.min(Math.max(scroll / anchorTop, 0), 1);
      const park = smooth(0.1, 0.22, g);
      const form = smooth(0.38, 0.4, g);
      const back = g < lastProg;
      lastProg = g;
      const draw = Math.max(0, Math.min((t - 0.3) / 3.2, 1));
      const shrink = smooth(0.1, 0.23, g);
      const twist = shrink * Math.PI * 0.55;
      const sc = 1 - 0.6 * shrink;
      const count = Math.max(0, Math.ceil(draw * draw * (3 - 2 * draw) * 361) - Math.ceil(361 * shrink));
      rA.geometry.setDrawRange(0, count);
      rB.geometry.setDrawRange(0, count);
      rC.geometry.setDrawRange(0, count);
      rA.rotation.z = twist;
      rB.rotation.z = -twist;
      rC.rotation.z = 0.5 * twist;
      const s97 = 0.97 * sc;
      rA.scale.set(s97, s97, s97);
      rB.scale.set(s97, s97, s97);
      rC.scale.set(sc, sc, sc);
      rA.material.opacity = 0.28;
      rB.material.opacity = 0.28;
      rC.material.opacity = 0.28;
      if (count > 10 && shrink < 0.05)
        sparks.forEach((s) => {
          s.timer -= dt;
          if (!s.active && s.timer <= 0) {
            s.active = true;
            s.progress = 0;
            s.startPt = Math.floor(Math.random() * Math.max(1, count - 12));
          }
          if (s.active && s.refLine) {
            s.progress += 280 * dt;
            const f = 0.85 + 0.15 * Math.random();
            s.layers.forEach((l) => {
              const n = Math.ceil(12 * l._lenMult);
              const a = s.startPt + Math.floor(s.progress) + Math.floor(12 * (1 - l._lenMult) * 0.5);
              const b = Math.min(a + n, count);
              l.geometry.setDrawRange(a, Math.max(0, b - a));
              l.material.opacity = l._maxOp * f;
              l.rotation.copy(s.refLine.rotation);
              l.scale.copy(s.refLine.scale);
            });
            if (s.startPt + Math.floor(s.progress) + 12 >= count || s.progress > 361) {
              s.active = false;
              s.layers.forEach((l) => {
                l.material.opacity = 0;
                l.geometry.setDrawRange(0, 0);
              });
              s.timer = 2 + 5 * Math.random();
            }
          } else
            s.layers.forEach((l) => {
              l.material.opacity = 0;
              l.geometry.setDrawRange(0, 0);
            });
        });
      else
        sparks.forEach((s) =>
          s.layers.forEach((l) => {
            l.material.opacity = 0;
            l.geometry.setDrawRange(0, 0);
          }),
        );
      const slots = { '-1': 0, 1: 0 };
      const { SIDE_STEP, GRID_STEP, ROW_TOP_Y, ROW_BOTTOM_Y, PARK_LEFT, PARK_RIGHT } = grid;
      icons.forEach((ic) => {
        const ang = t * orbit.speed + ic.phase;
        const op = tilt(Math.cos(ang) * orbit.rx, Math.sin(ang) * orbit.ry, 0, orbit.incX, orbit.incZ);
        if (park > 0 && !ic.parkSideSet) {
          ic.parkSide = op.x >= 0 ? 1 : -1;
          const n = slots[String(ic.parkSide)] || 0;
          ic.parkSlot = n;
          slots[String(ic.parkSide)] = n + 1;
          ic.parkOrbitX = op.x;
          ic.parkOrbitY = op.y;
          ic.parkOrbitZ = op.z;
          ic.parkSideSet = true;
        } else if (ic.parkSideSet) slots[String(ic.parkSide)] = Math.max(slots[String(ic.parkSide)] || 0, ic.parkSlot + 1);
        if (park === 0 && ic.parkSideSet) {
          ic.parkSideSet = false;
          ic.parkSlot = 0;
        }
        const pxw = ic.parkSide >= 0 ? PARK_RIGHT : PARK_LEFT;
        const pyw = (ic.parkSlot - 1) * SIDE_STEP;
        const row = ic.parkSide >= 0 ? 'bottom' : 'top';
        const col = ic.parkSide < 0 ? 2 - ic.parkSlot : ic.parkSlot;
        let x;
        let y;
        let z = 0;
        if (form > 0) {
          const to = row === 'top' ? { x: (col - 1) * GRID_STEP, y: ROW_TOP_Y } : { x: (col - 1) * GRID_STEP, y: ROW_BOTTOM_Y };
          const d = 0.28 * ic.parkSlot;
          const span = 1 - d;
          const k = span > 0 ? Math.max(0, Math.min(1, (form - d) / span)) : 0;
          const e = k * k * (3 - 2 * k);
          x = pxw + (to.x - pxw) * e;
          y = pyw + (to.y - pyw) * e;
        } else if (park > 0) {
          let k = park;
          if (back) {
            const d = (2 - ic.parkSlot) * 0.28;
            const span = 1 - d;
            k = span > 0 ? Math.max(0, Math.min(1, (park - (1 - park) * d) / span)) : park;
            k = k * k * (3 - 2 * k);
          }
          ic.parkOrbitX += (op.x - ic.parkOrbitX) * 0.008;
          ic.parkOrbitY += (op.y - ic.parkOrbitY) * 0.008;
          ic.parkOrbitZ += (op.z - ic.parkOrbitZ) * 0.008;
          x = ic.parkOrbitX + (pxw - ic.parkOrbitX) * k;
          y = ic.parkOrbitY + (pyw - ic.parkOrbitY) * k;
          z = ic.parkOrbitZ * (1 - k);
        } else {
          x = op.x;
          y = op.y;
          z = op.z;
        }
        const target = new THREE.Vector3(x, y, z);
        if (ic.introDone) {
          if (ic.isHovered) {
            /* held at center by tween */
          } else if (ic.returning) {
            ic.lerpT = Math.min(ic.lerpT + 0.045, 1);
            const e = ic.lerpT * ic.lerpT * (3 - 2 * ic.lerpT);
            ic.group.position.x += (target.x - ic.group.position.x) * e * 0.12;
            ic.group.position.y += (target.y - ic.group.position.y) * e * 0.12;
            ic.group.position.z += (target.z - ic.group.position.z) * e * 0.12;
            if ((ic.group.position.x - target.x) ** 2 + (ic.group.position.y - target.y) ** 2 < 0.01) {
              ic.returning = false;
              ic.group.position.copy(target);
            }
          } else {
            ic.group.position.x += (target.x - ic.group.position.x) * 0.055;
            ic.group.position.y += (target.y - ic.group.position.y) * 0.055;
            ic.group.position.z += (target.z - ic.group.position.z) * 0.055;
          }
        } else {
          const tt = t - ic.introDelay;
          if (tt < 0) ic.group.visible = false;
          else {
            ic.group.visible = true;
            const r = Math.min(tt / 1.4, 1);
            ic.group.position.lerpVectors(ic.introPos, target, r * r * (3 - 2 * r));
            if (r >= 1) ic.introDone = true;
          }
        }
        if (ic.spinBoost > 1) {
          ic.spinBoost += (1 - ic.spinBoost) * 0.018;
          if (ic.spinBoost < 1.01) ic.spinBoost = 1;
        }
        ic.accRot.x += ic.spin.x * ic.spinBoost * dt;
        ic.accRot.y += ic.spin.y * ic.spinBoost * dt;
        ic.accRot.z += ic.spin.z * ic.spinBoost * dt;
        ic.group.rotation.set(ic.rotOffset.x + ic.accRot.x, ic.rotOffset.y + ic.accRot.y, ic.rotOffset.z + ic.accRot.z);
        const depth = 1 - (Math.sin(ang) + 1) * 0.11;
        const s = mobile ? (0.38 + form * (0.3 - 0.38)) * (form > 0 ? 1 : depth) : ((W <= 1440 ? 0.82 : 1) + 0.15 * form) * (form > 0 ? 1 : depth);
        if (!ic.isHovered) {
          ic.group.scale.x += (s - ic.group.scale.x) * 0.06;
          ic.group.scale.y += (s - ic.group.scale.y) * 0.06;
          ic.group.scale.z += (s - ic.group.scale.z) * 0.06;
        }
      });
      p1.position.set(18 * Math.sin(0.08 * t), 10 * Math.cos(0.06 * t), 12 * Math.cos(0.05 * t) + 4);
      p2.position.set(18 * Math.cos(0.07 * t), 10 * Math.sin(0.09 * t), 12 * Math.sin(0.04 * t) - 3);
      p3.position.set(14 * Math.sin(0.05 * t), 12 * Math.cos(0.07 * t), 10 * Math.sin(0.06 * t) + 2);
      if (!mobile) {
        const k = 1 - park;
        rotZ += (0.08 * mxN * k - rotZ) * 0.05;
        rotX += (0.28 * myN * k - rotX) * 0.05;
        root.rotation.z = rotZ;
        root.rotation.x = rotX;
        root.rotation.y = 0.025 * mxN * k;
        camera.position.x += (-0.25 * mxN * k - camera.position.x) * 0.04;
        camera.position.y += (1.2 * myN * k - camera.position.y) * 0.04;
      }
      const bend = Math.min(2.8 * Math.sqrt(rotZ * rotZ + rotX * rotX), 1);
      [rA, rB].forEach((l, li) => {
        const yOff = li === 0 ? gap : -gap;
        const rev = li === 1;
        const pa = l.geometry.attributes.position;
        for (let i = 0; i < 361; i++) {
          const a = Math.PI + (i / 360) * Math.PI * 2 * (rev ? -1 : 1);
          const yy = yOff * (1 - Math.cos(a) * Math.cos(a) * bend);
          const e = ellipse(a, orbit.rx, orbit.ry);
          const p = tilt(e.x, e.y + yy, 0, orbit.incX, orbit.incZ);
          pa.setXYZ(i, p.x, p.y, p.z);
        }
        pa.needsUpdate = true;
        l.position.y = 0;
      });
      rC.position.y = 0;
      if (sound && wplaying && wgain && wctx) wgain.gain.setTargetAtTime(0.18 * Math.max(0, 1 - smooth(0.05, 0.2, g)), wctx.currentTime, 0.3);
      weld.update(dt);
      weldCd -= dt;
      let from = null;
      let to = null;
      const recent = moved && performance.now() - moveAt < 180;
      if ((welding || recent) && count > 10 && shrink < 0.05) {
        const lines = [screenPts(rA, 80), screenPts(rB, 80), screenPts(rC, 80)];
        let hit = null;
        let hitIdx = -1;
        for (let i = 0; i < lines.length; i++) {
          const L = lines[i];
          let best = null;
          let bd = Infinity;
          for (let k = 0; k < L.length - 1; k++) {
            const ax = L[k].sx;
            const ay = L[k].sy;
            const sx = L[k + 1].sx - ax;
            const sy = L[k + 1].sy - ay;
            const u = sx * sx + sy * sy;
            if (u < 0.001) continue;
            const d = Math.max(0, Math.min(1, ((px - ax) * sx + (py - ay) * sy) / u));
            const hx = ax + d * sx - px;
            const hy = ay + d * sy - py;
            const dd = hx * hx + hy * hy;
            if (dd < 64 && dd < bd) {
              bd = dd;
              const o = L[k];
              const n = L[k + 1];
              best = { sx: ax + d * sx, sy: ay + d * sy, wx: o.wx + d * (n.wx - o.wx), wy: o.wy + d * (n.wy - o.wy), wz: o.wz + d * (n.wz - o.wz) };
            }
          }
          if (best) {
            hit = best;
            hitIdx = i;
            break;
          }
        }
        if (hit) {
          from = new THREE.Vector3(hit.wx, hit.wy, hit.wz);
          const others = [0, 1, 2].filter((i) => i !== hitIdx);
          const n = Math.random() > 0.5 ? 1 : 2;
          const picked = others.sort(() => Math.random() - 0.5).slice(0, n);
          const ts = [];
          picked.forEach((pi) => {
            const L = lines[pi];
            let bd = Infinity;
            let bp = null;
            L.forEach((p) => {
              const dx = p.sx - hit.sx;
              const dy = p.sy - hit.sy;
              const d = dx * dx + dy * dy;
              if (d < bd) {
                bd = d;
                bp = p;
              }
            });
            if (bp) ts.push(new THREE.Vector3(bp.wx, bp.wy, bp.wz));
          });
          to = ts.length ? ts : null;
        }
      }
      if (from && to && to.length) {
        weldFrom = from;
        weldTo = to;
        if (!welding) {
          welding = true;
          burstLeft = 5 + Math.floor(2 * Math.random());
          burstGap = 0;
          weldCd = 0;
          weldSoundDone = false;
        }
      } else if (welding) {
        welding = false;
        if (!touch) {
          burstLeft = 0;
          burstGap = 0;
          weldFrom = null;
          weldTo = null;
          weldSoundDone = false;
          weld.stopAll();
        }
      }
      if (welding && burstLeft > 0 && weldCd <= 0 && weldFrom && weldTo && (burstGap -= dt) <= 0) {
        const first = !weldSoundDone;
        if (weld.triggerAt(weldFrom, weldTo, first)) {
          if (first) weldSoundDone = true;
          burstLeft--;
          burstGap = 0.07;
          weldCd = 0.035;
        }
      }
      root.updateMatrixWorld(true);
      renderer.render(scene, camera);
    };
    gsap.ticker.add(frame);
    window.addEventListener('resize', () => {
      W = innerWidth;
      H = innerHeight;
      const m = W <= 768 || W < H;
      const changed = m !== mobile;
      mobile = m;
      camera.position.z = mobile ? 18 : 28;
      tune();
      measure();
      renderer.setPixelRatio(innerWidth < 768 ? 1 : Math.min(window.devicePixelRatio, 1.5));
      renderer.setSize(W, H);
      camera.aspect = W / H;
      camera.updateProjectionMatrix();
      if (changed) {
        [rA, rB, rC].forEach((l) => {
          root.remove(l);
          l.geometry.dispose();
          l.material.dispose();
        });
        sparks.forEach((s) => s.layers.forEach((l) => (root.remove(l), l.geometry.dispose(), l.material.dispose())));
        rA = ring(gap, false);
        rB = ring(-gap, true);
        rC = ring(0, false);
        sparks[0].layers = sparkLayers(gap, false);
        sparks[1].layers = sparkLayers(-gap, true);
        sparks[2].layers = sparkLayers(0, false);
        linkSparks();
      }
    });

    // pin the canvas for the whole scope; the disciplines section pins with closing stripes
    const pin = ScrollTrigger.create({ trigger: scope, start: 'top top', end: 'bottom top', pin: canvasWrap, pinSpacing: false });
    requestAnimationFrame(() => pin.refresh());
    gsap.set(stripes, { scaleY: 0, transformOrigin: 'bottom' });
    const tl = gsap.timeline({
      scrollTrigger: {
        id: 'sec-3',
        trigger: sec3,
        start: 'top top',
        end: ScrollTrigger.isTouch ? '+=150%' : '+=200%',
        pin: sec3,
        pinSpacing: true,
        scrub: 0.6,
        anticipatePin: 1,
        onUpdate: (e) => (paused = e.progress >= (innerWidth < 768 ? 0.5 : 0.7)),
      },
      defaults: { ease: 'none' },
    });
    const next = scope.nextElementSibling;
    if (next) gsap.set(next, { marginTop: '-100dvh' });
    const n = stripes.length;
    if (n > 0) {
      tl.addLabel('stripes_start');
      for (let i = 0; i < n; i++) tl.to(stripes[i], { scaleY: 1, duration: 0.3, ease: 'none' }, `stripes_start+=${(0.3 * (n - 1 - i)) / (n - 1 || 1)}`);
      tl.to({}, { duration: 0.1 });
    }
    const refresh = () => tl.scrollTrigger?.refresh();
    requestAnimationFrame(refresh);
    let raf = 0;
    const ro = new ResizeObserver(() => {
      if (tl.scrollTrigger && tl.scrollTrigger.progress > 0) return ro.disconnect();
      cancelAnimationFrame(raf);
      raf = requestAnimationFrame(refresh);
    });
    ro.observe(document.body);
  });
}
