// ContactForm (light = popup "stack" layout, dark = contact page "grid" layout).
// Posts JSON to `data-endpoint` (default /api/contact). No backend ships with this rebuild.
import gsap from 'gsap';
import site from '../../data/site.json';
import { soundEnabled } from '../core/state.js';
import { speakRobotic } from './robotic-speech.js';
import { wordShiftButton } from '../lib/markup.js';
import { initWordShiftButton } from './word-shift-button.js';

const THEMES = {
  dark: {
    text: 'text-light-font', muted: 'text-light-font/60', border: 'border-cream-line/20', borderFilled: 'border-light-font', borderFocus: 'focus:border-light-font',
    placeholder: 'placeholder:text-light-font/60', labelBg: 'bg-[#040508]', labelText: 'text-light-font', optionHover: 'hover:bg-light-font hover:text-black',
    optionActive: 'bg-light-font/20', panel: 'bg-[#040508] border-light-font/20 text-light-font', buttonColor: '#D8D8D8', error: 'text-[#ff6b50]', errorBorder: 'border-[#ff4b2f]!',
  },
  light: {
    text: 'text-dark-font', muted: 'text-dark-font/60', border: 'border-grey-line/15', borderFilled: 'border-dark-font', borderFocus: 'focus:border-dark-font',
    placeholder: 'placeholder:text-dark-font/60', labelBg: 'bg-white', labelText: 'text-dark-font', optionHover: 'hover:bg-dark-font hover:text-white',
    optionActive: 'bg-dark-font/8', panel: 'bg-white border-dark-font/15 text-dark-font', buttonColor: '#272727', error: 'text-[#d9432b]', errorBorder: 'border-[#d9432b]!',
  },
};
const EMPTY = { name: '', email: '', company: '', service: '', message: '', budget: '' };
const EMAIL = /^\S+@\S+\.\S+$/;
const LABEL_ON = 'opacity-100 visible -translate-y-2.75';
const LABEL_OFF = 'opacity-0 invisible translate-y-2';
const CHEVRON = `<svg width="9" height="10" viewBox="0 0 9 10" fill="none" xmlns="http://www.w3.org/2000/svg" class="w-2.5 h-2.5"><path d="M0 5.47422L2.1 5.47422L4.9 8.33022L3.752 8.33022L6.552 5.47422H8.652L4.816 9.32422L3.836 9.32422L0 5.47422ZM3.542 0.000218391H5.11V8.61022L3.542 8.61022L3.542 0.000218391Z" fill="currentColor"/></svg>`;

function shell(th, key, label, errorMsg, inner, cls = '') {
  return `<div class="relative selection:bg-black! ${cls}" data-field="${key}">
    <div class="min-h-0 m-0 block">
      <label class="absolute top-0 left-3.5 z-10 inline-flex items-center h-5.5 px-2 ${th.labelBg} text-[0.563rem] rounded-xs uppercase leading-none ${th.labelText} pointer-events-none transition-all duration-250 ease-in-out ${LABEL_OFF}" data-label>${label}</label>
      <div class="absolute top-0 right-3.5 z-20 inline-flex items-center h-5.5 px-2 ${th.labelBg} text-[0.563rem] rounded-xs uppercase leading-none ${th.error} whitespace-nowrap pointer-events-none transition-all duration-250 ease-in-out ${LABEL_OFF}" data-error>${errorMsg || ''}</div>
    </div>${inner}</div>`;
}

function input(th, key, type, label, placeholder, errorMsg, pad) {
  return shell(
    th,
    key,
    label,
    errorMsg,
    `<input type="${type}" name="${key}" placeholder="${placeholder}" aria-label="${label}" class="w-full bg-transparent border rounded-lg small ${th.text} ${th.placeholder} ${th.border} ${th.borderFocus} outline-none transition-all duration-300 ${pad}">`,
  );
}

function select(th, key, label, placeholder, options, errorMsg, pad) {
  const opts = options
    .map((o) => `<button type="button" role="option" aria-selected="false" data-value="${o}" class="block w-full text-left px-4 py-3 cursor-pointer transition-colors duration-200 ${th.optionHover}">${o}</button>`)
    .join('');
  return `<div class="relative" data-select="${key}">${shell(
    th,
    key,
    label,
    errorMsg,
    `<button type="button" aria-haspopup="listbox" aria-expanded="false" aria-label="${label}" class="w-full bg-transparent border rounded-lg small cursor-pointer flex items-center justify-between gap-4 text-left z-3 ${th.text} ${th.border} ${pad} outline-none transition-all duration-300" data-trigger><span class="truncate ${th.muted}" data-display>${placeholder}</span><span class="shrink-0 transition-transform duration-300 rotate-0" data-chev>${CHEVRON}</span></button>`,
  )}<div role="listbox" data-lenis-prevent="true" class="absolute left-0 right-0 top-[calc(100%+0.25rem)] z-30 max-h-60 overflow-y-auto overscroll-contain border rounded-sm py-1 origin-top transition-all duration-300 ease-in-out ${th.panel} invisible opacity-0 -translate-y-2 pointer-events-none" data-list>${opts}</div></div>`;
}

function successHTML(th, dark, compact) {
  const l = dark ? 'border-light-font' : 'border-[#111214]';
  const particles = [0, 1, 2, 3, 4, 5].map(() => `<span class="success-particle absolute left-1/2 top-1/2 w-1 h-1 ${dark ? 'bg-white' : 'bg-[#111214]'} rounded-full opacity-0 pointer-events-none"></span>`).join('');
  return `<div class="flex flex-col items-center text-center ${compact ? 'py-10' : 'py-20'}" data-success>
    <div class="success-circle relative opacity-0 scale-0 ${compact ? 'w-20 h-20' : 'w-32 h-32'} border ${l} rounded-full flex items-center justify-center ${compact ? 'mb-6' : 'mb-10'}">${particles}<div class="success-check opacity-0 scale-0 ${compact ? 'w-8 h-4 border-l-2 border-b-2' : 'w-12 h-6 border-l-4 border-b-4'} ${l} -rotate-45! -mt-1"></div></div>
    <p class="success-text opacity-0 translate-y-6 mb-3 ${compact ? 'h4' : 'h3'} ${th.text}">The conversation begins.</p>
    <p class="success-text opacity-0 translate-y-6 small ${th.muted}">Thank you for reaching out. <br>We'll review your inquiry and connect with you soon.</p></div>`;
}

function playSuccess(root) {
  return gsap.context(() => {
    gsap.set('.success-circle', { opacity: 0, scale: 0 });
    gsap.set('.success-check', { opacity: 0, scale: 0 });
    gsap.set('.success-particle', { opacity: 0, scale: 0, x: 0, y: 0 });
    gsap.set('.success-text', { opacity: 0, y: 24 });
    const tl = gsap.timeline();
    tl.to('.success-circle', { opacity: 1, scale: 1, duration: 0.75, ease: 'back.out(1.8)' }).to('.success-check', { opacity: 1, scale: 1, duration: 0.45, ease: 'back.out(2)' }, '-=0.22');
    const ps = gsap.utils.toArray('.success-particle');
    ps.forEach((p, i) => {
      const a = ((2 * Math.PI) / ps.length) * i;
      const r = 116 + 28 * Math.random();
      tl.to(p, { opacity: 1, scale: 1, x: Math.cos(a) * r, y: Math.sin(a) * r, duration: 0.42, ease: 'power3.out' }, '-=0.42').to(p, { opacity: 0, scale: 0, duration: 0.36, ease: 'power2.out' }, '-=0.15');
    });
    tl.to('.success-text', { opacity: 1, y: 0, stagger: 0.2, duration: 0.62, ease: 'power3.out' }, '-=0.22');
  }, root);
}

export function mountContactForm(host) {
  const variant = host.dataset.variant || 'dark';
  const grid = (host.dataset.layout || 'grid') === 'grid';
  const endpoint = host.dataset.endpoint || '/api/contact';
  const th = THEMES[variant];
  const pad = grid ? 'p-4' : 'px-4 py-3';
  let values = { ...EMPTY };
  let errors = {};
  let sending = false;

  const render = () => {
    host.innerHTML = `<form novalidate><div class="${grid ? 'grid grid-cols-1 md:grid-cols-2 gap-4 md:gap-6' : 'flex flex-col gap-3'}">
      ${input(th, 'name', 'text', 'Full Name *', 'Full Name', 'Enter your name', pad)}
      ${input(th, 'email', 'email', 'Email Address *', 'Email address', 'Enter a valid email', pad)}
      ${input(th, 'company', 'text', 'Company / Website', 'Company / Website name', '', pad)}
      ${select(th, 'service', 'Service *', 'Select a service', site.serviceOptions, 'Select a service', pad)}
      ${shell(
        th,
        'message',
        'Project Brief *',
        'Minimum 20 characters',
        `<textarea name="message" maxlength="800" rows="4" placeholder="Share a little about your goals, timeline, and requirements..." aria-label="Project brief" class="w-full resize-none bg-transparent border rounded-lg small ${th.text} ${th.placeholder} ${th.border} ${th.borderFocus} outline-none transition-all duration-300 ${pad}"></textarea><div class="hidden justify-end mt-2 text-xs absolute bottom-2 right-2 z-2 ${th.muted}" data-count></div>`,
        grid ? 'md:col-span-2 relative' : '',
      )}
      ${select(th, 'budget', 'Budget *', 'Select your estimated budget', site.budgetOptions, 'Select a budget', pad)}
      <div class="w-full ${grid ? 'max-w-63 ml-auto mt-4 md:mt-auto' : 'mt-2'}" data-submit-wrap>${wordShiftButton({ text: 'Send Inquiry', type: 'submit', class: 'w-full', color: th.buttonColor })}</div>
    </div><p class="${th.error} small mt-4 text-center hidden" data-form-error></p></form>`;
    wire();
  };

  const field = (k) => host.querySelector(`[data-field="${k}"]`);
  const control = (k) => field(k)?.querySelector('input, textarea, [data-trigger]');
  const paint = (k) => {
    const f = field(k);
    if (!f) return;
    const v = values[k];
    const c = control(k);
    const lab = f.querySelector('[data-label]');
    const err = f.querySelector('[data-error]');
    const swap = (el, on) => {
      el.classList.remove(...(on ? LABEL_OFF : LABEL_ON).split(' '));
      el.classList.add(...(on ? LABEL_ON : LABEL_OFF).split(' '));
    };
    swap(lab, v.length > 0);
    swap(err, !!errors[k]);
    c.classList.remove(th.border, th.borderFilled, th.errorBorder);
    c.classList.add(errors[k] ? th.errorBorder : v.length > 0 ? th.borderFilled : th.border);
    if (k === 'message') {
      const cnt = f.querySelector('[data-count]');
      cnt.textContent = `${v.length}/800`;
      cnt.classList.toggle('hidden', v.length === 0);
      cnt.classList.toggle('flex', v.length > 0);
    }
  };
  const set = (k, v) => {
    values[k] = v;
    if (errors[k]) errors[k] = false;
    paint(k);
  };

  function wire() {
    const form = host.querySelector('form');
    initWordShiftButton(host.querySelector('[data-wsb]'));
    ['name', 'email', 'company', 'message'].forEach((k) => control(k).addEventListener('input', (e) => set(k, e.target.value)));
    host.querySelectorAll('[data-select]').forEach((wrap) => {
      const k = wrap.dataset.select;
      const trig = wrap.querySelector('[data-trigger]');
      const list = wrap.querySelector('[data-list]');
      const chev = wrap.querySelector('[data-chev]');
      const disp = wrap.querySelector('[data-display]');
      let openState = false;
      const setOpen = (v) => {
        openState = v;
        trig.setAttribute('aria-expanded', String(v));
        chev.classList.toggle('rotate-180', v);
        chev.classList.toggle('rotate-0', !v);
        trig.classList.toggle(th.borderFilled, v || values[k].length > 0);
        ['visible', 'opacity-100', 'translate-y-0'].forEach((c) => list.classList.toggle(c, v));
        ['invisible', 'opacity-0', '-translate-y-2', 'pointer-events-none'].forEach((c) => list.classList.toggle(c, !v));
      };
      trig.addEventListener('click', () => setOpen(!openState));
      const outside = (e) => openState && !wrap.contains(e.target) && setOpen(false);
      document.addEventListener('mousedown', outside);
      document.addEventListener('touchstart', outside);
      document.addEventListener('keydown', (e) => e.key === 'Escape' && openState && setOpen(false));
      list.querySelectorAll('[role="option"]').forEach((b) =>
        b.addEventListener('click', () => {
          set(k, b.dataset.value);
          disp.textContent = b.dataset.value;
          disp.classList.remove(th.muted);
          disp.classList.add(th.text);
          list.querySelectorAll('[role="option"]').forEach((o) => {
            const sel = o === b;
            o.setAttribute('aria-selected', String(sel));
            o.classList.toggle(th.optionActive, sel);
          });
          setOpen(false);
        }),
      );
    });
    form.addEventListener('submit', async (e) => {
      e.preventDefault();
      if (sending) return;
      const errs = {};
      if (values.name.trim().length < 2) errs.name = true;
      if (!EMAIL.test(values.email.trim())) errs.email = true;
      if (!values.service) errs.service = true;
      if (values.message.trim().length < 20) errs.message = true;
      if (!values.budget) errs.budget = true;
      errors = errs;
      Object.keys(EMPTY).forEach(paint);
      if (Object.keys(errs).length) {
        Object.keys(errs).forEach((k) => {
          const f = field(k);
          f.classList.add('shake');
          setTimeout(() => f.classList.remove('shake'), 500);
        });
        return;
      }
      sending = true;
      const wrap = host.querySelector('[data-submit-wrap]');
      wrap.classList.add('opacity-60', 'pointer-events-none');
      const errEl = host.querySelector('[data-form-error]');
      errEl.classList.add('hidden');
      const showErr = (m) => {
        errEl.textContent = m;
        errEl.classList.remove('hidden');
      };
      try {
        const res = await fetch(endpoint, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(values) });
        const data = await res.json().catch(() => ({}));
        if (!res.ok) return showErr(data?.error || 'Failed to send your message. Please try again.');
        host.innerHTML = successHTML(th, variant === 'dark', !grid);
        playSuccess(host);
        speakRobotic('submitted', soundEnabled());
        host.dispatchEvent(new CustomEvent('contact:submitted', { bubbles: true }));
        setTimeout(() => {
          values = { ...EMPTY };
          errors = {};
          render();
        }, 8000);
      } catch {
        showErr('Network error. Please check your connection and try again.');
      } finally {
        sending = false;
        wrap?.classList.remove('opacity-60', 'pointer-events-none');
      }
    });
  }
  render();
}
