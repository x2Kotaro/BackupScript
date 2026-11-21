// HoverBlur: on mouseenter (of the closest .group or the element) the original chars
// scatter up/down with blur while the clone layer fades in char by char.
import gsap from 'gsap';

export function initHoverBlur(el) {
  if (el.__hb) return;
  el.__hb = true;
  const orig = el.querySelector('.text-layer.original');
  const clone = el.querySelector('.text-layer.clone');
  if (!orig || !clone) return;
  const oc = orig.querySelectorAll('.char');
  const cc = clone.querySelectorAll('.char');
  let tl = null;
  const reset = () => {
    gsap.set(orig, { opacity: 1 });
    gsap.set(oc, { y: 0, opacity: 1, filter: 'blur(0px)' });
    gsap.set(clone, { opacity: 0 });
    gsap.set(cc, { opacity: 0, y: 0, filter: 'blur(0px)' });
  };
  const play = () => {
    if (tl) {
      tl.kill();
      tl = null;
    }
    reset();
    const t = gsap.timeline({
      onComplete: () => {
        tl = null;
        reset();
      },
    });
    tl = t;
    t.set(clone, { opacity: 1 });
    t.set(cc, { opacity: 0, y: 0, filter: 'blur(0px)' });
    t.to(oc, { y: (i) => (i % 2 === 0 ? -10 : 10), opacity: 0, filter: 'blur(5px)', duration: 0.3, stagger: 0.025, ease: 'power2.in' });
    t.to(cc, { opacity: 1, duration: 0.4, stagger: 0.04, ease: 'power2.out' }, '-=0.02');
  };
  (el.closest('.group') || el).addEventListener('mouseenter', play);
}

export function initAllHoverBlur(root = document) {
  root.querySelectorAll('[data-hover-blur]').forEach(initHoverBlur);
}

// Build HoverBlur markup at runtime (for dynamically rendered content).
export function hoverBlurHTML(text, cls = '') {
  const chars = [...text].map((c) => `<span class="char inline-block will-change-[transform,opacity,filter]">${c === ' ' ? ' ' : c}</span>`).join('');
  return `<span class="nav-link relative inline-flex cursor-pointer leading-none overflow-visible select-none ${cls}" data-hover-blur><span class="text-layer original inline-flex">${chars}</span><span class="text-layer clone absolute left-0 top-0 inline-flex opacity-0 pointer-events-none" aria-hidden="true">${chars}</span></span>`;
}
