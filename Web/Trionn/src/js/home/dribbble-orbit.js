// "Design in motion": images travel along a 3D helix ribbon while the section is pinned,
// then six shots fly into a grid with a wavy unfold. Ends with dark stripes into the footer.
import * as THREE from 'three';
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { whenReady } from '../core/state.js';

gsap.registerPlugin(ScrollTrigger);

const RIBBON = ['orbit-09', 'orbit-08', 'orbit-07', 'orbit-06', 'orbit-05', 'orbit-04', 'orbit-03', 'orbit-02', 'orbit-01'].map((n) => `/images/orbit/${n}.jpg`);
const GRID = ['orbit-01', 'orbit-02', 'orbit-05', 'orbit-03', 'orbit-08', 'orbit-07'].map((n) => `/images/orbit/${n}.jpg`);
const SPACING = 6.2;
const CARD_W = 5.8;
const ASPECT = 568 / 812;
const CARD_H = CARD_W * ASPECT;
const RISE = 28 / (2 * Math.PI * 2); // helix vertical rise per radian
const SEG = Math.sqrt(144 + RISE * RISE); // arc length per radian
const HELIX_LEN = 2 * Math.PI * 2 * SEG;
const TWO_PI = 2 * Math.PI;
const TAIL = Math.floor(86.80000000000001);

export function initDribbble() {
  const section = document.getElementById('dribbble-section');
  if (!section) return;
  gsap.ticker.lagSmoothing(0);
  gsap.ticker.fps(60);
  const canvas = section.querySelector('[data-drib-canvas]');
  const titleBox = section.querySelector('[data-drib-title]');
  const stripes = [...section.querySelectorAll('[data-drib-stripe]')];
  const mob = innerWidth < 768;
  const pinLen = innerHeight * ((mob ? 1.5 : 5) + 1);
  const ribbonLen = (RIBBON.length - 1) * SPACING + CARD_W;
  const titleEnd = ((0.5 * HELIX_LEN + ribbonLen + 10) / (HELIX_LEN + ribbonLen)) * (400 / 600);

  whenReady(() => {
    // big words slide apart
    const words = gsap.timeline({
      scrollTrigger: { trigger: section, start: 'top center', end: `+=${pinLen * titleEnd + innerHeight / 2}`, scrub: 0.6, invalidateOnRefresh: true },
    });
    words.to(section.querySelector('.top-word'), { x: '100vw', ease: 'none' }, 0).to(section.querySelector('.bottom-word'), { x: '-100vw', ease: 'none' }, 0);
    requestAnimationFrame(() => words.scrollTrigger?.refresh());

    const isMid = () => innerWidth >= 768 && innerWidth < 1200;
    const cols = () => (innerWidth < 768 ? 2 : 3);
    const camZ = () => (innerWidth < 768 ? 28 : isMid() ? 24 : 22);
    const fov = () => (innerWidth < 768 ? 58 : isMid() ? 54 : 52);
    const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: true });
    renderer.setPixelRatio(2);
    renderer.setSize(innerWidth, innerHeight);
    renderer.setClearColor(0x040508, 0);
    const scene = new THREE.Scene();

    const gridCardW = () => {
      const halfH = Math.tan((fov() * Math.PI) / 180 / 2) * camZ();
      const halfW = halfH * (innerWidth / innerHeight);
      const c = cols();
      const rows = innerWidth < 768 ? 3 : 2;
      const wide = innerWidth >= 1440;
      const gx = innerWidth < 768 ? 0.18 : isMid() ? 0.28 : wide ? 0.5 : 0.38;
      const gy = innerWidth < 768 ? 0.22 : isMid() ? 0.36 : wide ? 0.7 : 0.55;
      return Math.min(
        (2 * halfW * (innerWidth < 768 ? 0.88 : isMid() ? 0.84 : wide ? 0.78 : 0.8) - (c - 1) * gx) / c,
        (2 * halfH * (innerWidth < 768 || isMid() ? 0.82 : wide ? 0.78 : 0.8) - (rows - 1) * gy) / rows / ASPECT,
        innerWidth < 768 ? 99 : isMid() ? 8.5 : 9.2,
      );
    };
    const camera = new THREE.PerspectiveCamera(fov(), innerWidth / innerHeight, 0.1, 500);
    camera.position.set(0, 0, camZ());
    camera.lookAt(0, 0, 0);

    const loader = new THREE.TextureLoader();
    const total = RIBBON.length + 6;
    let loaded = 0;
    const onLoad = () => ++loaded === total && precompile();
    const tex = (src) => Object.assign(loader.load(src, onLoad), { minFilter: THREE.LinearFilter, magFilter: THREE.LinearFilter, generateMipmaps: false });
    const ribbonTex = RIBBON.map(tex);
    const gridTex = GRID.map(tex);

    // ---- grid shots (rounded corners in the fragment shader)
    let gridMeshes = [];
    const ROUNDED = `
      uniform sampler2D map;
      uniform vec2 uSize;
      uniform float uRadius;
      varying vec2 vUv;
      void main(){
        vec2 pxPos = (vUv - 0.5) * uSize;
        vec2 halfSize = uSize * 0.5;
        vec2 q = abs(pxPos) - halfSize + uRadius;
        float dist = min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - uRadius;
        float alpha = 1.0 - smoothstep(-0.5, 0.5, dist);
        if (alpha <= 0.0) discard;
        vec4 col = texture2D(map, vUv);
        gl_FragColor = vec4(col.rgb, col.a * alpha);
      }`;
    const VERT = 'varying vec2 vUv; void main(){ vUv=uv; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.0); }';
    function buildGrid() {
      gridMeshes.forEach((m) => scene.remove(m));
      gridMeshes = [];
      const w = gridCardW();
      const h = w * ASPECT;
      const pxPerUnit = innerHeight / (2 * Math.tan((fov() * Math.PI) / 180 / 2) * camZ());
      gridTex.forEach((t) => {
        const geo = new THREE.PlaneGeometry(w, h, 20, 12);
        const mesh = new THREE.Mesh(
          geo,
          new THREE.ShaderMaterial({
            uniforms: { map: { value: t }, uSize: { value: new THREE.Vector2(w * pxPerUnit, h * pxPerUnit) }, uRadius: { value: 8 } },
            vertexShader: VERT,
            fragmentShader: ROUNDED,
            side: THREE.DoubleSide,
            transparent: true,
          }),
        );
        mesh.visible = false;
        mesh.renderOrder = 3;
        mesh.frustumCulled = false;
        const pos = geo.attributes.position.array;
        const n = pos.length / 3;
        const rx = new Float32Array(n);
        const ry = new Float32Array(n);
        for (let i = 0; i < n; i++) {
          rx[i] = pos[3 * i];
          ry[i] = pos[3 * i + 1];
        }
        mesh.userData = { restX: rx, restY: ry, wave: 1, waveT: 0 };
        scene.add(mesh);
        gridMeshes.push(mesh);
      });
    }
    let gW = 0;
    let gH = 0;
    let gCols = 3;
    const measureGrid = () => {
      gW = gridCardW();
      gH = gW * ASPECT;
      gCols = cols();
    };
    measureGrid();

    function waveMesh(mesh, amt, t, idx) {
      const pos = mesh.geometry.attributes.position;
      const { restX, restY } = mesh.userData;
      const col = idx % gCols;
      const row = Math.floor(idx / gCols);
      const middle = col > 0 && col < gCols - 1;
      for (let i = 0; i < pos.count; i++) {
        const x = restX[i];
        const y = restY[i];
        let k;
        if (middle) k = 1 - (y / gH + 0.5);
        else {
          const u = x / gW + 0.5;
          const v = 1 - (y / gH + 0.5);
          k = col === 0 ? (row === 0 ? u + v : u + 1 - v) * 0.5 : (row === 0 ? 1 - u + v : 1 - u + 1 - v) * 0.5;
        }
        pos.setXYZ(i, x, y, amt * k * Math.sin(k * Math.PI * 0.9 - 2 * t) * gW * 0.12);
      }
      pos.needsUpdate = true;
    }

    // ---- helix path
    const helix = (a) => {
      const d = (a - TWO_PI) / 2;
      return new THREE.Vector3(12 * Math.cos(a), -16 + a * RISE - 2.5 * Math.exp(-d * d), 12 * Math.sin(a));
    };
    const helixTangent = (a) => {
      const d = (a - TWO_PI) / 2;
      const dy = ((-2 * d) / 2) * 2.5 * Math.exp(-d * d);
      return new THREE.Vector3(-12 * Math.sin(a), RISE - dy, 12 * Math.cos(a)).normalize();
    };
    {
      const pts = [];
      for (let i = 0; i <= 400; i++) pts.push(helix((i / 400) * TWO_PI * 2));
      const guide = new THREE.Line(new THREE.BufferGeometry().setFromPoints(pts), new THREE.LineBasicMaterial({ color: 0x666666, transparent: true, opacity: 0, depthWrite: false }));
      guide.renderOrder = -1;
      scene.add(guide);
    }
    const upper = [];
    const lower = [];
    {
      const off = 0.5 * CARD_H + (4 / innerHeight) * 2 * Math.tan((fov() * Math.PI) / 180 / 2) * camZ() + 0.12 * CARD_H;
      for (let i = 0; i <= 600; i++) {
        const a = (i / 600) * TWO_PI * 2;
        const p = helix(a);
        const n = new THREE.Vector3().crossVectors(helixTangent(a), new THREE.Vector3(Math.cos(a), 0, Math.sin(a))).normalize();
        n.y += 0.6;
        n.normalize();
        upper.push(new THREE.Vector3(p.x + n.x * off, p.y + n.y * off, p.z + n.z * off));
        lower.push(new THREE.Vector3(p.x - n.x * off, p.y - n.y * off, p.z - n.z * off));
      }
    }
    const railA = [...upper].reverse();
    const railB = [...lower].reverse();
    {
      // extend rail B up and off the top of the screen
      const halfH = Math.tan((fov() * Math.PI) / 180 / 2) * camZ();
      const a = railB[0];
      const b = railB[1];
      const dx = a.x - b.x;
      const dy = a.y - b.y;
      const dz = a.z - b.z;
      const l = Math.sqrt(dx * dx + dy * dy + dz * dz);
      const ux = dx / l;
      const uy = dy / l;
      const uz = dz / l;
      const reach = (halfH - a.y) / uy;
      const ext = [];
      for (let i = 20; i >= 1; i--) {
        const r = (i / 20) * reach;
        ext.push(new THREE.Vector3(a.x + ux * r, a.y + uy * r, a.z + uz * r));
      }
      railB.unshift(...ext);
    }
    const lw = innerWidth < 768 ? 1 : 2;
    const geoA = new THREE.BufferGeometry().setFromPoints(railA);
    const geoB = new THREE.BufferGeometry().setFromPoints(railB);
    geoA.setDrawRange(0, 0);
    geoB.setDrawRange(0, 0);
    const lineA = new THREE.Line(geoA, new THREE.LineBasicMaterial({ color: '#9E9E9E', linewidth: lw }));
    const lineB = new THREE.Line(geoB, new THREE.LineBasicMaterial({ color: '#9E9E9E', linewidth: lw }));
    [lineA, lineB].forEach((l) => {
      l.renderOrder = 5;
      l.frustumCulled = false;
      scene.add(l);
    });
    const hLine = (y, reverse = false) => {
      const halfW = Math.tan((fov() * Math.PI) / 180 / 2) * camZ() * (innerWidth / innerHeight);
      const inset = innerWidth < 768 ? 0 : halfW * (80 / innerWidth);
      const x0 = -halfW + inset;
      const x1 = halfW - inset;
      const pts = [];
      for (let i = 0; i <= 600; i++) {
        const t = i / 600;
        pts.push(new THREE.Vector3(reverse ? x1 - t * (x1 - x0) : x0 + t * (x1 - x0), y, 0));
      }
      return pts;
    };
    const gridLineA = new THREE.BufferGeometry().setFromPoints(hLine(0));
    const gridLineB = new THREE.BufferGeometry().setFromPoints(hLine(0));
    gridLineA.setDrawRange(0, 0);
    gridLineB.setDrawRange(0, 0);
    [gridLineA, gridLineB].forEach((g) => {
      const l = new THREE.Line(g, new THREE.LineBasicMaterial({ color: '#9E9E9E', transparent: true, opacity: 1 }));
      l.renderOrder = 5;
      l.frustumCulled = false;
      scene.add(l);
    });
    let gridLinesBuilt = false;

    // ---- ribbon cards bent along the helix
    const ribbon = ribbonTex.map((t) => {
      const m = new THREE.Mesh(
        new THREE.PlaneGeometry(1, 1, 116, 1),
        new THREE.ShaderMaterial({
          uniforms: { map: { value: t } },
          vertexShader: VERT,
          fragmentShader: 'uniform sampler2D map; varying vec2 vUv; void main(){ vec2 uv=vUv; if(gl_FrontFacing) uv.x=1.0-uv.x; gl_FragColor=texture2D(map,uv); }',
          side: THREE.DoubleSide,
        }),
      );
      m.visible = false;
      m.renderOrder = 1;
      m.frustumCulled = false;
      m.geometry.boundingBox = new THREE.Box3(new THREE.Vector3(-1e3, -1e3, -1e3), new THREE.Vector3(1e3, 1e3, 1e3));
      m.geometry.boundingSphere = new THREE.Sphere(new THREE.Vector3(), 1e3);
      scene.add(m);
      return m;
    });
    function bendOnHelix(mesh, s, scale = 1) {
      const pos = mesh.geometry.attributes.position;
      const uv = mesh.geometry.attributes.uv;
      const w = CARD_W * scale;
      const start = s + 2.9 - 0.5 * w;
      const h = CARD_H * scale;
      const writeUv = !mesh.userData.uvWritten;
      for (let i = 0; i < 117; i++) {
        const t = i / 116;
        const a = (start + t * w) / SEG;
        const c = Math.cos(a);
        const sn = Math.sin(a);
        const d = (a - TWO_PI) / 2;
        const bump = 2.5 * Math.exp(-d * d);
        const px = 12 * c;
        const py = -16 + a * RISE - bump;
        const pz = 12 * sn;
        let tx = -12 * sn;
        let ty = RISE - ((-2 * d) / 2) * bump;
        let tz = 12 * c;
        const tl = Math.sqrt(tx * tx + ty * ty + tz * tz) || 1;
        tx /= tl;
        ty /= tl;
        tz /= tl;
        let nx = ty * sn;
        let ny = tz * c - tx * sn;
        let nz = -ty * c;
        let nl = Math.sqrt(nx * nx + ny * ny + nz * nz) || 1;
        nx /= nl;
        ny /= nl;
        nz /= nl;
        ny += 0.6;
        nl = Math.sqrt(nx * nx + ny * ny + nz * nz) || 1;
        nx /= nl;
        ny /= nl;
        nz /= nl;
        for (let r = 0; r < 2; r++) {
          const o = (r === 0 ? -0.5 : 0.5) * h;
          const k = 117 * r + i;
          pos.setXYZ(k, px + nx * o, py + ny * o, pz + nz * o);
          if (writeUv) uv.setXY(k, t, r);
        }
      }
      pos.needsUpdate = true;
      if (writeUv) {
        uv.needsUpdate = true;
        mesh.userData.uvWritten = true;
      }
      mesh.position.set(0, 0, 0);
      mesh.rotation.set(0, 0, 0);
      mesh.scale.set(1, 1, 1);
    }
    buildGrid();
    function precompile() {
      const a = ribbon.map((m) => m.visible);
      const b = gridMeshes.map((m) => m.visible);
      ribbon.forEach((m) => (m.visible = true));
      gridMeshes.forEach((m) => (m.visible = true));
      renderer.compile(scene, camera);
      renderer.render(scene, camera);
      ribbon.forEach((m, i) => (m.visible = a[i]));
      gridMeshes.forEach((m, i) => (m.visible = b[i]));
      renderer.clear();
    }
    precompile();

    const helixPart = mob ? 3 : 5;
    const pinTotal = helixPart + 1.5;
    const pinPx = innerHeight * pinTotal;
    const helixFrac = helixPart / pinTotal;
    let frameFn = null;
    let watch = null;
    let ticking = false;
    const step = () => frameFn?.();
    const stopTick = () => {
      if (ticking) {
        gsap.ticker.remove(step);
        ticking = false;
      }
    };
    const st = ScrollTrigger.create({
      trigger: section,
      start: 'top top',
      end: `+=${pinPx}`,
      pin: true,
      anticipatePin: 1,
      onUpdate: () => {
        step();
        watch?.();
      },
      onRefresh: step,
    });
    const footer = document.getElementById('site-footer');
    if (footer) gsap.set(footer, { marginTop: '-100dvh' });
    requestAnimationFrame(() => st.refresh());
    let roRaf = 0;
    const ro = new ResizeObserver(() => {
      if (st.progress > 0) return ro.disconnect();
      cancelAnimationFrame(roRaf);
      roRaf = requestAnimationFrame(() => st.refresh());
    });
    ro.observe(document.body);

    const ray = new THREE.Raycaster();
    const pointer = new THREE.Vector2();
    let pointerIn = false;
    section.addEventListener('pointermove', (e) => {
      const r = canvas.getBoundingClientRect();
      pointer.x = ((e.clientX - r.left) / r.width) * 2 - 1;
      pointer.y = -(2 * ((e.clientY - r.top) / r.height)) + 1;
      pointerIn = true;
    });
    section.addEventListener('pointerleave', () => (pointerIn = false));

    let lastT = 0;
    let drawA = 0;
    let drawB = 0;
    let smoothY = scrollY;
    let stripeTL = null;
    let entered = false;
    let done = false;
    const near = () => {
      const s = st.start;
      const h = innerHeight;
      return scrollY + h + h > s && scrollY - h < s + pinPx;
    };
    frameFn = () => {
      const time = gsap.ticker.time;
      if (!near()) {
        entered = false;
        lastT = 0;
        return;
      }
      const first = !entered;
      if (first) {
        smoothY = scrollY;
        entered = true;
      }
      const rawP = pinPx > 0 ? Math.max(0, Math.min(1, (scrollY - st.start) / pinPx)) : 0;
      const finished = (rawP - helixFrac) / (1 - helixFrac) >= 1;
      if (finished) {
        if (done) return;
        done = true;
      } else done = false;
      const ms = 1000 * time;
      const dt = lastT ? Math.min((ms - lastT) / 1000, 0.05) : 1 / 60;
      lastT = ms;
      const snap = first || finished;
      if (snap) smoothY = scrollY;
      else smoothY += (scrollY - smoothY) * (1 - Math.pow(0.001, dt));
      const helixP = Math.min((pinPx > 0 ? Math.max(0, Math.min(1, (smoothY - st.start) / pinPx)) : 0) / helixFrac, 1);
      const outroP = Math.max(0, Math.min(1, (rawP - helixFrac) / (1 - helixFrac)));
      if (!stripeTL && stripes.length) {
        const tl = gsap.timeline({ paused: true, defaults: { ease: 'none' } });
        tl.addLabel('stripes_start');
        const n = stripes.length;
        for (let i = 0; i < n; i++) tl.to(stripes[i], { scaleY: 1, duration: 0.3, ease: 'none' }, `stripes_start+=${(0.3 * (n - 1 - i)) / (n - 1 || 1)}`);
        tl.to({}, { duration: 0.1 });
        stripeTL = tl;
      }
      stripeTL?.progress(outroP);
      const P = Math.min(1, helixP / (400 / 600));
      const tA = P * (601 + TAIL);
      const tB = P * (621 + TAIL);
      if (snap) {
        drawA = tA;
        drawB = tB;
      } else {
        const k = 1 - Math.pow(0.01, dt);
        drawA += (tA - drawA) * k;
        drawB += (tB - drawB) * k;
      }
      const ea = Math.floor(drawA);
      const sa = Math.max(0, ea - TAIL);
      geoA.setDrawRange(sa, Math.max(0, Math.min(ea, 601) - sa + 1));
      const eb = Math.floor(drawB);
      const sb = Math.max(0, eb - TAIL);
      geoB.setDrawRange(sb, Math.max(0, Math.min(eb, 621) - sb + 1));
      const head = P * (HELIX_LEN + ribbonLen) - ribbonLen + 25;
      for (let i = 0; i < ribbon.length; i++) {
        const s = head + SPACING * i;
        const vis = P < 1 && s > 0 && s < HELIX_LEN;
        ribbon[i].visible = vis;
        if (vis) bendOnHelix(ribbon[i], Math.min(s, HELIX_LEN - 0.001), ribbon[i].userData.hoverScale ?? 1);
      }
      let hovered = null;
      if (pointerIn) {
        ray.setFromCamera(pointer, camera);
        const vis = ribbon.filter((m) => m.visible);
        if (vis.length) {
          const hit = ray.intersectObjects(vis, false);
          if (hit.length) hovered = hit[0].object;
        }
      }
      const k3 = 1 - Math.pow(0.001, dt);
      ribbon.forEach((m) => {
        const cur = m.userData.hoverScale ?? 1;
        const tgt = m === hovered && m.visible ? 1.12 : 1;
        m.userData.hoverScale = cur + (tgt - cur) * k3;
      });
      const G = Math.max(0, Math.min(1, (helixP - titleEnd) / (1 - titleEnd)));
      const title = titleBox.querySelector('.title');
      if (title) title.style.opacity = String(Math.max(0, 1 - 4 * G));
      if (G > 0 && !gridLinesBuilt) {
        const rows = innerWidth < 768 ? 3 : 2;
        const gy = innerWidth < 768 ? 0.22 : isMid() ? 0.36 : 0.55;
        const h = gridCardW() * ASPECT;
        const span = rows * h + (rows - 1) * gy;
        if (innerWidth < 768) {
          gridLineA.setFromPoints(hLine(0.5 * span - h - 0.5 * gy, false));
          gridLineB.setFromPoints(hLine(0.5 * span - 2 * h - 1.5 * gy, true));
        } else {
          gridLineA.setFromPoints(hLine(0, false));
          gridLineB.setFromPoints(hLine(0, false));
        }
        gridLineA.setDrawRange(0, 0);
        gridLineB.setDrawRange(0, 0);
        gridLinesBuilt = true;
      }
      if (gridLinesBuilt) {
        const e = 1 - Math.pow(1 - Math.max(0, Math.min(1, (G - 0.2) / 0.8)), 2.5);
        gridLineA.setDrawRange(0, Math.round(600 * e));
        if (innerWidth < 768) {
          const e2 = Math.max(0, Math.min(1, (G - 0.2 - 0.08) / 0.7200000000000001));
          gridLineB.setDrawRange(0, Math.round((1 - Math.pow(1 - e2, 2.5)) * 600));
        } else gridLineB.setDrawRange(0, 0);
      }
      const halfH = Math.tan((fov() * Math.PI) / 180 / 2) * camera.position.z;
      const halfW = halfH * camera.aspect;
      for (let i = 0; i < 6; i++) {
        const m = gridMeshes[i];
        if (!m) continue;
        const r = Math.max(0, Math.min(1, (G - 0.08 * i) / 0.4));
        if (r <= 0 && !m.userData.wave) {
          m.visible = false;
          continue;
        }
        m.visible = true;
        const e = 1 - Math.pow(1 - r, 3);
        const rows = innerWidth < 768 ? 3 : 2;
        const gx = innerWidth < 768 ? 0.18 : isMid() ? 0.28 : 0.38;
        const gy = innerWidth < 768 ? 0.22 : isMid() ? 0.36 : 0.55;
        const row = Math.floor(i / gCols);
        const home = new THREE.Vector3(-(0.5 * (gCols * gW + (gCols - 1) * gx)) + 0.5 * gW + (i % gCols) * (gW + gx), 0.5 * (rows * gH + (rows - 1) * gy) - 0.5 * gH - row * (gH + gy), 0);
        const col = i % gCols;
        const fromY = i < gCols ? halfH + 2 * gH : -halfH - 2 * gH;
        const fromX = col === 0 ? -halfW - 2 * gW : col === gCols - 1 ? halfW + 2 * gW : home.x;
        m.position.set(fromX + (home.x - fromX) * e, fromY + (home.y - fromY) * e, 0);
        m.userData.waveT += 1.08 * dt;
        m.userData.wave = r < 1 ? Math.min(1, m.userData.wave + 1.8 * dt) : Math.max(0, m.userData.wave - 0.72 * dt);
        if (m.userData.wave > 0) {
          waveMesh(m, m.userData.wave, m.userData.waveT, i);
          m.userData.waveFlat = false;
        } else if (!m.userData.waveFlat) {
          waveMesh(m, 0, m.userData.waveT, i);
          m.userData.waveFlat = true;
        }
      }
      renderer.render(scene, camera);
    };
    watch = () => {
      if (near()) {
        if (!ticking) {
          gsap.ticker.add(step);
          ticking = true;
        }
      } else stopTick();
    };
    watch();
    step();

    let rz = 0;
    window.addEventListener('resize', () => {
      cancelAnimationFrame(rz);
      rz = requestAnimationFrame(() => {
        camera.fov = fov();
        camera.aspect = innerWidth / innerHeight;
        camera.position.set(0, 0, camZ());
        camera.updateProjectionMatrix();
        renderer.setSize(innerWidth, innerHeight);
        measureGrid();
        buildGrid();
        gridLinesBuilt = false;
        ScrollTrigger.refresh();
      });
    });
  });
}
