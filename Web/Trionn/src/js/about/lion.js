// About hero lion: depth-displaced image (WebGL) + draggable horizontal "strips" drawn on a 2D canvas
// with spring physics, curtain/growl audio while dragging.
import { getCanvasManager } from '../lib/canvas-manager.js';
import { on, soundEnabled } from '../core/state.js';

const STRIP = 35;
const BAND = 28;
const COLS = 32;
const CLEAR = 'rgba(255,247,216,0)';
const SRC = {
  desktop: { image: '/images/about/lion.jpg', depth: '/images/about/lion-depth.jpg' },
  mobile: { image: '/images/about/lion-mobile.jpg', depth: '/images/about/lion-mobile-depth.jpg' },
};
const VERT = `
attribute vec2 aPosition;
varying vec2 vUv;
void main() {
  vUv = aPosition * 0.5 + 0.5;
  gl_Position = vec4(aPosition, 0.0, 1.0);
}`;
const FRAG = `
precision highp float;
varying vec2 vUv;
uniform vec2 uResolution;
uniform sampler2D uImage;
uniform sampler2D uDepth;
uniform vec2 uImageScale;
uniform vec2 uMouseEase;
uniform float uTime;
uniform float uHover;
vec2 containUv(vec2 uv, vec2 viewport, vec2 image) {
  float vr = viewport.x / viewport.y;
  float ir = image.x / image.y;
  vec2 scale = vec2(1.0);
  if (vr > ir) scale.x = ir / vr; else scale.y = vr / ir;
  return (uv - 0.5) / scale + 0.5;
}
void main() {
  vec2 contained = containUv(vUv, uResolution, uImageScale);
  bool outside = contained.x < 0.0 || contained.x > 1.0 || contained.y < 0.0 || contained.y > 1.0;
  vec3 bg = vec3(1.0);
  if (outside) { gl_FragColor = vec4(bg, 1.0); return; }
  vec2 mouse = (uMouseEase - 0.5) * vec2(2.0, -2.0);
  float depth = texture2D(uDepth, contained).r;
  float breathing = sin(uTime * 0.0012) * 0.5 + 0.5;
  float amount = (0.03 + 0.012 * breathing) * uHover;
  vec2 disp = mouse * depth * amount;
  vec2 uv = contained - disp;
  float r = texture2D(uImage, uv + disp * 0.16).r;
  float g = texture2D(uImage, uv).g;
  float b = texture2D(uImage, uv - disp * 0.16).b;
  float a = texture2D(uImage, uv).a;
  vec3 color = mix(bg, vec3(r,g,b), a);
  gl_FragColor = vec4(color, 1.0);
}`;

export function initLion(root, { onLoad } = {}) {
  const wrap = root.querySelector('[data-lion-wrap]');
  const canvas = root.querySelector('[data-lion-canvas]');
  const overlay = root.querySelector('[data-lion-overlay]');
  let sound = soundEnabled();
  on('trionn-sound:change', ({ detail }) => (sound = detail.enabled));
  let started = false;
  const start = () => {
    if (started) return;
    started = true;
    run();
  };
  if (document.documentElement.dataset.trionnLionStart === 'true') start();
  else window.addEventListener('trionn:about-lion-start', start, { once: true });

  function run() {
    const mobileGL = innerWidth <= 768;
    const gl = canvas.getContext('webgl', { antialias: !mobileGL, alpha: true, premultipliedAlpha: false, powerPreference: 'high-performance' });
    if (!gl) return console.warn('WebGL not supported; lion animation disabled.');
    // audio
    let actx = null;
    let audioLoaded = false;
    let curtainBuf = null;
    let growlBuf = null;
    let curtainSrc = null;
    let curtainGain = null;
    let growlSrc = null;
    let growlGain = null;
    let travel = 0;
    let lastY = 0;
    let growlStart = 0;
    let curtainOn = false;
    let growlOn = false;
    let curtainStart = 0;
    const ctx = () => actx || (actx = new (window.AudioContext || window.webkitAudioContext)());
    const loadAudio = () => {
      if (!sound || audioLoaded) return;
      audioLoaded = true;
      const c = ctx();
      fetch('/audio/curtain.mp3').then((r) => r.arrayBuffer()).then((b) => c.decodeAudioData(b)).then((b) => (curtainBuf = b)).catch(() => {});
      fetch('/audio/lion-growl.mp3').then((r) => r.arrayBuffer()).then((b) => c.decodeAudioData(b)).then((b) => (growlBuf = b)).catch(() => {});
    };
    // strips state
    let hit = null;
    let g2 = null;
    let W = 1;
    let H = 1;
    let count = 0;
    let colW = 1;
    let off = null;
    let vel = null;
    let pos = null;
    let dragging = false;
    let dragRow = -1;
    let dragCol = -1;
    let dirty = true;
    const shape = new Float32Array(COLS + 1);
    const reshape = () => {
      const c = (dragCol >= 0 ? dragCol : 16) / COLS;
      for (let i = 0; i <= COLS; i++) {
        const d = i / COLS - c;
        shape[i] = Math.exp(-(15.4320987654321 * (d * d)));
      }
    };
    reshape();
    const press = (x, y) => {
      if (!hit) return false;
      loadAudio();
      const r = hit.getBoundingClientRect();
      const lx = x - r.left;
      const ly = y - r.top;
      const row = Math.floor(ly / STRIP);
      if (row < 0 || row >= count) return false;
      dragging = true;
      dragRow = row;
      dragCol = Math.round((lx / W) * COLS);
      lastY = ly;
      travel = 0;
      curtainOn = false;
      growlOn = false;
      reshape();
      dirty = true;
      return true;
    };
    const audioTick = () => {
      if (!off) return;
      if (sound) loadAudio();
      if (!curtainOn && travel > 1 && sound) {
        const c = ctx();
        if (curtainBuf && !curtainOn) {
          if (c.state === 'suspended') c.resume();
          curtainOn = true;
          curtainStart = c.currentTime;
          try {
            curtainSrc?.stop();
          } catch {}
          const d = curtainBuf.duration;
          const ls = Math.min(0.1, 0.1 * d);
          const le = Math.min(1.5, 0.5 * d);
          curtainSrc = c.createBufferSource();
          curtainSrc.buffer = curtainBuf;
          curtainSrc.loop = true;
          curtainSrc.loopStart = ls;
          curtainSrc.loopEnd = le;
          curtainGain = c.createGain();
          curtainGain.gain.value = 0;
          curtainSrc.connect(curtainGain);
          curtainGain.connect(c.destination);
          curtainSrc.start(0, ls);
        }
      }
      if (!growlOn && curtainOn && Math.abs(off[dragRow]) > 15 && actx && actx.currentTime - curtainStart >= 0.5 && sound && growlBuf) {
        const c = ctx();
        if (c.state === 'suspended') c.resume();
        growlOn = true;
        growlStart = c.currentTime;
        try {
          growlSrc?.stop();
        } catch {}
        const st = Math.random() * Math.max(0, growlBuf.duration - 1.7);
        growlSrc = c.createBufferSource();
        growlSrc.buffer = growlBuf;
        growlSrc.loop = false;
        growlGain = c.createGain();
        growlGain.gain.value = 0;
        growlSrc.connect(growlGain);
        growlGain.connect(c.destination);
        growlSrc.start(0, st);
      }
    };
    const move = (y) => {
      if (!dragging || !hit || !off) return;
      const ly = y - hit.getBoundingClientRect().top;
      travel += Math.abs(ly - lastY);
      lastY = ly;
      off[dragRow] = ly - STRIP * dragRow - 14;
      audioTick();
      dirty = true;
    };
    const release = () => {
      if (!dragging) return;
      dragging = false;
      dirty = true;
      const wasOn = curtainOn;
      curtainOn = false;
      growlOn = false;
      if (!sound) return;
      try {
        curtainSrc?.stop();
      } catch {}
      curtainSrc = null;
      curtainGain = null;
      try {
        growlSrc?.stop();
      } catch {}
      growlSrc = null;
      growlGain = null;
      if (!wasOn) return;
      const c = ctx();
      if (c.state === 'suspended') c.resume();
      if (curtainBuf) {
        const at = Math.min(1.8, 0.6 * curtainBuf.duration);
        const s = c.createBufferSource();
        s.buffer = curtainBuf;
        const g = c.createGain();
        g.gain.value = 0.4;
        g.gain.setTargetAtTime(0, c.currentTime + 0.2, 0.1);
        s.connect(g);
        g.connect(c.destination);
        s.start(0, at);
      }
    };
    const bandPath = (y0, amp, h) => {
      for (let i = 0; i <= COLS; i++) {
        const x = i * colW;
        const y = y0 + amp * shape[i];
        i === 0 ? g2.moveTo(x, y) : g2.lineTo(x, y);
      }
      for (let i = COLS; i >= 0; i--) g2.lineTo(i * colW, y0 + amp * shape[i] + h);
      g2.closePath();
    };
    const drawBand = (i, y, h) => {
      if (!g2 || h < 0.5) return;
      const base = STRIP * i;
      const amp = y - base;
      g2.beginPath();
      bandPath(base, amp, h);
      let grad = g2.createLinearGradient(0, y, 0, y + 2 * h);
      grad.addColorStop(0, CLEAR);
      grad.addColorStop(1, '#FFF7D8');
      g2.fillStyle = grad;
      g2.fill();
      if (amp < 0) {
        const k = Math.min(1, Math.abs(amp) / 30);
        g2.beginPath();
        bandPath(base, amp, h);
        grad = g2.createLinearGradient(0, y + h, 0, y);
        grad.addColorStop(0, CLEAR);
        grad.addColorStop(1, `rgba(255,247,216,${k.toFixed(3)})`);
        g2.fillStyle = grad;
        g2.fill();
      }
      g2.beginPath();
      for (let k = 0; k <= COLS; k++) {
        const x = k * colW;
        const yy = base + amp * shape[k];
        k === 0 ? g2.moveTo(x, yy) : g2.lineTo(x, yy);
      }
      g2.strokeStyle = 'rgba(255,247,216,0.5)';
      g2.lineWidth = 1;
      g2.stroke();
    };
    const stepStrips = () => {
      let moving = false;
      for (let t = 0; t < count; t++) {
        if (dragging && t === dragRow) {
          moving = true;
          continue;
        }
        if (dragging && dragRow >= 0) {
          const d = off[dragRow];
          if ((d > 0 && t < dragRow) || (d < 0 && t > dragRow)) {
            if (off[t] !== 0 || vel[t] !== 0) moving = true;
            off[t] = 0;
            vel[t] = 0;
            continue;
          }
        }
        const f = -(0.12 * off[t]);
        vel[t] = (vel[t] + f) * 0.65;
        off[t] += vel[t];
        if (Math.abs(off[t]) < 0.01 && Math.abs(vel[t]) < 0.01) {
          off[t] = 0;
          vel[t] = 0;
        } else moving = true;
      }
      if (!dragging || dragRow < 0) return moving;
      const d = off[dragRow];
      if (d === 0) return true;
      if (d > 0) {
        for (let k = 1; k < count; k++) {
          const a = dragRow + k;
          const r = dragRow + k - 1;
          if (a >= count) break;
          const push = STRIP * r + off[r] + BAND - STRIP * a;
          if (push <= 0) break;
          const f = (push - off[a]) * 0.22;
          vel[a] = Math.max(-18, Math.min(18, (vel[a] + f) * 0.62));
          off[a] += vel[a];
          if (off[a] > off[dragRow]) {
            off[a] = off[dragRow];
            vel[a] = 0;
          }
          moving = true;
        }
      } else {
        for (let k = 1; k < count; k++) {
          const a = dragRow - k;
          const r = dragRow - k + 1;
          if (a < 0) break;
          const push = STRIP * a + BAND - (STRIP * r + off[r]);
          if (push <= 0) break;
          const f = (-push - off[a]) * 0.22;
          vel[a] = Math.max(-18, Math.min(18, (vel[a] + f) * 0.62));
          off[a] += vel[a];
          moving = true;
        }
      }
      return moving;
    };

    // webgl program
    const sh = (type, src) => {
      const s = gl.createShader(type);
      gl.shaderSource(s, src);
      gl.compileShader(s);
      if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(s) ?? 'Shader compile error');
      return s;
    };
    const prog = gl.createProgram();
    gl.attachShader(prog, sh(gl.VERTEX_SHADER, VERT));
    gl.attachShader(prog, sh(gl.FRAGMENT_SHADER, FRAG));
    gl.linkProgram(prog);
    gl.useProgram(prog);
    const buf = gl.createBuffer();
    gl.bindBuffer(gl.ARRAY_BUFFER, buf);
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 1, -1, -1, 1, -1, 1, 1, -1, 1, 1]), gl.STATIC_DRAW);
    const aPos = gl.getAttribLocation(prog, 'aPosition');
    gl.enableVertexAttribArray(aPos);
    gl.vertexAttribPointer(aPos, 2, gl.FLOAT, false, 0, 0);
    const U = {
      resolution: gl.getUniformLocation(prog, 'uResolution'),
      image: gl.getUniformLocation(prog, 'uImage'),
      depth: gl.getUniformLocation(prog, 'uDepth'),
      imageScale: gl.getUniformLocation(prog, 'uImageScale'),
      mouseEase: gl.getUniformLocation(prog, 'uMouseEase'),
      time: gl.getUniformLocation(prog, 'uTime'),
      hover: gl.getUniformLocation(prog, 'uHover'),
    };
    const S = { mouse: { x: 0.5, y: 0.5 }, eased: { x: 0.5, y: 0.5 }, hover: 1, width: 1, height: 1, imageWidth: 1, imageHeight: 1, mode: null };
    const texture = (img) => {
      const t = gl.createTexture();
      gl.bindTexture(gl.TEXTURE_2D, t);
      gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, true);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
      gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, img);
      gl.bindTexture(gl.TEXTURE_2D, null);
      return t;
    };
    const loadImg = (src) =>
      new Promise((res, rej) => {
        const i = new Image();
        i.onload = () => (i.decode ? i.decode().then(() => res(i)).catch(() => res(i)) : res(i));
        i.onerror = rej;
        i.src = src;
      });
    const layout = () => {
      const vw = Math.max(innerWidth, 1);
      const desk = vw > 768;
      const ratio = Math.min(window.devicePixelRatio || 1, desk ? 2 : 1.5);
      const cw = desk ? (vw <= 1024 ? Math.round(1.8 * vw) : Math.max(S.imageWidth, vw)) : Math.min(S.imageWidth, vw);
      const ch = Math.max(1, Math.round(S.imageHeight * (cw / S.imageWidth)));
      wrap.style.width = `${vw}px`;
      wrap.style.height = `${ch}px`;
      wrap.style.maxHeight = 'none';
      if (cw > vw) {
        wrap.style.overflow = 'hidden';
        canvas.style.marginLeft = `${Math.round((vw - cw) / 2)}px`;
      } else {
        wrap.style.overflow = '';
        canvas.style.marginLeft = '';
      }
      canvas.style.width = `${cw}px`;
      canvas.style.height = `${ch}px`;
      canvas.width = Math.max(1, Math.round(cw * ratio));
      canvas.height = Math.max(1, Math.round(ch * ratio));
      gl.viewport(0, 0, canvas.width, canvas.height);
      S.width = canvas.width;
      S.height = canvas.height;
      W = vw;
      H = ch;
      colW = W / COLS;
      if (!hit) {
        hit = document.createElement('canvas');
        hit.style.cssText = 'position:absolute;inset:0;display:block;cursor:ns-resize;touch-action:none;z-index:2;pointer-events:auto;';
        overlay.appendChild(hit);
        hit.addEventListener('mousedown', (e) => press(e.clientX, e.clientY) && e.preventDefault());
        hit.addEventListener('touchstart', (e) => e.touches.length && press(e.touches[0].clientX, e.touches[0].clientY), { passive: true });
      }
      hit.width = Math.round(vw);
      hit.height = Math.round(ch);
      hit.style.width = `${vw}px`;
      hit.style.height = `${ch}px`;
      g2 = hit.getContext('2d');
      count = Math.ceil(ch / STRIP) + 2;
      off = new Float32Array(count);
      vel = new Float32Array(count);
      pos = new Float32Array(count);
      dirty = true;
      reshape();
    };
    const setMouse = (x, y) => {
      const r = canvas.getBoundingClientRect();
      if (!r.width || !r.height) return;
      S.mouse.x = Math.max(0, Math.min(1, (x - r.left) / r.width));
      S.mouse.y = Math.max(0, Math.min(1, (y - r.top) / r.height));
      S.hover = 1;
    };
    const frame = (time) => {
      S.eased.x += (S.mouse.x - S.eased.x) * 0.07;
      S.eased.y += (S.mouse.y - S.eased.y) * 0.07;
      gl.uniform2f(U.resolution, S.width, S.height);
      gl.uniform2f(U.mouseEase, S.eased.x, S.eased.y);
      gl.uniform1f(U.time, time);
      gl.uniform1f(U.hover, S.hover);
      gl.drawArrays(gl.TRIANGLES, 0, 6);
      if (g2 && dirty && off && pos) {
        g2.clearRect(0, 0, W, H);
        const moving = stepStrips();
        for (let i = 0; i < count; i++) pos[i] = STRIP * i + off[i];
        for (let i = 0; i < count; i++) {
          const below = Math.max(0, STRIP - ((i + 1 < count ? pos[i + 1] : pos[i] + STRIP) - pos[i]));
          const above = i > 0 ? pos[i - 1] : pos[i] - STRIP;
          const h = Math.max(1, BAND - 0.9 * Math.max(below, Math.max(0, STRIP - (pos[i] - above))));
          drawBand(i, pos[i], h);
        }
        dirty = moving;
      }
      if (dragging) audioTick();
      if (dragging && sound && actx) {
        let cg = 0;
        let gg = 0;
        if (travel > 0.5) cg = Math.min(1, 0.6 + 0.02 * travel);
        if (growlOn) gg = Math.min(0.6, 0.4 + 0.01 * travel) * Math.min(1, 2 * (actx.currentTime - growlStart));
        curtainGain?.gain.setTargetAtTime(cg, actx.currentTime, 0.03);
        growlGain?.gain.setTargetAtTime(gg, actx.currentTime, 0.05);
        travel *= 0.7;
      }
    };
    const load = async (mode) => {
      const s = SRC[mode];
      const [img, dep] = await Promise.all([loadImg(s.image), loadImg(s.depth)]);
      S.imageWidth = img.naturalWidth || img.width;
      S.imageHeight = img.naturalHeight || img.height;
      const ti = texture(img);
      const td = texture(dep);
      gl.activeTexture(gl.TEXTURE0);
      gl.bindTexture(gl.TEXTURE_2D, ti);
      gl.uniform1i(U.image, 0);
      gl.activeTexture(gl.TEXTURE1);
      gl.bindTexture(gl.TEXTURE_2D, td);
      gl.uniform1i(U.depth, 1);
      gl.uniform2f(U.imageScale, S.imageWidth, S.imageHeight);
      S.mode = mode;
      layout();
      frame(performance.now());
      canvas.classList.replace('opacity-0', 'opacity-100');
      overlay.style.opacity = '0.9';
      onLoad?.();
      onLoad = null;
    };
    const ensure = async () => {
      const mode = innerWidth <= 768 ? 'mobile' : 'desktop';
      mode === S.mode ? layout() : await load(mode);
    };
    window.addEventListener('mousemove', (e) => setMouse(e.clientX, e.clientY));
    window.addEventListener('mouseleave', () => ((S.mouse.x = 0.5), (S.mouse.y = 0.5)));
    window.addEventListener('touchmove', (e) => e.touches.length && setMouse(e.touches[0].clientX, e.touches[0].clientY), { passive: true });
    window.addEventListener('touchstart', (e) => e.touches.length && setMouse(e.touches[0].clientX, e.touches[0].clientY), { passive: true });
    window.addEventListener('mousemove', (e) => move(e.clientY));
    window.addEventListener('touchmove', (e) => e.touches.length && move(e.touches[0].clientY), { passive: true });
    window.addEventListener('mouseup', release);
    window.addEventListener('touchend', release);
    const cm = getCanvasManager();
    const id = cm.register(frame, false);
    new IntersectionObserver(([e]) => cm.setActive(id, e.isIntersecting), { threshold: 0, rootMargin: '64px 0px' }).observe(wrap);
    ensure().catch((e) => console.error('AboutLion: failed to load assets', e));
  }
}
