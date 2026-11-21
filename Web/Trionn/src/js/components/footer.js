// Footer: WebGL smoke fog, playable "TRIONN" line art (wobble + synth tone), IST clock.
import gsap from 'gsap';
import { getCanvasManager } from '../lib/canvas-manager.js';
import { on, soundEnabled } from '../core/state.js';

// ---- shared atmosphere (lines pulse the smoke + feed an analyser) ---------------
const atmos = {
  pulse: 0,
  ctx: null,
  analyser: null,
  pulseSmoke(v) {
    this.pulse = Math.min(1, this.pulse + v);
  },
  getAnalyser(ctx) {
    if (this.analyser) return this.analyser;
    try {
      const a = ctx.createAnalyser();
      a.fftSize = 64;
      a.connect(ctx.destination);
      this.analyser = a;
      return a;
    } catch {
      return null;
    }
  },
};

const FOG_FRAG = `
precision highp float;
uniform float T;
uniform float M;
uniform float H;
uniform vec2  R;

float hash(vec2 p){
  if (R.x < 768.0) {
    p = fract(p * vec2(0.3183099, 0.3678794));
    return fract(sin(p.x * 12.9898 + p.y * 78.233) * 43.75854);
  } else {
    p = fract(p * vec2(127.34, 311.7));
    p += dot(p, p + 19.19);
    return fract(p.x * p.y);
  }
}
float vnoise(vec2 p){
  vec2 i=floor(p), f=fract(p), u=f*f*(3.-2.*f);
  if (R.x < 768.0) { i = mod(i, 100.0); }
  return mix(mix(hash(i), hash(i+vec2(1,0)), u.x), mix(hash(i+vec2(0,1)), hash(i+vec2(1,1)), u.x), u.y);
}
float fbm(vec2 p){
  float v=0., a=.5;
  for(int i=0;i<3;i++){ v += a * vnoise(p); p = p * 2.1 + vec2(3.7, 8.3); a *= 0.5; }
  return v;
}
void main(){
  vec2 uv = gl_FragCoord.xy / R;
  float y = uv.y;
  float aspect = R.x / R.y;
  float vMask = 1.0 - smoothstep(0.0, 1.0, y);
  vMask = pow(vMask, 0.22);
  vMask *= 1.0 - smoothstep(0.95, 1.0, y);
  if(vMask < 0.002){ gl_FragColor = vec4(0.); return; }
  float rise  = T * 0.07;
  float LOOP  = 32.0;
  float mA    = mod(M, LOOP);
  float mB    = mod(M + LOOP * 0.5, LOOP);
  float blend = abs(mod(M, LOOP) / LOOP - 0.5) * 2.0;
  vec2 q, q2;
  if (R.x < 768.0) {
    float qY = (R.y - gl_FragCoord.y) / 88.88;
    q   = vec2(gl_FragCoord.x / 133.33, qY + rise);
    q2  = vec2(gl_FragCoord.x / 153.84, qY * 0.8444 + rise * 0.6);
  } else {
    q   = vec2(uv.x * aspect * 3.0, (1.0 - y) * 4.5 + rise);
    q2  = vec2(uv.x * aspect * 2.6, (1.0 - y) * 3.8 + rise * 0.6);
  }
  vec2 w1a = vec2(fbm(q2 + vec2(0.0, mA*0.15)), fbm(q2 + vec2(4.3, 2.7+mA*0.10)));
  float fA = fbm(q + 1.4*w1a + vec2(0.0, mA*0.06));
  vec2 w1b = vec2(fbm(q2 + vec2(7.3, mB*0.15)), fbm(q2 + vec2(1.8, 5.4+mB*0.10)));
  float fB = fbm(q + 1.4*w1b + vec2(3.7, mB*0.06));
  float f = mix(fA, fB, blend);
  f = max(0.0, f - 0.36);
  f = smoothstep(0.0, 0.36, f);
  f = pow(f, 0.85);
  float hoverGlow = H * 0.42;
  f = clamp(f + H * 0.14, 0.0, 1.0);
  float baseFog = smoothstep(0.35, 0.0, y) * 0.14 + smoothstep(0.18, 0.0, y) * 0.11;
  float alpha = (f + baseFog + hoverGlow * vMask) * vMask * 0.94;
  alpha = clamp(alpha, 0.0, 0.82);
  vec3 charcoal = vec3(0.02, 0.03, 0.05);
  vec3 ashGrey  = vec3(0.12, 0.14, 0.18);
  vec3 lightGrey= vec3(0.28, 0.31, 0.36);
  vec3 hoverTint = vec3(0.35, 0.38, 0.44);
  vec3 col = mix(charcoal, ashGrey, pow(f, 1.0));
  col = mix(col, lightGrey, pow(f, 2.2));
  col = mix(col, hoverTint, H * 0.55 * f);
  gl_FragColor = vec4(col * alpha, alpha);
}`;

function initFog(host) {
  const canvas = host.querySelector('canvas');
  const gl = canvas.getContext('webgl', { alpha: true, premultipliedAlpha: false, antialias: false });
  if (!gl) return;
  const sh = (type, src) => {
    const s = gl.createShader(type);
    gl.shaderSource(s, src);
    gl.compileShader(s);
    if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) console.error('[FooterFog]', gl.getShaderInfoLog(s));
    return s;
  };
  const prog = gl.createProgram();
  gl.attachShader(prog, sh(gl.VERTEX_SHADER, 'attribute vec2 p; void main(){ gl_Position=vec4(p,0.,1.); }'));
  gl.attachShader(prog, sh(gl.FRAGMENT_SHADER, FOG_FRAG));
  gl.linkProgram(prog);
  const buf = gl.createBuffer();
  gl.bindBuffer(gl.ARRAY_BUFFER, buf);
  gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 1, -1, -1, 1, -1, 1, 1, -1, 1, 1]), gl.STATIC_DRAW);
  const loc = gl.getAttribLocation(prog, 'p');
  gl.enableVertexAttribArray(loc);
  gl.vertexAttribPointer(loc, 2, gl.FLOAT, false, 0, 0);
  const uT = gl.getUniformLocation(prog, 'T');
  const uR = gl.getUniformLocation(prog, 'R');
  const uM = gl.getUniformLocation(prog, 'M');
  const uH = gl.getUniformLocation(prog, 'H');
  gl.enable(gl.BLEND);
  gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA);
  gl.clearColor(0, 0, 0, 0);
  gl.useProgram(prog);
  const resize = () => {
    const w = Math.max(1, host.clientWidth);
    const h = Math.max(1, host.clientHeight);
    canvas.width = w;
    canvas.height = h;
    gl.viewport(0, 0, w, h);
  };
  new ResizeObserver(resize).observe(host);
  resize();
  let level = 0;
  let motion = 0;
  let hover = 0;
  let last = performance.now();
  const t0 = performance.now();
  let analyser = null;
  let bins = null;
  const cm = getCanvasManager();
  const id = cm.register(() => {
    const now = performance.now();
    const dt = Math.min((now - last) / 1000, 0.05);
    last = now;
    if (atmos.ctx && !analyser && (analyser = atmos.getAnalyser(atmos.ctx))) bins = new Uint8Array(analyser.frequencyBinCount);
    if (analyser && bins) {
      analyser.getByteFrequencyData(bins);
      let sum = 0;
      const half = Math.floor(0.5 * bins.length);
      for (let i = 2; i < half; i++) sum += bins[i];
      const r = sum / (255 * half);
      const k = r > level ? 0.3 : 0.03;
      level += (r - level) * (1 - Math.pow(1 - k, 60 * dt));
    }
    const p = atmos.pulse;
    const c = Math.min(p, 1);
    if (p > 0) atmos.pulse = p * Math.pow(0.9, 60 * dt);
    const k2 = c > hover ? 0.25 : 0.04;
    hover += (c - hover) * (1 - Math.pow(1 - k2, 60 * dt));
    motion += (4 + 16 * level + 2.8 * c) * dt;
    gl.clear(gl.COLOR_BUFFER_BIT);
    gl.uniform1f(uT, (now - t0) * 0.001);
    gl.uniform2f(uR, canvas.width, canvas.height);
    gl.uniform1f(uM, motion);
    gl.uniform1f(uH, Math.min(hover, 1));
    gl.drawArrays(gl.TRIANGLES, 0, 6);
  }, false);
  new IntersectionObserver(([e]) => cm.setActive(id, e.isIntersecting), { threshold: 0, rootMargin: '160px 0px' }).observe(host);
}

// ---- line synth ------------------------------------------------------------------
const NOTES = [196, 220, 247, 294, 330, 392, 440, 494];
let noiseBuf = null;

function getCtx() {
  if (!atmos.ctx) {
    const AC = window.AudioContext || window.webkitAudioContext;
    if (!AC) return null;
    atmos.ctx = new AC();
  }
  return atmos.ctx;
}

function playTone(freq, intensity) {
  const ctx = getCtx();
  if (!ctx || !soundEnabled() || ctx.state !== 'running') return;
  const t = Math.max(0, Math.min(1, intensity));
  const peak = 0.015 + 0.07 * t;
  const att = 0.1 + 0.05 * t;
  const dur = 1.6 + 0.7 * t;
  const s = ctx.currentTime;
  const env = ctx.createGain();
  env.gain.setValueAtTime(1e-4, s);
  env.gain.exponentialRampToValueAtTime(peak, s + att);
  env.gain.exponentialRampToValueAtTime(0.82 * peak, s + att + 0.22);
  env.gain.exponentialRampToValueAtTime(1e-4, s + dur + 1.2);
  const lfo = ctx.createOscillator();
  const lfoG = ctx.createGain();
  lfo.type = 'sine';
  lfo.frequency.setValueAtTime(4.9, s);
  lfoG.gain.setValueAtTime(0.18 + 0.25 * t, s);
  lfo.connect(lfoG);
  const o1 = ctx.createOscillator();
  o1.type = 'sine';
  o1.frequency.setValueAtTime(freq, s);
  lfoG.connect(o1.frequency);
  const o2 = ctx.createOscillator();
  o2.type = 'sine';
  o2.frequency.setValueAtTime(2 * freq, s);
  const o3 = ctx.createOscillator();
  o3.type = 'sine';
  o3.frequency.setValueAtTime(3 * freq, s);
  const g1 = ctx.createGain();
  g1.gain.setValueAtTime(1, s);
  const g2 = ctx.createGain();
  g2.gain.setValueAtTime(0.1, s);
  const g3 = ctx.createGain();
  g3.gain.setValueAtTime(0.03, s);
  o1.connect(g1);
  o2.connect(g2);
  o3.connect(g3);
  g1.connect(env);
  g2.connect(env);
  g3.connect(env);
  const lp = ctx.createBiquadFilter();
  lp.type = 'lowpass';
  lp.frequency.setValueAtTime(1800 + 800 * t, s);
  const hp = ctx.createBiquadFilter();
  hp.type = 'highpass';
  hp.frequency.setValueAtTime(120, s);
  const pk = ctx.createBiquadFilter();
  pk.type = 'peaking';
  pk.frequency.setValueAtTime(700, s);
  pk.Q.setValueAtTime(0.8, s);
  pk.gain.setValueAtTime(1.2, s);
  const delay = ctx.createDelay(1);
  delay.delayTime.setValueAtTime(0.14, s);
  const fb = ctx.createGain();
  fb.gain.setValueAtTime(0, s);
  fb.gain.linearRampToValueAtTime(0.32 + 0.12 * t, s + 0.05);
  const dl = ctx.createBiquadFilter();
  dl.type = 'lowpass';
  dl.frequency.setValueAtTime(1600, s);
  const wet = ctx.createGain();
  wet.gain.setValueAtTime(0.1 + 0.1 * t, s);
  env.connect(hp);
  hp.connect(lp);
  lp.connect(pk);
  pk.connect(ctx.destination);
  pk.connect(delay);
  delay.connect(dl);
  dl.connect(fb);
  fb.connect(delay);
  dl.connect(wet);
  wet.connect(ctx.destination);
  const an = atmos.getAnalyser(ctx);
  if (an)
    try {
      env.connect(an);
    } catch {}
  if (!noiseBuf || noiseBuf.sampleRate !== ctx.sampleRate) {
    const n = Math.max(1, Math.floor(0.1 * ctx.sampleRate));
    noiseBuf = ctx.createBuffer(1, n, ctx.sampleRate);
    const ch = noiseBuf.getChannelData(0);
    for (let i = 0; i < n; i++) ch[i] = (2 * Math.random() - 1) * 0.04 * (1 - i / n);
  }
  const noise = ctx.createBufferSource();
  noise.buffer = noiseBuf;
  const nf = ctx.createBiquadFilter();
  nf.type = 'lowpass';
  nf.frequency.setValueAtTime(2200, s);
  const ng = ctx.createGain();
  ng.gain.setValueAtTime(1e-4, s);
  ng.gain.exponentialRampToValueAtTime(0.018 + 0.02 * t, s + 0.03);
  ng.gain.exponentialRampToValueAtTime(1e-4, s + 0.14);
  noise.connect(nf);
  nf.connect(ng);
  ng.connect(env);
  [o1, o2, o3, lfo, noise].forEach((o) => o.start(s));
  const stop = s + dur + 1.2 + 0.06;
  [o1, o2, o3, lfo].forEach((o) => o.stop(stop));
  noise.stop(s + 0.1);
}

function wobblePath(x1, y1, x2, y2, amp, phase, cycles) {
  const dx = x2 - x1;
  const dy = y2 - y1;
  const len = Math.hypot(dx, dy) || 1;
  const nx = -(dy / len);
  const ny = dx / len;
  let d = `M ${x1.toFixed(3)} ${y1.toFixed(3)}`;
  for (let i = 1; i <= 26; i++) {
    const t = i / 26;
    const env = Math.sin(Math.PI * t);
    const w = Math.sin(2 * Math.PI * (cycles * t) + phase);
    d += ` L ${(x1 + dx * t + nx * w * amp * env).toFixed(3)} ${(y1 + dy * t + ny * w * amp * env).toFixed(3)}`;
  }
  return d;
}

function initLines(root, { strokeWidth = 0.6, hoverAmp = 7, clickAmp = 11 } = {}) {
  const svg = root.querySelector('svg');
  if (!svg) return;
  svg.setAttribute('width', '100%');
  svg.removeAttribute('height');
  Object.assign(svg.style, { display: 'block', width: '100%', height: 'auto', flexShrink: '0' });
  const paths = [...svg.querySelectorAll('path')];
  const items = [];
  for (const el of paths) {
    const m = (el.getAttribute('d') || '').match(/^M\s*([-\d.]+)\s*([-\d.]+)\s*H\s*([-\d.]+)\s*$/i);
    if (!m) continue;
    const seg = { x1: +m[1], y1: +m[2], x2: +m[3], y2: +m[2] };
    el.style.fill = 'none';
    el.style.strokeLinecap = 'round';
    el.style.vectorEffect = 'non-scaling-stroke';
    el.style.strokeWidth = `${strokeWidth}`;
    el.classList.add('tw-cursor-pointer');
    const idx = items.length;
    const st = {
      ...seg,
      amp: 0,
      phase: 0,
      speed: 0,
      cycles: 2.2,
      note: NOTES[idx % NOTES.length] * (idx % 2 ? 1 : 0.5),
      intensity: idx === 0 ? 0 : Math.pow(idx / Math.max(1, paths.length - 1), 1.25),
      lastPlayed: 0,
    };
    el.setAttribute('d', wobblePath(st.x1, st.y1, st.x2, st.y2, 0, 0, st.cycles));
    const hover = () => {
      const now = performance.now();
      const play = now - st.lastPlayed > 100;
      st.amp = hoverAmp;
      st.speed = 18;
      gsap.killTweensOf(st);
      gsap.to(st, { amp: 0, duration: 0.9, ease: 'expo.out' });
      gsap.to(st, { speed: 0, duration: 0.9, ease: 'expo.out' });
      if (play) {
        st.lastPlayed = now;
        playTone(st.note, st.intensity);
        atmos.pulseSmoke(0.4);
      }
    };
    const click = () => {
      const now = performance.now();
      const play = now - st.lastPlayed > 100;
      st.amp = clickAmp;
      st.speed = 26;
      gsap.killTweensOf(st);
      gsap.to(st, { amp: 0, duration: 1.1, ease: 'expo.out' });
      gsap.to(st, { speed: 0, duration: 1.1, ease: 'expo.out' });
      if (play) {
        st.lastPlayed = now;
        playTone(1.01 * st.note, Math.min(1, st.intensity + 0.12));
        atmos.pulseSmoke(0.9);
      }
    };
    el.addEventListener('mouseenter', hover);
    el.addEventListener('click', click);
    // fat invisible hit area that mirrors the visible path
    const hit = el.cloneNode(true);
    hit.setAttribute('stroke', 'transparent');
    hit.style.strokeWidth = `${Math.max(12, 18 * strokeWidth)}`;
    hit.setAttribute('pointer-events', 'stroke');
    const sync = () => hit.setAttribute('d', el.getAttribute('d') || '');
    sync();
    new MutationObserver(sync).observe(el, { attributes: true, attributeFilter: ['d'] });
    hit.addEventListener('mouseenter', () => el.dispatchEvent(new Event('mouseenter', { bubbles: true })));
    hit.addEventListener('click', () => el.dispatchEvent(new Event('click', { bubbles: true })));
    el.parentNode.insertBefore(hit, el.nextSibling);
    items.push({ el, st });
  }
  let last = 0;
  const cm = getCanvasManager();
  const id = cm.register((now) => {
    const dt = last ? Math.min((now - last) / 1000, 0.05) : 0;
    last = now;
    for (const { el, st } of items) {
      if (st.amp > 0.02 || st.speed > 0.02) {
        st.phase += st.speed * dt;
        el.setAttribute('d', wobblePath(st.x1, st.y1, st.x2, st.y2, st.amp, st.phase, st.cycles));
      }
    }
  }, false);
  new IntersectionObserver(([e]) => cm.setActive(id, e.isIntersecting), { threshold: 0, rootMargin: '80px 0px' }).observe(root);
  on('trionn-sound:change', ({ detail }) => {
    const ctx = atmos.ctx;
    if (!ctx) return;
    detail.enabled ? ctx.resume().catch(() => {}) : ctx.suspend().catch(() => {});
  });
}

function initClock(el) {
  const fmt = new Intl.DateTimeFormat('en-GB', { timeZone: 'Asia/Kolkata', hour: '2-digit', minute: '2-digit', hour12: false });
  const tick = () => (el.textContent = `IST → ${fmt.format(new Date()).replace(/ /g, ' ')}`);
  tick();
  setInterval(tick, 1000);
}

export function initFooter() {
  const footer = document.getElementById('site-footer');
  if (!footer) return;
  const fog = footer.querySelector('[data-footer-fog]');
  if (fog) initFog(fog);
  const lines = footer.querySelector('[data-footer-lines]');
  if (lines) initLines(lines);
  footer.querySelectorAll('[data-ist-clock]').forEach(initClock);
  footer.querySelectorAll('[data-year]').forEach((e) => (e.textContent = new Date().getFullYear()));
}
