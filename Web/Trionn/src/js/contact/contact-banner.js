// /contact banner: hanging-lion video drops in, drifts up while scrolling, then the banner pins
// (+200%) and five dark stripes rise to cover it before the form section (pulled up -100dvh)
// takes over. A looping lion audio plays while the banner is visible (fades out with progress).
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { on, soundEnabled, whenReady } from '../core/state.js';

gsap.registerPlugin(ScrollTrigger);

export function initContactBanner() {
  const sec = document.querySelector('[data-contact-banner]');
  if (!sec) return;
  const drop = sec.querySelector('[data-banner-drop]');
  const video = sec.querySelector('[data-banner-video]');
  const stripes = [...sec.querySelectorAll('[data-stripe]')];
  const forms = document.getElementById('contact-forms-section');
  if (forms) gsap.set(forms, { marginTop: '-100dvh' });
  gsap.set(drop, { y: '-10rem', opacity: 0 });

  const audio = new Audio('/audio/hanging-lion.mp3');
  audio.loop = true;
  audio.preload = 'auto';
  let inView = false;
  let progress = 0;
  const sync = () => {
    const vol = Math.max(0, Math.min(1, (0.6 - progress) / 0.6));
    if (soundEnabled() && inView && vol > 0) {
      audio.volume = vol;
      if (audio.paused) audio.play().catch(() => {});
    } else if (!audio.paused) audio.pause();
  };
  new IntersectionObserver(
    ([e]) => {
      inView = e.isIntersecting;
      sync();
    },
    { threshold: 0.2 },
  ).observe(sec);
  on('trionn-sound:change', sync);

  whenReady(() => {
    gsap.to(drop, { y: 0, opacity: 1, duration: 0.6, ease: 'power1.out' });
    gsap.timeline({ scrollTrigger: { trigger: sec, start: 'top top', end: '+=150%', scrub: true }, defaults: { ease: 'none' } }).to(video, { y: '-10rem' });
    const tl = gsap.timeline({
      scrollTrigger: {
        trigger: sec,
        start: 'top top',
        end: ScrollTrigger.isTouch ? '+=150%' : '+=200%',
        pin: true,
        scrub: 0.6,
        pinSpacing: true,
        onUpdate: (s) => {
          progress = s.progress;
          sync();
        },
      },
      defaults: { ease: 'none' },
    });
    tl.addLabel('stripes_start');
    for (let i = 0; i < 5; i++) {
      const at = (0.3 * (4 - i)) / 4;
      tl.to(stripes[i], { scaleY: 1, duration: 0.3, ease: 'none' }, `stripes_start+=${at}`);
    }
    tl.to({}, { duration: 0.1 });
  });
}
