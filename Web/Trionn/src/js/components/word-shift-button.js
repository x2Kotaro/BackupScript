// WordShiftButton: on hover the letters slide right (staggered), the arrow swaps sides
// and the underline retracts/redraws. Uses the Web Animations API like the original.
const cssVar = (el, name, fallback = '0') => getComputedStyle(el).getPropertyValue(name).trim() || fallback;
const cssMs = (el, name, fallback = 0) => {
  const v = cssVar(el, name, '');
  if (!v) return fallback;
  if (v.endsWith('ms')) return parseInt(v);
  if (v.endsWith('s')) return Math.round(1000 * parseFloat(v));
  const n = parseInt(v);
  return Number.isFinite(n) ? n : fallback;
};
const reflow = (el) => void el.offsetWidth;
const commitAndCancel = (el) => {
  el?.getAnimations().forEach((a) => {
    try {
      a.commitStyles();
    } catch {}
    a.cancel();
  });
};
const debounce = (fn, ms) => {
  let t;
  return (...a) => {
    clearTimeout(t);
    t = setTimeout(() => fn(...a), ms);
  };
};

function slide(el, to, opacity, duration, delay = 0) {
  if (!el) return;
  el.getAnimations().forEach((a) => a.cancel());
  const tr = getComputedStyle(el).transform;
  const from = tr && tr !== 'none' ? new DOMMatrixReadOnly(tr).m41 : 0;
  const op = parseFloat(getComputedStyle(el).opacity) || 0;
  const anim = el.animate(
    [
      { transform: `translateX(${from}px)`, opacity: op },
      { transform: `translateX(${to})`, opacity },
    ],
    { duration, delay, easing: 'ease', fill: 'forwards' },
  );
  anim.onfinish = () => {
    el.style.transform = `translateX(${to})`;
    el.style.opacity = String(opacity);
  };
  return anim;
}

function scaleLine(el, origin, to, duration, delay = 0) {
  if (!el) return;
  el.style.transformOrigin = `${origin} center`;
  commitAndCancel(el);
  const tr = getComputedStyle(el).transform;
  const from = !tr || tr === 'none' ? 1 : Math.hypot(new DOMMatrixReadOnly(tr).m11, new DOMMatrixReadOnly(tr).m12);
  const anim = el.animate([{ transform: `scaleX(${from})` }, { transform: `scaleX(${to})` }], { duration, delay, easing: 'ease', fill: 'forwards' });
  anim.onfinish = () => (el.style.transform = `scaleX(${to})`);
  return anim;
}

// Sets per-letter --group-move/--delay/--dur and returns the re-entry delay (ms).
function layout(wrap, dir) {
  const letters = wrap.querySelectorAll('.text');
  const n = letters.length;
  const step = parseInt(cssVar(wrap, '--step', '50')) || 50;
  const base = parseInt(cssVar(wrap, '--base-dur', '600')) || 600;
  const durStep = parseInt(cssVar(wrap, '--dur-step', '50')) || 50;
  const btn = wrap.querySelector('.btn');
  const word = wrap.querySelector('.word');
  let move = 0;
  if (btn && word) {
    const b = btn.getBoundingClientRect();
    const w = word.getBoundingClientRect();
    const pr = parseFloat(getComputedStyle(btn).paddingRight) || 0;
    let edge;
    if (dir === 'in') edge = b.right - pr + 1;
    else {
      const arrow = wrap.querySelector('.arrow-right');
      const aw = arrow ? arrow.getBoundingClientRect().width : 0;
      const gap = parseFloat(cssVar(wrap, '--arrow-gap', '10')) || 10;
      const inset = Math.max(parseFloat(cssVar(wrap, '--inset-min', '8')) || 8, 0.5 * pr);
      edge = b.right - inset - aw - gap;
    }
    move = Math.max(0, edge - w.right);
  }
  letters.forEach((l, i) => {
    const o = dir === 'in' ? n - i - 1 : i;
    l.style.setProperty('--group-move', `${move}px`);
    l.style.setProperty('--delay', `${o * step}ms`);
    l.style.setProperty('--dur', `${base + o * durStep}ms`);
  });
  return Math.max(120, Math.round(((n - 1) * step + (base + (n - 1) * durStep)) * (parseFloat(cssVar(wrap, '--reentry-factor', '0.75')) || 0.75)));
}

export function initWordShiftButton(wrap) {
  if (wrap.__wsb) return;
  wrap.__wsb = true;
  const btn = wrap.querySelector('.btn');
  if (!btn) return;
  const timers = { in: 0, out: 0 };
  const clearTimers = () => {
    clearTimeout(timers.in);
    clearTimeout(timers.out);
  };

  requestAnimationFrame(() => {
    layout(wrap, 'out');
    const r = wrap.querySelector('.arrow-right .arrow-sprite');
    const l = wrap.querySelector('.arrow-left .arrow-sprite');
    r?.getAnimations().forEach((a) => a.cancel());
    l?.getAnimations().forEach((a) => a.cancel());
    if (r) {
      r.style.opacity = '1';
      r.style.transform = 'translateX(0)';
    }
    if (l) {
      l.style.opacity = '0';
      l.style.transform = 'translateX(-120%)';
    }
    clearTimers();
    const ur = wrap.querySelector('.u-right');
    const ul = wrap.querySelector('.u-left');
    commitAndCancel(ur);
    commitAndCancel(ul);
    if (ur) {
      ur.style.transformOrigin = 'right center';
      ur.style.transform = 'scaleX(1)';
    }
    if (ul) {
      ul.style.transformOrigin = 'left center';
      ul.style.transform = 'scaleX(0)';
    }
  });

  const enter = () => {
    const wait = layout(wrap, 'in');
    reflow(wrap);
    wrap.classList.add('is-hovered');
    const run = cssVar(wrap, '--run', '28px');
    slide(wrap.querySelector('.arrow-right .arrow-sprite'), run, 0, cssMs(wrap, '--out-time', 260), 0);
    slide(wrap.querySelector('.arrow-left .arrow-sprite'), '0px', 1, cssMs(wrap, '--in-time', 420), wait);
    clearTimers();
    scaleLine(wrap.querySelector('.u-right'), 'right', 0, cssMs(wrap, '--ul-out-time', 1900), 0);
    timers.in = setTimeout(() => scaleLine(wrap.querySelector('.u-left'), 'left', 1, cssMs(wrap, '--ul-in-time', 900), 0), wait);
  };
  const leave = () => {
    const wait = layout(wrap, 'out');
    reflow(wrap);
    wrap.classList.remove('is-hovered');
    const run = cssVar(wrap, '--run', '28px');
    slide(wrap.querySelector('.arrow-left .arrow-sprite'), `calc(-1 * ${run})`, 0, cssMs(wrap, '--out-time', 260), 0);
    slide(wrap.querySelector('.arrow-right .arrow-sprite'), '0px', 1, cssMs(wrap, '--in-time', 420), wait);
    clearTimers();
    scaleLine(wrap.querySelector('.u-left'), 'left', 0, cssMs(wrap, '--ul-out-time', 1900), 0);
    timers.out = setTimeout(() => scaleLine(wrap.querySelector('.u-right'), 'right', 1, cssMs(wrap, '--ul-in-time', 900), 0), wait);
  };
  btn.addEventListener('mouseenter', debounce(enter, 20));
  btn.addEventListener('mouseleave', debounce(leave, 20));
  btn.addEventListener('touchstart', () => wrap.classList.contains('is-hovered') || enter(), { passive: true });
  document.addEventListener('touchstart', (e) => !btn.contains(e.target) && wrap.classList.contains('is-hovered') && leave(), { passive: true });
  let raf = 0;
  window.addEventListener('resize', () => {
    cancelAnimationFrame(raf);
    raf = requestAnimationFrame(() => layout(wrap, wrap.classList.contains('is-hovered') ? 'in' : 'out'));
  });
}

export function initAllWordShiftButtons(root = document) {
  root.querySelectorAll('[data-wsb]').forEach(initWordShiftButton);
}
