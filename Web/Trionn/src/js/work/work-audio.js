// /work background loop: fades in (0.6) while site sound is on and the footer is not in view.
import { on, soundEnabled, whenReady } from '../core/state.js';

export function initWorkAudio() {
  const audio = new Audio('/audio/work-listing.mp3');
  audio.loop = true;
  audio.preload = 'auto';
  audio.volume = 0.6;
  let raf = 0;
  let footerVisible = false;

  const fade = (to, ms, done) => {
    cancelAnimationFrame(raf);
    const t0 = performance.now();
    const from = audio.volume;
    const step = () => {
      const p = Math.min((performance.now() - t0) / ms, 1);
      audio.volume = from + (to - from) * (p < 0.5 ? 2 * p * p : 1 - Math.pow(-2 * p + 2, 2) / 2);
      if (p < 1) raf = requestAnimationFrame(step);
      else {
        raf = 0;
        done?.();
      }
    };
    raf = requestAnimationFrame(step);
  };
  const update = () => {
    if (soundEnabled() && !footerVisible) {
      if (audio.paused) {
        audio.volume = 0;
        audio.play().catch(() => {});
      }
      fade(0.6, 600);
    } else
      fade(0, 800, () => {
        if (!soundEnabled() || footerVisible) audio.pause();
      });
  };

  on('trionn-sound:change', update);
  update();
  document.addEventListener('visibilitychange', () => {
    if (!document.hidden) return;
    cancelAnimationFrame(raf);
    raf = 0;
    audio.volume = 0;
    audio.pause();
  });
  whenReady(() => {
    const footer = document.querySelector('.site-footer');
    if (!footer) return;
    new IntersectionObserver(
      ([e]) => {
        footerVisible = e.isIntersecting;
        update();
      },
      { threshold: 0.05 },
    ).observe(footer);
  });
}
