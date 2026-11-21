import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { boot } from '../main.js';
import { whenReady } from '../core/state.js';
import { initAllScrollIcons } from '../components/scroll-icon.js';
import { initWorkHero, layoutProjectCards } from '../work/work-hero.js';
import { createPageLines } from '../work/work-lines.js';
import { initFlagwave } from '../work/flagwave.js';
import { initWorkAudio } from '../work/work-audio.js';

boot(() => {
  initAllScrollIcons();
  initWorkAudio();
  const lines = createPageLines();
  window.PageLines = lines;
  const linePlus = document.querySelector('[data-work-line]');
  whenReady(() => {
    layoutProjectCards();
    initWorkHero({
      onDone: () => {
        if (linePlus && linePlus.hidden) {
          linePlus.hidden = false;
          requestAnimationFrame(() => ScrollTrigger.refresh());
        }
        lines.init();
      },
      onUndone: () => lines.resetProg(),
    });
    initFlagwave(document.body);
  });
});
