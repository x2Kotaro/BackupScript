import { boot } from '../main.js';
import { initContactBanner } from '../contact/contact-banner.js';
import { initAllScrollIcons } from '../components/scroll-icon.js';
import { initAllAccordions } from '../components/accordion.js';
import { mountContactForm } from '../components/contact-form.js';

boot(() => {
  document.querySelectorAll('#contact-forms-section [data-contact-form]').forEach((host) => mountContactForm(host));
  initContactBanner();
  initAllScrollIcons();
  initAllAccordions();
});
