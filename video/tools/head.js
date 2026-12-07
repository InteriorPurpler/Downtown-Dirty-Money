// Harness: runs the game headless in node with a virtual clock, virtual audio and frame capture.
const NC = require('@napi-rs/canvas');
const FONTS = __dirname + '/node_modules/@expo-google-fonts/';
NC.GlobalFonts.registerFromPath(FONTS + 'roboto/400Regular/Roboto_400Regular.ttf', 'Arial');
NC.GlobalFonts.registerFromPath(FONTS + 'roboto/700Bold/Roboto_700Bold.ttf', 'Arial');
NC.GlobalFonts.registerFromPath(FONTS + 'roboto/900Black/Roboto_900Black.ttf', 'Arial');
NC.GlobalFonts.registerFromPath(FONTS + 'russo-one/400Regular/RussoOne_400Regular.ttf', 'Impact');
const W = +(process.env.W || 1280), H = +(process.env.H || 720);
// --- seeded random ---
let _seed = +(process.env.SEED || 1) >>> 0;
Math.random = function () { _seed = (_seed + 0x6D2B79F5) >>> 0; let t = _seed; t = Math.imul(t ^ t >>> 15, t | 1); t ^= t + Math.imul(t ^ t >>> 7, t | 61); return ((t ^ t >>> 14) >>> 0) / 4294967296; };
// --- virtual clock & timers ---
var VT = 0; const _timers = [];
globalThis.setTimeout = (f, ms) => { _timers.push({ t: VT + (ms || 0) / 1000, f }); return _timers.length; };
globalThis.clearTimeout = () => {};
function runTimers() { _timers.sort((a, b) => a.t - b.t); while (_timers.length && _timers[0].t <= VT) { const x = _timers.shift(); try { x.f(); } catch (e) { console.error('timer', e); } } }
// --- fake DOM ---
function fakeEl() {
  const store = { style: {}, classList: { add() {}, remove() {}, toggle() {}, contains() { return false; } }, children: [] };
  const p = new Proxy(function () {}, {
    get(t, k) { if (k in store) return store[k]; if (k === Symbol.toPrimitive) return () => ''; if (typeof k === 'symbol') return undefined; if (/^(add|remove)EventListener|appendChild|removeChild|setAttribute|focus|blur|click|insertBefore|replaceChildren$/.test(k)) return () => {}; if (k === 'querySelectorAll') return () => []; if (k === 'querySelector') return () => fakeEl(); if (k === 'getBoundingClientRect') return () => ({ left: 0, top: 0, width: 100, height: 30 }); if (k === 'textContent' || k === 'innerHTML' || k === 'className') return ''; return fakeEl(); },
    set(t, k, v) { store[k] = v; return true; },
  });
  return p;
}
function mkCanvas(w, h) { const c = NC.createCanvas(w || 300, h || 150); c.style = {}; c.addEventListener = () => {}; c.classList = { add() {}, remove() {} }; return c; }
var mainCanvas = mkCanvas(W, H);
const _els = {};
globalThis.window = globalThis;
globalThis.innerWidth = W; globalThis.innerHeight = H; globalThis.devicePixelRatio = 1;
globalThis.addEventListener = () => {};
globalThis.requestAnimationFrame = () => {};
globalThis.document = {
  getElementById(id) { if (id === 'game') return mainCanvas; return _els[id] || (_els[id] = fakeEl()); },
  createElement(tag) { if (tag === 'canvas') return mkCanvas(); return fakeEl(); },
  body: fakeEl(), addEventListener() {}, querySelectorAll: () => [], querySelector: () => fakeEl(),
};
const _ls = {};
globalThis.localStorage = { getItem: k => (k in _ls ? _ls[k] : null), setItem: (k, v) => { _ls[k] = String(v); }, removeItem: k => { delete _ls[k]; } };
if (process.env.STORY) _ls.ddm_story = process.env.STORY;
// --- virtual audio: OfflineAudioContext whose currentTime follows the virtual clock ---
var AUDIO = null;
const AUDIO_SEC = +(process.env.AUDIO_SEC || 0);
if (AUDIO_SEC > 0) {
  const WA = require('node-web-audio-api');
  globalThis.AudioContext = function () {
    const real = new WA.OfflineAudioContext(2, Math.ceil(AUDIO_SEC * 44100), 44100);
    AUDIO = real;
    const wrap = new Proxy(real, {
      get(t, k) {
        if (k === 'currentTime') return VT;
        if (k === 'state') return 'running';
        if (k === 'resume') return () => Promise.resolve();
        const v = t[k];
        return typeof v === 'function' ? v.bind(t) : v;
      },
    });
    return wrap;
  };
} else globalThis.AudioContext = undefined;
function snap(name) { require('fs').writeFileSync(name, mainCanvas.toBuffer('image/png')); }
