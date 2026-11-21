// Contact popup (desktop: circle clip reveal, mobile: slide in). On /contact it scrolls to the form instead.
import gsap from 'gsap';
import { emit, on } from '../core/state.js';
import { mountContactForm } from './contact-form.js';

let tl = null;
let isOpen = false;
let wrapper = null;
const isContactPage = () => location.pathname.replace(/\/$/, '') === '/contact';
const cleanup = [];

export function openContactPopup() {
  if (isContactPage()) return emit('trionn-scroll-to', { target: '#contact-forms-section' });
  setOpen(true);
}
export function closeContactPopup() {
  setOpen(false);
}

function setOpen(v) {
  if (!wrapper || isOpen === v) return;
  isOpen = v;
  wrapper.setAttribute('aria-hidden', String(!v));
  const backdrop = wrapper.querySelector('.contact-popup-backdrop');
  backdrop.classList.toggle('pointer-events-auto', v);
  backdrop.classList.toggle('pointer-events-none', !v);
  if (v) {
    tl?.timeScale(1).play();
    const mobile = innerWidth < 768;
    const y0 = scrollY;
    const wasDesktop = !mobile;
    const onKey = (e) => e.key === 'Escape' && closeContactPopup();
    const onScroll = () => Math.abs(scrollY - y0) > 50 && closeContactPopup();
    const onResize = () => innerWidth >= 768 !== wasDesktop && closeContactPopup();
    if (mobile) document.body.style.overflow = 'hidden';
    else window.addEventListener('scroll', onScroll, { passive: true });
    window.addEventListener('keydown', onKey);
    window.addEventListener('resize', onResize);
    cleanup.push(() => {
      document.body.style.overflow = '';
      window.removeEventListener('scroll', onScroll);
      window.removeEventListener('keydown', onKey);
      window.removeEventListener('resize', onResize);
    });
  } else {
    tl?.timeScale(1.75).reverse();
    cleanup.splice(0).forEach((f) => f());
  }
}

export function initContactPopup() {
  wrapper = document.querySelector('.contact-popup-wrapper');
  if (!wrapper) return;
  const panel = wrapper.querySelector('.contact-popup-panel');
  const mm = gsap.matchMedia();
  mm.add('(min-width: 768px)', () => {
    gsap.set(panel, { x: 0 });
    tl = gsap
      .timeline({ paused: true })
      .to(wrapper, { autoAlpha: 1, duration: 0 }, 0)
      .fromTo(panel, { clipPath: 'circle(0% at 95% 5%)', scale: 0.9, rotation: 2, autoAlpha: 0 }, { clipPath: 'circle(150% at 0% 5%)', scale: 1, rotation: 0, autoAlpha: 1, duration: 1.2, ease: 'expo.inOut' }, 0)
      .fromTo('.contact-popup-inner .stagger-item', { y: 20, autoAlpha: 0 }, { y: 0, autoAlpha: 1, duration: 0.6, stagger: 0.07, ease: 'power2.out' }, '<0.6');
  });
  mm.add('(max-width: 767px)', () => {
    gsap.set(panel, { clipPath: 'none', scale: 1, rotation: 0, autoAlpha: 1, x: '100%' });
    tl = gsap
      .timeline({ paused: true })
      .to(wrapper, { autoAlpha: 1, duration: 0 }, 0)
      .fromTo(panel, { x: '100%' }, { x: '0%', duration: 0.8, ease: 'expo.inOut' }, 0)
      .fromTo('.contact-popup-inner .stagger-item', { y: 20, autoAlpha: 0 }, { y: 0, autoAlpha: 1, duration: 0.5, stagger: 0.05, ease: 'power2.out' }, 0.4);
  });
  wrapper.querySelector('.contact-popup-backdrop').addEventListener('click', closeContactPopup);
  wrapper.querySelector('[data-popup-close]').addEventListener('click', closeContactPopup);
  wrapper.querySelectorAll('[data-contact-form]').forEach(mountContactForm);
  on('trionn-transition:start', closeContactPopup);
  // Any element with [data-contact-open] (ContactCTA buttons) opens the popup.
  document.addEventListener('click', (e) => {
    const t = e.target.closest('[data-contact-open]');
    if (!t) return;
    e.preventDefault();
    openContactPopup();
  });
}
