// Builds edit decision lists (episodes + montage) from the recorder logs, plus metadata for YouTube templates.
const fs = require('fs');
const REC = '/tmp/rec', PROJ = REC + '/proj', VOUT = process.env.VOUT || '/home/user/Downtown-Dirty-Money/video';
fs.mkdirSync(PROJ, { recursive: true });
const CHS = [0, 1, 2, 3, 4, 5].filter(c => fs.existsSync(`${REC}/ch${c}/log.json`) && fs.existsSync(`${REC}/ch${c}/game.wav`));
const STORY = [
  { title: 'Первая тачка', giver: 'Винни', role: 'автосервис «Винни Моторс»', col: '#ffa726', letter: 'В', reward: 1200, rep: 120, info: '17:20 • ясно' },
  { title: 'Горячая посылка', giver: 'Винни', role: 'автосервис «Винни Моторс»', col: '#ffa726', letter: 'В', reward: 1800, rep: 150, info: '19:10 • ясно' },
  { title: 'Ночной заезд', giver: 'Рико', role: 'король уличных гонок', col: '#4fc3f7', letter: 'Р', reward: 2500, rep: 200, info: '23:20 • ночь' },
  { title: 'Черепа на нашей улице', giver: 'Мама Роза', role: 'глава банды «Розы»', col: '#f06292', letter: 'М', reward: 3000, rep: 260, info: '14:30 • ясно' },
  { title: 'Ответ Драконам', giver: 'Мама Роза', role: 'глава банды «Розы»', col: '#f06292', letter: 'М', reward: 4500, rep: 320, info: '19:35 • дождь' },
  { title: 'Грязные деньги', giver: 'Винни', role: 'автосервис «Винни Моторс»', col: '#ffa726', letter: 'В', reward: 25000, rep: 600, info: '18:40 • гроза' },
];
const PHASE_RU = {
  walk_contact: 'Встреча с заказчиком', getcar: 'Нужны колёса', drive_target: 'Едем за красным спорткаром', steal: 'Угон', drive_garage: 'Гоним в гараж Винни',
  drive_pick: 'Забираем посылку', drive_drop: 'Доставка и засада «Драконов»', drive_start: 'На старт', race: 'Гонка', drive_turf: 'Едем на чужую территорию',
  fight: 'Перестрелка', drive_bank: 'Едем к банку', enter_bank: 'Ограбление', vault: 'Вскрываем хранилище', escape: 'Погоня до гаража',
};
const CARS = ['sedan', 'sport', 'van', 'taxi', 'police'];
const L = {};
for (const ch of CHS) {
  const lg = JSON.parse(fs.readFileSync(`${REC}/ch${ch}/log.json`, 'utf8'));
  for (const e of lg.events) if (CARS.includes(e.type)) { e.car = e.type; e.type = 'entered'; }
  L[ch] = lg;
}
const BPM = 92, BAR = 60 / BPM * 4;

// ---------- analysis ----------
function hiRateWindows(lg) {
  const v = lg.vt, out = []; let a = null;
  for (let k = 1; k < v.length; k++) {
    const hr = v[k] - v[k - 1] < 0.02;
    if (hr && a === null) a = v[k - 1];
    if (!hr && a !== null) { out.push([a, v[k - 1]]); a = null; }
  }
  if (a !== null) out.push([a, v[v.length - 1]]);
  return out;
}
function frameOf(lg, vt) { const v = lg.vt; let lo = 0, hi = v.length - 1; while (hi - lo > 1) { const m = (lo + hi) >> 1; if (v[m] <= vt) lo = m; else hi = m; } return lo; }
function phases(lg) { return lg.events.filter(e => e.type === 'phase').map(e => ({ vt: e.vt, name: e.name })); }
function phaseAt(lg, vt) { let n = null; for (const p of phases(lg)) if (p.vt <= vt) n = p.name; return n; }
function interesting(lg) {
  return lg.events.filter(e => ['wanted', 'entered', 'cp', 'mstart', 'pass', 'slowmo', 'dialog', 'garage', 'fail'].includes(e.type) || (e.type === 'boom' && e.d < 450)).map(e => e.vt);
}
// segments of sim time: N normal, F fast, S slow-motion window
function segments(lg, opt) {
  const v = lg.vt, end = v[v.length - 1];
  const hr = hiRateWindows(lg), ints = interesting(lg);
  const guard = opt.guard || 1.6, minFast = opt.minFast || 5;
  const isFastCand = k => {
    const st = lg.st[k], t = v[k];
    if (st !== 'D' && !(st === 'F' && opt.fastFoot)) return false;
    if (hr.some(w => t >= w[0] - 0.3 && t <= w[1] + 0.3)) return false;
    const ph = phaseAt(lg, t);
    if (['fight', 'vault', 'enter_bank', 'steal'].includes(ph) && !opt.fastAll) return false;
    if (ints.some(x => Math.abs(x - t) < guard)) return false;
    return true;
  };
  const marks = [];
  for (let k = 0; k < v.length; k++) marks.push(isFastCand(k));
  const segs = []; let k = 0;
  const push = (a, b, kind) => { if (b - a < 0.02) return; const last = segs[segs.length - 1]; if (last && last.kind === kind) last.b = b; else segs.push({ a, b, kind }); };
  // build F runs
  const runs = [];
  while (k < v.length) {
    if (!marks[k]) { k++; continue; }
    let j = k; while (j < v.length && marks[j]) j++;
    if (v[j - 1] - v[k] >= minFast) runs.push([v[k] + 0.2, v[j - 1] - 0.2]);
    k = j;
  }
  // assemble
  let t = 0;
  const evs = [...hr.map(w => ({ a: w[0], b: w[1], kind: 'S' })), ...runs.map(r => ({ a: r[0], b: r[1], kind: 'F' }))].sort((x, y) => x.a - y.a);
  for (const e of evs) { if (e.a > t) push(t, e.a, 'N'); push(Math.max(t, e.a), e.b, e.kind); t = e.b; }
  if (t < end) push(t, end, 'N');
  return segs;
}
// sim segments -> edit items (speed ramps, slow motion)
function segItems(ch, segs, opt) {
  const fast = opt.fast || 2.5, slow = opt.slow || 0.35, out = [];
  for (const s of segs) {
    if (s.kind === 'N') out.push({ src: { ch, vt0: s.a, vt1: s.b, r0: 1 }, kind: 'N' });
    else if (s.kind === 'F') {
      const len = s.b - s.a, ru = Math.min(0.9, len * 0.2);
      out.push({ src: { ch, vt0: s.a, vt1: s.a + ru, r0: 1, r1: fast }, kind: 'R' });
      out.push({ src: { ch, vt0: s.a + ru, vt1: s.b - ru, r0: fast }, kind: 'F', rate: fast });
      out.push({ src: { ch, vt0: s.b - ru, vt1: s.b, r0: fast, r1: 1 }, kind: 'R' });
    } else {
      const len = s.b - s.a, hold = Math.min(0.9, len * 0.4);
      out.push({ src: { ch, vt0: s.a, vt1: s.a + hold, r0: slow }, kind: 'S', fx: { slowmo: { a: 1, b: 0 } } });
      out.push({ src: { ch, vt0: s.a + hold, vt1: s.b, r0: slow, r1: 1 }, kind: 'S2', fx: { slowmo: { a: 0, b: 1 } } });
    }
  }
  return out;
}
function timeline(items) {
  let t = 0;
  for (let i = 0; i < items.length; i++) {
    const it = items[i];
    if (it.src && it.dur === undefined) { const s = it.src; const r1 = s.r1 === undefined ? s.r0 : s.r1; it._dur = 2 * (s.vt1 - s.vt0) / (s.r0 + r1); } else it._dur = it.dur;
    const td = i > 0 && it.tin && it.tin.type !== 'cut' ? it.tin.dur : 0;
    it._start = Math.max(0, t - td); it._end = it._start + it._dur; t = it._end;
  }
  return t;
}
// output time of a sim time inside a list of items for a chapter
function outTime(items, ch, vt) {
  for (const it of items) {
    if (!it.src || it.src.ch !== ch || it.noMap) continue;
    const s = it.src; if (vt < s.vt0 || vt > s.vt1) continue;
    const r1 = s.r1 === undefined ? s.r0 : s.r1;
    if (s.r0 === r1) return it._start + (vt - s.vt0) / s.r0;
    // solve vt0 + r0 t + (r1-r0) t^2/(2 dur) = vt
    const a = (r1 - s.r0) / (2 * it._dur), b = s.r0, c = s.vt0 - vt;
    return it._start + (-b + Math.sqrt(b * b - 4 * a * c)) / (2 * a);
  }
  return null;
}
function highlights(ch) {
  const lg = L[ch], H = [];
  for (const w of hiRateWindows(lg)) H.push({ vt: w[0], kind: 'slow', score: 10, w });
  for (const e of lg.events) {
    if (e.type === 'entered' && e.jack) H.push({ vt: e.vt - 1.0, kind: 'jack', score: 6 });
    if (e.type === 'pass') H.push({ vt: e.vt - 1.2, kind: 'pass', score: 7 });
    if (e.type === 'wanted' && e.w >= 3) H.push({ vt: e.vt - 0.5, kind: 'cops', score: 4 });
    if (e.type === 'cp') H.push({ vt: e.vt - 0.8, kind: 'cp', score: 3 });
  }
  return H.sort((a, b) => b.score - a.score);
}
function pickSpread(H, n, minGap) {
  const out = [];
  for (const h of H) { if (out.length >= n) break; if (out.every(o => Math.abs(o.vt - h.vt) > minGap)) out.push(h); }
  return out.sort((a, b) => a.vt - b.vt);
}
function musicSections(total, kind) {
  const bars = Math.ceil(total / BAR) + 2, S = [];
  const full = { kick: 1, snare: 0.9, hat: 0.8, bass: 1, pad: 0.7 };
  if (kind === 'montage') {
    S.push({ bars: 2, prog: 'dark', pad: 1, arp: 0.6 });
    S.push({ bars: 2, prog: 'dark', pad: 0.9, arp: 0.6, hat: 0.6, fill: 1, snare: 0.8 });
    let n = 4, i = 0;
    while (n < bars - 4) { const p = ['main', 'dark', 'main', 'lift'][i % 4]; S.push(Object.assign({ bars: 4, prog: p, fill: 1, arp: i % 2 ? 0.45 : 0, lead: i % 4 === 2 ? 0.9 : i % 4 === 3 ? 0.7 : 0 }, full)); n += 4; i++; }
    S.push({ bars: 4, prog: 'main', pad: 1, arp: 0.5, lead: 0.5 });
  } else {
    S.push(Object.assign({ bars: 2, prog: 'dark', fill: 1, arp: 0.5 }, full));
    S.push({ bars: 2, prog: 'main', pad: 1, arp: 0.6 });
    let n = 4, i = 0;
    while (n < bars - 4) { const p = ['main', 'dark', 'main', 'lift'][i % 4]; S.push(Object.assign({ bars: 4, prog: p, fill: i % 2, arp: i % 2 ? 0.35 : 0, lead: i % 4 === 3 ? 0.6 : 0 }, full, { pad: 0.6 })); n += 4; i++; }
    S.push({ bars: 4, prog: 'lift', pad: 1, arp: 0.5, lead: 0.6, kick: 1, bass: 1, hat: 0.6 });
  }
  return S;
}
const fmtT = s => { s = Math.max(0, Math.floor(s)); return Math.floor(s / 60) + ':' + String(s % 60).padStart(2, '0'); };
const money = v => '$' + String(v).replace(/\B(?=(\d{3})+(?!\d))/g, ' ');

// ---------- episode ----------
function episode(ch) {
  const lg = L[ch], S = STORY[ch], n = ch + 1, end = lg.vt[lg.vt.length - 1];
  const items = [], overlays = [];
  // 1) teaser: three quick highlights
  const hs = pickSpread(highlights(ch), 3, 4);
  hs.forEach((h, i) => {
    const slow = h.kind === 'slow';
    const vt0 = slow ? h.vt : Math.max(0, h.vt), r = slow ? 0.45 : 1;
    items.push({ src: { ch, vt0, vt1: vt0 + 1.5 * r, r0: r }, tin: i ? { type: 'glitch', dur: 0.25 } : undefined, fx: { zoom: [1.06, 1.18], vig: 0.5 }, card: { type: 'teaser', text: 'В ЭТОЙ СЕРИИ' }, music: 0.55, game: 0.7, noMap: true, label: i === 0 ? 'Тизер' : null });
  });
  // 2) intro title over blurred city
  items.push({ src: { ch, vt0: 0.2, vt1: 0.2 + 4.6 * 0.6, r0: 0.6 }, tin: { type: 'flash', dur: 0.35 }, fx: { blur: 30, dim: 0.42 }, card: { type: 'intro', sub: `ЭПИЗОД ${n} • ${S.title.toUpperCase()}`, sub2: 'Downtown: Dirty Money — прохождение сюжета' }, music: 0.6, game: 0.15, sfx: [{ type: 'impact', t: 0.15, v: 0.9 }], noMap: true, label: 'Интро' });
  // 3) chapter card
  items.push({ src: { ch, vt0: 3, vt1: 3 + 3.4 * 0.5, r0: 0.5 }, tin: { type: 'wipe', dur: 0.5, col: S.col }, fx: { blur: 24, dim: 0.5, tint: S.col, tintA: 0.3 }, card: { type: 'chapter', n, of: 6, title: S.title, giver: S.giver, role: S.role, col: S.col, letter: S.letter, reward: S.reward, info: S.info }, music: 0.5, game: 0.15, sfx: [{ type: 'impact', t: 0.25, v: 0.6 }], noMap: true, label: `Миссия ${n}: «${S.title}»` });
  // 4) gameplay
  const segs = segments(lg, { guard: 1.6, minFast: 5 });
  const g = segItems(ch, segs, { fast: 2.5, slow: 0.35 });
  g[0].tin = { type: 'zoom', dur: 0.5 };
  const firstGame = items.length;
  for (const it of g) { it.music = it.kind === 'F' || it.kind === 'R' ? 0.32 : it.kind.startsWith('S') ? 0.16 : 0.13; it.game = it.kind.startsWith('S') ? 1.15 : 1; items.push(it); }
  // dialogs: duck music more
  // 5) passed card
  const pass = lg.events.find(e => e.type === 'pass');
  const pay = pass && pass.pay ? pass.pay : ({ 0: 1050 }[ch] || S.reward);   // ch0: payout reduced by car condition (62%), read from the in-game banner
  const vtP = pass ? pass.vt : end - 4;
  const maxW = Math.max(...lg.w), booms = lg.events.filter(e => e.type === 'boom').length;
  const jacks = lg.events.filter(e => e.type === 'entered').length;
  const tStart = (lg.events.find(e => e.type === 'mstart') || { vt: 0 }).vt;
  const rows = [['Награда', '+' + money(pay), '#7CFC00'], ['Репутация', '+' + S.rep, '#ffd54f'], ['Время миссии', fmtT(vtP - tStart)], ['Максимальный розыск', maxW ? maxW + ' из 5' : 'чисто', maxW >= 3 ? '#ff8a80' : '#ffffff'], ['Взрывов / машин сменено', booms + ' / ' + jacks]];
  items.push({ src: { ch, vt0: Math.max(0, end - 2.4), vt1: end, r0: 0.5 }, tin: { type: 'flash', dur: 0.35 }, fx: { blur: 22, dim: 0.55 }, card: { type: 'passed', rows }, music: 0.6, game: 0.1, sfx: [{ type: 'impact', t: 0.05, v: 0.7 }, { type: 'cash', t: 0.4 }, ...rows.map((r, i) => ({ type: 'tick', t: 0.6 + i * 0.28 }))], noMap: true, label: 'Итоги миссии' });
  // 6) end screen
  const nx = (ch + 1) % 6, lgn = L[nx] || L[ch];
  const dseg = segments(lgn, { guard: 1, minFast: 3 }).find(s => s.kind === 'F') || { a: 5 };
  items.push({ src: { ch: L[nx] ? nx : ch, vt0: dseg.a, vt1: dseg.a + 12 * 0.5, r0: 0.5 }, tin: { type: 'fade', dur: 0.6 }, fx: { blur: 30, dim: 0.45 }, card: { type: 'endscreen', title: ch === 5 ? 'КОНЕЦ ИСТОРИИ!' : 'СПАСИБО ЗА ПРОСМОТР!', sub: ch === 5 ? 'Город теперь твой. Полный фильм-нарезка — справа' : `Дальше: эпизод ${nx + 1} — «${STORY[nx].title}»`, left: ch === 5 ? 'ПЕРВЫЙ ЭПИЗОД' : 'СЛЕДУЮЩИЙ ЭПИЗОД', right: 'ФИЛЬМ ЦЕЛИКОМ', leftImg: `${VOUT}/thumbnails/ep${nx + 1}.jpg`, rightImg: `${VOUT}/thumbnails/montage.jpg` }, music: 0.62, game: 0, noMap: true, label: 'Конечная заставка' });
  const total = timeline(items);
  // ---- overlays ----
  const gs = items[firstGame]._start, ge = items[items.length - 3]._end;
  overlays.push({ type: 'progress', t0: gs, t1: ge, col: S.col });
  overlays.push({ type: 'lower', t0: gs + 1.0, t1: gs + 5.0, text: `ЭПИЗОД ${n}. ${S.title.toUpperCase()}`, sub: `Заказчик: ${S.giver} • ${S.info}`, col: S.col, y: 300 });
  const ms = lg.events.find(e => e.type === 'mstart');
  if (ms) { const t = outTime(items, ch, ms.vt); if (t) overlays.push({ type: 'lower', t0: t + 3.4, t1: t + 8, text: 'ЗАДАЧА', sub: ms.obj, col: S.col, y: 170 }); }
  for (const it of items) {
    if (it.kind === 'F') overlays.push({ type: 'badge', t0: it._start, t1: it._end, text: '▶▶  УСКОРЕНИЕ ×' + String(it.rate).replace('.', ','), col: '#ffd54f' });
    if (it.kind === 'S') overlays.push({ type: 'badge', t0: it._start, t1: it._end + 1.0, text: '●  ЗАМЕДЛЕНИЕ', col: '#ff8a80', y: 130 });
  }
  // fun captions
  let capN = 0; const BOOM = ['БА-БАХ!', 'ВОТ ЭТО ДА!', 'КРАСИВО ПОШЛО', 'ЖАРКО!'];
  for (const it of items) if (it.kind === 'S' && it._start > gs && capN < 3) { overlays.push({ type: 'caption', t0: it._start + 0.3, t1: it._start + 2.0, text: BOOM[(ch + capN) % BOOM.length], col: '#ffeb3b', size: 52 }); capN++; }
  const jk = lg.events.find(e => e.type === 'entered' && e.jack);
  if (jk) { const t = outTime(items, ch, jk.vt); if (t) overlays.push({ type: 'caption', t0: t - 0.6, t1: t + 1.4, text: 'ВЕЖЛИВО ОДОЛЖИЛ МАШИНУ', col: '#ffffff', size: 36, y: 600 }); }
  const w3 = lg.events.find(e => e.type === 'wanted' && e.w >= 3);
  if (w3) { const t = outTime(items, ch, w3.vt); if (t) overlays.push({ type: 'caption', t0: t, t1: t + 1.8, text: 'КАЖЕТСЯ, КОПЫ НЕДОВОЛЬНЫ', col: '#82b1ff', size: 36, y: 600 }); }
  // ---- chapters for YouTube ----
  const marks = [];
  for (const it of items) if (it.label) marks.push({ t: it._start, label: it.label });
  const dlg = lg.events.find(e => e.type === 'dialog');
  if (dlg) { const t = outTime(items, ch, Math.max(0, dlg.vt - 2)); if (t !== null) marks.push({ t, label: `Брифинг: ${S.giver}` }); }
  for (const p of phases(lg)) { if (p.name === 'walk_contact') continue; const t = outTime(items, ch, p.vt); if (t !== null && PHASE_RU[p.name]) marks.push({ t, label: PHASE_RU[p.name] }); }
  if (pass) { const t = outTime(items, ch, pass.vt); if (t !== null) marks.push({ t, label: 'Миссия выполнена!' }); }
  const PRI = l => /^Интро/.test(l) ? 100 : /Гонка|Перестрелка|Вскрываем|Погоня|Угон|Доставка|Ограбление/.test(l) ? 80 : /Миссия выполнена/.test(l) ? 75 : /Брифинг/.test(l) ? 70 : /Конечная/.test(l) ? 60 : /Итоги/.test(l) ? 50 : /^Миссия \d/.test(l) ? 30 : 40;
  const cand = marks.filter(m => m.label !== 'Тизер' && m.label !== 'Интро').concat([{ t: 0, label: 'Интро' }]);
  const acc = [];
  for (const m of cand.sort((a, b) => PRI(b.label) - PRI(a.label))) {
    // YouTube needs >= 10 s between chapters: allow nudging a marker up to 3.5 s later to fit
    const opts = [m.t, ...acc.map(a => a.t + 10)].filter(t => t >= m.t && t <= m.t + 3.5).sort((x, y) => x - y);
    const t = opts.find(t => acc.every(a => Math.abs(a.t - t) >= 10) && total - t >= 10);
    if (t !== undefined) acc.push({ t, label: m.label });
  }
  const chap = acc.sort((a, b) => a.t - b.t);
  if (process.env.DBG) console.error('ep', n, JSON.stringify(marks.map(m => [m.t && +m.t.toFixed(1), m.label])));
  const proj = {
    out: `${VOUT}/episodes/ep${n}.mp4`, rec: REC, items, overlays, gameGain: 2.2, sfxGain: 0.8,
    music: { bpm: BPM, seed: 11 + ch, start: 0, sections: musicSections(total, 'episode') },
    fadeIn: 0.3, fadeOut: 0.8, enc: { crf: 27, maxrate: '1200k', bufsize: '2400k', preset: 'slow' }, abr: '96k',
  };
  return { proj, meta: { n, ch, title: S.title, giver: S.giver, total, chapters: chap.map(c => ({ t: fmtT(c.t), label: c.label })), pay, rows, maxW, booms } };
}

// ---------- montage (full film / supercut) ----------
function montage() {
  const items = [], overlays = [];
  // cold open: best explosion from the finale
  const h5 = highlights(5).find(h => h.kind === 'slow') || highlights(5)[0];
  items.push({ src: { ch: 5, vt0: h5.vt, vt1: h5.vt + 1.2, r0: 0.3 }, fx: { slowmo: { a: 0, b: 0 }, zoom: [1.0, 1.15] }, music: 0.5, game: 1.0, label: 'Интро' });
  overlays.push({ type: 'title', t0: 0.6, t1: 3.8, text: 'ШЕСТЬ МИССИЙ. ОДИН ГОРОД.', sub: 'И ОЧЕНЬ ГРЯЗНЫЕ ДЕНЬГИ', size: 50, y: 330 });
  items.push({ src: { ch: 0, vt0: 0.3, vt1: 0.3 + 7.0 * 0.6, r0: 0.6 }, tin: { type: 'flash', dur: 0.35 }, fx: { blur: 30, dim: 0.42 }, card: { type: 'intro', sub: 'ФИЛЬМ: ПОЛНЫЙ СЮЖЕТ «ГРЯЗНЫЕ ДЕНЬГИ»', sub2: 'Все 6 миссий — прохождение и монтаж' }, music: 0.75, game: 0.1, sfx: [{ type: 'impact', t: 0.15 }] });
  const TR = ['wipe', 'zoom', 'slide', 'glitch', 'wipe', 'zoom'];
  for (const ch of CHS) {
    const lg = L[ch], S = STORY[ch], end = lg.vt[lg.vt.length - 1];
    items.push({ src: { ch, vt0: 3, vt1: 3 + 2.8 * 0.5, r0: 0.5 }, tin: { type: TR[ch], dur: 0.5, col: S.col }, fx: { blur: 24, dim: 0.5, tint: S.col, tintA: 0.3 }, card: { type: 'chapter', n: ch + 1, of: 6, title: S.title, giver: S.giver, role: S.role, col: S.col, letter: S.letter, reward: S.reward, info: S.info }, music: 0.7, game: 0.1, sfx: [{ type: 'impact', t: 0.2, v: 0.6 }], label: `Миссия ${ch + 1}: «${S.title}»`, noMap: true });
    // briefing: first dialog line
    const dlg = lg.events.find(e => e.type === 'dialog');
    const ms = lg.events.find(e => e.type === 'mstart');
    const pass = lg.events.find(e => e.type === 'pass');
    let first = true;
    if (dlg) { items.push({ src: { ch, vt0: dlg.vt + 0.05, vt1: dlg.vt + 3.6, r0: 1 }, tin: { type: 'zoom', dur: 0.4 }, music: 0.4, game: 0.6 }); first = false; }
    // condensed action from mission start to the pass
    const a0 = ms ? ms.vt + 0.5 : 0, a1 = pass ? pass.vt + 2.6 : end;
    const segs = segments(lg, { guard: 1.0, minFast: 2.5, fastFoot: true }).map(s => ({ a: Math.max(s.a, a0), b: Math.min(s.b, a1), kind: s.kind })).filter(s => s.b - s.a > 0.05);
    // drop long normal stretches without events: keep at most 3.5 s around their middle events
    const ints = interesting(lg);
    const kept = [];
    for (const s of segs) {
      if (s.kind !== 'N' || s.b - s.a < 6) { kept.push(s); continue; }
      // split long normal into: keep windows around events, fast in between
      let t = s.a; const evs = ints.filter(x => x > s.a && x < s.b);
      for (const x of evs) { const w0 = Math.max(t, x - 1.6), w1 = Math.min(s.b, x + 1.9); if (w0 - t > 1.5) kept.push({ a: t, b: w0, kind: 'F' }); else if (w0 > t) kept.push({ a: t, b: w0, kind: 'N' }); if (w1 > w0) kept.push({ a: w0, b: w1, kind: 'N' }); t = Math.max(t, w1); }
      if (s.b - t > 1.5) kept.push({ a: t, b: s.b, kind: 'F' }); else if (s.b > t) kept.push({ a: t, b: s.b, kind: 'N' });
    }
    const g = segItems(ch, kept, { fast: 4, slow: 0.35 });
    g.forEach((it, i) => {
      it.music = it.kind === 'F' || it.kind === 'R' ? 0.62 : it.kind.startsWith('S') ? 0.3 : 0.45; it.game = it.kind === 'F' ? 0.45 : 0.75;
      if (i === 0) it.tin = { type: first ? 'zoom' : 'glitch', dur: 0.35 };
      items.push(it);
    });
  }
  // credits
  const credits = ['*ИГРА', 'Downtown: Dirty Money v0.2', 'однофайловая 2D-игра в браузере', '', '*ПРОХОЖДЕНИЕ', 'Скриптовый бот-водитель на движке самой игры', 'каждый кадр — настоящий игровой рендер', '', '*МОНТАЖ', 'Собственный мини-редактор: склейки, ускорения,', 'замедления, переходы, титры, плашки', '', '*МУЗЫКА И ЗВУК', 'Процедурный саундтрек (Web Audio)', 'Игровой звук: сирены с эффектом Доплера, эхо, взрывы', '', '*В РОЛЯХ', 'Винни — автосервис «Винни Моторс»', 'Рико — король уличных гонок', 'Мама Роза — глава банды «Розы»', 'Полиция, «Черепа», «Драконы» и случайные прохожие', '', '*ИГРАТЬ', 'interiorpurpler.github.io/Downtown-Dirty-Money', 'github.com/InteriorPurpler/Downtown-Dirty-Money', '', '', '#СПАСИБО ЗА ПРОСМОТР'];
  const lg5 = L[5];
  const dseg = segments(lg5, { guard: 1, minFast: 3 }).filter(s => s.kind === 'F').pop() || { a: 10 };
  items.push({ src: { ch: 5, vt0: dseg.a, vt1: dseg.a + 26 * 0.4, r0: 0.4 }, tin: { type: 'black', dur: 1.0 }, fx: { blur: 30, dim: 0.35 }, card: { type: 'credits', lines: credits, speed: 62 }, music: 0.85, game: 0, label: 'Титры' });
  const total = timeline(items);
  for (const it of items) {
    if (it.kind === 'F') overlays.push({ type: 'badge', t0: it._start, t1: it._end, text: '▶▶  ×4', col: '#ffd54f' });
    if (it.kind === 'S') overlays.push({ type: 'badge', t0: it._start, t1: it._end + 1.0, text: '●  ЗАМЕДЛЕНИЕ', col: '#ff8a80', y: 130 });
  }
  const chap = [];
  for (const it of items) if (it.label && (!chap.length || it._start - chap[chap.length - 1].t >= 10)) chap.push({ t: it._start, label: it.label });
  chap[0].t = 0;
  const proj = {
    out: `${VOUT}/montage/downtown-dirty-money-film.mp4`, rec: REC, items, overlays, gameGain: 1.8, sfxGain: 0.85,
    music: { bpm: BPM, seed: 3, start: 0, sections: musicSections(total, 'montage') },
    fadeIn: 0.2, fadeOut: 1.2, enc: { crf: 26, maxrate: '1600k', bufsize: '3200k', preset: 'slow' }, abr: '112k',
  };
  return { proj, meta: { total, chapters: chap.map(c => ({ t: fmtT(c.t), label: c.label })) } };
}

const META = { episodes: [], montage: null };
for (const ch of CHS) { const e = episode(ch); fs.writeFileSync(`${PROJ}/ep${ch + 1}.json`, JSON.stringify(e.proj)); META.episodes.push(e.meta); console.log('ep', ch + 1, e.meta.total.toFixed(1) + 's', e.meta.chapters.map(c => c.t + ' ' + c.label).join(' | ')); }
const mt = CHS.length === 6 ? montage() : { proj: {}, meta: { total: 0, chapters: [] } }; fs.writeFileSync(`${PROJ}/montage.json`, JSON.stringify(mt.proj)); META.montage = mt.meta;
console.log('montage', mt.meta.total.toFixed(1) + 's', mt.meta.chapters.map(c => c.t + ' ' + c.label).join(' | '));
fs.writeFileSync(`${PROJ}/meta.json`, JSON.stringify(META, null, 1));
