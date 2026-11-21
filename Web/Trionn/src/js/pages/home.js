import { boot } from '../main.js';
import { initTrionnSymbol } from '../home/trionn-symbol.js';
import { initHeroCopy, initVision, initKeyFacts } from '../home/intro-sections.js';
import { initAllCounters } from '../components/counter.js';
import { initAllScrollIcons } from '../components/scroll-icon.js';
import { initWorkServices } from '../home/work-services.js';
import { initTestimonials } from '../components/testimonials.js';
import { initDribbble } from '../home/dribbble-orbit.js';

boot(() => {
  initTrionnSymbol({
    container: document.getElementById('trionn-symbol-canvas-wrap'),
    vibrateIds: ['nav', 's1-headline', 's1-sub', 's1-scroll', 's1-stats', 's1-box', 's1-cta'],
  });
  initHeroCopy();
  initVision();
  initKeyFacts();
  initWorkServices();
  initTestimonials();
  initDribbble();
  initAllCounters();
  initAllScrollIcons();
});
