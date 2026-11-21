// Global app state + event helpers (replaces the React TransitionProvider / SiteSoundProvider contexts).
//
// Window events used across the site (same names as the original):
//   trionn-loader:complete, trionn-transition:start, trionn-transition:complete,
//   trionn-transition:belts-closed, trionn-transition:early-start, trionn-modal:open/close,
//   trionn-blast:start, trionn-scroll-to {detail:{target, offset}}, trionn-sound:change {detail:{enabled}}

export const emit = (name, detail) => window.dispatchEvent(new CustomEvent(name, { detail }));
export const on = (name, fn, opts) => {
  window.addEventListener(name, fn, opts);
  return () => window.removeEventListener(name, fn, opts);
};

export const state = {
  phase: 'loader', // loader | idle | sweep-in | label-show | sweep-out
  loaderComplete: false,
  contentVisible: false,
};

export function isReady() {
  return document.documentElement.dataset.trionnReady === 'true';
}

// Resolves once the page intro (preloader or incoming page transition) has finished.
export function whenReady(fn) {
  if (isReady()) {
    fn();
    return () => {};
  }
  let done = false;
  const run = () => {
    if (done) return;
    done = true;
    off1();
    off2();
    fn();
  };
  const off1 = on('trionn-loader:complete', run);
  const off2 = on('trionn-transition:complete', run);
  return () => {
    done = true;
    off1();
    off2();
  };
}

// ---- Site sound (header toggle). Default OFF like the original. -------------
const sound = { enabled: false, wasEnabledBeforeTransition: false, resumeOnVisible: false };

export function soundEnabled() {
  return sound.enabled;
}

export function setSound(enabled) {
  if (sound.enabled === enabled) return;
  sound.enabled = enabled;
  emit('trionn-sound:change', { enabled });
}

export function toggleSound() {
  setSound(!sound.enabled);
}

on('trionn-transition:start', () => {
  if (sound.enabled) sound.wasEnabledBeforeTransition = true;
  setSound(false);
  if (sound.wasEnabledBeforeTransition) {
    try {
      sessionStorage.setItem('trionn-sound', '1');
    } catch {}
  }
});
on('trionn-transition:complete', () => {
  if (!sound.wasEnabledBeforeTransition) return;
  sound.wasEnabledBeforeTransition = false;
  if (document.hidden) sound.resumeOnVisible = true;
  else setSound(true);
});
document.addEventListener('visibilitychange', () => {
  if (document.hidden) {
    if (sound.enabled) sound.resumeOnVisible = true;
    document.querySelectorAll('audio').forEach((a) => a.paused || a.pause());
    setSound(false);
  } else if (sound.resumeOnVisible) {
    sound.resumeOnVisible = false;
    setSound(true);
  }
});

// Sound persists across page loads within a session (MPA replacement for SPA state).
const SOUND_KEY = 'trionn-sound';
try {
  if (sessionStorage.getItem(SOUND_KEY) === '1') sound.wasEnabledBeforeTransition = true;
} catch {}
on('trionn-sound:change', ({ detail }) => {
  try {
    sessionStorage.setItem(SOUND_KEY, detail.enabled ? '1' : '0');
  } catch {}
});
