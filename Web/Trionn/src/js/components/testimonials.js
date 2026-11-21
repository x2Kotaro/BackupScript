// Client stories: Swiper fade slider + company list + optional video modal.
import Swiper from 'swiper';
import { Navigation, Autoplay, EffectFade, A11y } from 'swiper/modules';
import { emit } from '../core/state.js';

export function initTestimonials(root = document) {
  const box = root.querySelector('[data-testimonials]');
  if (!box) return;
  const buttons = [...box.querySelectorAll('[data-testi-go]')];
  const setActive = (idx) =>
    buttons.forEach((b, i) => {
      const on = i === idx;
      b.classList.toggle('opacity-100', on);
      b.classList.toggle('opacity-30', !on);
      b.classList.toggle('hover:opacity-100', !on);
      b.toggleAttribute('aria-current', on);
      const icon = b.querySelector('.icon');
      icon.classList.toggle('opacity-100', on);
      icon.classList.toggle('opacity-0', !on);
    });
  const swiper = new Swiper(box.querySelector('.swiper'), {
    modules: [Navigation, Autoplay, EffectFade, A11y],
    effect: 'fade',
    fadeEffect: { crossFade: true },
    speed: 600,
    autoplay: { delay: 5000, disableOnInteraction: false, pauseOnMouseEnter: true },
    loop: true,
    navigation: { prevEl: box.querySelector('.js-testimonials-prev'), nextEl: box.querySelector('.js-testimonials-next') },
    on: { slideChange: (s) => setActive(s.realIndex) },
  });
  buttons.forEach((b) => b.addEventListener('click', () => swiper.slideToLoop(Number(b.dataset.testiGo))));

  box.querySelectorAll('[data-testi-video]').forEach((b) =>
    b.addEventListener('click', () => {
      const modal = document.createElement('div');
      modal.className = 'fixed inset-0 z-9999 flex items-center justify-center bg-black/80';
      modal.innerHTML = `<div class="relative w-full max-w-4xl mx-6 aspect-video"><button type="button" class="absolute -top-10 right-0 text-white text-sm uppercase tracking-widest bg-transparent border-0 cursor-pointer">Close ✕</button><iframe src="${b.dataset.testiVideo}" class="w-full h-full" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture" allowfullscreen></iframe></div>`;
      const close = () => {
        modal.remove();
        emit('trionn-modal:close');
      };
      modal.addEventListener('click', close);
      modal.firstElementChild.addEventListener('click', (e) => e.stopPropagation());
      modal.querySelector('button').addEventListener('click', close);
      document.body.appendChild(modal);
      emit('trionn-modal:open');
    }),
  );
}
