// Markup generators shared by the build-time HTML expander and runtime JS.
const NBSP = ' ';
const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const decode = (s) =>
  s.replace(/&nbsp;/g, NBSP).replace(/&amp;/g, '&').replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&apos;|&#39;/g, "'").replace(/&quot;/g, '"');

export function parseAttrs(src) {
  const attrs = {};
  const re = /([:@a-zA-Z0-9_-]+)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+)))?/g;
  let m;
  while ((m = re.exec(src))) attrs[m[1]] = m[2] ?? m[3] ?? m[4] ?? '';
  return attrs;
}

const cx = (...a) => a.filter(Boolean).join(' ');

export function hoverText(text, extraClass = '') {
  const chars = [...decode(text)]
    .map((c) => `<span class="char inline-block will-change-[transform,opacity,filter]">${c === ' ' ? NBSP : esc(c)}</span>`)
    .join('');
  return (
    `<span class="${cx('nav-link relative inline-flex cursor-pointer leading-none overflow-visible select-none', extraClass)}" data-hover-blur>` +
    `<span class="text-layer original inline-flex">${chars}</span>` +
    `<span class="text-layer clone absolute left-0 top-0 inline-flex opacity-0 pointer-events-none" aria-hidden="true">${chars}</span>` +
    `</span>`
  );
}

const ARROW = (justify) =>
  `<span class="arrow-sprite h-full w-full opacity-0 will-change-[transform,opacity] flex items-center${justify}"><svg width="10" height="9" viewBox="0 0 10 9" fill="none" xmlns="http://www.w3.org/2000/svg" class="w-2.5 h-2.5"><path d="M5.47372 8.652V6.552L8.32972 3.752V4.9L5.47372 2.1V-3.09944e-06L9.32372 3.836V4.816L5.47372 8.652ZM-0.000281237 5.11V3.542H8.60972V5.11H-0.000281237Z" style="fill:var(--button_wrapper-color)"/></svg></span>`;

const BTN_VARS = {
  color: ['--button_wrapper-color', '#434343'],
  step: ['--step', '30ms'],
  'base-dur': ['--base-dur', '300ms'],
  'dur-step': ['--dur-step', '30ms'],
  'inset-min': ['--inset-min', '8px'],
  'arrow-gap': ['--arrow-gap', '10px'],
  run: ['--run', '28px'],
  'out-time': ['--out-time', '200ms'],
  'in-time': ['--in-time', '320ms'],
  'reentry-factor': ['--reentry-factor', '0.5'],
  'ul-out-time': ['--ul-out-time', '1000ms'],
  'ul-in-time': ['--ul-in-time', '500ms'],
  'pad-x': ['--pad-x', '0px'],
  'arrow-size': ['--arrow-size', '2.5rem'],
};

export function wordShiftButton(a) {
  const text = decode(a.text || '');
  const style = Object.entries(BTN_VARS)
    .map(([k, [v, d]]) => `${v}:${a[k] ?? d}`)
    .join(';');
  const letters = [...text]
    .map((c) => `<span class="text inline-block select-none will-change-transform">${c === ' ' ? NBSP : esc(c)}</span>`)
    .join('');
  const inner =
    `<span class="underline pointer-events-none absolute inset-x-0 bottom-0 h-[0.063rem] min-h-px">` +
    `<span class="u-right absolute inset-x-0 bottom-0 h-[0.063rem] min-h-px will-change-transform" style="background-color:var(--button_wrapper-color)"></span>` +
    `<span class="u-left absolute inset-x-0 bottom-0 h-[0.063rem] min-h-px will-change-transform origin-left" style="background-color:var(--button_wrapper-color)"></span></span>` +
    `<span class="word relative inline-flex will-change-transform pr-px" style="color:var(--button_wrapper-color)">${letters}</span>` +
    `<span class="arrow arrow-right pointer-events-none absolute right-[calc(var(--pad-x)*1.2)] top-1/2 -translate-y-1/2 inline-flex items-center justify-center" style="width:var(--arrow-size);height:var(--arrow-size)" aria-hidden="true">${ARROW(' justify-end')}</span>` +
    `<span class="arrow arrow-left pointer-events-none absolute left-[calc(var(--pad-x)*1.2)] top-1/2 -translate-y-1/2 inline-flex items-center justify-center" style="width:var(--arrow-size);height:var(--arrow-size)" aria-hidden="true">${ARROW('')}</span>`;
  const isButton = a.type === 'submit' || a.type === 'button' || 'popup' in a;
  const btnClass = cx('btn button-text relative flex w-full min-h-10 cursor-pointer items-center overflow-hidden no-underline', isButton && 'uppercase', 'px-[calc(var(--pad-x)*1.2)]');
  const extra = [
    'popup' in a ? ' data-contact-open' : '',
    a.label ? ` data-transition-label="${esc(a.label)}"` : '',
    a.target ? ` target="${a.target}"` : '',
    a.id ? ` id="${a.id}"` : '',
    a['aria-label'] ? ` aria-label="${esc(a['aria-label'])}"` : '',
  ].join('');
  const el = isButton
    ? `<button type="${a.type === 'submit' ? 'submit' : 'button'}" class="${btnClass}" draggable="false"${extra}>${inner}</button>`
    : `<a href="${a.href || '#'}" class="${btnClass}" draggable="false"${extra}>${inner}</a>`;
  return `<div class="${cx('button_wrapper relative w-50 uppercase transition-opacity duration-300 hover:opacity-95', a.class)}" style="${style}" data-wsb>${el}</div>`;
}

export function linePlus(a) {
  const data = [
    'static' in a ? ' data-static' : '',
    a.offset ? ` data-offset="${a.offset}"` : '',
    'once' in a ? ' data-once' : '',
    a.duration ? ` data-duration="${a.duration}"` : '',
    a.scrub === 'false' ? ' data-no-scrub' : '',
  ].join('');
  const stroke = a.color ? ` style="stroke:${a.color}"` : '';
  return (
    `<div class="${cx('relative line-plus-block grid grid-cols-12 gap-x-6', a.class)}" data-line-plus${data}>` +
    `<div class="line absolute top-1/2 left-0 -translate-y-1/2 h-px w-0 ${a['line-class'] || 'bg-[#2F323B]'}"></div>` +
    `<svg width="13" height="13" viewBox="0 0 13 13" fill="none" xmlns="http://www.w3.org/2000/svg" class="${cx('w-4 lg:w-3.25 h-4 lg:h-3.25', a['plus-class'])}">` +
    `<line x1="6.5" y1="0" x2="6.5" y2="13" stroke-width="1"${stroke}></line><line x1="0" y1="6.5" x2="13" y2="6.5" stroke-width="1"${stroke}></line></svg></div>`
  );
}

