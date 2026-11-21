// Project-card thumbnails rendered as WebGL planes on one shared fixed canvas so they can ripple
// like a flag: a 3s wave when a card first appears, and a looping wave while hovered.
import * as THREE from 'three';
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';

gsap.registerPlugin(ScrollTrigger);

const VERT = `
  varying vec2 vUv;
  void main(){
    vUv = uv;
    gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
  }`;
const FRAG = `
  uniform sampler2D map;
  uniform float alpha;
  uniform vec2 uSize;
  uniform float uRadius;
  varying vec2 vUv;
  void main(){
    vec2 pxPos = (vUv - 0.5) * uSize;
    vec2 halfSize = uSize * 0.5;
    vec2 q = abs(pxPos) - halfSize + uRadius;
    float dist = min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - uRadius;
    float edge = 1.0 - smoothstep(-0.5, 0.5, dist);
    if (edge <= 0.0) discard;
    vec4 c = texture2D(map, vUv);
    gl_FragColor = vec4(c.rgb, c.a * alpha * edge);
  }`;

const easeInOut3 = (e) => (e < 0.5 ? 4 * e * e * e : 1 - Math.pow(-2 * e + 2, 3) / 2);
const cardOpacity = (el) => parseFloat(el.style.opacity || getComputedStyle(el).opacity || '0');

class FlagCard {
  constructor(card, stage, loader, wake) {
    this.cardEl = card;
    this.stage = stage;
    this.loader = loader;
    this.wake = wake;
    this.thumb = card.querySelector('.card-thumb');
    this.img = this.thumb ? this.thumb.querySelector('img') : null;
    if (this.img) this.img.style.visibility = 'hidden';
    this.mesh = null;
    this.running = false;
    this.hover = false;
    this.pointerInside = false;
    this.hoverQueued = false;
    this.settling = false;
    this.texReady = false;
    this.pendingIntro = false;
    this.visible = false;
    this.curWAmt = 0;
    this.curWaveT = 0;
    this._onEnter = () => this.startHover();
    this._onLeave = () => this.stopHover();
    this.build();
    card.addEventListener('mouseenter', this._onEnter);
    card.addEventListener('mouseleave', this._onLeave);
  }
  build() {
    if (!this.thumb || !this.img) return;
    const r = this.thumb.getBoundingClientRect();
    const w = r.width;
    const h = r.height;
    if (w < 2 || h < 2) return;
    this.lastW = w;
    this.lastH = h;
    if (this.mesh) {
      this.stage.scene.remove(this.mesh);
      const tex = this.mesh.material.uniforms.map.value;
      this.mesh.geometry.dispose();
      this.mesh.material.dispose();
      tex?.dispose?.();
      this.mesh = null;
    }
    const geo = new THREE.PlaneGeometry(w, h, 32, 24);
    const pos = geo.attributes.position;
    this.restX = new Float32Array(pos.count);
    this.restY = new Float32Array(pos.count);
    for (let i = 0; i < pos.count; i++) {
      this.restX[i] = pos.getX(i);
      this.restY[i] = pos.getY(i);
    }
    const tex = this.loader.load(this.img.currentSrc || this.img.src, () => {
      this.texReady = true;
      this.applyWave(0, 0);
      this.updatePosition();
      this.render();
      if (this.pendingIntro) {
        this.pendingIntro = false;
        this.runIntro();
      }
    });
    tex.minFilter = THREE.LinearFilter;
    tex.magFilter = THREE.LinearFilter;
    tex.generateMipmaps = false;
    const mat = new THREE.ShaderMaterial({
      uniforms: { map: { value: tex }, alpha: { value: 0 }, uSize: { value: new THREE.Vector2(w, h) }, uRadius: { value: 8 } },
      vertexShader: VERT,
      fragmentShader: FRAG,
      transparent: true,
      side: THREE.DoubleSide,
      depthTest: false,
      depthWrite: false,
    });
    this.mesh = new THREE.Mesh(geo, mat);
    this.stage.scene.add(this.mesh);
    this.updatePosition();
  }
  updatePosition() {
    if (!this.mesh || !this.thumb) return false;
    const r = this.thumb.getBoundingClientRect();
    this.mesh.position.x = r.left + 0.5 * r.width - 0.5 * this.stage.w;
    this.mesh.position.y = 0.5 * this.stage.h - (r.top + 0.5 * r.height);
    this.mesh.visible = r.bottom > -160 && r.top < this.stage.h + 160;
    this.mesh.material.uniforms.alpha.value = Math.max(0, Math.min(1, cardOpacity(this.cardEl)));
    return this.mesh.visible;
  }
  applyWave(amt, t) {
    if (!this.mesh || !this.restX) return;
    const pos = this.mesh.geometry.attributes.position;
    const h = this.lastH;
    const w = this.lastW;
    for (let i = 0; i < pos.count; i++) {
      const x = this.restX[i];
      const y = this.restY[i];
      const k = 1 - (y / h + 0.5);
      pos.setXYZ(i, x, y, amt * k * Math.sin(k * Math.PI * 1.2 - 1.8 * t) * w * 0.04);
    }
    pos.needsUpdate = true;
  }
  runIntro() {
    if (!this.texReady) {
      this.pendingIntro = true;
      return;
    }
    this.hover = false;
    this.settling = false;
    this.running = true;
    this.startTime = performance.now();
    this.wake();
  }
  startHover() {
    this.pointerInside = true;
    if (!this.texReady) return;
    if (this.running && !this.hover) {
      this.hoverQueued = true;
      this.wake();
      return;
    }
    this.hoverQueued = false;
    this.hover = true;
    this.settling = false;
    this.running = true;
    this.startTime = performance.now();
    this.wake();
  }
  stopHover() {
    this.pointerInside = false;
    this.hoverQueued = false;
    if (!this.mesh || !this.texReady) return;
    if (this.running && !this.hover) return this.wake();
    this.hover = false;
    this.running = false;
    this.settling = true;
    this.settleFrom = this.curWAmt;
    this.settleT = this.curWaveT;
    this.settleStart = performance.now();
    this.wake();
  }
  tick(now) {
    this.updatePosition();
    if (!this.mesh || !this.texReady) return false;
    if (this.running) {
      const el = now - this.startTime;
      let amt;
      let t;
      if (this.hover) {
        const p = (el % 3000) / 3000;
        amt = 0.18 * Math.sin(Math.PI * p);
        t = p * Math.PI * 2;
      } else {
        const p = Math.min(el / 3000, 1);
        amt = easeInOut3(Math.sin(Math.PI * p));
        t = p * Math.PI * 2.2;
        if (el >= 3000) {
          this.applyWave(0, 0);
          this.curWAmt = 0;
          this.curWaveT = 0;
          if (this.hoverQueued && this.pointerInside) {
            this.hoverQueued = false;
            this.hover = true;
            this.running = true;
            this.settling = false;
            this.startTime = now;
          } else {
            this.hoverQueued = false;
            this.running = false;
            this.settling = true;
            this.settleFrom = 0;
            this.settleT = 0;
            this.settleStart = now;
          }
        }
      }
      this.curWAmt = amt;
      this.curWaveT = t;
      this.applyWave(amt, t);
      return true;
    }
    if (this.settling) {
      const dur = this.hover ? 500 : 300;
      const p = Math.min((now - this.settleStart) / dur, 1);
      const amt = this.settleFrom * (1 - easeInOut3(p));
      this.curWAmt = amt;
      this.applyWave(amt, this.settleT);
      if (p >= 1) {
        this.settling = false;
        this.curWAmt = 0;
        this.applyWave(0, 0);
      }
      return this.settling;
    }
    return false;
  }
  render() {
    this.stage.renderer.render(this.stage.scene, this.stage.camera);
  }
}

export function initFlagwave(root = document) {
  const cards = [...root.querySelectorAll('.project-card')];
  if (!cards.length) return;
  const canvas = document.createElement('canvas');
  canvas.id = 'shared-card-wave-canvas';
  document.body.appendChild(canvas);
  const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: true, powerPreference: 'high-performance' });
  renderer.setPixelRatio(Math.min(devicePixelRatio || 1, 1.5));
  renderer.setClearColor(0, 0);
  const scene = new THREE.Scene();
  const camera = new THREE.PerspectiveCamera(45, 1, 0.1, 20000);
  const stage = { canvas, renderer, scene, camera, w: innerWidth, h: innerHeight };
  stage.resize = () => {
    stage.w = innerWidth;
    stage.h = innerHeight;
    camera.aspect = stage.w / stage.h;
    camera.position.set(0, 0, (0.5 * stage.h) / Math.tan(0.5 * THREE.MathUtils.degToRad(camera.fov)));
    camera.updateProjectionMatrix();
    renderer.setSize(stage.w, stage.h, false);
  };
  stage.resize();
  const loader = new THREE.TextureLoader();
  let raf = 0;
  let queued = false;
  let hidden = document.hidden;
  let revealed = 0;
  let width = innerWidth;
  let resizeTimer = 0;
  let resizeRaf = 0;

  const wake = () => {
    if (!hidden && !raf) raf = requestAnimationFrame(loop);
  };
  const loop = (now) => {
    raf = 0;
    if (hidden) return;
    let animating = false;
    let any = false;
    list.forEach((c) => {
      if (c.tick(now)) animating = true;
      if (c.mesh && c.mesh.visible) any = true;
    });
    if (any) renderer.render(scene, camera);
    if (animating) raf = requestAnimationFrame(loop);
  };
  const sync = () => {
    if (hidden) return;
    let any = false;
    list.forEach((c) => c.updatePosition() && (any = true));
    if (any) renderer.render(scene, camera);
  };
  const syncSoon = () => {
    if (queued) return;
    queued = true;
    requestAnimationFrame(() => {
      queued = false;
      sync();
    });
  };
  const list = cards.map((c) => new FlagCard(c, stage, loader, wake));

  const io = new IntersectionObserver(
    (entries) =>
      entries.forEach((e) => {
        const c = list.find((x) => x.cardEl === e.target);
        if (c && e.isIntersecting) {
          e.target.classList.add('card-revealed');
          c.updatePosition();
          syncSoon();
        }
      }),
    { threshold: 0.14, rootMargin: '0px 0px -5% 0px' },
  );
  cards.forEach((c) => io.observe(c));

  window.addEventListener(
    'resize',
    () => {
      if (innerWidth === width) return;
      width = innerWidth;
      clearTimeout(resizeTimer);
      resizeTimer = setTimeout(() => {
        cancelAnimationFrame(resizeRaf);
        resizeRaf = requestAnimationFrame(() => {
          stage.resize();
          list.forEach((c) => {
            const r = c.thumb?.getBoundingClientRect();
            if (r && (Math.abs(r.width - c.lastW) > 2 || Math.abs(r.height - c.lastH) > 2)) c.build();
            else c.updatePosition();
          });
          ScrollTrigger.refresh();
          syncSoon();
        });
      }, 180);
    },
    { passive: true },
  );
  window.addEventListener('scroll', syncSoon, { passive: true });
  window.addEventListener('wheel', syncSoon, { passive: true });
  document.addEventListener('visibilitychange', () => {
    hidden = document.hidden;
    if (hidden && raf) {
      cancelAnimationFrame(raf);
      raf = 0;
    } else syncSoon();
  });
  gsap.ticker.add(() => hidden || sync());
  ScrollTrigger.addEventListener('scrollEnd', syncSoon);
  ScrollTrigger.addEventListener('refresh', syncSoon);

  // Start each card's intro wave the first time it becomes visible.
  const poll = setInterval(() => {
    let pending = 0;
    list.forEach((c) => {
      if (c.visible) return;
      pending++;
      if (cardOpacity(c.cardEl) > 0.01) {
        c.visible = true;
        revealed++;
        c.runIntro();
      }
    });
    if (pending === 0 || revealed >= list.length) clearInterval(poll);
  }, 80);
  syncSoon();
}
