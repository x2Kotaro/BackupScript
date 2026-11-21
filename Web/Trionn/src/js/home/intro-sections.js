// Home: hero copy, rotating headline word, vision marquee + stripes pin, key facts cards.
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { SplitText } from 'gsap/SplitText';
import { blurReveal } from '../components/text-effects.js';
import { initMarquee } from '../components/marquee.js';
import { whenReady } from '../core/state.js';

gsap.registerPlugin(ScrollTrigger, SplitText);

// "mean something. / depth. / impact. ..." — same tween sequence as the original component.
export function initRotatingHeadline(el) {
  const texts = JSON.parse(el.dataset.texts);
  const interval = Number(el.dataset.interval ?? 3000);
  const stagger = Number(el.dataset.stagger ?? 0.05);
  const delay = Number(el.dataset.delay ?? 2);
  const holder = el.querySelector('[data-rotator]');
  let index = 0;
  const split = () =>
    new SplitText(holder.querySelector('.words-wrapper'), { type: 'chars,words,lines', aria: 'none', smartWrap: true, wordsClass: 'words', charsClass: 'chars', linesClass: 'lines' });
  const mount = (first) => {
    holder.innerHTML = '';
    const span = document.createElement('span');
    span.className = 'words-wrapper inline-block';
    span.style.visibility = 'hidden';
    span.textContent = texts[index];
    holder.appendChild(span);
    blurReveal(span, {
      type: 'chars',
      stagger,
      once: true,
      delay: first ? delay : 0,
      waitForTransition: first,
      onComplete: () => {
        if (texts.length <= 1) return;
        const tl = gsap.timeline({ repeat: -1, repeatDelay: interval / 1000 - 0.6 });
        tl.to(split().chars, {
          autoAlpha: 0,
          filter: 'blur(12px)',
          ease: 'power2.in',
          stagger: { each: stagger, from: 'random' },
          onComplete: () => {
            gsap.to(split().chars, {
              autoAlpha: 0,
              filter: 'blur(12px)',
              ease: 'power2.in',
              stagger: { each: stagger, from: 'random' },
              onComplete: () => {
                index = (index + 1) % texts.length;
                tl.kill();
                mount(false);
              },
            });
          },
        }).to(split().chars, { autoAlpha: 1, filter: 'blur(0px)', ease: 'power2.out', stagger: { each: stagger, from: 'random' } });
      },
    });
  };
  mount(true);
}

export function initHeroCopy() {
  // "hold to blast" block hides once the hero scrolls past center
  const stats = document.getElementById('s1-stats');
  if (stats) {
    const idle = window.requestIdleCallback || setTimeout;
    idle(() => {
      gsap.set(stats, { autoAlpha: 1 });
      ScrollTrigger.create({
        trigger: stats,
        start: 'top center',
        onEnter: () => gsap.to(stats, { autoAlpha: 0, duration: 0.3 }),
        onLeaveBack: () => gsap.to(stats, { autoAlpha: 1, duration: 0.3 }),
      });
    });
  }
  const cta = document.getElementById('s1-cta');
  if (cta)
    whenReady(() =>
      (window.requestIdleCallback || setTimeout)(() => {
        gsap.set(cta, { autoAlpha: 0, filter: 'blur(12px)' });
        gsap.to(cta, { autoAlpha: 1, filter: 'blur(0px)', duration: 0.8, ease: 'power2.out', scrollTrigger: { trigger: cta, start: 'top 90%' } });
      }),
    );
  document.querySelectorAll('[data-rotating-headline]').forEach(initRotatingHeadline);
}

export function initVision() {
  const section = document.getElementById('vision-section');
  if (!section) return;
  const stripes = [...section.querySelectorAll('.stripe-item')];
  const mq = initMarquee(section.querySelector('[data-marquee]'), { gap: 0, speed: 0.8 });
  whenReady(() => {
    const tl = gsap.timeline({
      scrollTrigger: {
        trigger: section,
        start: 'top top',
        end: ScrollTrigger.isTouch ? '+=150%' : '+=200%',
        pin: true,
        anticipatePin: 1,
        scrub: 0.6,
        pinSpacing: true,
        onUpdate: (s) => (mq.paused = s.progress >= 0.5),
      },
      defaults: { ease: 'none' },
    });
    const kf = document.getElementById('keyfacts-section');
    const overlap = () => kf && gsap.set(kf, { marginTop: -section.offsetHeight });
    overlap();
    ScrollTrigger.addEventListener('refreshInit', overlap);
    tl.addLabel('stripes_start');
    for (let i = 0; i < 5; i++) {
      const s = (0.3 * (4 - i)) / 4;
      tl.to(stripes[i], { scaleY: 1, duration: 0.3, ease: 'none' }, `stripes_start+=${s}`);
    }
    tl.to({}, { duration: 0.1 });
    const refresh = () => tl.scrollTrigger?.refresh();
    requestAnimationFrame(refresh);
    document.readyState === 'complete' ? requestAnimationFrame(refresh) : window.addEventListener('load', () => (refresh(), requestAnimationFrame(refresh)), { once: true });
    let raf = 0;
    new ResizeObserver(() => {
      cancelAnimationFrame(raf);
      raf = requestAnimationFrame(refresh);
    }).observe(section);
  });
}

export function initKeyFacts() {
  const section = document.getElementById('keyfacts-section');
  if (!section) return;
  // awards logos cross-fade
  const logos = gsap.utils.toArray(section.querySelectorAll('[data-img]'));
  if (logos.length) {
    gsap.set(logos, { opacity: 0 });
    gsap.set(logos[0], { opacity: 1 });
    const tl = gsap.timeline({ repeat: -1 });
    logos.forEach((l, i) => {
      const next = logos[(i + 1) % logos.length];
      tl.to(l, { opacity: 0, duration: 1.2, ease: 'power1.inOut' }, '+=2').to(next, { opacity: 1, duration: 1.2, ease: 'power1.inOut' }, '<');
    });
  }
  // team card plays its video on hover
  const team = section.querySelector('.team-card');
  if (team) {
    const vids = [...team.querySelectorAll('video')];
    team.addEventListener('mouseenter', () => vids.forEach((v) => ((v.currentTime = 0), v.play().catch(() => {}))));
    team.addEventListener('mouseleave', () => vids.forEach((v) => (v.pause(), (v.currentTime = 0))));
  }
  const marquee = section.querySelector('[data-marquee]');
  if (marquee) initMarquee(marquee, { gap: 0 });
  whenReady(() => {
    const cards = gsap.utils.toArray(section.querySelectorAll('[data-kf-card]'));
    if (cards.length !== 3) return;
    const list = section.querySelector('.key-card-list');
    gsap.set(cards, { autoAlpha: 0, force3D: true });
    const mm = gsap.matchMedia();
    mm.add('(min-width: 768px)', () => {
      gsap.set(cards, { rotateX: -92, transformOrigin: 'center top' });
      gsap
        .timeline({ scrollTrigger: { id: 'keyfacts-cards-desktop', trigger: section, start: 'top center', end: 'top top', scrub: 2 } })
        .to(cards, { rotateX: 0, autoAlpha: 1, stagger: { each: 0.6, from: 'start' }, ease: 'none', force3D: true, duration: 2.65, overwrite: true });
    });
    mm.add('(max-width: 767px)', () => {
      if (!list) return;
      gsap.set(list, { x: 0 });
      gsap.set(cards, { rotateX: 0, autoAlpha: 1 });
      const tl = gsap.timeline({ scrollTrigger: { id: 'keyfacts-cards-mobile-pin', trigger: section, pin: true, start: 'top top', end: 'bottom top', anticipatePin: 1, scrub: 2 } });
      tl.to(cards[0], { autoAlpha: 1, ease: 'power2.out', force3D: true, duration: 0.15 }, 0);
      tl.to(
        list,
        {
          x: () => {
            const last = cards[cards.length - 1];
            const a = list.getBoundingClientRect();
            const b = last.getBoundingClientRect();
            const c = b.left - a.left + b.width / 2;
            return -(c - innerWidth / 2 + 0.04 * innerWidth);
          },
          ease: 'none',
        },
        0,
      );
      cards.forEach((c, i) => {
        const at = cards.length > 1 ? i / (cards.length - 1) : 0;
        if (i > 0) tl.to(c, { autoAlpha: 1, ease: 'power2.out', force3D: true, duration: 0.15 }, Math.max(0, at - 0.075));
      });
    });
  });
}
