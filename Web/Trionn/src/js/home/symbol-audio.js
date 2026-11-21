// Audio for the hero 3D symbol: vibrate rumble, glass explode, join, woosh loop, spark, hover beep.
export function createSymbolAudio() {
  let ctx = null;
  let unlocked = false;
  let enabled = false;
  const getCtx = () => {
    if (!ctx) ctx = new (window.AudioContext || window.webkitAudioContext)();
    if (unlocked && ctx.state === 'suspended') ctx.resume().catch(() => {});
    return ctx;
  };
  const unlock = () => {
    unlocked = true;
    if (ctx && ctx.state === 'suspended') ctx.resume().catch(() => {});
  };
  ['pointerdown', 'touchstart', 'keydown'].forEach((e) => window.addEventListener(e, unlock, { once: true, passive: true }));
  const load = (url, cb) => {
    const c = getCtx();
    fetch(url)
      .then((r) => r.arrayBuffer())
      .then((b) => c.decodeAudioData(b))
      .then(cb)
      .catch((e) => console.warn('Audio load error', url, e));
  };

  // vibrate rumble (brown-ish noise through a low-pass)
  let vibNode = null;
  let vibGain = null;
  const startVibrateSound = () => {
    if (!enabled || vibNode) return;
    const c = getCtx();
    const sp = c.createScriptProcessor(4096, 1, 1);
    let last = 0;
    sp.onaudioprocess = (e) => {
      const out = e.outputBuffer.getChannelData(0);
      for (let i = 0; i < 4096; i++) {
        const w = 2 * Math.random() - 1;
        out[i] = (last + 0.02 * w) / 1.02;
        last = out[i];
        out[i] *= 3.5;
      }
    };
    const lp = c.createBiquadFilter();
    lp.type = 'lowpass';
    lp.frequency.value = 80;
    const g = c.createGain();
    g.gain.setValueAtTime(0, c.currentTime);
    g.gain.linearRampToValueAtTime(0.18, c.currentTime + 0.1);
    sp.connect(lp);
    lp.connect(g);
    g.connect(c.destination);
    vibNode = sp;
    vibGain = g;
  };
  const stopVibrateSound = () => {
    if (!vibGain || !ctx) return;
    vibGain.gain.linearRampToValueAtTime(0, ctx.currentTime + 0.15);
    setTimeout(() => {
      vibNode?.disconnect();
      vibNode = null;
      vibGain = null;
    }, 200);
  };

  // explode
  let explodeBuf = null;
  let explodeSrc = null;
  let explodeGain = null;
  const playExplodeSound = () => {
    if (!enabled) return;
    const play = (buf) => {
      const c = getCtx();
      if (explodeSrc) {
        try {
          explodeSrc.stop();
        } catch {}
        explodeSrc = null;
      }
      const g = c.createGain();
      g.gain.setValueAtTime(0.9, c.currentTime);
      const s = c.createBufferSource();
      s.buffer = buf;
      s.connect(g);
      g.connect(c.destination);
      s.start();
      explodeSrc = s;
      explodeGain = g;
      s.onended = () => {
        explodeSrc = null;
        explodeGain = null;
      };
    };
    explodeBuf ? play(explodeBuf) : load('/assets/glass-shatter.mp3', (b) => play((explodeBuf = b)));
  };
  const stopExplodeSound = () => {
    if (!explodeGain || !ctx) return;
    explodeGain.gain.linearRampToValueAtTime(0, ctx.currentTime + 0.1);
    setTimeout(() => {
      if (explodeSrc) {
        try {
          explodeSrc.stop();
        } catch {}
        explodeSrc = null;
      }
      explodeGain = null;
    }, 150);
  };

  // join
  let joinBuf = null;
  const playJoinSound = () => {
    if (!enabled) return;
    const play = (buf) => {
      const c = getCtx();
      const g = c.createGain();
      g.gain.setValueAtTime(0.7, c.currentTime);
      const s = c.createBufferSource();
      s.buffer = buf;
      s.connect(g);
      g.connect(c.destination);
      s.start();
    };
    joinBuf ? play(joinBuf) : load('/assets/join-zoom.mp3', (b) => play((joinBuf = b)));
  };

  // woosh loop
  let wooshBuf = null;
  const woosh = { node: null, gain: null, loading: false, autoStarted: false };
  const startWooshSound = () => {
    if (!enabled) return;
    const c = getCtx();
    if (woosh.node && woosh.gain) {
      woosh.gain.gain.cancelScheduledValues(c.currentTime);
      woosh.gain.gain.setValueAtTime(woosh.gain.gain.value, c.currentTime);
      woosh.gain.gain.linearRampToValueAtTime(0.7, c.currentTime + 0.8);
      return;
    }
    if (woosh.loading) return;
    woosh.loading = true;
    const play = (buf) => {
      woosh.loading = false;
      const c2 = getCtx();
      const g = c2.createGain();
      g.gain.setValueAtTime(0, c2.currentTime);
      g.gain.linearRampToValueAtTime(0.7, c2.currentTime + 0.8);
      const s = c2.createBufferSource();
      s.buffer = buf;
      s.loop = true;
      s.connect(g);
      g.connect(c2.destination);
      s.start();
      woosh.node = s;
      woosh.gain = g;
    };
    wooshBuf ? play(wooshBuf) : load('/assets/woosh-loop.mp3', (b) => play((wooshBuf = b)));
  };
  const stopWooshSound = () => {
    if (!woosh.gain || !woosh.node || !ctx) return;
    woosh.autoStarted = false;
    woosh.gain.gain.cancelScheduledValues(ctx.currentTime);
    woosh.gain.gain.setValueAtTime(woosh.gain.gain.value, ctx.currentTime);
    woosh.gain.gain.linearRampToValueAtTime(0, ctx.currentTime + 1.5);
    const n = woosh.node;
    woosh.node = null;
    woosh.gain = null;
    setTimeout(() => {
      try {
        n.stop();
      } catch {}
    }, 1600);
  };
  const autoStartWoosh = () => {
    if (!enabled || woosh.autoStarted) return;
    woosh.autoStarted = true;
    const play = (buf) => {
      if (!enabled) return;
      const c = getCtx();
      const go = () => {
        if (!enabled) return;
        const g = c.createGain();
        g.gain.setValueAtTime(0, c.currentTime);
        g.gain.linearRampToValueAtTime(0.07, c.currentTime + 2);
        const s = c.createBufferSource();
        s.buffer = buf;
        s.loop = true;
        s.connect(g);
        g.connect(c.destination);
        s.start();
        woosh.node = s;
        woosh.gain = g;
      };
      c.state === 'suspended' ? c.resume().then(go).catch(() => {}) : go();
    };
    wooshBuf ? play(wooshBuf) : load('/assets/woosh-loop.mp3', (b) => play((wooshBuf = b)));
  };

  // spark
  let sparkBuf = null;
  let sparkLoading = false;
  let sparkSrc = null;
  let sparkGain = null;
  let sparkStarted = false;
  const cooldown = { current: 0 };
  const preloadSparkBuffer = () => {
    if (sparkBuf || sparkLoading) return;
    sparkLoading = true;
    const c = getCtx();
    fetch('/assets/hero-spark.mp3')
      .then((r) => r.arrayBuffer())
      .then((b) => c.decodeAudioData(b))
      .then((b) => {
        sparkBuf = b;
        sparkLoading = false;
      })
      .catch(() => (sparkLoading = false));
  };
  const stopSparkSound = (fade) => {
    const src = sparkSrc;
    const g = sparkGain;
    sparkSrc = null;
    sparkGain = null;
    if (!src || !ctx) return;
    const t = fade == null ? 0.035 : fade;
    try {
      if (g) {
        g.gain.cancelScheduledValues(ctx.currentTime);
        g.gain.setValueAtTime(g.gain.value, ctx.currentTime);
        g.gain.linearRampToValueAtTime(1e-4, ctx.currentTime + t);
      }
      setTimeout(() => {
        try {
          src.stop();
        } catch {}
      }, Math.max(20, 1000 * t + 20));
    } catch {
      try {
        src.stop();
      } catch {}
    }
  };
  const playSparkSound = (opts) => {
    sparkStarted = false;
    if (opts?.sound === false || !enabled) return false;
    const c = getCtx();
    if (c.state === 'suspended') c.resume();
    if (!sparkBuf || cooldown.current > 0) return false;
    stopSparkSound(0.015);
    try {
      const s = c.createBufferSource();
      const g = c.createGain();
      g.gain.setValueAtTime(0.16, c.currentTime);
      s.buffer = sparkBuf;
      s.playbackRate.value = 1;
      s.connect(g);
      g.connect(c.destination);
      sparkSrc = s;
      sparkGain = g;
      s.start(0);
      s.onended = () => {
        if (sparkSrc === s) {
          sparkSrc = null;
          sparkGain = null;
        }
      };
      cooldown.current = 0.08;
      sparkStarted = true;
      return true;
    } catch {
      sparkSrc = null;
      sparkGain = null;
      return false;
    }
  };
  const didSparkSoundStart = () => {
    const v = sparkStarted;
    sparkStarted = false;
    return v;
  };

  // hover beep (separate context, like the original)
  let beepCtx = null;
  let beepBuf = null;
  const initHoverAudio = () => {
    try {
      beepCtx = new (window.AudioContext || window.webkitAudioContext)();
      fetch('/assets/hover-beep.mp3')
        .then((r) => r.arrayBuffer())
        .then((b) => beepCtx.decodeAudioData(b))
        .then((b) => (beepBuf = b))
        .catch(() => {});
    } catch {}
  };
  const playHoverBeep = () => {
    if (!enabled || !beepBuf || !beepCtx) return;
    try {
      if (beepCtx.state === 'suspended') beepCtx.resume();
      const s = beepCtx.createBufferSource();
      const g = beepCtx.createGain();
      s.buffer = beepBuf;
      s.connect(g);
      g.connect(beepCtx.destination);
      g.gain.setValueAtTime(0.7, beepCtx.currentTime);
      s.start();
    } catch {}
  };

  const stopAllSounds = () => {
    stopVibrateSound();
    stopWooshSound();
    stopExplodeSound();
    stopSparkSound(0.05);
  };

  return {
    get enabled() {
      return enabled;
    },
    setSoundEnabled: (v) => (enabled = v),
    get ctx() {
      return ctx;
    },
    woosh,
    cooldown,
    startVibrateSound,
    stopVibrateSound,
    playExplodeSound,
    stopExplodeSound,
    playJoinSound,
    startWooshSound,
    stopWooshSound,
    autoStartWoosh,
    playSparkSound,
    preloadSparkBuffer,
    stopSparkSound,
    didSparkSoundStart,
    initHoverAudio,
    playHoverBeep,
    stopAllSounds,
  };
}
