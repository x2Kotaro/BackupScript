// Header: sound toggle, "let's talk" (contact popup), desktop circle-reveal menu, mobile slide menu.
import gsap from 'gsap';
import { on, soundEnabled, toggleSound } from '../core/state.js';
import { openContactPopup } from './contact-popup.js';
import { primeRoboticSpeech } from './robotic-speech.js';

const SOUND_ON = `<svg width="16" height="14" viewBox="0 0 16 14" fill="none" xmlns="http://www.w3.org/2000/svg" class="w-4 h-3.5"><path d="M13.7223 1.45716C13.5773 1.31116 13.3425 1.31116 13.1975 1.45716C13.0526 1.60326 13.0526 1.84007 13.1975 1.98617C14.5261 3.32546 15.2578 5.10621 15.2578 7.00034C15.2578 8.89447 14.5261 10.6752 13.1975 12.0145C13.0526 12.1606 13.0526 12.3974 13.1975 12.5435C13.27 12.6165 13.365 12.6531 13.4599 12.6531C13.5548 12.6531 13.6498 12.6165 13.7223 12.5435C15.1909 11.0629 15.9998 9.09428 15.9998 7.00034C15.9998 4.90641 15.1909 2.9378 13.7223 1.45716Z" fill="currentColor"/><path d="M12.1651 4.03432C12.0203 3.88832 11.7853 3.88826 11.6404 4.03437C11.4955 4.18042 11.4955 4.41723 11.6404 4.56333C12.2848 5.21289 12.6396 6.07801 12.6396 6.99943C12.6396 7.92084 12.2848 8.78596 11.6404 9.43552C11.4955 9.58162 11.4955 9.81842 11.6404 9.96448C11.7129 10.0375 11.8078 10.0741 11.9028 10.0741C11.9977 10.0741 12.0927 10.0375 12.1651 9.96453C12.9496 9.17367 13.3817 8.12065 13.3817 6.99943C13.3817 5.8782 12.9496 4.82519 12.1651 4.03432Z" fill="currentColor"/><path d="M9.40909 0.0603026C9.20504 -0.0396761 8.96751 -0.0139545 8.78915 0.127196L4.5934 3.45119L4.38994 3.61238V6.99429C4.38994 7.20824 4.21789 7.38169 4.00566 7.38169C3.79344 7.38169 3.62139 7.20824 3.62139 6.99429V3.62231H1.05146C0.471695 3.62231 0 4.09784 0 4.68233V9.3176C0 9.90214 0.471695 10.3777 1.05146 10.3777H3.95735H4.37739L4.59339 10.5488L7.27858 12.676V10.051C7.27858 9.83708 7.45063 9.66364 7.66285 9.66364C7.87508 9.66364 8.04712 9.83708 8.04712 10.051V13.2849L8.78909 13.8727C8.89536 13.9568 9.02259 14 9.15127 14C9.23859 14 9.32658 13.9801 9.40904 13.9397C9.61307 13.8398 9.73984 13.6356 9.73984 13.4069V0.593075C9.73984 0.36442 9.61313 0.16023 9.40909 0.0603026Z" fill="currentColor"/></svg>`;
const SOUND_OFF = `<svg width="16" height="15" viewBox="0 0 16 15" fill="none" xmlns="http://www.w3.org/2000/svg" class="w-4 h-3.5"><g opacity="0.4"><path d="M13.7223 1.45716C13.5773 1.31116 13.3425 1.31116 13.1975 1.45716C13.0526 1.60326 13.0526 1.84007 13.1975 1.98617C14.5261 3.32546 15.2578 5.10621 15.2578 7.00034C15.2578 8.89447 14.5261 10.6752 13.1975 12.0145C13.0526 12.1606 13.0526 12.3974 13.1975 12.5435C13.27 12.6165 13.365 12.6531 13.4599 12.6531C13.5548 12.6531 13.6498 12.6165 13.7223 12.5435C15.1909 11.0629 15.9998 9.09428 15.9998 7.00034C15.9998 4.90641 15.1909 2.9378 13.7223 1.45716Z" fill="currentColor"/><path d="M12.1651 4.03432C12.0203 3.88832 11.7853 3.88826 11.6404 4.03437C11.4955 4.18042 11.4955 4.41723 11.6404 4.56333C12.2848 5.21289 12.6396 6.07801 12.6396 6.99943C12.6396 7.92084 12.2848 8.78596 11.6404 9.43552C11.4955 9.58162 11.4955 9.81842 11.6404 9.96448C11.7129 10.0375 11.8078 10.0741 11.9028 10.0741C11.9977 10.0741 12.0927 10.0375 12.1651 9.96453C12.9496 9.17367 13.3817 8.12065 13.3817 6.99943C13.3817 5.8782 12.9496 4.82519 12.1651 4.03432Z" fill="currentColor"/><path d="M9.40909 0.0603026C9.20504 -0.0396761 8.96751 -0.0139545 8.78915 0.127196L4.5934 3.45119L4.38994 3.61238V6.99429C4.38994 7.20824 4.21789 7.38169 4.00566 7.38169C3.79344 7.38169 3.62139 7.20824 3.62139 6.99429V3.62231H1.05146C0.471695 3.62231 0 4.09784 0 4.68233V9.3176C0 9.90214 0.471695 10.3777 1.05146 10.3777H3.95735H4.37739L4.59339 10.5488L7.27858 12.676V10.051C7.27858 9.83708 7.45063 9.66364 7.66285 9.66364C7.87508 9.66364 8.04712 9.83708 8.04712 10.051V13.2849L8.78909 13.8727C8.89536 13.9568 9.02259 14 9.15127 14C9.23859 14 9.32658 13.9801 9.40904 13.9397C9.61307 13.8398 9.73984 13.6356 9.73984 13.4069V0.593075C9.73984 0.36442 9.61313 0.16023 9.40909 0.0603026Z" fill="currentColor"/></g><line x1="15" y1="0.707595" x2="1.70711" y2="14.0005" stroke="currentColor" stroke-opacity="0.6" stroke-linecap="round"/></svg>`;

export function initHeader() {
  const scope = document.getElementById('site-menus');
  if (!scope) return;
  const desktopWrap = scope.querySelector('.menu-wrapper.fixed');
  const desktopPanel = document.getElementById('desktopMenuRef');
  const mobilePanel = scope.querySelector('[data-mobile-menu]');
  const [pTop, pBot, pX1, pX2] = [...document.querySelectorAll('.nav__humburger path')];
  const toggles = [...document.querySelectorAll('.main-toggle, .menu-toggle')];
  const burgerLines = [...document.querySelectorAll('.main__humburger > span')];
  let open = false;
  let tl = null;

  // ---- sound toggle
  const sound = document.getElementById('sound-toggle');
  const renderSound = () => {
    const en = soundEnabled();
    sound.innerHTML = en ? SOUND_ON : SOUND_OFF;
    sound.title = en ? 'Mute sound' : 'Enable sound';
    sound.setAttribute('aria-pressed', en ? 'true' : 'false');
    sound.setAttribute('aria-label', en ? 'Mute sound' : 'Enable sound');
  };
  renderSound();
  on('trionn-sound:change', renderSound);
  sound.addEventListener('click', () => {
    if (!soundEnabled()) primeRoboticSpeech();
    toggleSound();
  });

  // ---- timelines
  [pTop, pBot, pX1, pX2].forEach((p) => p && gsap.set(p, { strokeDasharray: p.getTotalLength(), strokeDashoffset: 0 }));
  [pX1, pX2].forEach((p) => p && gsap.set(p, { strokeDashoffset: p.getTotalLength() }));
  const mm = gsap.matchMedia();
  mm.add('(min-width: 768px)', () => {
    tl = gsap
      .timeline({ paused: true })
      .to(desktopWrap, { autoAlpha: 1, duration: 0 }, 0)
      .fromTo(
        desktopPanel,
        { clipPath: 'circle(0% at 95% 5%)', scale: 0.9, rotation: 2, autoAlpha: 0 },
        { clipPath: 'circle(150% at 0% 5%)', scale: 1, rotation: 0, duration: 1.2, autoAlpha: 1, ease: 'expo.inOut' },
        0,
      )
      .fromTo('.desktop-menu-inner .menu-item', { y: 20, autoAlpha: 0 }, { y: 0, autoAlpha: 1, duration: 0.8, stagger: 0.1, ease: 'power2.out' }, '<0.6')
      .fromTo('.desktop-menu-inner .bottom-stagger-item', { y: 20, autoAlpha: 0 }, { y: 0, autoAlpha: 1, duration: 0.5, stagger: 0.08, ease: 'power2.out' }, '<0.6');
  });
  mm.add('(max-width: 767px)', () => {
    tl = gsap
      .timeline({ paused: true })
      .to(pTop, { duration: 0.3, strokeDashoffset: (i, t) => t.getTotalLength(), ease: 'power2.inOut' }, 0)
      .to(pBot, { duration: 0.3, strokeDashoffset: (i, t) => t.getTotalLength(), ease: 'power2.inOut' }, 0.05)
      .set([pX1, pX2], { opacity: 1 }, 0.2)
      .to(pX1, { duration: 0.3, strokeDashoffset: 0, ease: 'power2.out' }, 0.2)
      .to(pX2, { duration: 0.3, strokeDashoffset: 0, ease: 'power2.out' }, 0.25)
      .fromTo(mobilePanel, { x: '100%' }, { duration: 0.8, x: '0%', ease: 'expo.inOut' }, 0)
      .fromTo('.mobile-menu-inner .menu-item', { y: 20, opacity: 0 }, { y: 0, opacity: 1, duration: 0.8, stagger: 0.1, ease: 'power2.out' }, 0.4)
      .fromTo('.mobile-menu-inner .header-menu-line .line', { width: '0%' }, { duration: 0.8, width: '100%', ease: 'expo.out' }, '<0.4')
      .fromTo('.mobile-menu-inner .bottom-stagger-item', { y: 20, opacity: 0 }, { y: 0, opacity: 1, duration: 0.5, stagger: 0.05, ease: 'power2.out' }, '<0.2');
  });

  const setBurger = () => {
    burgerLines[0]?.classList.toggle('rotate-45', open);
    burgerLines[0]?.classList.toggle('translate-y-0', open);
    burgerLines[0]?.classList.toggle('-translate-y-0.5', !open);
    burgerLines[0]?.classList.toggle('group-hover:translate-y-0.5', !open);
    burgerLines[1]?.classList.toggle('-rotate-45', open);
    burgerLines[1]?.classList.toggle('translate-y-0', open);
    burgerLines[1]?.classList.toggle('translate-y-0.5', !open);
    burgerLines[1]?.classList.toggle('group-hover:-translate-y-0.5', !open);
  };

  let scrollStart = 0;
  const onScroll = () => Math.abs(scrollY - scrollStart) > 50 && close();
  const onDown = (e) => {
    const t = e.target;
    if (t.closest('#sound-toggle') && open) return close();
    if (innerWidth >= 768 && open && desktopPanel && !desktopPanel.contains(t) && !t.closest('.main-toggle')) close();
  };
  const onResize = () => open && close();

  function setOpen(v) {
    if (open === v) return;
    open = v;
    setBurger();
    if (open) {
      tl?.timeScale(1).play();
      if (innerWidth < 768) document.body.style.overflow = 'hidden';
      else {
        scrollStart = scrollY;
        window.addEventListener('scroll', onScroll);
      }
      window.addEventListener('mousedown', onDown);
      window.addEventListener('resize', onResize);
    } else {
      tl?.timeScale(1.75).reverse();
      document.body.style.overflow = '';
      window.removeEventListener('scroll', onScroll);
      window.removeEventListener('mousedown', onDown);
      window.removeEventListener('resize', onResize);
    }
  }
  const close = () => setOpen(false);
  toggles.forEach((t) => t.addEventListener('click', () => setOpen(!open)));
  on('trionn-transition:start', close);
  on('trionn-blast:start', close);
  scope.querySelectorAll('[data-menu-close]').forEach((a) => a.addEventListener('click', close));

  // desktop menu: dim siblings on hover
  const items = [...scope.querySelectorAll('.desktop-menu-inner .menu-item')];
  items.forEach((li) =>
    li.addEventListener('mouseenter', () =>
      items.forEach((o) => gsap.to(o, { opacity: o === li ? 1 : 0.4, duration: 0.45, ease: 'power3.out', overwrite: 'auto' })),
    ),
  );
  scope.querySelector('.desktop-menu-inner ul')?.addEventListener('mouseleave', () =>
    items.forEach((o) => gsap.to(o, { opacity: 1, duration: 0.45, ease: 'power3.out', overwrite: 'auto' })),
  );

  // ---- let's talk
  let talkTimer = 0;
  document.getElementById('lets-talk')?.addEventListener('click', () => {
    if (!open) return openContactPopup();
    setOpen(false);
    clearTimeout(talkTimer);
    talkTimer = setTimeout(openContactPopup, tl ? (tl.time() / 1.75) * 1000 : 0);
  });
}
