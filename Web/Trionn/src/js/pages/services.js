import { boot } from '../main.js';
import { initServicesOrbit } from '../services/services-orbit.js';
import { initServicesList } from '../services/services-list.js';
import { initAllAccordions } from '../components/accordion.js';
import { initHowWeWork } from '../components/how-we-work.js';
import { initAllScrollIcons } from '../components/scroll-icon.js';

boot(() => {
  initServicesOrbit();
  initServicesList();
  initAllAccordions();
  initHowWeWork();
  initAllScrollIcons();
});
