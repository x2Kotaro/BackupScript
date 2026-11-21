// Hero 3D TRIONN symbol: glassy extruded logo (three r128), orbit "lines" drawn on a 2D canvas overlay,
// welding sparks when the mouse touches a line, "hold to blast" explode, scroll-driven explode.
import * as THREE from 'three';
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { getCanvasManager } from '../lib/canvas-manager.js';
import { getLenis } from '../core/scroll.js';
import { on, soundEnabled, whenReady } from '../core/state.js';
import { createSymbolAudio } from './symbol-audio.js';

gsap.registerPlugin(ScrollTrigger);

const BOLT_COLORS = [0xffffff, 0x88ddff, 0x44aaff, 0x0066ff, 0x00ccff, 0xaaddff, 0x0044cc];
const GLOW_LINES = [
  { color: 0x0033cc, maxOpacity: 0.12 },
  { color: 0x3399ff, maxOpacity: 0.25 },
  { color: 0x99ddff, maxOpacity: 0.45 },
];
const GLOW_TUBES = [
  { color: 0x000d33, radius: 0.1375, maxOpacity: 0.025 },
  { color: 0x001a66, radius: 0.09, maxOpacity: 0.05 },
  { color: 0x0033aa, radius: 0.055, maxOpacity: 0.08 },
  { color: 0x0055ee, radius: 0.03, maxOpacity: 0.13 },
  { color: 0x44aaff, radius: 0.01375, maxOpacity: 0.24 },
  { color: 0xbbddff, radius: 0.005, maxOpacity: 0.35 },
];

const shape = (fn) => {
  const s = new THREE.Shape();
  fn(s);
  return s;
};

// The three strokes of the TRIONN mark.
const SHAPES = [
  shape((e) => {
    e.moveTo(-0.140182, -0.22392849999999997);
    e.bezierCurveTo(-0.1261855, -0.22392849999999997, -0.113243, -0.2163645, -0.10639200000000001, -0.204135);
    e.lineTo(-0.013221499999999999, -0.038037);
    e.bezierCurveTo(0.001271, -0.012198500000000001, -0.017406500000000002, 0.0196695, -0.047027, 0.0196695);
    e.lineTo(-0.4300165, 0.0196695);
    e.bezierCurveTo(-0.4598385, 0.0196695, -0.478485, 0.0519715, -0.46355850000000004, 0.07781);
    e.lineTo(0.1073065, 1.065563);
    e.bezierCurveTo(0.114111, 1.0773584999999999, 0.114235, 1.0918665, 0.10761650000000002, 1.1037705);
    e.lineTo(0.013516, 1.2732165);
    e.bezierCurveTo(-0.001116, 1.2995355, -0.0388585, 1.2998610000000002, -0.053909, 1.2737745);
    e.lineTo(-0.7673585, 0.039029);
    e.bezierCurveTo(-0.774287, 0.027047500000000002, -0.78709, 0.0196695, -0.8009315, 0.0196695);
    e.lineTo(-1.2267785, 0.0196695);
    e.bezierCurveTo(-1.2403875, 0.0196695, -1.2530045, 0.0125395, -1.2600105000000001, 868e-6);
    e.lineTo(-1.359753, -0.16523000000000002);
    e.bezierCurveTo(-1.375253, -0.191053, -1.356653, -0.22392849999999997, -1.3265365, -0.22392849999999997);
    e.lineTo(-0.140182, -0.22392849999999997);
    e.closePath();
  }),
  shape((e) => {
    e.moveTo(0.655185, 0.5729575);
    e.bezierCurveTo(0.6482720000000001, 0.584908, 0.648241, 0.5996175, 0.6551075000000001, 0.611599);
    e.lineTo(0.8809425000000001, 1.005919);
    e.bezierCurveTo(0.8876850000000001, 1.0176835, 0.8877780000000001, 1.0321295, 0.8811905, 1.043987);
    e.lineTo(0.7870280000000001, 1.2135259999999999);
    e.bezierCurveTo(0.772396, 1.239845, 0.7346535000000001, 1.2401705, 0.7195875, 1.2140995);
    e.lineTo(0.130789, 0.1955945);
    e.bezierCurveTo(0.12387600000000001, 0.183644, 0.123845, 0.1689035, 0.13074249999999998, 0.156922);
    e.lineTo(0.22904350000000004, -0.014322);
    e.bezierCurveTo(0.243939, -0.0402845, 0.281418, -0.040269, 0.2962825, -0.0142755);
    e.lineTo(0.47002200000000005, 0.2892765);
    e.bezierCurveTo(0.4848865, 0.315239, 0.522319, 0.3152855, 0.5372454999999999, 0.2893385);
    e.lineTo(1.107289, -0.7013285);
    e.bezierCurveTo(1.1142175, -0.713341, 1.1270205, -0.72075, 1.1408775, -0.72075);
    e.lineTo(1.335604, -0.7207655);
    e.bezierCurveTo(1.365426, -0.720781, 1.384088, -0.6884635, 1.369146, -0.662625);
    e.lineTo(0.655185, 0.5729575);
    e.closePath();
  }),
  shape((e) => {
    e.moveTo(0.2825805, -0.599881);
    e.bezierCurveTo(0.2973675, -0.625704, 0.2787055, -0.6578665, 0.24894550000000001, -0.6578665);
    e.lineTo(-0.9001780000000001, -0.6578665);
    e.bezierCurveTo(-0.9137715000000001, -0.6578665, -0.9263885000000001, -0.6650119999999999, -0.9333945, -0.676668);
    e.lineTo(-1.033137, -0.8427815000000001);
    e.bezierCurveTo(-1.0486525, -0.8686045000000001, -1.030037, -0.9014645000000001, -0.9999205, -0.9014645000000001);
    e.lineTo(0.43365899999999996, -0.9014645000000001);
    e.bezierCurveTo(0.44756250000000003, -0.9014645000000001, 0.460412, -0.90892, 0.4673095, -0.92101);
    e.lineTo(0.691486, -1.31347);
    e.bezierCurveTo(0.6983835, -1.3255445000000001, 0.7112175, -1.333, 0.7251365000000001, -1.333);
    e.lineTo(0.9199715, -1.333);
    e.bezierCurveTo(0.9497625000000001, -1.333, 0.968409, -1.3007755, 0.9535755000000001, -1.2749525);
    e.lineTo(0.361491, -0.2442025);
    e.bezierCurveTo(0.3545625, -0.232159, 0.3417595, -0.22474999999999998, 0.327887, -0.22474999999999998);
    e.lineTo(0.1348655, -0.22474999999999998);
    e.bezierCurveTo(0.10510549999999999, -0.22474999999999998, 0.0864435, -0.25691250000000004, 0.10123050000000001, -0.2827355);
    e.lineTo(0.2825805, -0.599881);
    e.closePath();
  }),
];

export function initTrionnSymbol({ container, vibrateIds = [] }) {
  const audio = createSymbolAudio();
  const vibrateEls = () => vibrateIds.map((id) => document.getElementById(id)).filter(Boolean);
  const cm = getCanvasManager();
  let s3Visible = false;
  let soundOn = soundEnabled();
  let heroSuspended = false; // past 80% of the hero pin
  let loopId = null;

  const s3 = document.getElementById('s3-text');
  if (s3) new IntersectionObserver(([e]) => (s3Visible = e.isIntersecting), { threshold: 0.1 }).observe(s3);

  const S = {
    scrollProgress: 0, targetScrollProgress: 0, s4Amt: 0, targetS4Amt: 0, introAmt: 1, lastScroll: 0, lastNorm: 0, s4ty: 100,
    rotX: 0.3, rotY: 0.4, dragging: false, px: 0, py: 0, isHovered: false, hoverAmt: 0, clickBurst: 0, vibrateAmt: 0, vibratePhase: 0,
    holding: false, holdTime: 0, joinPlayed: false, mouseX: 0, mouseY: 0, mouseScreenX: -9999, mouseScreenY: -9999, isTouchPointer: false,
    lineTime: 0, weldCooldown: 0, particles: [], bolts: [], smoothUndrawAmt: 0, sparkHoverActive: false, sparkBurstLeft: 0,
    sparkSoundPlayed: false, sparkWasAway: true, lineState: [{ prog: 0 }, { prog: 0 }, { prog: 0 }],
    pulses: [
      { line: 0, phase: 0, speed: 1.4, len: 0.03, active: false, rest: 0.5, dir: 1 },
      { line: 1, phase: 0, speed: 1.3, len: 0.03, active: false, rest: 2.2, dir: 1 },
      { line: 2, phase: 0, speed: 1.35, len: 0.03, active: false, rest: 4.1, dir: 1 },
    ],
    envReady: false, hoveredMesh: null, canvasCleared: false, vibrateReset: false,
  };

  const setSound = (v) => {
    soundOn = v;
    if (!v) {
      audio.setSoundEnabled(false);
      audio.stopAllSounds();
      return;
    }
    if (!heroSuspended) {
      audio.setSoundEnabled(true);
      audio.autoStartWoosh();
    }
  };
  on('trionn-sound:change', ({ detail }) => setSound(detail.enabled));

  whenReady(() => {
    let W = innerWidth;
    let H = innerHeight;
    const dpr = () => Math.min(window.devicePixelRatio || 1, W < 768 ? 1 : 1.5);
    const reduced = window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;

    // 2D overlay for the orbit lines + pulses
    const lineCanvas = document.createElement('canvas');
    lineCanvas.width = W;
    lineCanvas.height = H;
    const lctx = lineCanvas.getContext('2d');
    const lineTex = new THREE.CanvasTexture(lineCanvas);
    lineTex.minFilter = THREE.LinearFilter;
    lineTex.magFilter = THREE.LinearFilter;
    lineTex.generateMipmaps = false;
    const overlayScene = new THREE.Scene();
    const overlayCam = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1);
    const overlayMat = new THREE.MeshBasicMaterial({ map: lineTex, transparent: true, depthTest: false, depthWrite: false, toneMapped: false });
    const overlay = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), overlayMat);
    overlay.renderOrder = 1e4;
    overlayScene.add(overlay);

    const renderer = new THREE.WebGLRenderer({ antialias: true, alpha: false, powerPreference: 'high-performance' });
    renderer.setSize(W, H);
    renderer.setPixelRatio(dpr());
    renderer.setClearColor(0x0c0c0c, 1);
    renderer.toneMapping = THREE.ACESFilmicToneMapping;
    renderer.toneMappingExposure = 1.1;
    container.appendChild(renderer.domElement);

    const scene = new THREE.Scene();
    const view = () =>
      W > 1440 ? { fov: 42, z: 6, sx: 1, x: 0, y: 0 } : W >= 1024 ? { fov: 40, z: 6.28, sx: 0.9, x: 0, y: -0.02 } : W >= 768 ? { fov: 38, z: 7.55, sx: 0.84, x: 0, y: -0.035 } : { fov: 36, z: 9.35, sx: 0.74, x: 0, y: -0.055 };
    scene.background = new THREE.Color(0x0c0c0c);
    let v = view();
    const camera = new THREE.PerspectiveCamera(v.fov, W / H, 0.1, 200);
    camera.position.set(0, 0, v.z);
    scene.add(new THREE.AmbientLight(0x2a3040, 2.8));
    const dl = (c, i, x, y, z) => {
      const l = new THREE.DirectionalLight(c, i);
      l.position.set(x, y, z);
      scene.add(l);
    };
    dl(0xffffff, 1.6, 4, 5, 4);
    dl(0x8899aa, 0.8, -4, 1, -2);
    dl(0xccddee, 1.5, 0, -3, -5);
    dl(0x8899aa, 1, -3, 2, 6);
    dl(0xaabbcc, 1, 0, 8, 2);
    dl(0x6677aa, 1.2, 0, 0, -8);
    dl(0x6677aa, 1, -8, 0, 0);
    dl(0x6677aa, 1, 8, 0, 0);
    dl(0x6677aa, 1, 0, -8, 0);
    const p1 = new THREE.PointLight(0xff3300, 12, 22);
    p1.position.set(3, -1, 3);
    scene.add(p1);
    const p2 = new THREE.PointLight(0xff2200, 9, 20);
    p2.position.set(-3, 2, -2);
    scene.add(p2);
    const p3 = new THREE.PointLight(0xff5500, 6, 14);
    p3.position.set(0, 4, 3);
    scene.add(p3);

    const dustGeo = new THREE.BufferGeometry();
    const dust = new Float32Array(600);
    for (let i = 0; i < 600; i++) dust[i] = (Math.random() - 0.5) * 20;
    dustGeo.setAttribute('position', new THREE.BufferAttribute(dust, 3));
    const dustPts = new THREE.Points(dustGeo, new THREE.PointsMaterial({ color: 0xff3300, size: 0.022, transparent: true, opacity: 0.35 }));
    dustPts.visible = W >= 768;
    scene.add(dustPts);

    const cubeRT = new THREE.WebGLCubeRenderTarget(256, { generateMipmaps: true, minFilter: THREE.LinearMipmapLinearFilter });
    const cubeCam = new THREE.CubeCamera(0.1, 100, cubeRT);
    scene.add(cubeCam);

    const glass = new THREE.MeshPhysicalMaterial({
      color: 0x3a3d42, emissive: new THREE.Color(0x1a2030), emissiveIntensity: 0.15, metalness: 1, roughness: 0.08, transmission: 0.35, ior: 2.4,
      transparent: true, opacity: 0.88, reflectivity: 1, clearcoat: 1, clearcoatRoughness: 0.05, envMap: cubeRT.texture, envMapIntensity: 3, side: THREE.DoubleSide,
    });
    const extrude = { depth: 0.42, bevelEnabled: true, bevelThickness: 0.008, bevelSize: 0.006, bevelSegments: 1 };
    const edgeMatA = new THREE.LineBasicMaterial({ color: 0x363e4d, transparent: true, opacity: 0.08 });
    const edgeMatB = new THREE.LineBasicMaterial({ color: 0x363e4d, transparent: true, opacity: 0.05 });
    const group = new THREE.Group();
    const parts = S.particles;
    const placeGroup = () => {
      const c = view();
      group.scale.set(c.sx, c.sx, c.sx);
      group.position.set(c.x, c.y, -extrude.depth / 2);
    };

    // Split each extruded stroke into flat facets (grouped by rounded normal) so it can shatter.
    SHAPES.forEach((sh, shapeIdx) => {
      const geo = new THREE.ExtrudeGeometry(sh, extrude);
      geo.computeBoundingBox();
      const center = new THREE.Vector3();
      geo.boundingBox.getCenter(center);
      const pos = geo.attributes.position.array;
      const nor = geo.attributes.normal.array;
      const tris = pos.length / 9;
      const buckets = {};
      for (let t = 0; t < tris; t++) {
        const o = 9 * t;
        const nx = Math.round(10 * nor[o]) / 10;
        const ny = Math.round(10 * nor[o + 1]) / 10;
        const nz = Math.round(10 * nor[o + 2]) / 10;
        const key = `${nx},${ny},${nz}`;
        (buckets[key] ||= { tris: [], nx, ny, nz }).tris.push(t);
      }
      Object.values(buckets).forEach((b) => {
        if (!b.tris.length) return;
        const P = [];
        const N = [];
        let cx = 0;
        let cy = 0;
        let cz = 0;
        b.tris.forEach((t) => {
          const o = 9 * t;
          for (let k = 0; k < 9; k++) {
            P.push(pos[o + k]);
            N.push(nor[o + k]);
          }
          cx += pos[o] + pos[o + 3] + pos[o + 6];
          cy += pos[o + 1] + pos[o + 4] + pos[o + 7];
          cz += pos[o + 2] + pos[o + 5] + pos[o + 8];
        });
        const n = 3 * b.tris.length;
        cx /= n;
        cy /= n;
        cz /= n;
        const g = new THREE.BufferGeometry();
        g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(P), 3));
        g.setAttribute('normal', new THREE.BufferAttribute(new Float32Array(N), 3));
        const mesh = new THREE.Mesh(g, glass.clone());
        const dx = cx - center.x;
        const dy = cy - center.y;
        const dz = cz - center.z;
        const len = Math.sqrt(dx * dx + dy * dy + dz * dz) || 1;
        const explodeDir = new THREE.Vector3((dx / len) * 0.6 + 0.4 * b.nx, (dy / len) * 0.6 + 0.4 * b.ny, (dz / len) * 0.6 + 0.4 * b.nz).normalize();
        const spinAxis = new THREE.Vector3(Math.random() - 0.5, Math.random() - 0.5, Math.random() - 0.5).normalize();
        group.add(mesh);
        parts.push({ mesh, explodeDir, spinAxis, spinSpeed: (Math.random() - 0.5) * 0.8, delay: 0.25 * Math.random(), shapeIdx });
      });
      const edges = new THREE.EdgesGeometry(geo, 8);
      const e1 = new THREE.LineSegments(edges, edgeMatA);
      group.add(e1);
      parts.push({ mesh: e1, explodeDir: new THREE.Vector3(), spinAxis: new THREE.Vector3(0, 1, 0), spinSpeed: 0, delay: 0, shapeIdx, isEdge: true });
      const e2 = new THREE.LineSegments(edges, edgeMatB);
      e2.scale.set(1.004, 1.004, 1.004);
      group.add(e2);
      parts.push({ mesh: e2, explodeDir: new THREE.Vector3(), spinAxis: new THREE.Vector3(0, 1, 0), spinSpeed: 0, delay: 0, shapeIdx, isEdge: true });
    });
    scene.add(group);
    placeGroup();

    // ---- lightning bolts (welding sparks)
    const tmpA = new THREE.Vector3();
    const tmpB = new THREE.Vector3();
    const tmpMid = new THREE.Vector3();
    const tmpDir = new THREE.Vector3();
    const tmpQ = new THREE.Quaternion();
    const UP = new THREE.Vector3(0, 1, 0);
    for (let b = 0; b < 5; b++) {
      const pts = new Float32Array(30);
      const geo = new THREE.BufferGeometry();
      geo.setAttribute('position', new THREE.BufferAttribute(pts, 3));
      geo.setDrawRange(0, 10);
      const line = new THREE.Line(geo, new THREE.LineBasicMaterial({ color: 0x88ccff, transparent: true, opacity: 0, depthTest: false, depthWrite: false, blending: THREE.AdditiveBlending }));
      line.renderOrder = 999;
      scene.add(line);
      const glowLines = GLOW_LINES.map((gl) => {
        const p = new Float32Array(30);
        const g2 = new THREE.BufferGeometry();
        g2.setAttribute('position', new THREE.BufferAttribute(p, 3));
        g2.setDrawRange(0, 10);
        const l = new THREE.Line(g2, new THREE.LineBasicMaterial({ color: gl.color, transparent: true, opacity: 0, depthTest: false, depthWrite: false, blending: THREE.AdditiveBlending }));
        l.renderOrder = 998;
        scene.add(l);
        return { line: l, pts: p };
      });
      const glowTubes = GLOW_TUBES.map((layer) => {
        const material = new THREE.MeshBasicMaterial({ color: layer.color, transparent: true, opacity: 0, depthTest: false, depthWrite: false, blending: THREE.AdditiveBlending });
        const cyl = new THREE.CylinderGeometry(layer.radius, layer.radius, 1, 16, 1, true);
        const g3 = new THREE.Group();
        g3.renderOrder = 996;
        g3.visible = false;
        const segments = [];
        for (let k = 0; k < 9; k++) {
          const m = new THREE.Mesh(cyl, material);
          m.renderOrder = 996;
          m.visible = false;
          g3.add(m);
          segments.push(m);
        }
        scene.add(g3);
        return { group: g3, segments, material, layer };
      });
      const travelLight = new THREE.PointLight(0xaaccff, 0, 14);
      scene.add(travelLight);
      S.bolts.push({ line, pts, glowLines, glowTubes, travelLight, life: 0, maxLife: 0, active: false });
    }
    audio.preloadSparkBuffer();
    audio.initHoverAudio();

    const anchorA = new THREE.Vector3(-0.59, 0.1, 0.21);
    const anchorB = new THREE.Vector3(0.28, -0.85, 0.21);
    const anchorC = new THREE.Vector3(0.54, 0.48, 0.21);
    const tmpP = new THREE.Vector3();
    const project = (v3) => {
      tmpP.copy(v3).applyMatrix4(group.matrixWorld);
      const worldZ = tmpP.z;
      tmpP.project(camera);
      return { x: ((tmpP.x + 1) / 2) * lineCanvas.width, y: ((-tmpP.y + 1) / 2) * lineCanvas.height, worldZ };
    };

    // Quadratic curve from the screen edge to an anchor on the logo, with a slow living wobble.
    function curve(x0, y0, cx, cy, x1, y1, seed) {
      const qx = 2 * cx - 0.5 * x0 - 0.5 * x1;
      const qy = 2 * cy - 0.5 * y0 - 0.5 * y1;
      const out = [];
      const d = Math.sqrt((x1 - x0) ** 2 + (y1 - y0) ** 2) || 1;
      for (let i = 0; i <= 160; i++) {
        const t = i / 160;
        const u = 1 - t;
        const x = u * u * x0 + 2 * u * t * qx + t * t * x1;
        const y = u * u * y0 + 2 * u * t * qy + t * t * y1;
        const dx = 2 * (1 - t) * (qx - x0) + 2 * t * (x1 - qx);
        const dy = 2 * (1 - t) * (qy - y0) + 2 * t * (y1 - qy);
        const l = Math.sqrt(dx * dx + dy * dy) || 1;
        const nx = -dy / l;
        const ny = dx / l;
        const w = (0.75 * Math.sin(0.38 * S.lineTime + 2.1 * seed + t * Math.PI * 1.1) + 0.25 * Math.sin(0.19 * S.lineTime + 0.9 * seed + t * Math.PI * 1.9)) * Math.sin(t * Math.PI) * (0.01 * d);
        out.push({ x: x + nx * w, y: y + ny * w, t });
      }
      return out;
    }

    function drawLine(ctx, pts, alpha, mult, prog, undraw, cx, cy, radius) {
      if (pts.length < 2) return;
      const n = pts.length;
      const mid = Math.floor(n / 2);
      const grow = Math.round((n / 2) * prog);
      const shrink = Math.round((n / 2) * undraw);
      const from = Math.max(0, mid - grow + shrink);
      const to = Math.min(n - 1, mid + grow - shrink);
      const stroke = (idx) => {
        for (let o = 0; o < idx.length - 1; o++) {
          const p = pts[idx[o]];
          const dx = p.x - cx;
          const dy = p.y - cy;
          ctx.globalAlpha = alpha * (1 - 0.65 * Math.max(0, 1 - Math.sqrt(dx * dx + dy * dy) / radius)) * mult;
          ctx.beginPath();
          ctx.moveTo(pts[idx[o]].x, pts[idx[o]].y);
          ctx.lineTo(pts[idx[o + 1]].x, pts[idx[o + 1]].y);
          ctx.stroke();
        }
      };
      ctx.save();
      ctx.lineCap = 'round';
      ctx.lineJoin = 'round';
      ctx.lineWidth = 0.85;
      ctx.strokeStyle = 'rgba(58,70,88,1)';
      if (from < mid) {
        const idx = [];
        for (let t = mid; t >= from; t--) idx.push(t);
        stroke(idx);
      }
      if (mid < to) {
        const idx = [];
        for (let t = mid; t <= to; t++) idx.push(t);
        stroke(idx);
      }
      ctx.restore();
    }

    function drawPulse(ctx, pts, head, len, mult) {
      if (pts.length < 2) return;
      const span = 1.4 * len;
      const seg = [];
      for (let e = 0; e < pts.length; e++) {
        const d = head - pts[e].t;
        if (d >= 0 && d < span) seg.push({ p: pts[e], tRatio: d / span });
      }
      if (seg.length < 2) return;
      ctx.save();
      ctx.lineCap = 'round';
      ctx.lineJoin = 'round';
      for (let t = 0; t < seg.length - 1; t++) {
        const l = seg[t].tRatio;
        const s = Math.pow(1 - l, 0.5);
        let r;
        let g;
        let b;
        if (l < 0.45) {
          r = 255;
          g = Math.round(130 * (1 - (l / 0.45) * 0.7));
          b = 0;
        } else {
          const e = Math.min(1, (l - 0.45) / 0.55);
          r = Math.round(140 * (1 - e));
          g = Math.round(150 + 50 * (1 - e));
          b = 255;
        }
        ctx.beginPath();
        ctx.moveTo(seg[t].p.x, seg[t].p.y);
        ctx.lineTo(seg[t + 1].p.x, seg[t + 1].p.y);
        ctx.lineWidth = 0.8;
        ctx.strokeStyle = `rgb(${r},${g},${b})`;
        ctx.globalAlpha = 0.95 * s * mult;
        ctx.stroke();
      }
      ctx.restore();
    }

    function nearestOnLine(pts) {
      const mx = S.mouseScreenX;
      const my = S.mouseScreenY;
      for (let r = 0; r < pts.length - 1; r++) {
        const a = pts[r].x;
        const o = pts[r].y;
        const sx = pts[r + 1].x - a;
        const sy = pts[r + 1].y - o;
        const u = sx * sx + sy * sy;
        if (u < 0.001) continue;
        const d = Math.max(0, Math.min(1, ((mx - a) * sx + (my - o) * sy) / u));
        const hx = a + d * sx - mx;
        const hy = o + d * sy - my;
        if (hx * hx + hy * hy < 196) return { x: a + d * sx, y: o + d * sy };
      }
      return null;
    }

    const screenToWorld = (x, y, w, h) => {
      const nx = (x / w) * 2 - 1;
      const dir = new THREE.Vector3(nx, -(y / h) * 2 + 1, 0.5).unproject(camera).sub(camera.position).normalize();
      return camera.position.clone().add(dir.multiplyScalar(-camera.position.z / dir.z));
    };

    function fireBolt(bolt, from, to) {
      const dx = to.x - from.x;
      const dy = to.y - from.y;
      const dz = to.z - from.z;
      const len = Math.sqrt(dx * dx + dy * dy + dz * dz) || 0.001;
      bolt.pts[0] = from.x;
      bolt.pts[1] = from.y;
      bolt.pts[2] = from.z;
      const px = -dy / len;
      const py = dx / len;
      const side = Math.random() > 0.5 ? 1 : -1;
      for (let r = 1; r <= 9; r++) {
        const u = r / 9;
        const jit = Math.min(0.4 * len, 0.12) * Math.sin(u * Math.PI);
        const bow = Math.min(0.18 * len, 0.06) * Math.sin(u * Math.PI) * side;
        bolt.pts[3 * r] = from.x + dx * u + (Math.random() - 0.5) * jit + px * bow;
        bolt.pts[3 * r + 1] = from.y + dy * u + (Math.random() - 0.5) * jit + py * bow;
        bolt.pts[3 * r + 2] = from.z + dz * u + (Math.random() - 0.5) * jit * 0.3;
      }
      bolt.pts[27] = to.x;
      bolt.pts[28] = to.y;
      bolt.pts[29] = to.z;
      bolt.line.geometry.attributes.position.array.set(bolt.pts);
      bolt.line.geometry.attributes.position.needsUpdate = true;
      bolt.line.material.color.setHex(BOLT_COLORS[Math.floor(Math.random() * BOLT_COLORS.length)]);
      bolt.glowLines.forEach((g) => {
        g.line.geometry.attributes.position.array.set(bolt.pts);
        g.line.geometry.attributes.position.needsUpdate = true;
      });
      bolt.glowTubes.forEach((tube) => {
        tube.group.visible = true;
        tube.material.opacity = 0;
        for (let r = 0; r < 9; r++) {
          tmpA.set(bolt.pts[3 * r], bolt.pts[3 * r + 1], bolt.pts[3 * r + 2]);
          tmpB.set(bolt.pts[(r + 1) * 3], bolt.pts[(r + 1) * 3 + 1], bolt.pts[(r + 1) * 3 + 2]);
          const d = tmpA.distanceTo(tmpB);
          const seg = tube.segments[r];
          if (d < 1e-4) {
            seg.visible = false;
            continue;
          }
          tmpMid.copy(tmpA).lerp(tmpB, 0.5);
          tmpDir.copy(tmpB).sub(tmpA).normalize();
          tmpQ.setFromUnitVectors(UP, tmpDir);
          seg.position.copy(tmpMid);
          seg.quaternion.copy(tmpQ);
          seg.scale.set(1, d, 1);
          seg.visible = true;
        }
      });
      bolt.maxLife = 0.05 + 0.09 * Math.random();
      bolt.life = bolt.maxLife;
      bolt.active = true;
    }

    function drawOverlay() {
      const ctx = lctx;
      S.lineTime += 0.016;
      const norm = S.lastScroll / H;
      const undraw = S.smoothUndrawAmt;
      if (undraw >= 1) return;
      const fade = undraw < 0.95 ? 1 : Math.max(0, 1 - (undraw - 0.95) / 0.05);
      S.lineState.forEach((ls) => {
        if (undraw >= 1) ls.prog = 0;
        else if (ls.prog < 1 && undraw < 0.1 && S.introAmt < 0.25) ls.prog = Math.min(1, ls.prog + 0.0205);
      });
      const a = project(anchorA);
      const b = project(anchorB);
      const c = project(anchorC);
      const w = lineCanvas.width;
      const h = lineCanvas.height;
      const center = project(new THREE.Vector3(0, 0, 0));
      const radius = 0.13 * w;
      const o = { x: 0, y: +h };
      const L1 = curve(o.x, o.y - 0.15 * h, a.x, a.y, w, 0.2 * h, 1);
      const L2 = curve(o.x, o.y + 0.13 * h, c.x, c.y, w, 0.1 * h, 3);
      const L3 = curve(o.x, o.y - 0.07 * h, b.x, b.y, w, -(0.065 * h), 2);
      S.weldCooldown -= 0.016;
      const resetSpark = () => {
        if (S.sparkHoverActive) audio.stopSparkSound(0.05);
        S.sparkHoverActive = false;
        S.sparkWasAway = true;
        S.sparkBurstLeft = 0;
        S.sparkSoundPlayed = false;
      };
      if (norm < 0.08 && undraw < 0.02 && S.lineState.every((l) => l.prog >= 0.995)) {
        const lines = [L1, L2, L3];
        let hit = null;
        let hitIdx = -1;
        for (let k = 0; k < lines.length; k++) {
          const p = nearestOnLine(lines[k]);
          if (p) {
            hit = p;
            hitIdx = k;
            break;
          }
        }
        if (hit) {
          if (!S.sparkHoverActive && S.sparkWasAway) {
            S.sparkHoverActive = true;
            S.sparkBurstLeft = 5 + Math.floor(2 * Math.random());
            S.sparkSoundPlayed = false;
            S.sparkWasAway = false;
          }
          if (S.weldCooldown <= 0 && S.sparkBurstLeft > 0) {
            const from = screenToWorld(hit.x, hit.y, w, h);
            const others = [0, 1, 2].filter((k) => k !== hitIdx);
            const count = Math.random() > 0.5 ? 1 : 2;
            const picked = others.sort(() => Math.random() - 0.5).slice(0, count);
            const targets = [];
            picked.forEach((k) => {
              let best = Infinity;
              let bp = null;
              for (const p of lines[k]) {
                const dx = p.x - hit.x;
                const dy = p.y - hit.y;
                const d = dx * dx + dy * dy;
                if (d < best) {
                  best = d;
                  bp = p;
                }
              }
              if (bp) targets.push(screenToWorld(bp.x, bp.y, w, h));
            });
            if (targets.length && !(S.weldCooldown > 0)) {
              S.bolts.forEach((bolt) => {
                const t = targets[Math.floor(Math.random() * targets.length)];
                fireBolt(bolt, from, { x: t.x + (Math.random() - 0.5) * 0.04, y: t.y + (Math.random() - 0.5) * 0.04, z: t.z + 0.06 + 0.08 * Math.random() });
              });
              audio.playSparkSound({ sound: !S.sparkSoundPlayed });
              S.weldCooldown = 0.04 + 0.06 * Math.random();
              if (!S.sparkSoundPlayed && audio.didSparkSoundStart()) S.sparkSoundPlayed = true;
              S.sparkBurstLeft--;
              if (S.sparkBurstLeft <= 0) audio.stopSparkSound(0.05);
            }
          }
        } else resetSpark();
      } else resetSpark();

      drawLine(ctx, L1, 0.4, 1, S.lineState[0].prog, undraw, center.x, center.y, radius);
      drawLine(ctx, L2, 0.4, 1, S.lineState[1].prog, undraw, center.x, center.y, radius);
      drawLine(ctx, L3, 0.4, 1, S.lineState[2].prog, undraw, center.x, center.y, radius);
      const all = [L1, L2, L3];
      S.pulses.forEach((p, n) => {
        if (p.active) {
          p.phase += p.dir * p.speed * 0.016;
          if (p.dir === 1) p.phase = Math.min(p.phase, 0.5 + p.len);
          if (p.dir === -1) p.phase = Math.max(p.phase, 0.5 - p.len);
          if (p.dir === 1 ? p.phase >= 0.5 + p.len : p.phase <= 0.5 - p.len) {
            p.active = false;
            p.rest = 1.5 + 2.5 * Math.abs(Math.sin(7.3 * S.lineTime + 3.1 * n));
          }
          const L = all[p.line];
          if (p.dir === -1) drawPulse(ctx, [...L].reverse().map((e, i) => ({ ...e, t: i / (L.length - 1) })), 1 - p.phase, p.len, 1);
          else drawPulse(ctx, L, p.phase, p.len, 1);
        } else {
          p.rest -= 0.016;
          if (p.rest <= 0) {
            p.active = true;
            p.dir = Math.random() > 0.5 ? 1 : -1;
            p.phase = p.dir === 1 ? -p.len : 1 + p.len;
          }
        }
      });
      if (fade > 0.01) {
        const now = performance.now() / 1000;
        [
          { p: L1[Math.floor(L1.length / 2)], seed: 1, li: 0, ap: a },
          { p: L2[Math.floor(L2.length / 2)], seed: 2.3, li: 1, ap: c },
          { p: L3[Math.floor(L3.length / 2)], seed: 3.7, li: 2, ap: b },
        ].forEach(({ p, seed, li, ap }) => {
          const pu = S.pulses[li];
          const near = pu.active ? Math.max(0, 1 - (pu.dir === 1 ? Math.max(0, 0.5 - (pu.phase - pu.len)) : Math.max(0, pu.phase + pu.len - 0.5)) / 0.18) : 0;
          const breath = (Math.sin(1.8 * now + 2.1 * seed) + 1) / 2;
          const depth = fade * Math.max(0.15, Math.min(1, 1.5 * ap.worldZ + 0.6));
          ctx.save();
          ctx.globalAlpha = (0.65 + 0.25 * near) * depth;
          ctx.fillStyle = near > 0.3 ? 'rgba(210,200,190,1)' : 'rgba(170,170,170,1)';
          ctx.beginPath();
          ctx.arc(p.x, p.y, 1.8 + 0.6 * near, 0, 2 * Math.PI);
          ctx.fill();
          ctx.restore();
          const rr = 4 + 3 * breath + 10 * near;
          const ra = near > 0.05 ? (0.12 + 0.25 * near) * depth : (1 - breath) * 0.18 * depth;
          ctx.save();
          ctx.globalAlpha = 0.18 * ra * depth;
          ctx.strokeStyle = 'rgba(180,190,200,1)';
          ctx.lineWidth = 1.5;
          ctx.beginPath();
          ctx.arc(p.x, p.y, rr + 1, 0, 2 * Math.PI);
          ctx.stroke();
          ctx.globalAlpha = 0.6 * ra * depth;
          ctx.strokeStyle = 'rgba(170,170,170,1)';
          ctx.lineWidth = 0.6;
          ctx.beginPath();
          ctx.arc(p.x, p.y, rr, 0, 2 * Math.PI);
          ctx.stroke();
          ctx.restore();
        });
      }
    }

    const ray = new THREE.Raycaster();
    const mouse = new THREE.Vector2();
    const origin = new THREE.Vector3(0, 0, 0);
    const clock = new THREE.Clock();
    let frame = 0;
    const meshes = parts.filter((p) => !p.isEdge).map((p) => p.mesh);

    loopId = cm.register(
      () => {
        const t = clock.getElapsedTime();
        const lenis = getLenis();
        const scroll = lenis ? lenis.scroll : scrollY;
        S.lastScroll = scroll;
        const norm = scroll / H;
        S.lastNorm = norm;
        S.targetScrollProgress = norm <= 0.1 ? 0 : norm <= 1 ? Math.max(0, (1 / 0.9) * (norm - 0.1)) : norm <= 1.2 ? 1 : norm <= 1.8 ? Math.max(0, (1.8 - norm) / 0.6) : 0;
        S.s4ty = (1 - Math.max(0, Math.min(1, (norm - 2) / 0.8))) * 100;
        S.scrollProgress += (S.targetScrollProgress - S.scrollProgress) * 0.06;
        S.s4Amt += (S.targetS4Amt - S.s4Amt) * 0.05;
        S.targetS4Amt = 0;
        S.introAmt = S.introAmt > 0.001 ? S.introAmt * 0.975 : 0;
        mouse.x = S.mouseX;
        mouse.y = S.mouseY;
        if (S.dragging) {
          group.rotation.x = S.rotX;
          group.rotation.y = S.rotY;
        } else {
          S.rotY += reduced ? 0.0015 : 0.0042;
          S.rotX = Math.max(-Math.PI / 2, Math.min(Math.PI / 2, S.rotX));
          group.rotation.x += (S.rotX + 0.22 * mouse.y - group.rotation.x) * 0.06;
          group.rotation.y += (S.rotY + 0.22 * mouse.x - group.rotation.y) * 0.06;
        }
        if (S.mouseScreenX !== -9999 && S.mouseScreenY !== -9999 && S.scrollProgress < 0.08 && S.clickBurst < 0.05 && S.introAmt < 0.08) {
          ray.setFromCamera(mouse, camera);
          const hits = ray.intersectObjects(meshes, false);
          const hitObj = hits.length ? hits[0].object : null;
          if (hitObj !== S.hoveredMesh) {
            if (hitObj) {
              hitObj._flash = 1;
              hitObj._flashActive = true;
              audio.playHoverBeep();
            }
            S.hoveredMesh = hitObj;
          }
        } else S.hoveredMesh = null;
        const sp = origin.clone().project(camera);
        S.isHovered = 0 > Math.sqrt((mouse.x - sp.x) ** 2 + (mouse.y - sp.y) ** 2) && S.scrollProgress < 0.05;
        S.hoverAmt += (+!!S.isHovered - S.hoverAmt) * (S.isHovered ? 0.07 : 0.05);

        const els = vibrateEls();
        S.vibratePhase += 1.1;
        if (S.vibrateAmt > 0.01) {
          const vx = Math.sin(S.vibratePhase) * S.vibrateAmt * 2.5;
          const vy = Math.cos(1.3 * S.vibratePhase) * S.vibrateAmt * 1.5;
          if (S.holding && S.holdTime < 0.7) {
            els.forEach((el) => {
              el.style.transition = 'none';
              el.style.transform = `translate(${vx}px,${vy}px)`;
            });
            S.vibrateReset = false;
          }
        }
        if (S.clickBurst > 0.01 && S.holdTime >= 0.7) {
          const k = 0.8 * t;
          els.forEach((el, n) => {
            const a = n * ((2 * Math.PI) / els.length);
            const rx = Math.sin(k + a) * S.clickBurst * 25;
            const ry = Math.cos(0.7 * k + a) * S.clickBurst * 20;
            const rz = Math.sin(0.5 * k + 1.3 * a) * S.clickBurst * 15;
            const tx = Math.sin(k + a) * S.clickBurst * 30;
            const ty = Math.cos(0.6 * k + a) * S.clickBurst * 20;
            el.style.transition = 'none';
            el.style.transform = `perspective(600px) translate(${tx}px,${ty}px) rotateX(${rx}deg) rotateY(${ry}deg) rotateZ(${rz}deg)`;
          });
        } else if (!S.holding && S.clickBurst <= 0.01 && !S.vibrateReset) {
          els.forEach((el) => {
            el.style.transition = 'transform 0.7s cubic-bezier(0.25,0.46,0.45,0.94)';
            el.style.transform = 'perspective(600px) translate(0px,0px) rotateX(0deg) rotateY(0deg) rotateZ(0deg)';
          });
          S.vibrateReset = true;
        }
        if (S.holding) {
          S.holdTime += 1 / 60;
          S.vibrateAmt = 1;
          if (S.holdTime < 0.5) S.clickBurst = 0;
          else {
            if (S.clickBurst === 0) {
              audio.stopVibrateSound();
              audio.playExplodeSound();
              audio.startWooshSound();
            }
            S.vibrateAmt *= 0.88;
            S.clickBurst = Math.min(1, S.clickBurst + 0.02);
          }
        } else {
          S.vibrateAmt = Math.max(0, S.vibrateAmt - 0.08);
          S.clickBurst = Math.max(0, S.clickBurst - 0.025);
        }
        const burst = S.scrollProgress < 0.15 ? S.clickBurst : 0;
        const amt = Math.max(S.scrollProgress, S.hoverAmt, burst, S.introAmt);
        parts.forEach((p) => {
          const k = Math.max(0, amt - p.delay);
          const dist = 5.5 * k;
          const ph = p.shapeIdx * ((2 * Math.PI) / 3);
          const fx = 0.012 * Math.sin(0.4 * t + ph) * (1 - amt);
          const fy = 0.008 * Math.cos(0.35 * t + ph) * (1 - amt);
          const fz = 0.006 * Math.sin(0.3 * t + 1.5 * ph) * (1 - amt);
          const mx = 0.008 * mouse.y * Math.cos(ph);
          const my = 0.008 * mouse.x * Math.sin(ph);
          const home = [
            [-6, 3, 0],
            [6, 3, 0],
            [0, -6, 0],
          ][p.shapeIdx] || [0, 0, 0];
          const vib = 0.018 * S.vibrateAmt * (1 - S.clickBurst);
          const vx = Math.sin(S.vibratePhase + 20 * p.delay) * vib;
          const vy = Math.cos(1.3 * S.vibratePhase + 2 * p.shapeIdx) * vib;
          const inv = 1 - S.s4Amt;
          p.mesh.position.set(
            p.explodeDir.x * dist * inv + fx * inv + mx + home[0] * S.s4Amt + vx,
            p.explodeDir.y * dist * inv + fy * inv + my + home[1] * S.s4Amt + vy,
            p.explodeDir.z * dist * inv + fz * inv + home[2] * S.s4Amt,
          );
          p.mesh.rotation.x = p.spinAxis.x * p.spinSpeed * k * Math.PI;
          p.mesh.rotation.y = p.spinAxis.y * p.spinSpeed * k * Math.PI;
          p.mesh.rotation.z = p.spinAxis.z * p.spinSpeed * k * Math.PI;
        });
        parts.forEach((p) => {
          if (p.isEdge) return;
          const m = p.mesh;
          if (!m._flashActive && !m._flash) return;
          const mat = m.material;
          m._flash = 0.92 * (m._flash || 0);
          if (m._flash < 0.002) {
            m._flash = 0;
            m._flashActive = false;
          }
          const f = m._flash;
          mat.envMapIntensity = 3 + 1.6 * f;
          mat.roughness = Math.max(0.02, 0.08 - 0.06 * f);
          mat.clearcoatRoughness = Math.max(0.01, 0.05 - 0.035 * f);
          mat.emissiveIntensity = 0.15 + 0.1 * f;
          mat.transmission = 0.35 + 0.32 * f;
          mat.opacity = 0.88 - 0.16 * f;
        });
        p1.position.set(4 * Math.sin(0.6 * t), 2 * Math.cos(0.4 * t), 3 * Math.cos(0.5 * t) + 2);
        p2.position.set(4 * Math.cos(0.5 * t), 2 * Math.sin(0.7 * t), 3 * Math.sin(0.3 * t) - 1);
        group.visible = false;
        if (!S.envReady) {
          cubeCam.update(renderer, scene);
          S.envReady = true;
        } else if (frame++ % 6 === 0 && (S.clickBurst > 0.01 || S.dragging || S.holding)) cubeCam.update(renderer, scene);
        group.visible = true;
        renderer.render(scene, camera);

        const target = Math.max(0, Math.min(1, (S.lastScroll / H - 0.08) / 0.44));
        S.smoothUndrawAmt += (target - S.smoothUndrawAmt) * 0.045;
        const anyBolt = S.bolts.some((b) => b.active);
        const drawing = S.smoothUndrawAmt < 0.995;
        if (anyBolt || drawing) {
          lctx.clearRect(0, 0, lineCanvas.width, lineCanvas.height);
          drawOverlay();
          lineTex.needsUpdate = true;
          renderer.autoClear = false;
          renderer.clearDepth();
          renderer.render(overlayScene, overlayCam);
          renderer.autoClear = true;
          S.canvasCleared = false;
        } else if (!S.canvasCleared) {
          lctx.clearRect(0, 0, lineCanvas.width, lineCanvas.height);
          lineTex.needsUpdate = true;
          renderer.autoClear = false;
          renderer.clearDepth();
          renderer.render(overlayScene, overlayCam);
          renderer.autoClear = true;
          S.canvasCleared = true;
        }

        audio.cooldown.current -= 0.016;
        S.bolts.forEach((b) => {
          const off = () => {
            b.line.material.opacity = 0;
            b.glowLines.forEach((g) => (g.line.material.opacity = 0));
            b.glowTubes.forEach((g) => {
              g.group.visible = false;
              g.material.opacity = 0;
            });
            b.travelLight.intensity = 0;
          };
          if (!b.active) return off();
          b.life -= 0.016;
          if (b.life <= 0) {
            b.active = false;
            return off();
          }
          const k = b.life / b.maxLife;
          const flicker = 0.7 + 0.3 * Math.random();
          b.line.material.opacity = k * flicker;
          b.glowLines.forEach((g, n) => (g.line.material.opacity = GLOW_LINES[n].maxOpacity * k * flicker));
          b.glowTubes.forEach((g) => {
            g.group.visible = true;
            g.material.opacity = g.layer.maxOpacity * k * flicker * (0.9 + 0.1 * Math.random());
          });
          const idx = 3 * Math.floor((1 - k) * 9);
          b.travelLight.position.set(b.pts[idx], b.pts[idx + 1], b.pts[idx + 2]);
          b.travelLight.intensity = (12 + 8 * Math.random()) * k;
        });
        if (audio.enabled && audio.ctx) {
          const fadeIn = S.s4ty < 80 ? Math.max(0, Math.min(1, (80 - S.s4ty) / 80)) : 0;
          const tgt = fadeIn > 0 ? 0.07 * (1 - fadeIn) : 0.07 + 0.93 * Math.max(S.scrollProgress, S.clickBurst);
          if (audio.woosh.gain && audio.woosh.node) {
            const g = audio.woosh.gain.gain.value;
            audio.woosh.gain.gain.setValueAtTime(g + (tgt - g) * 0.05, audio.ctx.currentTime);
          } else if (tgt > 0.01 && audio.woosh.autoStarted) audio.autoStartWoosh();
        }
      },
      true,
      'trionn-hero',
    );
    new IntersectionObserver(([e]) => cm.setActive(loopId, e.isIntersecting), { threshold: 0 }).observe(container);

    // ---- input
    let lastTouch = 0;
    let touchTimer = 0;
    window.addEventListener('mousemove', (e) => {
      if (performance.now() - lastTouch < 500) return;
      S.mouseX = (e.clientX / W) * 2 - 1;
      S.mouseY = -(2 * (e.clientY / H)) + 1;
      S.mouseScreenX = e.clientX;
      S.mouseScreenY = e.clientY;
      S.isTouchPointer = false;
      if (S.dragging) {
        S.rotY += (e.clientX - S.px) * 0.025;
        S.rotX += (e.clientY - S.py) * 0.025;
        S.rotX = Math.max(-Math.PI / 2, Math.min(Math.PI / 2, S.rotX));
        S.px = e.clientX;
        S.py = e.clientY;
      }
    });
    const touchAt = (e, resetSpark) => {
      if (e.pointerType !== 'touch') return;
      lastTouch = performance.now();
      clearTimeout(touchTimer);
      S.mouseScreenX = e.clientX;
      S.mouseScreenY = e.clientY;
      S.mouseX = (e.clientX / W) * 2 - 1;
      S.mouseY = -(2 * (e.clientY / H)) + 1;
      S.isTouchPointer = true;
      if (resetSpark) S.sparkHoverActive = false;
    };
    window.addEventListener('pointerdown', (e) => touchAt(e, true));
    window.addEventListener('pointermove', (e) => touchAt(e, false));
    const touchEnd = (e) => {
      if (e.pointerType !== 'touch') return;
      lastTouch = performance.now();
      clearTimeout(touchTimer);
      touchTimer = setTimeout(() => {
        S.mouseScreenX = -9999;
        S.mouseScreenY = -9999;
      }, 150);
    };
    window.addEventListener('pointerup', touchEnd);
    window.addEventListener('pointercancel', touchEnd);
    renderer.domElement.addEventListener('mousedown', (e) => {
      if (e.button !== 0) return;
      S.dragging = true;
      S.px = e.clientX;
      S.py = e.clientY;
    });
    renderer.domElement.addEventListener('contextmenu', (e) => e.preventDefault());
    window.addEventListener('mousedown', (e) => {
      if (e.button !== 0) return;
      const el = e.target;
      const inHero = !!el.closest('#hero-section');
      const inKF = !!el.closest('#keyfacts-section');
      const isSound = el.id === 'sound-toggle' || !!el.closest('#sound-toggle');
      const isLink = el.tagName === 'A' || !!el.closest('a');
      const isBtn = el.tagName === 'BUTTON' || !!el.closest('button');
      if (!inHero || inKF || isSound || isLink || isBtn) return;
      if (S.scrollProgress < 0.15 && !s3Visible) {
        window.dispatchEvent(new Event('trionn-blast:start'));
        S.holding = true;
        S.holdTime = 0;
        S.vibrateAmt = 1;
        S.vibratePhase = 0;
        S.clickBurst = 0;
        S.joinPlayed = false;
        audio.startVibrateSound();
      }
    });
    window.addEventListener('mouseup', () => {
      S.dragging = false;
      S.holding = false;
      S.vibrateAmt = 0;
      vibrateEls().forEach((el) => {
        el.style.transition = 'transform 0.6s cubic-bezier(0.25,0.46,0.45,0.94)';
        el.style.transform = 'translate(0px,0px) rotate(0deg)';
      });
      audio.stopVibrateSound();
      audio.stopExplodeSound();
      if (S.clickBurst >= 0.98 && !S.joinPlayed) {
        S.joinPlayed = true;
        audio.playJoinSound();
      }
    });
    const kick = () => audio.enabled && audio.autoStartWoosh();
    ['mousedown', 'touchstart', 'mousemove', 'scroll'].forEach((e) => document.addEventListener(e, kick, { once: true }));
    let rz = 0;
    window.addEventListener('resize', () => {
      cancelAnimationFrame(rz);
      rz = requestAnimationFrame(() => {
        W = innerWidth;
        H = innerHeight;
        camera.aspect = W / H;
        v = view();
        camera.fov = v.fov;
        camera.position.z = v.z;
        camera.updateProjectionMatrix();
        renderer.setPixelRatio(dpr());
        renderer.setSize(W, H);
        lineCanvas.width = W;
        lineCanvas.height = H;
        lineTex.needsUpdate = true;
        placeGroup();
        ScrollTrigger.refresh(true);
      });
    });
    if (soundOn) setSound(true);
  });

  // Pin the canvas for the first 4 screens; stop rendering + sound past 80%.
  ScrollTrigger.create({
    trigger: container,
    start: 'top top',
    end: ScrollTrigger.isTouch ? '+=300%' : '+=400%',
    pin: container,
    pinSpacing: false,
    anticipatePin: 1,
    onLeave: () => (container.style.display = 'none'),
    onEnterBack: () => (container.style.display = 'block'),
    onUpdate(self) {
      heroSuspended = self.progress >= 0.8;
      if (heroSuspended) {
        cm.suspend('trionn-hero', 'hero-scrolltrigger');
        audio.stopAllSounds();
        audio.setSoundEnabled(false);
      } else {
        cm.resume('trionn-hero', 'hero-scrolltrigger');
        if (soundOn) {
          audio.setSoundEnabled(true);
          audio.autoStartWoosh();
        }
      }
    },
  });
}
