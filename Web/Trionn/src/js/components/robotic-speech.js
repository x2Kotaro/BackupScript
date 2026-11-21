// Pre-recorded "robotic" voice lines used by the contact flow.
export const VOICE_LINES = {
  identifying: 'Identifying.',
  detected: 'Detected.',
  intro: "Let's start with the basics.",
  create: 'What would you like to create?',
  vision: 'Tell us about your vision.',
  budget: "What's the investment range?",
  review: 'Ready to connect.',
  submitted: 'The conversation begins.',
};

const cache = new Map();
let current = null;
let currentEnd = null;
let unlock = null;

function get(key) {
  let a = cache.get(key);
  if (!a) {
    a = new Audio(`/audio/voice/${key}.mp3`);
    a.preload = 'auto';
    cache.set(key, a);
  }
  return a;
}

export function cancelRoboticSpeech() {
  if (current) {
    if (currentEnd) current.removeEventListener('ended', currentEnd);
    try {
      current.pause();
      current.currentTime = 0;
    } catch {}
  }
  current = null;
  currentEnd = null;
}

export function primeRoboticSpeech() {
  for (const k of Object.keys(VOICE_LINES)) {
    try {
      get(k).load();
    } catch {}
  }
  if (!unlock) {
    unlock = new Audio('data:audio/wav;base64,UklGRiYAAABXQVZFZm10IBAAAAABAAEAESsAACJWAAACABAAZGF0YQIAAAAAAA==');
    unlock.preload = 'auto';
  }
  unlock.muted = true;
  unlock.volume = 0;
  unlock.play().catch(() => {});
}

export function speakRobotic(key, enabled, { onEnd } = {}) {
  if (!enabled) return void onEnd?.();
  cancelRoboticSpeech();
  const a = get(key);
  try {
    a.currentTime = 0;
  } catch {}
  a.volume = 1;
  current = a;
  const end = () => {
    a.removeEventListener('ended', end);
    if (current === a) {
      current = null;
      currentEnd = null;
    }
    onEnd?.();
  };
  currentEnd = end;
  a.addEventListener('ended', end);
  a.play().catch(end);
}
