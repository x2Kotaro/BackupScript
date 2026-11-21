// Rolling digit counter ("1.5K", "50", "20"): each digit is a 0-9 column that slides to its value
// once the element is 50% in view.
import gsap from 'gsap';

export function initCounter(el) {
  if (el.__ct) return;
  el.__ct = true;
  const value = el.dataset.value;
  const duration = Number(el.dataset.duration ?? 2);
  const cls = el.dataset.class || '';
  const parts = value.split('').map((c) => (/\d/.test(c) ? { type: 'digit', value: Number(c) } : { type: 'static', value: c }));
  el.className = 'relative inline-flex';
  el.innerHTML = `<span class="pointer-events-none absolute inline-block tabular-nums opacity-0 ${cls}" aria-hidden="true" data-measure>0</span><span class="pr-2 whitespace-nowrap tabular-nums ${cls}" data-static>${value}</span>`;
  const measure = el.querySelector('[data-measure]');
  const stat = el.querySelector('[data-static]');
  let h = 0;
  let cols = [];
  let played = false;
  const build = () => {
    el.querySelector('[data-reel]')?.remove();
    const reel = document.createElement('div');
    reel.dataset.reel = '';
    reel.className = `absolute inset-0 flex justify-center overflow-hidden ${cls}`;
    reel.style.height = `${h}px`;
    cols = parts.map((p) => {
      if (p.type === 'static') {
        const s = document.createElement('span');
        s.className = 'inline-flex items-center justify-center tabular-nums';
        s.style.height = `${h}px`;
        s.textContent = p.value;
        reel.appendChild(s);
        return null;
      }
      const col = document.createElement('div');
      col.className = 'flex flex-col';
      for (let i = 0; i < 10; i++) {
        const s = document.createElement('span');
        s.className = 'inline-flex items-center justify-center tabular-nums';
        s.style.height = `${h}px`;
        s.textContent = i;
        col.appendChild(s);
      }
      reel.appendChild(col);
      return col;
    });
    el.appendChild(reel);
    stat.classList.add('invisible');
    if (played) parts.forEach((p, i) => cols[i] && gsap.set(cols[i], { y: -p.value * h }));
  };
  const measureH = () => {
    const nh = measure.offsetHeight;
    if (nh > 0 && Math.abs(nh - h) > 0.5) {
      h = nh;
      build();
    }
  };
  const play = () => {
    played = true;
    let n = 0;
    parts.forEach((p, i) => {
      const col = cols[i];
      if (!col) return;
      gsap.killTweensOf(col);
      gsap.set(col, { y: 0 });
      gsap.to(col, { y: -p.value * h, duration, delay: 0.1 * n, ease: 'power3.inOut' });
      n++;
    });
  };
  measureH();
  document.fonts?.ready.then(measureH);
  new ResizeObserver(measureH).observe(measure);
  const io = new IntersectionObserver(
    ([e]) => {
      if (!e.isIntersecting || played || !h) return;
      play();
      io.disconnect();
    },
    { threshold: 0.5 },
  );
  io.observe(el);
}

export function initAllCounters(root = document) {
  root.querySelectorAll('[data-counter]').forEach(initCounter);
}
