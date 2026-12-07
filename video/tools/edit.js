// ===== Mini NLE: renders an edit decision list (EDL) of gameplay clips, cards, transitions and overlays =====
// usage: node edit.js project.json
const fs = require('fs'), { spawn } = require('child_process');
const NC = require('@napi-rs/canvas');
const WA = require('node-web-audio-api');
const M = require('./music.js');
const FONTS = __dirname + '/node_modules/@expo-google-fonts/';
NC.GlobalFonts.registerFromPath(FONTS + 'roboto/400Regular/Roboto_400Regular.ttf', 'Roboto');
NC.GlobalFonts.registerFromPath(FONTS + 'roboto/700Bold/Roboto_700Bold.ttf', 'Roboto');
NC.GlobalFonts.registerFromPath(FONTS + 'roboto/900Black/Roboto_900Black.ttf', 'Roboto');
NC.GlobalFonts.registerFromPath(FONTS + 'russo-one/400Regular/RussoOne_400Regular.ttf', 'Russo');
NC.GlobalFonts.registerFromPath(FONTS + 'oswald/700Bold/Oswald_700Bold.ttf', 'Oswald');
NC.GlobalFonts.registerFromPath(FONTS + 'rubik-mono-one/400Regular/RubikMonoOne_400Regular.ttf', 'RubikMono');

const P = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
fs.mkdirSync(require('path').dirname(P.out), { recursive: true });
const W = P.W || 1280, H = P.H || 720, FPS = P.fps || 30, SR = 44100;
const REC = P.rec || '/tmp/rec';
const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
const lerp = (a, b, t) => a + (b - a) * t;
const ease = t => t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2;
const easeOut = t => 1 - Math.pow(1 - clamp(t, 0, 1), 3);
const easeBack = t => { t = clamp(t, 0, 1); const c1 = 1.70158, c3 = c1 + 1; return 1 + c3 * Math.pow(t - 1, 3) + c1 * Math.pow(t - 1, 2); };

// ---------- logs ----------
const LOGS = {};
function log(ch) { return LOGS[ch] || (LOGS[ch] = JSON.parse(fs.readFileSync(`${REC}/ch${ch}/log.json`, 'utf8'))); }
function frameAt(ch, vt) {
  const v = log(ch).vt; let lo = 0, hi = v.length - 1;
  if (vt <= v[0]) return { k: 0, f: 0 };
  if (vt >= v[hi]) return { k: hi, f: 0 };
  while (hi - lo > 1) { const m = (lo + hi) >> 1; if (v[m] <= vt) lo = m; else hi = m; }
  return { k: lo, f: (vt - v[lo]) / (v[lo + 1] - v[lo]) };
}

// ---------- timeline ----------
const items = P.items;
let tcur = 0;
for (let i = 0; i < items.length; i++) {
  const it = items[i];
  if (it.src) {
    const s = it.src; s.r0 = s.r0 || 1; s.r1 = s.r1 === undefined ? s.r0 : s.r1;
    if (it.dur === undefined) it.dur = 2 * (s.vt1 - s.vt0) / (s.r0 + s.r1);
  }
  const td = i > 0 && it.tin && it.tin.type !== 'cut' ? it.tin.dur : 0;
  it.start = Math.max(0, tcur - td); it.end = it.start + it.dur; tcur = it.end;
  it.idx = i;
}
const TOTAL = tcur;
const NF = Math.round(TOTAL * FPS);
function vtOf(it, lt) {
  const s = it.src; if (s.r0 === s.r1) return s.vt0 + s.r0 * lt;
  return s.vt0 + s.r0 * lt + (s.r1 - s.r0) * lt * lt / (2 * it.dur);
}
function rateOf(it, lt) { const s = it.src; return s.r0 + (s.r1 - s.r0) * clamp(lt / it.dur, 0, 1); }
console.log('items', items.length, 'total', TOTAL.toFixed(2), 's', NF, 'frames');

// ---------- decoder ----------
class Dec {
  constructor(ch, k0) {
    this.ch = ch; this.k = k0 - 1; this.cur = null; this.prev = null; this.chunks = []; this.len = 0; this.waiter = null; this.ended = false;
    this.p = spawn('ffmpeg', ['-loglevel', 'error', '-ss', (k0 / 30).toFixed(4), '-i', `${REC}/ch${ch}/raw.mp4`, '-f', 'rawvideo', '-pix_fmt', 'rgba', '-'], { stdio: ['ignore', 'pipe', 'inherit'] });
    this.p.stdout.on('data', d => { this.chunks.push(d); this.len += d.length; if (this.len > 64 * 1024 * 1024) this.p.stdout.pause(); if (this.waiter) this.waiter(); });
    this.p.stdout.on('end', () => { this.ended = true; if (this.waiter) this.waiter(); });
  }
  async readFrame() {
    const N = W * H * 4;
    while (this.len < N && !this.ended) await new Promise(r => { this.waiter = r; this.p.stdout.resume(); });
    this.waiter = null;
    if (this.len < N) return null;
    if (!this.B) this.B = [Buffer.allocUnsafe(N), Buffer.allocUnsafe(N), Buffer.allocUnsafe(N)];
    const out = this.B.find(b => b !== this.cur && b !== this.prev); let o = 0;  // ring of 3 reusable frame buffers
    while (o < N) { const c = this.chunks[0], need = N - o; if (c.length <= need) { c.copy(out, o); o += c.length; this.chunks.shift(); } else { c.copy(out, o, 0, need); this.chunks[0] = c.subarray(need); o += need; } }
    this.len -= N; if (this.len < 32 * 1024 * 1024) this.p.stdout.resume();
    return out;
  }
  async get(k) {
    while (this.k < k) { const f = await this.readFrame(); if (!f) break; this.prev = this.cur; this.cur = f; this.k++; }
    return this.cur;
  }
  close() { try { this.p.kill('SIGKILL'); } catch (e) { } try { this.p.stdout.removeAllListeners('data'); this.p.stdout.destroy(); } catch (e) { } this.chunks = []; this.len = 0; this.cur = this.prev = null; this.B = null; }
}

// ---------- canvases ----------
const out = NC.createCanvas(W, H), og = out.getContext('2d');
const raw = NC.createCanvas(W, H), rg = raw.getContext('2d');
const raw2 = NC.createCanvas(W, H), rg2 = raw2.getContext('2d');
const layers = [NC.createCanvas(W, H), NC.createCanvas(W, H)];
const small = NC.createCanvas(W / 8, H / 8), sg = small.getContext('2d');
const IMG = {};
const IDS = [rg.createImageData(W, H), rg.createImageData(W, H)]; let idk = 0;
function toID(b) { const id = IDS[idk = 1 - idk]; id.data.set(b); return id; }
function img(p) { if (!IMG[p]) IMG[p] = new NC.Image(), IMG[p].src = fs.readFileSync(p); return IMG[p]; }

function vignette(g, k) {
  const gr = g.createRadialGradient(W / 2, H / 2, H * 0.35, W / 2, H / 2, H * 0.95);
  gr.addColorStop(0, 'rgba(0,0,0,0)'); gr.addColorStop(1, `rgba(0,0,0,${k})`);
  g.fillStyle = gr; g.fillRect(0, 0, W, H);
}
function spaced(g, text, x, y, sp, align) {
  // letter-spaced text
  let w = 0; for (const ch of text) w += g.measureText(ch).width + sp; w -= sp;
  let cx = align === 'center' ? x - w / 2 : align === 'right' ? x - w : x;
  const a0 = g.textAlign; g.textAlign = 'left';
  for (const ch of text) { g.fillText(ch, cx, y); cx += g.measureText(ch).width + sp; }
  g.textAlign = a0; return w;
}
function pill(g, x, y, w, h, r) { g.beginPath(); g.moveTo(x + r, y); g.arcTo(x + w, y, x + w, y + h, r); g.arcTo(x + w, y + h, x, y + h, r); g.arcTo(x, y + h, x, y, r); g.arcTo(x, y, x + w, y, r); g.closePath(); }
function hexA(hex, a) { const n = parseInt(hex.slice(1), 16); return `rgba(${n >> 16 & 255},${n >> 8 & 255},${n & 255},${a})`; }
function fmtMoney(v) { return '$' + String(v).replace(/\B(?=(\d{3})+(?!\d))/g, ' '); }

// ---------- item rendering ----------
const decs = new Map();
async function renderItem(it, t, L) {
  const g = L.getContext('2d');
  const lt = t - it.start;
  g.setTransform(1, 0, 0, 1, 0, 0); g.globalAlpha = 1; g.filter = 'none'; g.globalCompositeOperation = 'source-over';
  if (it.src) {
    const vt = vtOf(it, lt), fa = frameAt(it.src.ch, vt);
    let d = decs.get(it.idx);
    if (!d || d.k > fa.k + 1 || (d.k === fa.k + 1 && !d.prev)) { if (d) d.close(); d = new Dec(it.src.ch, fa.k); decs.set(it.idx, d); }
    const blend = rateOf(it, lt) < 0.7 && fa.f > 0.15 && fa.f < 0.85;
    // decoder may already sit one frame ahead (after a blended frame): reuse d.prev instead of re-spawning ffmpeg
    const fr = (!blend && d.k === fa.k + 1) ? d.prev : await d.get(blend ? fa.k + 1 : fa.k);
    if (fr) {
      if (blend && d.prev && fr !== d.prev) {
        rg.putImageData(toID(d.prev), 0, 0);
        rg2.putImageData(toID(fr), 0, 0);
        rg.globalAlpha = fa.f; rg.drawImage(raw2, 0, 0); rg.globalAlpha = 1;
      } else rg.putImageData(toID(fr), 0, 0);
    }
    const fx = it.fx || {};
    let z = 1;
    if (fx.zoom) z = lerp(fx.zoom[0], fx.zoom[1], ease(clamp(lt / it.dur, 0, 1)));
    if (fx.punch) { for (const p of fx.punch) { const q = lt - p.t; if (q > 0 && q < p.d) z *= 1 + p.k * Math.sin(Math.PI * q / p.d); } }
    if (fx.blur && !process.env.SKIPBLUR) {
      // cheap strong blur: downscale + upscale, then soft filter
      sg.drawImage(raw, 0, 0, W / 8, H / 8);
      g.imageSmoothingEnabled = true; g.filter = `blur(${Math.round(fx.blur / 3)}px)`;
      g.drawImage(small, -60, -40, W + 120, H + 80); g.filter = 'none';
    } else if (z !== 1) {
      g.drawImage(raw, W / 2 - W * z / 2, H / 2 - H * z / 2, W * z, H * z);
    } else g.drawImage(raw, 0, 0);
    if (fx.gray) { g.globalCompositeOperation = 'saturation'; g.fillStyle = `rgba(128,128,128,${fx.gray})`; g.fillRect(0, 0, W, H); g.globalCompositeOperation = 'source-over'; }
    if (fx.tint) { g.globalCompositeOperation = 'overlay'; g.fillStyle = hexA(fx.tint, fx.tintA || 0.35); g.fillRect(0, 0, W, H); g.globalCompositeOperation = 'source-over'; }
    if (fx.dim) { g.fillStyle = `rgba(6,8,14,${fx.dim})`; g.fillRect(0, 0, W, H); }
    if (fx.vig) vignette(g, fx.vig);
    if (fx.slowmo) drawSlowmoFx(g, lt, it);
  } else {
    g.fillStyle = it.bg || '#07090e'; g.fillRect(0, 0, W, H);
  }
  if (it.card && !process.env.SKIPCARD) CARDS[it.card.type](g, lt, it.dur, it.card);
}
function drawSlowmoFx(g, lt, it) {
  // letterbox + vignette for slow motion; a/b = animate in at start / out at end
  const S = it.fx.slowmo || {};
  const k = Math.min(S.a ? clamp(lt / 0.25, 0, 1) : 1, S.b ? clamp((it.dur - lt) / 0.35, 0, 1) : 1), bar = 46 * easeOut(k);
  g.fillStyle = '#000'; g.fillRect(0, 0, W, bar); g.fillRect(0, H - bar, W, bar);
  vignette(g, 0.55 * k);
}

// ---------- cards ----------
const CARDS = {};
function titleLogo(g, cx, cy, lt, s) {
  s = s || 1;
  const word = 'DOWNTOWN';
  g.save(); g.translate(cx, cy); g.scale(s, s);
  g.font = '118px Russo'; g.textBaseline = 'alphabetic';
  let wsum = 0; const ws = []; for (const ch of word) { const w = g.measureText(ch).width + 6; ws.push(w); wsum += w; }
  let x = -wsum / 2;
  for (let i = 0; i < word.length; i++) {
    const q = clamp((lt - 0.15 - i * 0.055) / 0.35, 0, 1);
    if (q > 0) {
      const sc = lerp(2.4, 1, easeOut(q));
      g.save(); g.translate(x + ws[i] / 2, -10); g.scale(sc, sc); g.globalAlpha = q;
      g.fillStyle = 'rgba(0,0,0,0.6)'; g.fillText(word[i], -ws[i] / 2 + 5, 6);
      const sh = (lt - 1.9) / 0.7;
      if (sh > 0 && sh < 1) {
        const sx = lerp(-wsum * 0.7, wsum * 0.7, sh) - (x + ws[i] / 2), gr = g.createLinearGradient(sx - 70, 0, sx + 70, 0);
        gr.addColorStop(0, '#ffffff'); gr.addColorStop(0.5, '#ffe082'); gr.addColorStop(1, '#ffffff'); g.fillStyle = gr;
      } else g.fillStyle = '#ffffff';
      g.fillText(word[i], -ws[i] / 2, 0);
      g.restore();
    }
    x += ws[i];
  }
  // DIRTY MONEY
  const q2 = clamp((lt - 0.75) / 0.45, 0, 1);
  if (q2 > 0) {
    g.save(); g.globalAlpha = q2; g.translate(lerp(260, 0, easeOut(q2)), 64);
    g.transform(1, 0, -0.18, 1, 0, 0);
    g.font = '58px Russo'; g.fillStyle = '#0b0f08';
    const w2 = g.measureText('DIRTY MONEY').width;
    g.fillStyle = '#7CFC00'; pill(g, -w2 / 2 - 26, -50, w2 + 52, 66, 6); g.fill();
    g.fillStyle = '#0b1205'; g.textAlign = 'center'; g.fillText('DIRTY MONEY', 0, 0);
    g.restore();
  }
  g.restore();
}
CARDS.intro = (g, lt, dur, c) => {
  vignette(g, 0.8);
  // rising money particles
  g.save();
  for (let i = 0; i < 26; i++) {
    const sx = (i * 197) % W, sp = 40 + (i * 37) % 60, y = H + 40 - ((lt * sp + i * 83) % (H + 80));
    g.globalAlpha = 0.18; g.fillStyle = '#7CFC00'; g.font = `${18 + (i % 4) * 8}px Russo`; g.fillText('$', sx, y);
  }
  g.restore();
  titleLogo(g, W / 2, H / 2 - 20, lt, 1);
  const q = clamp((lt - 1.5) / 0.5, 0, 1);
  if (q > 0) {
    g.globalAlpha = q;
    const lw = 520 * easeOut(q);
    g.fillStyle = '#ffd54f'; g.fillRect(W / 2 - lw / 2, H / 2 + 92, lw, 3);
    g.font = '24px Oswald'; g.fillStyle = '#ffffff'; g.textAlign = 'center';
    spaced(g, c.sub || 'ПОЛНОЕ ПРОХОЖДЕНИЕ', W / 2, H / 2 + 134, 5, 'center');
    if (c.sub2) { g.font = '18px Roboto'; g.fillStyle = '#b0bec5'; g.fillText(c.sub2, W / 2, H / 2 + 166); }
    g.globalAlpha = 1; g.textAlign = 'left';
  }
};
CARDS.chapter = (g, lt, dur, c) => {
  const col = c.col || '#ffa726';
  vignette(g, 0.7);
  const a = easeOut(lt / 0.45);
  // accent bar
  g.fillStyle = col; g.fillRect(150, H / 2 - 150 * a, 10, 300 * a);
  const q1 = easeOut((lt - 0.1) / 0.4);
  g.globalAlpha = q1; g.fillStyle = col; g.font = '26px Oswald';
  spaced(g, `МИССИЯ ${c.n} / ${c.of}`, 190 - 40 * (1 - q1), H / 2 - 92, 7);
  const q2 = easeOut((lt - 0.22) / 0.45);
  g.globalAlpha = q2; g.font = '88px Russo'; g.fillStyle = 'rgba(0,0,0,0.55)'; g.fillText(c.title.toUpperCase(), 196 - 80 * (1 - q2), H / 2 + 12);
  g.fillStyle = '#ffffff'; g.fillText(c.title.toUpperCase(), 190 - 80 * (1 - q2), H / 2 + 6);
  const q3 = easeOut((lt - 0.5) / 0.45);
  g.globalAlpha = q3;
  // portrait badge
  g.fillStyle = col; g.beginPath(); g.arc(222, H / 2 + 74, 30, 0, Math.PI * 2); g.fill();
  g.fillStyle = '#10131a'; g.font = '30px Russo'; g.textAlign = 'center'; g.fillText(c.letter || '?', 222, H / 2 + 85); g.textAlign = 'left';
  g.font = 'bold 26px Roboto'; g.fillStyle = '#ffffff'; g.fillText(c.giver, 268, H / 2 + 68);
  g.font = '19px Roboto'; g.fillStyle = '#b0bec5'; g.fillText(c.role, 268, H / 2 + 96);
  const q4 = easeOut((lt - 0.75) / 0.45);
  g.globalAlpha = q4; g.textAlign = 'right';
  g.font = '20px Oswald'; g.fillStyle = '#b0bec5'; spaced(g, 'НАГРАДА', W - 150, H / 2 + 60, 5, 'right');
  g.font = '46px Russo'; g.fillStyle = '#7CFC00'; g.fillText(fmtMoney(c.reward), W - 150 + 40 * (1 - q4), H / 2 + 110);
  if (c.info) { g.font = '18px Roboto'; g.fillStyle = '#90a4ae'; g.fillText(c.info, W - 150, H / 2 + 142); }
  g.textAlign = 'left'; g.globalAlpha = 1;
};
CARDS.passed = (g, lt, dur, c) => {
  vignette(g, 0.75);
  const q = clamp(lt / 0.35, 0, 1), sc = lerp(2.6, 1, easeBack(q));
  g.save(); g.translate(W / 2, 200); g.rotate(-0.04); g.scale(sc, sc); g.globalAlpha = q;
  g.font = '64px Russo'; g.textAlign = 'center';
  g.fillStyle = 'rgba(0,0,0,0.6)'; g.fillText('МИССИЯ ВЫПОЛНЕНА', 4, 4);
  g.fillStyle = '#ffd54f'; g.fillText('МИССИЯ ВЫПОЛНЕНА', 0, 0);
  g.restore();
  g.globalAlpha = 1; g.textAlign = 'left';
  const rows = c.rows || [];
  for (let i = 0; i < rows.length; i++) {
    const qq = easeOut((lt - 0.6 - i * 0.28) / 0.3);
    if (qq <= 0) continue;
    const y = 290 + i * 52;
    g.globalAlpha = qq;
    g.fillStyle = 'rgba(10,12,18,0.72)'; pill(g, W / 2 - 300 + 40 * (1 - qq), y - 34, 600, 44, 8); g.fill();
    g.font = '22px Roboto'; g.fillStyle = '#cfd8dc'; g.fillText(rows[i][0], W / 2 - 280 + 40 * (1 - qq), y - 4);
    g.font = 'bold 24px Roboto'; g.fillStyle = rows[i][2] || '#ffffff'; g.textAlign = 'right'; g.fillText(rows[i][1], W / 2 + 280 + 40 * (1 - qq), y - 4); g.textAlign = 'left';
  }
  g.globalAlpha = 1;
};
CARDS.endscreen = (g, lt, dur, c) => {
  vignette(g, 0.6);
  g.fillStyle = 'rgba(5,7,12,0.35)'; g.fillRect(0, 0, W, H);
  const q = easeOut(lt / 0.5);
  g.globalAlpha = q; g.textAlign = 'center';
  g.font = '50px Russo'; g.fillStyle = '#ffffff'; g.fillText(c.title || 'СПАСИБО ЗА ПРОСМОТР!', W / 2, 96);
  g.font = '20px Roboto'; g.fillStyle = '#b0bec5'; g.fillText(c.sub || '', W / 2, 132);
  // YouTube end screen zones: two videos + subscribe
  const boxes = [{ x: 96, y: 210, w: 448, h: 252, label: c.left || 'СЛЕДУЮЩИЙ ЭПИЗОД', img: c.leftImg }, { x: W - 96 - 448, y: 210, w: 448, h: 252, label: c.right || 'ВСЕ ЭПИЗОДЫ', img: c.rightImg }];
  boxes.forEach((b, i) => {
    const qq = easeOut((lt - 0.2 - i * 0.15) / 0.5); g.globalAlpha = qq;
    const off = (1 - qq) * 30 * (i ? 1 : -1);
    if (b.img && fs.existsSync(b.img)) g.drawImage(img(b.img), b.x + off, b.y, b.w, b.h);
    else { g.fillStyle = 'rgba(255,255,255,0.08)'; g.fillRect(b.x + off, b.y, b.w, b.h); }
    g.strokeStyle = '#ffffff'; g.lineWidth = 3; g.strokeRect(b.x + off, b.y, b.w, b.h);
    g.font = '22px Oswald'; g.fillStyle = '#ffd54f'; spaced(g, b.label, b.x + off + b.w / 2, b.y + b.h + 40, 4, 'center');
  });
  const qs = easeBack((lt - 0.6) / 0.5); g.globalAlpha = clamp(qs, 0, 1);
  g.save(); g.translate(W / 2, 336); g.scale(clamp(qs, 0, 1.2), clamp(qs, 0, 1.2));
  g.fillStyle = '#e53935'; g.beginPath(); g.arc(0, 0, 70, 0, Math.PI * 2); g.fill();
  g.strokeStyle = '#ffffff'; g.lineWidth = 4; g.stroke();
  g.fillStyle = '#ffffff'; g.font = '17px Oswald'; spaced(g, 'ПОДПИСАТЬСЯ', 0, 6, 1, 'center');
  g.restore();
  g.globalAlpha = q; g.font = '19px Roboto'; g.fillStyle = '#ffffff';
  g.fillText(c.foot || 'Играть бесплатно в браузере: interiorpurpler.github.io/Downtown-Dirty-Money', W / 2, H - 52);
  g.textAlign = 'left'; g.globalAlpha = 1;
};
CARDS.credits = (g, lt, dur, c) => {
  g.fillStyle = 'rgba(4,6,10,0.55)'; g.fillRect(0, 0, W, H); vignette(g, 0.8);
  const lines = c.lines; const speed = c.speed || 60;
  let y = H + 40 - lt * speed;
  g.textAlign = 'center';
  for (const L of lines) {
    if (L === '') { y += 26; continue; }
    if (L.startsWith('#')) { g.font = '40px Russo'; g.fillStyle = '#ffffff'; if (y > -60 && y < H + 60) g.fillText(L.slice(1), W / 2, y); y += 56; continue; }
    if (L.startsWith('*')) { g.font = '20px Oswald'; g.fillStyle = '#ffd54f'; if (y > -60 && y < H + 60) spaced(g, L.slice(1), W / 2, y, 4, 'center'); y += 34; continue; }
    g.font = '22px Roboto'; g.fillStyle = '#e0e0e0'; if (y > -60 && y < H + 60) g.fillText(L, W / 2, y); y += 32;
  }
  g.textAlign = 'left';
  if (c.logoAt !== undefined && lt > c.logoAt) { titleLogo(g, W / 2, H / 2 - 20, lt - c.logoAt, 0.8); }
};
CARDS.teaser = (g, lt, dur, c) => {
  const q = clamp(lt / 0.2, 0, 1);
  g.globalAlpha = q; g.fillStyle = '#ffd54f'; g.font = '24px Oswald';
  g.fillStyle = 'rgba(0,0,0,0.65)'; pill(g, 40, 40, 300, 44, 6); g.fill();
  g.fillStyle = '#ffd54f'; spaced(g, c.text || 'В ЭТОЙ СЕРИИ', 60, 71, 4);
  g.globalAlpha = 1;
};

// ---------- overlays (global timeline) ----------
function drawOverlays(g, t) {
  for (const o of P.overlays || []) {
    if (t < o.t0 || t > o.t1) continue;
    const lt = t - o.t0, rem = o.t1 - t, k = Math.min(easeOut(lt / 0.35), easeOut(rem / 0.3));
    if (o.type === 'lower') {
      const col = o.col || '#ffd54f';
      const x = 40 - 380 * (1 - k), y = H - (o.y || 150);
      g.font = 'bold 26px Roboto'; const w1 = g.measureText(o.text).width;
      g.font = '18px Roboto'; const w2 = o.sub ? g.measureText(o.sub).width : 0;
      const w = Math.max(w1, w2) + 48;
      g.globalAlpha = clamp(k * 1.2, 0, 1);
      g.fillStyle = 'rgba(8,10,16,0.82)'; g.fillRect(x, y, w, o.sub ? 74 : 46);
      g.fillStyle = col; g.fillRect(x, y, 6, o.sub ? 74 : 46);
      g.fillStyle = '#ffffff'; g.font = 'bold 26px Roboto'; g.fillText(o.text, x + 24, y + 33);
      if (o.sub) { g.fillStyle = '#b0bec5'; g.font = '18px Roboto'; g.fillText(o.sub, x + 24, y + 60); }
      g.globalAlpha = 1;
    } else if (o.type === 'caption') {
      const sc = lerp(1.6, 1, easeBack(clamp(lt / 0.3, 0, 1)));
      g.save(); g.translate(W / 2, o.y || 560); g.rotate(o.rot || -0.03); g.scale(sc, sc);
      g.globalAlpha = clamp(Math.min(lt / 0.12, rem / 0.25), 0, 1);
      g.font = `${o.size || 46}px Russo`; g.textAlign = 'center'; g.lineJoin = 'round';
      g.strokeStyle = '#000000'; g.lineWidth = 9; g.strokeText(o.text, 0, 0);
      g.fillStyle = o.col || '#ffffff'; g.fillText(o.text, 0, 0);
      g.restore(); g.globalAlpha = 1; g.textAlign = 'left';
    } else if (o.type === 'badge') {
      const x = W - 40, y = o.y || 110;
      g.globalAlpha = clamp(k * 1.3, 0, 1); g.font = '22px Oswald'; g.textAlign = 'right';
      const w = g.measureText(o.text).width + 30;
      g.fillStyle = o.bg || 'rgba(0,0,0,0.7)'; pill(g, x - w + 20 * (1 - k), y - 26, w, 36, 18); g.fill();
      g.fillStyle = o.col || '#ffffff'; g.fillText(o.text, x - 15 + 20 * (1 - k), y);
      g.textAlign = 'left'; g.globalAlpha = 1;
    } else if (o.type === 'title') {
      g.globalAlpha = clamp(k, 0, 1); g.textAlign = 'center';
      g.font = `${o.size || 54}px Russo`; g.lineJoin = 'round'; g.strokeStyle = 'rgba(0,0,0,0.8)'; g.lineWidth = 10;
      g.strokeText(o.text, W / 2, o.y || H / 2); g.fillStyle = o.col || '#ffffff'; g.fillText(o.text, W / 2, o.y || H / 2);
      if (o.sub) { g.font = '22px Oswald'; g.fillStyle = '#ffd54f'; spaced(g, o.sub, W / 2, (o.y || H / 2) + 44, 5, 'center'); }
      g.textAlign = 'left'; g.globalAlpha = 1;
    } else if (o.type === 'progress') {
      // thin episode progress bar with chapter ticks
      const p = clamp((t - o.t0) / (o.t1 - o.t0), 0, 1);
      g.fillStyle = 'rgba(255,255,255,0.18)'; g.fillRect(0, H - 4, W, 4);
      g.fillStyle = o.col || '#ffd54f'; g.fillRect(0, H - 4, W * p, 4);
    }
  }
}

// ---------- transitions ----------
function composite(A, B, tr, p) {
  og.setTransform(1, 0, 0, 1, 0, 0); og.globalAlpha = 1; og.globalCompositeOperation = 'source-over'; og.filter = 'none';
  const e = ease(p);
  switch (tr.type) {
    case 'fade': og.drawImage(A, 0, 0); og.globalAlpha = p; og.drawImage(B, 0, 0); break;
    case 'black': case 'white': {
      og.drawImage(p < 0.5 ? A : B, 0, 0);
      og.globalAlpha = 1 - Math.abs(p - 0.5) * 2; og.fillStyle = tr.type === 'black' ? '#000' : '#fff'; og.fillRect(0, 0, W, H); break;
    }
    case 'flash': {
      og.drawImage(p < 0.35 ? A : B, 0, 0);
      og.globalAlpha = clamp(1 - Math.abs(p - 0.35) * 2.2, 0, 1); og.fillStyle = '#fff'; og.fillRect(0, 0, W, H); break;
    }
    case 'wipe': {
      og.drawImage(A, 0, 0);
      const x = lerp(-300, W + 300, e), sk = 220;
      og.save(); og.beginPath(); og.moveTo(-10, -10); og.lineTo(x + sk, -10); og.lineTo(x - sk, H + 10); og.lineTo(-10, H + 10); og.closePath(); og.clip(); og.drawImage(B, 0, 0); og.restore();
      og.fillStyle = tr.col || '#ffd54f'; og.beginPath(); og.moveTo(x + sk, -10); og.lineTo(x + sk + 26, -10); og.lineTo(x - sk + 26, H + 10); og.lineTo(x - sk, H + 10); og.closePath(); og.fill();
      break;
    }
    case 'slide': {
      og.drawImage(A, -W * e, 0); og.drawImage(B, W - W * e, 0);
      og.globalAlpha = Math.sin(Math.PI * p) * 0.5; og.drawImage(B, W - W * e - 40, 0); og.drawImage(A, -W * e + 40, 0); break;
    }
    case 'zoom': {
      if (p < 0.5) { const z = 1 + e * 1.6; og.drawImage(A, W / 2 - W * z / 2, H / 2 - H * z / 2, W * z, H * z); }
      else { const z = 1 + (1 - e) * 1.6; og.drawImage(B, W / 2 - W * z / 2, H / 2 - H * z / 2, W * z, H * z); }
      og.globalAlpha = Math.sin(Math.PI * p) * 0.85; og.fillStyle = '#fff'; og.fillRect(0, 0, W, H); break;
    }
    case 'glitch': {
      const S = p < 0.5 ? A : B; og.drawImage(S, 0, 0);
      const amt = Math.sin(Math.PI * p);
      for (let i = 0; i < 14; i++) {
        const y = Math.floor(Math.random() * H), h = 8 + Math.random() * 50, dx = (Math.random() - 0.5) * 160 * amt;
        og.drawImage(Math.random() < 0.5 ? A : B, 0, y, W, h, dx, y, W, h);
      }
      og.globalCompositeOperation = 'screen'; og.globalAlpha = 0.35 * amt;
      og.drawImage(S, 8 * amt, 0); og.globalCompositeOperation = 'source-over';
      break;
    }
    default: og.drawImage(B, 0, 0);
  }
  og.globalAlpha = 1; og.globalCompositeOperation = 'source-over';
}

// ---------- audio ----------
function readWav(p) {
  const b = fs.readFileSync(p); const n = (b.length - 44) / 4; const L = new Float32Array(n), R = new Float32Array(n);
  for (let i = 0; i < n; i++) { L[i] = b.readInt16LE(44 + i * 4) / 32768; R[i] = b.readInt16LE(46 + i * 4) / 32768; }
  return { L, R, n };
}
const WAVS = {};
function buildGameTrack() {
  const N = Math.ceil(TOTAL * SR) + SR, L = new Float32Array(N), R = new Float32Array(N);
  for (let i = 0; i < items.length; i++) {
    const it = items[i]; if (!it.src || it.game === 0) continue;
    const wv = WAVS[it.src.ch] || (WAVS[it.src.ch] = readWav(`${REC}/ch${it.src.ch}/game.wav`));
    const nxt = items[i + 1];
    const tin = i > 0 && it.tin && it.tin.type !== 'cut' ? it.tin.dur : 0;
    const tout = nxt && nxt.tin && nxt.tin.type !== 'cut' ? nxt.tin.dur : 0;
    const s0 = Math.floor(it.start * SR), s1 = Math.min(N, Math.floor(it.end * SR));
    const g0 = it.game === undefined ? 1 : it.game;
    let lpL = 0, lpR = 0;
    for (let s = s0; s < s1; s++) {
      const lt = s / SR - it.start;
      const vt = vtOf(it, lt), rate = rateOf(it, lt);
      const x = vt * SR, k = Math.floor(x), f = x - k;
      if (k < 0 || k + 1 >= wv.n) continue;
      let a = wv.L[k] * (1 - f) + wv.L[k + 1] * f, b = wv.R[k] * (1 - f) + wv.R[k + 1] * f;
      let gn = g0;
      if (tin > 0 && lt < tin) gn *= lt / tin;
      if (tout > 0 && it.end - s / SR < tout) gn *= (it.end - s / SR) / tout;
      if (rate > 1.5) { gn *= 0.35; const al = 0.18; lpL += (a - lpL) * al; lpR += (b - lpR) * al; a = lpL; b = lpR; }
      else if (rate < 0.75) gn *= 1.25;
      L[s] += a * gn; R[s] += b * gn;
    }
  }
  return { L, R, N };
}
async function renderAudio(path) {
  const N = Math.ceil(TOTAL * SR) + 1;
  const ctx = new WA.OfflineAudioContext(2, N, SR);
  const master = ctx.createGain(); master.gain.value = 0.9;
  const comp = ctx.createDynamicsCompressor(); comp.threshold.value = -14; comp.ratio.value = 4; comp.attack.value = 0.004; comp.release.value = 0.2;
  master.connect(comp); comp.connect(ctx.destination);
  // game audio
  const gt = buildGameTrack();
  const gb = ctx.createBuffer(2, N, SR); gb.copyToChannel(gt.L.subarray(0, N), 0); gb.copyToChannel(gt.R.subarray(0, N), 1);
  const gs = ctx.createBufferSource(); gs.buffer = gb; const gg = ctx.createGain(); gg.gain.value = P.gameGain || 1.0; gs.connect(gg); gg.connect(master); gs.start(0);
  // music with ducking per item
  if (P.music) {
    const mg = ctx.createGain(); mg.gain.setValueAtTime(0.0001, 0); mg.connect(master);
    for (const it of items) { const v = it.music === undefined ? (P.music.level || 0.25) : it.music; mg.gain.setTargetAtTime(Math.max(0.0001, v), Math.max(0, it.start), 0.35); }
    mg.gain.setTargetAtTime(0.0001, Math.max(0, TOTAL - 1.6), 0.45);
    M.scheduleMusic(ctx, mg, P.music.start || 0, P.music.sections, P.music.bpm || 92, P.music.seed || 7);
  }
  // sfx
  const sfx = ctx.createGain(); sfx.gain.value = P.sfxGain || 0.8; sfx.connect(master);
  for (const it of items) {
    if (it.idx > 0 && it.tin && it.tin.type !== 'cut' && it.tin.whoosh !== false) M.whoosh(ctx, sfx, Math.max(0, it.start - 0.15), it.tin.dur + 0.35, it.tin.type === 'fade' ? 0.35 : 0.8);
    if (it.sfx) for (const s of it.sfx) {
      const t = it.start + (s.t || 0);
      if (s.type === 'impact') M.impact(ctx, sfx, t, s.v);
      if (s.type === 'riser') M.riser(ctx, sfx, t, s.dur || 1.5, s.v);
      if (s.type === 'cash') M.cash(ctx, sfx, t, s.v);
      if (s.type === 'tick') M.tick(ctx, sfx, t, s.v);
      if (s.type === 'tape') M.tapeStop(ctx, sfx, t, s.v);
      if (s.type === 'whoosh') M.whoosh(ctx, sfx, t, s.dur || 0.6, s.v);
    }
  }
  const buf = await ctx.startRendering();
  const L = buf.getChannelData(0), R = buf.getChannelData(1), n = buf.length;
  // loudness guard: scale so the 99.95th percentile sits at 0.7, then soft-clip the rest (no hard clipping)
  {
    const step = 7, sm = []; for (let i = 0; i < n; i += step) sm.push(Math.max(Math.abs(L[i]), Math.abs(R[i])));
    sm.sort((a, b) => a - b); const p = sm[Math.floor(sm.length * 0.9995)] || 1;
    const gk = Math.min(1.6, 0.7 / Math.max(p, 1e-4)); console.log('audio p99.95', p.toFixed(3), 'gain', gk.toFixed(3));
    const sc = x => { x *= gk; const a = Math.abs(x); return a < 0.7 ? x : Math.sign(x) * (0.7 + 0.28 * Math.tanh((a - 0.7) / 0.28)); };
    for (let i = 0; i < n; i++) { L[i] = sc(L[i]); R[i] = sc(R[i]); }
  }
  // fade edges
  for (let i = 0; i < Math.min(n, 2205); i++) { const k = i / 2205; L[i] *= k; R[i] *= k; L[n - 1 - i] *= k; R[n - 1 - i] *= k; }
  const wav = Buffer.alloc(44 + n * 4);
  wav.write('RIFF', 0); wav.writeUInt32LE(36 + n * 4, 4); wav.write('WAVEfmt ', 8); wav.writeUInt32LE(16, 16); wav.writeUInt16LE(1, 20); wav.writeUInt16LE(2, 22);
  wav.writeUInt32LE(SR, 24); wav.writeUInt32LE(SR * 4, 28); wav.writeUInt16LE(4, 32); wav.writeUInt16LE(16, 34); wav.write('data', 36); wav.writeUInt32LE(n * 4, 40);
  for (let i = 0; i < n; i++) { wav.writeInt16LE(Math.round(clamp(L[i], -1, 1) * 32767), 44 + i * 4); wav.writeInt16LE(Math.round(clamp(R[i], -1, 1) * 32767), 46 + i * 4); }
  fs.writeFileSync(path, wav);
}

// ---------- main ----------
async function main() {
  const tmpV = P.out.replace(/\.mp4$/, '') + '.video.mp4', tmpA = P.out.replace(/\.mp4$/, '') + '.audio.wav';
  const t0 = Date.now();
  if (!process.env.NOVIDEO && !process.env.AUDIOONLY) {
    const enc = P.enc || {};
    const ff = spawn('ffmpeg', ['-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', W + 'x' + H, '-r', String(FPS), '-i', '-',
      '-c:v', 'libx264', '-preset', enc.preset || 'slow', '-tune', 'animation', '-crf', String(enc.crf || 24), '-maxrate', enc.maxrate || '2000k', '-bufsize', enc.bufsize || '4000k',
      '-g', '60', '-pix_fmt', 'yuv420p', '-profile:v', 'high', tmpV], { stdio: ['pipe', 'inherit', 'inherit'] });
    const write = b => new Promise(r => { if (ff.stdin.write(b)) r(); else ff.stdin.once('drain', r); });
    const only = process.env.FRAMES ? process.env.FRAMES.split(',').map(Number) : null;
    for (let n = 0; n < NF; n++) {
      const t = n / FPS;
      if (only && !only.includes(n)) continue;
      if (process.env.FROM && n < +process.env.FROM) continue;
      const act = items.filter(it => t >= it.start && t < it.end);
      if (!act.length) act.push(items[items.length - 1]);
      for (const [idx, d] of decs) if (t >= items[idx].end + 0.05) { d.close(); decs.delete(idx); }
      if (act.length === 1) {
        await renderItem(act[0], t, layers[0]);
        og.setTransform(1, 0, 0, 1, 0, 0); og.globalAlpha = 1; og.drawImage(layers[0], 0, 0);
      } else {
        const A = act[act.length - 2], B = act[act.length - 1];
        await renderItem(A, t, layers[0]); await renderItem(B, t, layers[1]);
        composite(layers[0], layers[1], B.tin, clamp((t - B.start) / B.tin.dur, 0, 1));
      }
      if (!process.env.SKIPOV) drawOverlays(og, t);
      if (P.fadeIn && t < P.fadeIn) { og.fillStyle = `rgba(0,0,0,${1 - t / P.fadeIn})`; og.fillRect(0, 0, W, H); }
      if (P.fadeOut && t > TOTAL - P.fadeOut) { og.fillStyle = `rgba(0,0,0,${clamp((t - (TOTAL - P.fadeOut)) / P.fadeOut, 0, 1)})`; og.fillRect(0, 0, W, H); }
      if (only) { fs.writeFileSync(`${P.out}.f${n}.png`, out.toBuffer('image/png')); continue; }
      if (!process.env.NOWRITE) await write(Buffer.from(og.getImageData(0, 0, W, H).data.buffer));
      if (n % (+process.env.GCN || 10) === 0) { if (global.gc) global.gc(); await new Promise(r => setImmediate(r)); }  // let napi finalizers free pixel buffers
      if (n % (+process.env.LOGN || 100) === 0) console.log(`frame ${n}/${NF}  ${((Date.now() - t0) / 1000).toFixed(0)}s  rss ${(process.memoryUsage().rss / 1e6).toFixed(0)}MB ext ${(process.memoryUsage().external / 1e6).toFixed(0)}MB decs ${decs.size} buf ${[...decs.values()].map(d => (d.len / 1e6).toFixed(0) + "MB/" + d.chunks.length).join(",")}`);
    }
    for (const d of decs.values()) d.close();
    ff.stdin.end(); await new Promise(r => ff.on('close', r));
    if (only) return;
  }
  console.log('audio...');
  await renderAudio(tmpA);
  if (process.env.AUDIOONLY) {  // re-mix audio only and swap it into the already rendered video
    const tmpO = P.out.replace(/\.mp4$/, '') + '.remux.mp4';
    await new Promise(r => { const m = spawn('ffmpeg', ['-y', '-loglevel', 'error', '-i', P.out, '-i', tmpA, '-map', '0:v', '-map', '1:a', '-c:v', 'copy', '-af', 'alimiter=limit=0.89:attack=3:release=60:level=false', '-c:a', 'aac', '-b:a', P.abr || '112k', '-ar', '44100', '-shortest', '-movflags', '+faststart', tmpO], { stdio: 'inherit' }); m.on('close', r); });
    fs.renameSync(tmpO, P.out); fs.unlinkSync(tmpA); console.log('DONE audio', P.out); return;
  }
  await new Promise(r => {
    const m = spawn('ffmpeg', ['-y', '-loglevel', 'error', '-i', tmpV, '-i', tmpA, '-map', '0:v', '-map', '1:a', '-c:v', 'copy', '-af', 'alimiter=limit=0.89:attack=3:release=60:level=false', '-c:a', 'aac', '-b:a', P.abr || '112k', '-ar', '44100', '-shortest', '-movflags', '+faststart', P.out], { stdio: 'inherit' });
    m.on('close', r);
  });
  if (!process.env.KEEP) { fs.unlinkSync(tmpV); fs.unlinkSync(tmpA); }
  console.log('DONE', P.out, ((Date.now() - t0) / 1000).toFixed(0) + 's', (fs.statSync(P.out).size / 1e6).toFixed(1) + 'MB');
}
main().then(() => process.exit(0)).catch(e => { console.error(e); process.exit(1); });
