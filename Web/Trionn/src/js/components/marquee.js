// Infinite marquee (clones its first child to fill the row). Speed is per-frame like the original.
import gsap from 'gsap';
import { Draggable } from 'gsap/Draggable';
import { InertiaPlugin } from 'gsap/InertiaPlugin';
import { getCanvasManager } from '../lib/canvas-manager.js';

gsap.registerPlugin(Draggable, InertiaPlugin);

export function initMarquee(wrap, opts = {}) {
  if (wrap.__mq) return wrap.__mq;
  const d = wrap.dataset;
  const speed = opts.speed ?? Number(d.speed ?? 0.5);
  const dir = (opts.direction ?? d.direction ?? 'left') === 'left' ? -1 : 1;
  const gap = opts.gap ?? Number(d.gap ?? 40);
  const draggable = opts.draggable ?? d.draggable !== undefined;
  const pauseOnHover = opts.pauseOnHover ?? d.pauseOnHover !== undefined;
  const defaultPaused = opts.defaultPaused ?? d.defaultPaused !== undefined;
  const stopSpeed = opts.stopSpeed ?? 0.5;
  const track = wrap.firstElementChild;
  const item = track.children[0];
  const api = { paused: false };
  let x = 0;
  let hovered = false;
  let dragging = false;
  let vel = defaultPaused ? 0 : 1;
  item.style.marginRight = `${gap}px`;
  const width = item.offsetWidth + gap;
  const copies = Math.ceil(wrap.offsetWidth / width) + 2;
  for (let i = 0; i < copies; i++) {
    const c = item.cloneNode(true);
    c.style.marginRight = `${gap}px`;
    c.setAttribute('aria-hidden', 'true');
    track.appendChild(c);
  }
  const wrapX = () => {
    if (x <= -width) x += width;
    else if (x >= 0) x -= width;
  };
  const cm = getCanvasManager();
  const id = cm.register(() => {
    if (dragging) return;
    let target = 1;
    if (api.paused) target = 0;
    else if (defaultPaused) target = +!!hovered;
    else if (pauseOnHover) target = +!hovered;
    vel += (target - vel) * stopSpeed;
    if (Math.abs(vel) > 0.001) {
      x += speed * dir * vel;
      wrapX();
      gsap.set(track, { x });
    }
  }, false);
  new IntersectionObserver(([e]) => cm.setActive(id, e.isIntersecting), { threshold: 0, rootMargin: '64px 0px' }).observe(wrap);
  if (draggable)
    Draggable.create(track, {
      type: 'x',
      inertia: true,
      dragResistance: 0.12,
      throwResistance: 2500,
      onPress() {
        dragging = true;
        gsap.killTweensOf(track);
      },
      onDrag() {
        x = this.x;
        wrapX();
      },
      onThrowUpdate() {
        x = this.x;
        wrapX();
      },
      onRelease() {
        dragging = false;
      },
    });
  if (pauseOnHover || defaultPaused) {
    wrap.addEventListener('mouseenter', () => (hovered = true));
    wrap.addEventListener('mouseleave', () => (hovered = false));
  }
  wrap.__mq = api;
  return api;
}

export function initAllMarquees(root = document) {
  root.querySelectorAll('[data-marquee]').forEach((el) => initMarquee(el));
}
