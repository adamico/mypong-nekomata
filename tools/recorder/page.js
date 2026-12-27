'use strict';

// The Omarchy version's page without a browser: its scripts run unchanged, in the order index.html lists them, with
// a stand-in for everything they'd draw, play or save with. `index.html#seed=N` and the keys work as in a browser.

const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

// Something that accepts any use and does nothing: call it, make one, read or set any field. As a number it's 0.
function nothing() {
  const fields = new Map();
  const self = new Proxy(function () {}, {
    get(_, name) {
      if (name === Symbol.toPrimitive) return () => 0;
      if (name === Symbol.iterator) return function* () {};
      if (!fields.has(name)) fields.set(name, nothing());
      return fields.get(name);
    },
    set(_, name, value) { fields.set(name, value); return true; },
    has: () => true,
    apply: nothing,
    construct: nothing,
  });
  return self;
}

function browser(seed, saved) {
  const listeners = {};
  const THREE = nothing();
  THREE.MathUtils.clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
  const document = nothing();
  document.pointerLockElement = null;
  const globals = {
    THREE, document, URLSearchParams, location: { hash: `#seed=${seed}` }, navigator: {}, history: { length: 1 },
    localStorage: { getItem: key => JSON.stringify(saved[key.split(':').pop()] ?? null), setItem() {}, removeItem() {} },
    devicePixelRatio: 1, innerWidth: 1280, innerHeight: 720, setTimeout() {}, clearTimeout() {}, console,
    addEventListener(type, listener) { (listeners[type] ??= []).push(listener); },
  };
  globals.window = globals;
  const fire = (type, event) => { for (const listener of listeners[type] ?? []) listener({ preventDefault() {}, ...event }); };
  return { globals, fire };
}

// Opens the page in `folder`, for someone whose visits have `saved` these values. Returns `run(code)`, which runs code among its scripts, and `key(code, down)`.
function openPage(folder, seed, saved = {}) {
  const { globals, fire } = browser(seed, saved);
  const context = vm.createContext(globals);
  const html = fs.readFileSync(path.join(folder, 'index.html'), 'utf8');
  for (const [, file] of html.matchAll(/<script src="(src\/[^"]+)">/g)) {
    vm.runInContext(fs.readFileSync(path.join(folder, file), 'utf8'), context, { filename: file });
  }
  const held = new Set();
  return {
    run: code => vm.runInContext(code, context),
    key(code, down) {
      if (held.has(code) === down) return;
      if (down) held.add(code); else held.delete(code);
      fire(down ? 'keydown' : 'keyup', { code, repeat: false });
    },
  };
}

module.exports = { openPage };
