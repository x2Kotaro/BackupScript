import { boot } from '../main.js';
import { initAboutHero, initValues } from '../about/hero-values.js';
import { initHowWeWork } from '../components/how-we-work.js';
import { initTeam } from '../about/team.js';
import { initWeNot, initGallery } from '../about/wenot-gallery.js';
import { initAwards, initBrandShowcase } from '../about/awards-brands.js';
import { initTestimonials } from '../components/testimonials.js';
import { initAllScrollIcons } from '../components/scroll-icon.js';

boot(() => {
  initAboutHero();
  initValues();
  initHowWeWork();
  initTeam();
  initWeNot();
  initAwards();
  initBrandShowcase();
  initTestimonials();
  initGallery();
  initAllScrollIcons();
});
