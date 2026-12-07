// YouTube thumbnails 1280x720 (JPEG) for every episode + the film
const fs = require('fs'), { execFileSync } = require('child_process');
const NC = require('@napi-rs/canvas');
const FONTS = __dirname + '/node_modules/@expo-google-fonts/';
NC.GlobalFonts.registerFromPath(FONTS + 'roboto/900Black/Roboto_900Black.ttf', 'Roboto');
NC.GlobalFonts.registerFromPath(FONTS + 'russo-one/400Regular/RussoOne_400Regular.ttf', 'Russo');
NC.GlobalFonts.registerFromPath(FONTS + 'oswald/700Bold/Oswald_700Bold.ttf', 'Oswald');
const REC = '/tmp/rec', VOUT = process.env.VOUT || '/home/user/Downtown-Dirty-Money/video';
fs.mkdirSync(VOUT + '/thumbnails', { recursive: true });
const W = 1280, H = 720;
const EP = [
  { t1: 'ПЕРВАЯ', t2: 'ТАЧКА', tag: 'УГОН', col: '#ffa726' },
  { t1: 'ГОРЯЧАЯ', t2: 'ПОСЫЛКА', tag: 'ЗАСАДА', col: '#ffa726' },
  { t1: 'НОЧНОЙ', t2: 'ЗАЕЗД', tag: 'ГОНКА', col: '#4fc3f7' },
  { t1: 'ЧЕРЕПА НА', t2: 'НАШЕЙ УЛИЦЕ', tag: 'ВОЙНА БАНД', col: '#f06292' },
  { t1: 'ОТВЕТ', t2: 'ДРАКОНАМ', tag: 'ПЕРЕСТРЕЛКА', col: '#f06292' },
  { t1: 'ГРЯЗНЫЕ', t2: 'ДЕНЬГИ', tag: 'ОГРАБЛЕНИЕ', col: '#ffa726' },
];
function log(ch) { return JSON.parse(fs.readFileSync(`${REC}/ch${ch}/log.json`, 'utf8')); }
function bestFrame(ch) {
  const lg = log(ch), v = lg.vt;
  // explosion fireball in slow motion
  for (let k = 1; k < v.length; k++) if (v[k] - v[k - 1] < 0.02) return Math.min(v.length - 1, k + 10);
  const cps = lg.events.filter(e => e.type === 'cp'); if (cps.length > 2) return cps[2].f - 8;
  let bk = 0, bs = 0; for (let k = 0; k < v.length; k++) if (lg.st[k] === 'D' && lg.sp[k] > bs) { bs = lg.sp[k]; bk = k; } return bk;
}
function grab(ch, k, path) { execFileSync('ffmpeg', ['-y', '-loglevel', 'error', '-ss', (k / 30).toFixed(3), '-i', `${REC}/ch${ch}/raw.mp4`, '-frames:v', '1', path]); return path; }
async function loadImg(p) { const im = new NC.Image(); im.src = fs.readFileSync(p); return im; }
function star(g, cx, cy, r) { g.beginPath(); for (let i = 0; i < 10; i++) { const a = -Math.PI / 2 + i * Math.PI / 5, rr = i % 2 ? r * 0.45 : r; g.lineTo(cx + Math.cos(a) * rr, cy + Math.sin(a) * rr); } g.closePath(); }
function logoPill(g, x, y, s) {
  g.save(); g.translate(x, y); g.scale(s, s);
  g.font = '40px Russo'; g.fillStyle = '#ffffff'; g.lineWidth = 8; g.strokeStyle = '#000'; g.lineJoin = 'round';
  g.strokeText('DOWNTOWN', 0, 0); g.fillText('DOWNTOWN', 0, 0);
  const w = g.measureText('DOWNTOWN').width;
  g.fillStyle = '#7CFC00'; g.beginPath(); g.rect(w + 14, -34, 210, 42); g.fill();
  g.font = '28px Russo'; g.fillStyle = '#0b1205'; g.fillText('DIRTY MONEY', w + 24, -4);
  g.restore();
}
function bigText(g, text, x, y, size, fill, rot) {
  g.save(); g.translate(x, y); g.rotate(rot || 0);
  g.font = `${size}px Russo`; g.lineJoin = 'round';
  g.strokeStyle = '#000000'; g.lineWidth = size * 0.2; g.strokeText(text, 0, 0);
  g.fillStyle = fill; g.fillText(text, 0, 0);
  g.restore();
}
function grade(g, im, zoom, ox, oy) {
  g.filter = 'saturate(1.35) contrast(1.12) brightness(1.05)';
  const w = W * zoom, h = H * zoom; g.drawImage(im, W / 2 - w / 2 + (ox || 0), H / 2 - h / 2 + (oy || 0), w, h); g.filter = 'none';
}
async function episodeThumb(ch) {
  const E = EP[ch], k = bestFrame(ch);
  const im = await loadImg(grab(ch, k, `${REC}/thumb_src${ch}.png`));
  const c = NC.createCanvas(W, H), g = c.getContext('2d');
  grade(g, im, 1.32, 120, 0);
  // dark left gradient for text
  const gr = g.createLinearGradient(0, 0, W * 0.75, 0); gr.addColorStop(0, 'rgba(0,0,0,0.88)'); gr.addColorStop(0.55, 'rgba(0,0,0,0.45)'); gr.addColorStop(1, 'rgba(0,0,0,0)');
  g.fillStyle = gr; g.fillRect(0, 0, W, H);
  const vg = g.createRadialGradient(W / 2, H / 2, H * 0.4, W / 2, H / 2, H); vg.addColorStop(0, 'rgba(0,0,0,0)'); vg.addColorStop(1, 'rgba(0,0,0,0.6)'); g.fillStyle = vg; g.fillRect(0, 0, W, H);
  logoPill(g, 48, 84, 1);
  // episode badge
  g.fillStyle = E.col; g.beginPath(); g.arc(W - 120, 120, 84, 0, Math.PI * 2); g.fill(); g.lineWidth = 8; g.strokeStyle = '#000'; g.stroke();
  g.fillStyle = '#000'; g.font = '30px Oswald'; g.textAlign = 'center'; g.fillText('ЭПИЗОД', W - 120, 98); g.font = '76px Russo'; g.fillText(String(ch + 1), W - 120, 172); g.textAlign = 'left';
  // tag
  g.font = '40px Oswald'; const tw = g.measureText(E.tag).width;
  g.save(); g.translate(54, 330); g.rotate(-0.04); g.fillStyle = '#e53935'; g.fillRect(-10, -44, tw + 40, 58); g.fillStyle = '#fff'; g.fillText(E.tag, 10, 0); g.restore();
  const fs1 = E.t1.length > 8 ? 92 : 118, fs2 = E.t2.length > 8 ? 92 : 118;
  bigText(g, E.t1, 48, 330 + 16 + fs1, fs1, '#ffffff', -0.03);
  bigText(g, E.t2, 48, 330 + 40 + fs1 + fs2, fs2, '#ffeb3b', -0.03);
  // wanted stars
  for (let i = 0; i < 5; i++) { star(g, W - 330 + i * 58, H - 60, 24); g.fillStyle = i < Math.min(5, 2 + ch) ? '#ffd54f' : 'rgba(255,255,255,0.25)'; g.fill(); g.lineWidth = 4; g.strokeStyle = '#000'; g.stroke(); }
  fs.writeFileSync(`${VOUT}/thumbnails/ep${ch + 1}.jpg`, c.toBuffer('image/jpeg', 88));
}
async function filmThumb() {
  const c = NC.createCanvas(W, H), g = c.getContext('2d');
  const picks = [[5, bestFrame(5)], [2, bestFrame(2)], [4, bestFrame(4)]];
  const ims = []; for (const [ch, k] of picks) ims.push(await loadImg(grab(ch, k, `${REC}/thumb_f${ch}.png`)));
  // three diagonal panels
  const xs = [0, 470, 860, W + 200];
  for (let i = 0; i < 3; i++) {
    g.save(); g.beginPath(); g.moveTo(xs[i] + 90, 0); g.lineTo(xs[i + 1] + 90, 0); g.lineTo(xs[i + 1] - 90, H); g.lineTo(xs[i] - 90, H); g.closePath(); g.clip();
    grade(g, ims[i], 1.25, (xs[i] + xs[i + 1]) / 2 - W / 2, 0); g.restore();
    if (i) { g.strokeStyle = '#000'; g.lineWidth = 14; g.beginPath(); g.moveTo(xs[i] + 90, 0); g.lineTo(xs[i] - 90, H); g.stroke(); }
  }
  const gr = g.createLinearGradient(0, H, 0, H * 0.3); gr.addColorStop(0, 'rgba(0,0,0,0.9)'); gr.addColorStop(1, 'rgba(0,0,0,0)'); g.fillStyle = gr; g.fillRect(0, 0, W, H);
  g.fillStyle = 'rgba(0,0,0,0.55)'; g.fillRect(0, 0, W, 130);
  logoPill(g, W / 2 - 290, 86, 1.15);
  g.textAlign = 'left';
  bigText(g, 'ВЕСЬ СЮЖЕТ', 60, H - 150, 112, '#ffffff', -0.03);
  bigText(g, '6 МИССИЙ • 1 ФИЛЬМ', 64, H - 46, 72, '#ffeb3b', -0.03);
  fs.writeFileSync(`${VOUT}/thumbnails/montage.jpg`, c.toBuffer('image/jpeg', 88));
}
(async () => { for (let ch = 0; ch < 6; ch++) if (fs.existsSync(`${REC}/ch${ch}/log.json`)) await episodeThumb(ch); if ([0, 1, 2, 3, 4, 5].every(ch => fs.existsSync(`${REC}/ch${ch}/log.json`))) await filmThumb(); console.log('thumbs ok'); })();
