// Shared RAF loop on top of gsap.ticker. Entries can be toggled active/suspended
// (e.g. IntersectionObserver visibility) so off-screen canvases stop rendering.
import gsap from 'gsap';

class CanvasManager {
  entries = new Map();
  namesToId = new Map();
  nextId = 1;
  isRunning = false;
  tabHidden = false;

  constructor() {
    document.addEventListener('visibilitychange', () => {
      this.tabHidden = document.hidden;
      if (!this.tabHidden) this.ensureRunning();
    });
  }

  register(fn, active = true, name) {
    const id = this.nextId++;
    this.entries.set(id, { fn, active, name, suspendReasons: new Set() });
    if (name) this.namesToId.set(name, id);
    if (active) this.ensureRunning();
    return id;
  }

  unregister(id) {
    const e = this.entries.get(id);
    if (e?.name) this.namesToId.delete(e.name);
    this.entries.delete(id);
  }

  setActive(id, active) {
    const e = this.entries.get(id);
    if (!e) return;
    e.active = active;
    if (this.isEffectivelyActive(e)) this.ensureRunning();
  }

  suspend(idOrName, reason) {
    this.resolve(idOrName)?.suspendReasons.add(reason);
  }

  resume(idOrName, reason) {
    const e = this.resolve(idOrName);
    if (!e) return;
    e.suspendReasons.delete(reason);
    if (this.isEffectivelyActive(e)) this.ensureRunning();
  }

  resolve(idOrName) {
    if (typeof idOrName === 'number') return this.entries.get(idOrName);
    const id = this.namesToId.get(idOrName);
    return id !== undefined ? this.entries.get(id) : undefined;
  }

  isEffectivelyActive(e) {
    return e.active && e.suspendReasons.size === 0;
  }

  ensureRunning() {
    if (this.isRunning) return;
    this.isRunning = true;
    gsap.ticker.add(this.tick);
  }

  tick = (time) => {
    const ms = time * 1000;
    if (this.tabHidden) return;
    let any = false;
    for (const e of this.entries.values()) {
      if (this.isEffectivelyActive(e)) {
        any = true;
        e.fn(ms);
      }
    }
    if (!any) {
      gsap.ticker.remove(this.tick);
      this.isRunning = false;
    }
  };
}

let instance = null;
export function getCanvasManager() {
  return instance || (instance = new CanvasManager());
}
