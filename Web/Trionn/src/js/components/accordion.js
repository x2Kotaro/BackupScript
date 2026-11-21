// Accordion (one open at a time; height animates to auto).
import gsap from 'gsap';

export function initAccordion(root) {
  const toggles = [...root.querySelectorAll('[data-acc-toggle]')];
  const panels = [...root.querySelectorAll('[data-acc-content]')];
  const icons = toggles.map((t) => t.querySelector('.icon'));
  let open = panels.findIndex((p) => p.style.height === 'auto');
  // data-acc-mode="fade": contact-page FAQ timing (height + opacity together, power3.inOut).
  const fade = root.dataset.accMode === 'fade';
  const close = (el) => {
    gsap.killTweensOf(el);
    if (fade) return gsap.to(el, { height: 0, opacity: 0, duration: 0.5, ease: 'power3.inOut' });
    gsap.to(el, { opacity: 0, duration: 0.2, ease: 'power1.out' });
    gsap.to(el, { height: 0, duration: 0.5, ease: 'power2.out' });
  };
  const setIcon = () => icons.forEach((ic, i) => ic?.classList.toggle('rotate-180', i === open));
  toggles.forEach((t, i) =>
    t.addEventListener('click', () => {
      const el = panels[i];
      if (open !== null && open >= 0 && open !== i && panels[open]) close(panels[open]);
      if (open === i) {
        close(el);
        open = null;
      } else {
        gsap.killTweensOf(el);
        gsap.set(el, { height: 'auto' });
        const h = el.offsetHeight;
        if (fade) {
          gsap.fromTo(el, { height: 0, opacity: 0 }, { height: h, opacity: 1, duration: 0.6, ease: 'power3.inOut', onComplete: () => gsap.set(el, { height: 'auto' }) });
          open = i;
          setIcon();
          window.dispatchEvent(new Event('accordion-settled'));
          return;
        }
        gsap.set(el, { height: 0, opacity: 0 });
        void el.offsetHeight;
        gsap
          .timeline()
          .to(el, { height: h, duration: 0.5, ease: 'power2.out', onComplete: () => gsap.set(el, { height: 'auto' }) })
          .to(el, { opacity: 1, duration: 0.3, ease: 'none' }, 0.15);
        open = i;
      }
      setIcon();
      window.dispatchEvent(new Event('accordion-settled'));
    }),
  );
}

export function initAllAccordions(root = document) {
  root.querySelectorAll('[data-accordion]').forEach(initAccordion);
}
