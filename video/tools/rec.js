// ===== Recorder: autonomous bot plays one story mission, frames -> ffmpeg, audio -> wav, events -> json =====
const fs = require('fs'), { spawn } = require('child_process');
const CH = +process.env.CH;
const OUT = process.env.OUT || '/tmp/rec/ch' + CH;
const NOVIDEO = !!process.env.NOVIDEO;
const MAXF = +(process.env.MAXF || 9000);
fs.mkdirSync(OUT, { recursive: true });
const LOG = { ch: CH, seed: +(process.env.SEED || 1), fps: 30, vt: [], events: [] };
let frame = 0, hiRate = 0, hiCd = 0, result = null, endAt = null;
const ev = (type, data) => { LOG.events.push(Object.assign({ f: frame, vt: +VT.toFixed(3), type }, data || {})); if (process.env.VERB) console.log(frame, type, JSON.stringify(data || {})); };

// ---------- hooks ----------
const BOT = { mx: 0, my: 0, run: false, fire: false, aimX: null, aimY: null, god: true, noBust: true, carFloor: 0.32 };
moveInput = () => ({ x: BOT.mx, y: BOT.my });
const _cm = completeMission; completeMission = function (m, e) { const m0 = money; if (m.story) result = 'pass'; const r = _cm(m, e); ev('pass', { title: m.title, story: !!m.story, pay: money - m0, rep: m.rep }); return r; };
const _fm = failMission; failMission = function (m, r) { ev('fail', { title: m.title, reason: r }); if (m.story) result = 'fail'; return _fm(m, r); };
const _sm = startMission; startMission = function (d) { const r = _sm(d); ev('mstart', { title: d.title, obj: mission && mission.obj }); return r; };
const _sd = startDialog; startDialog = function (l, f) { ev('dialog', { n: l.length }); return _sd(l, f); };
const _ex = explode; explode = function (x, y, r, b) {
  const d = Math.hypot(x - player.x, y - player.y);
  ev('boom', { d: Math.round(d) });
  if (d < 520 && hiCd <= 0 && process.env.SLOWMO !== '0') { hiRate = 2.4; hiCd = 6; ev('slowmo', {}); }
  return _ex(x, y, r, b);
};
const _ac = addCrime; addCrime = function (n) { if (process.env.VERB) console.log(frame, 'crime', n, new Error().stack.split('\n')[2].trim().slice(0, 60)); return _ac(n); };
const _dc = damageCar; damageCar = function (c, dmg, bp, hx, hy, k) {
  if (c === player.car || c === BOT.protect) dmg = Math.max(0, Math.min(dmg, c.hp - c.maxHp * BOT.carFloor));
  return _dc(c, dmg, bp, hx, hy, k);
};
const _dp = damagePlayer; damagePlayer = function (d) { if (BOT.god) d = Math.max(0, Math.min(d, player.health - 30)); return _dp(d); };
const _gt = garageTakeCar; garageTakeCar = function (c) { ev('garage', {}); return _gt(c); };
const _ck = Snd.checkpoint.bind(Snd); Snd.checkpoint = function () { ev('cp', {}); return _ck(); };
const _sf = startDeath; startDeath = function (k) { ev('death', { kind: k }); result = 'fail'; return _sf(k); };
const _fe = finishEnter; finishEnter = function () { const A = player.anim; ev('entered', { jack: !!(A && A.look), car: A && A.car.type }); return _fe(); };

// ---------- helpers ----------
// road-graph navigation without the oscillation copNav has when the target lies between two intersections
const NAVM = {};
function botNav(c, tx, ty, who) {
  if (Math.hypot(tx - c.x, ty - c.y) < 320 && losClear(c.x, c.y, tx, ty)) return { x: tx, y: ty, turn: false };
  const P = PITCH, lim = ROAD / 2 + 10;
  const ci = Math.round(c.x / P), cj = Math.round(c.y / P);
  const ti = clamp(Math.round(tx / P), 0, CELLS), tj = clamp(Math.round(ty / P), 0, CELLS);
  const onV = Math.abs(c.x - ci * P) < lim, onH = Math.abs(c.y - cj * P) < lim;
  if (onV && onH) return copNav(c, tx, ty);
  const key = (who || 'c') + (onV ? 'v' + ci + ':' + Math.floor(c.y / P) : 'h' + cj + ':' + Math.floor(c.x / P));
  if (onV) {
    if (ti === ci) return { x: ci * P, y: ty, turn: false };
    const a = Math.floor(c.y / P) * P, b = Math.ceil(c.y / P) * P;
    let ny = NAVM[key];
    if (ny === undefined) { ny = (Math.abs(c.y - a) + Math.abs(a - ty) <= Math.abs(c.y - b) + Math.abs(b - ty)) ? a : b; NAVM[key] = ny; }
    return { x: ci * P, y: clamp(ny, 0, WORLD), turn: true };
  }
  if (onH) {
    if (tj === cj) return { x: tx, y: cj * P, turn: false };
    const a = Math.floor(c.x / P) * P, b = Math.ceil(c.x / P) * P;
    let nx = NAVM[key];
    if (nx === undefined) { nx = (Math.abs(c.x - a) + Math.abs(a - tx) <= Math.abs(c.x - b) + Math.abs(b - tx)) ? a : b; NAVM[key] = nx; }
    return { x: clamp(nx, 0, WORLD), y: cj * P, turn: true };
  }
  return copNav(c, tx, ty);
}

const P2 = () => (player.state === 'driving' && player.car ? player.car : player);
const D = (a, b) => Math.hypot(a.x - b.x, a.y - b.y);
function aimAt(x, y) { BOT.aimX = x; BOT.aimY = y; }
function setMove(dx, dy) { const l = Math.hypot(dx, dy); if (l < 1e-6) { BOT.mx = BOT.my = 0; return; } BOT.mx = dx / l; BOT.my = dy / l; }
function* wait(sec) { const t = VT + sec; while (VT < t) { BOT.mx = BOT.my = 0; yield; } }
function* until(cond, sec) { const t = VT + (sec || 60); while (!cond() && VT < t) yield; return cond(); }

// Foot navigation: direct when line of sight, else follow the road graph (copNav)
function* walkTo(getPt, r, opt) {
  opt = opt || {};
  let stuckT = 0, sideT = 0, side = 1, lastX = player.x, lastY = player.y;
  const t0 = VT;
  while (true) {
    if (player.state !== 'foot' || player.anim) { BOT.mx = BOT.my = 0; yield; continue; }
    const T = typeof getPt === 'function' ? getPt() : getPt;
    if (!T) return false;
    const d = Math.hypot(T.x - player.x, T.y - player.y);
    if (d < (r || 20)) { BOT.mx = BOT.my = 0; BOT.run = false; return true; }
    if (VT - t0 > (opt.max || 60)) return false;
    let wx = T.x, wy = T.y;
    if (!losClear(player.x, player.y, T.x, T.y)) { const n = botNav(player, T.x, T.y, 'f'); wx = n.x; wy = n.y; }
    let dx = wx - player.x, dy = wy - player.y;
    const mv = Math.hypot(player.x - lastX, player.y - lastY); lastX = player.x; lastY = player.y;
    if (mv < 0.6) stuckT += 1 / 30; else stuckT = Math.max(0, stuckT - 1 / 60);
    if (stuckT > 0.4) { sideT = 0.6; side = -side; stuckT = 0; }
    if (sideT > 0) { sideT -= 1 / 30; const l = Math.hypot(dx, dy) || 1; dx = dx / l - dy / l * side * 1.4; dy = dy / l + dx / l * side * 1.4; }
    setMove(dx, dy);
    BOT.run = opt.run !== false && d > 60;
    if (!opt.keepAim) aimAt(player.x + BOT.mx * 120, player.y + BOT.my * 120);
    yield;
  }
}
function carFree(c) { return c && !c.wrecked && cars.includes(c) && !c.remove; }
function* enterCar(c) {
  for (let tries = 0; tries < 4; tries++) {
    if (!carFree(c)) return false;
    yield* walkTo(() => carFree(c) ? { x: c.x, y: c.y } : null, 62, { max: 40 });
    if (!carFree(c)) return false;
    BOT.mx = BOT.my = 0; BOT.run = false;
    if (Math.hypot(c.vx, c.vy) > 150) { yield; continue; }
    startEnter(c);
    yield* until(() => !player.anim, 8);
    if (player.car === c && player.state === 'driving') return true;
  }
  return false;
}
function* exitCar() {
  const c = player.car; if (!c) return;
  while (Math.hypot(c.vx, c.vy) > 25) { BOT.mx = 0; BOT.my = 1; yield; }
  BOT.mx = BOT.my = 0;
  tryEnterExit();
  yield* until(() => !player.anim, 4);
  yield* wait(0.25);
}
// nearest usable car (parked or traffic, never police / mission cars)
function nearestCar(maxD, filter) {
  let best = null, bd = maxD;
  for (const c of cars) {
    if (c.wrecked || c.remove || c.type === 'police' || c.ai === 'cop' || c.ai === 'racer' || c.missionCar) continue;
    if (filter && !filter(c)) continue;
    const d = Math.hypot(c.x - player.x, c.y - player.y);
    if (d < bd) { bd = d; best = c; }
  }
  return best;
}
function* getCar(prefer) {
  for (let k = 0; k < 6; k++) {
    if (player.state === 'driving') return true;
    const c = prefer && carFree(prefer) ? prefer : nearestCar(700, c => c.type !== 'van' || k > 2);
    if (!c) { yield* wait(0.5); continue; }
    ev('phase', { name: 'getcar' });
    if (yield* enterCar(c)) return true;
    prefer = null;
  }
  return player.state === 'driving';
}

// ---------- driving controller ----------
const DRV = { stuckT: 0, revT: 0, lane: 1, laneT: 0, pwm: 0 };
function blockedAhead(c, look, lat) {
  const fx = Math.cos(c.angle), fy = Math.sin(c.angle);
  let best = null;
  for (const o of cars) {
    if (o === c || o.remove) continue;
    const dx = o.x - c.x, dy = o.y - c.y, f = dx * fx + dy * fy, l = -dx * fy + dy * fx;
    if (f > 10 && f < look && Math.abs(l - lat) < 26) { if (!best || f < best.f) best = { f, o }; }
  }
  for (const o of peds) {
    if (o.state === 'downed' || o.gang && mission && mission.hostile.includes(o.gang)) continue;
    const dx = o.x - c.x, dy = o.y - c.y, f = dx * fx + dy * fy, l = -dx * fy + dy * fx;
    if (f > 10 && f < look && Math.abs(l - lat) < 20) { if (!best || f < best.f) best = { f, o, ped: true }; }
  }
  return best;
}
// one frame of driving towards (tx,ty). opt: max, arrive (target speed at goal), lane (true = keep right lane), race
function driveStep(tx, ty, opt) {
  opt = opt || {};
  const c = player.car, T = CAR_TYPES[c.type];
  const dt = 1 / 30;
  const dGoal = Math.hypot(tx - c.x, ty - c.y);
  let nav = botNav(c, tx, ty), nx = nav.x, ny = nav.y;
  const dNav = Math.hypot(nx - c.x, ny - c.y);
  // lane offset on straight road segments
  let laneOff = 0;
  if (opt.lane !== false && !(nx === tx && ny === ty) && dNav > 90) laneOff = (opt.race ? 0 : 16) * DRV.lane;
  if (laneOff) { const a = Math.atan2(ny - c.y, nx - c.x); nx += -Math.sin(a) * laneOff; ny += Math.cos(a) * laneOff; }
  let want = opt.max || T.max * 0.86;
  if (nav.turn && dNav < 170) want = Math.min(want, opt.race ? 235 : 200);
  if (opt.arrive !== undefined) want = Math.min(want, opt.arrive + Math.max(0, dGoal - 40) * 1.05);
  // traffic ahead
  const vf = c.vx * Math.cos(c.angle) + c.vy * Math.sin(c.angle);
  const b = blockedAhead(c, 70 + Math.max(0, vf) * 0.55, 0);
  if (b) {
    DRV.laneT -= dt;
    const other = blockedAhead(c, 160, -32 * DRV.lane);
    if (!other && DRV.laneT <= 0) { DRV.lane = -DRV.lane; DRV.laneT = 1.2; }
    const ospd = Math.hypot(b.o.vx, b.o.vy);
    want = Math.min(want, b.f < 55 ? 0 : ospd + (b.f - 55) * 1.2);
    if (!b.ped && ospd < 5 && Math.abs(vf) < 12) { DRV.blkT = (DRV.blkT || 0) + dt; if (DRV.blkT > 0.7) { DRV.blkT = 0; DRV.revT = 0.6; DRV.lane = -DRV.lane; DRV.laneT = 1.5; } } else DRV.blkT = 0;
  } else DRV.laneT -= dt;
  if (!b && DRV.lane < 0 && DRV.laneT <= 0 && !opt.race) DRV.lane = 1;
  const ad = angDiff(Math.atan2(ny - c.y, nx - c.x), c.angle);
  let steer = clamp(ad * 2.4, -1, 1);
  if (Math.abs(ad) > 2.4 && vf > 140) want = Math.min(want, 60);
  if (Math.abs(ad) > 1.3) want = Math.min(want, 170);
  let thr = 0, brk = 0;
  if (vf > want + 25) brk = 1;
  else if (vf < want - 12) thr = 1;
  else { DRV.pwm = (DRV.pwm + 1) % 3; thr = DRV.pwm === 0 ? 1 : 0; }
  // stuck → reverse with opposite steering
  if (DRV.revT > 0) { DRV.revT -= dt; BOT.mx = -steer; BOT.my = 1; return dGoal; }
  if (thr && Math.abs(vf) < 15 && want > 30) { DRV.stuckT += dt; if (DRV.stuckT > 0.8) { DRV.stuckT = 0; DRV.revT = 0.9; } } else DRV.stuckT = Math.max(0, DRV.stuckT - dt);
  BOT.mx = steer; BOT.my = brk ? 1 : thr ? -1 : 0;
  keys[' '] = !!(opt.race && Math.abs(ad) > 1.0 && vf > 230);
  return dGoal;
}
function* driveTo(getPt, r, opt) {
  opt = opt || {};
  const t0 = VT;
  while (true) {
    if (player.state !== 'driving' || !player.car) { BOT.mx = BOT.my = 0; return false; }
    const T = typeof getPt === 'function' ? getPt() : getPt;
    if (!T) return false;
    const d = driveStep(T.x, T.y, opt);
    if (opt.onFrame) opt.onFrame();
    const sp = Math.hypot(player.car.vx, player.car.vy);
    if (d < r && (opt.stopSpeed === undefined || sp < opt.stopSpeed)) { keys[' '] = false; return true; }
    if (VT - t0 > (opt.max_t || 120)) return false;
    yield;
  }
}
function* brakeStop() { while (player.car && Math.hypot(player.car.vx, player.car.vy) > 15) { BOT.mx = 0; BOT.my = 1; yield; } BOT.my = 0; }

// ---------- combat ----------
function alive(p) { return peds.includes(p) && p.state !== 'downed' && !p.dead; }
function* fight(getEnemies, opt) {
  opt = opt || {};
  const t0 = VT; let strafe = 1, strafeT = 0, throwCd = 0, thrown = 0;
  while (true) {
    const es = getEnemies().filter(alive);
    if (!es.length) { BOT.fire = false; return true; }
    if (VT - t0 > (opt.max || 90)) { BOT.fire = false; return false; }
    if (player.state !== 'foot' || player.anim) { BOT.fire = false; yield; continue; }
    // prefer visible enemies
    es.sort((a, b) => D(a, player) - D(b, player));
    const vis = es.find(e => D(e, player) < 380 && losClear(player.x, player.y, e.x, e.y));
    const T = vis || es[0];
    const d = D(T, player);
    throwCd -= 1 / 30;
    if (vis) {
      // opening move: throw an explosive at a group
      const grp = es.filter(e => D(e, T) < 70).length;
      if (opt.throwW && thrown < (opt.throws || 1) && throwCd <= 0 && grp >= 2 && d > 110 && d < 300 && player.ammo[opt.throwW] > 0) {
        selectWeapon(opt.throwW); aimAt(T.x, T.y); BOT.mx = BOT.my = 0;
        for (let k = 0; k < 8; k++) { aimAt(T.x, T.y); yield; }
        player.wCd = 0;
        BOT.fire = true; aimAt(T.x, T.y); yield; BOT.fire = false; yield; yield;
        thrown++; throwCd = 2.5;
        for (let k = 0; k < 20; k++) { aimAt(T.x, T.y); yield; }
        selectWeapon(opt.gun);
        continue;
      }
      if (player.weapon !== opt.gun) selectWeapon(opt.gun);
      aimAt(T.x + T.vx * 0.12, T.y + T.vy * 0.12);
      BOT.fire = true;
      // keep a comfortable distance, strafe sideways
      strafeT -= 1 / 30; if (strafeT <= 0) { strafe = -strafe; strafeT = 0.8 + Math.random() * 0.8; }
      const ux = (T.x - player.x) / d, uy = (T.y - player.y) / d;
      const k = d > 230 ? 1 : d < 120 ? -1 : 0;
      setMove(ux * k + -uy * strafe * 0.7, uy * k + ux * strafe * 0.7);
      BOT.run = false;
      if (weaponDef().slow) { BOT.mx *= 0.4; BOT.my *= 0.4; }
    } else {
      BOT.fire = false;
      let wx = T.x, wy = T.y;
      if (!losClear(player.x, player.y, T.x, T.y)) { const n = botNav(player, T.x, T.y, 'f'); wx = n.x; wy = n.y; }
      setMove(wx - player.x, wy - player.y); BOT.run = true;
      aimAt(player.x + BOT.mx * 120, player.y + BOT.my * 120);
    }
    yield;
  }
}

// ---------- scenario setup ----------
const SETUP = [
  { clock: 17 * 60 + 20, weather: 'clear' },
  { clock: 19 * 60 + 10, weather: 'clear' },
  { clock: 23 * 60 + 20, weather: 'clear' },
  { clock: 14 * 60 + 30, weather: 'clear' },
  { clock: 19 * 60 + 35, weather: 'rain' },
  { clock: 18 * 60 + 40, weather: 'storm' },
];
const REP0 = [0, 120, 270, 470, 730, 1050];
const S = SETUP[CH];
story = { ch: CH, rep: REP0[CH], done: false }; saveStory();
money = [150, 1350, 3150, 5650, 8650, 13150][CH];
clockMin = S.clock;
weather.kind = S.weather; weather.t = 99999; weather.rainK = S.weather === 'clear' ? 0 : S.weather === 'rain' ? 0.7 : 1; weather.target = weather.rainK;
gangWarCd = 9999;
const KIT = [
  { pistol: 60 },
  { pistol: 90, bat: 1 },
  { pistol: 90, bat: 1, uzi: 120 },
  { pistol: 90, bat: 1, uzi: 200, tommy: 300, molotov: 4, shotgun: 30 },
  { pistol: 90, katana: 1, uzi: 200, ak: 400, rpg: 3, grenade: 5, armor: 1 },
  { pistol: 90, katana: 1, ak: 600, minigun: 800, grenade: 6, rpg: 4, sawnoff: 40 },
];
for (const [id, n] of Object.entries(KIT[CH])) { if (id === 'armor') player.armor = 100; else giveWeapon(id, n); }
const startNear = (cp, dx, dy) => { player.x = cp.x + dx; player.y = cp.y + dy; player.angle = Math.atan2(-dy, -dx); player.moveAng = player.angle; };
function parkCar(x, y, ang, type, color) { const c = makeCar(x, y, ang, type, color); cars = cars.filter(o => dist2(o.x, o.y, x, y) > 90 * 90); cars.push(c); return c; }
// road lane next to a contact
function curbNear(pt) {
  // nearest road center line, then shift to the curb lane on the contact's side
  const vx = Math.round(pt.x / PITCH) * PITCH, hy = Math.round(pt.y / PITCH) * PITCH;
  if (Math.abs(pt.x - vx) < Math.abs(pt.y - hy)) { const s = Math.sign(pt.x - vx) || 1; return { x: vx + s * 40, y: pt.y + 70, ang: s > 0 ? Math.PI / 2 : -Math.PI / 2 }; }
  const s = Math.sign(pt.y - hy) || 1; return { x: pt.x + 80, y: hy + s * 40, ang: s > 0 ? Math.PI : 0 };
}

// ---------- missions ----------
function* talkToContact() {
  const def = STORY[story.ch], cp = contactPos(def.giver);
  ev('phase', { name: 'walk_contact' });
  yield* walkTo(cp, 14, { run: false });
  yield* until(() => gameState === 'dialog' || mission, 4);
  BOT.mx = BOT.my = 0;
  yield* until(() => mission, 60);
}
function* m1() {
  BOT.carFloor = 0.62;
  const cp = contactPos('vinnie'); startNear(cp, 230, 0);
  yield* wait(2.0);
  yield* talkToContact();
  const red = mission.data.car; BOT.protect = red;
  // grab the nearest car — carjack traffic if needed
  yield* wait(0.6);
  ev('phase', { name: 'getcar' });
  if (!(yield* getCar())) return;
  ev('phase', { name: 'drive_target' });
  yield* driveTo(() => ({ x: red.x, y: red.y }), 95, { arrive: 20, stopSpeed: 40 });
  yield* brakeStop(); yield* exitCar();
  ev('phase', { name: 'steal' });
  if (!(yield* enterCar(red))) return;
  ev('phase', { name: 'drive_garage' });
  const g = garageDrop();
  yield* driveTo(g, 30, { arrive: 40, stopSpeed: 85 });
  yield* until(() => result, 6);
}
function* m2() {
  const cp = contactPos('vinnie'); startNear(cp, -200, 40);
  const pc = curbNear({ x: cp.x - 120, y: cp.y }); parkCar(pc.x, pc.y, pc.ang, 'sedan', '#3498db');
  yield* wait(1.5);
  yield* talkToContact();
  yield* wait(0.4);
  if (!(yield* getCar())) return;
  ev('phase', { name: 'drive_pick' });
  yield* driveTo(() => mission && mission.data.pick, 22, { arrive: 60, stopSpeed: 150 });
  yield* until(() => mission && mission.stage === 1, 3);
  ev('phase', { name: 'drive_drop' });
  const driveBy = () => {
    BOT.fire = false;
    if (!mission || !mission.crew) return;
    const e = mission.crew.filter(alive).filter(p => D(p, player) < 300 && losClear(player.x, player.y, p.x, p.y)).sort((a, b) => D(a, player) - D(b, player))[0];
    if (e) { aimAt(e.x, e.y); BOT.fire = Math.random() < 0.7; }
  };
  yield* driveTo(() => mission && mission.data.drop, 24, { arrive: 50, stopSpeed: 150, onFrame: driveBy });
  BOT.fire = false;
  yield* until(() => result, 6);
}
function* m3() {
  STORY[2].o.skill = +(process.env.SKILL || 0.84);
  const cp = contactPos('rico'); startNear(cp, 0, -200);
  const pc = curbNear(cp); const sc = parkCar(pc.x, pc.y + 40, pc.ang, 'sport', '#ff6d00');
  yield* wait(1.5);
  yield* talkToContact();
  yield* wait(0.4);
  if (!(yield* getCar(sc))) return;
  ev('phase', { name: 'drive_start' });
  yield* driveTo(() => mission && mission.data.start, 50, { arrive: 30, stopSpeed: 110 });
  yield* brakeStop();
  yield* until(() => mission && mission.stage === 2, 8);
  ev('phase', { name: 'race' });
  DRV.lane = 1;
  while (mission && !result) {
    const Dd = mission.data, cps = Dd.cps, k = Math.min(Dd.k, cps.length - 1);
    const tgt = cps[k], nxt = cps[k + 1];
    let opt = { race: true, lane: false, max: CAR_TYPES[player.car ? player.car.type : 'sport'].max * 0.92 };
    if (player.state !== 'driving') { yield* getCar(); continue; }
    const c = player.car, dT = Math.hypot(tgt.x - c.x, tgt.y - c.y);
    if (nxt && dT < 190) {
      const turn = Math.abs(angDiff(Math.atan2(nxt.y - tgt.y, nxt.x - tgt.x), Math.atan2(tgt.y - c.y, tgt.x - c.x)));
      if (turn > 0.6) opt.max = 240;
    }
    driveStep(tgt.x, tgt.y, opt);
    yield;
  }
  keys[' '] = false;
  yield* brakeStop();
}
function* turf(gun, throwW, throws) {
  const cp = contactPos('rosa'); startNear(cp, 210, 0);
  const pc = curbNear(cp); parkCar(pc.x - 60, pc.y, pc.ang, 'sedan', '#2d3436');
  yield* wait(1.5);
  yield* talkToContact();
  yield* wait(0.4);
  if (!(yield* getCar())) return;
  ev('phase', { name: 'drive_turf' });
  const cen = mission.data.center;
  // park on the road beside the block
  const cell = mission.data.cell, x0 = cell.i * PITCH, y0 = cell.j * PITCH, mid = PITCH / 2;
  const cands = [{ x: x0 + mid, y: y0 + 22 }, { x: x0 + mid, y: y0 + PITCH - 22 }, { x: x0 + 22, y: y0 + mid }, { x: x0 + PITCH - 22, y: y0 + mid }]
    .filter(q => q.x > 40 && q.y > 40 && q.x < WORLD - 40 && q.y < WORLD - 40);
  cands.sort((a, b) => D(a, player) - D(b, player));
  yield* driveTo(cands[0], 45, { arrive: 30, stopSpeed: 60 });
  yield* brakeStop(); yield* exitCar();
  ev('phase', { name: 'fight' });
  yield* fight(() => (mission ? mission.crew : []), { gun, throwW, throws, max: 120 });
  yield* until(() => result, 5);
}
function* m6() {
  BOT.noBust = true;
  const cp = contactPos('vinnie'); startNear(cp, 220, 0);
  const pc = curbNear({ x: cp.x + 40, y: cp.y }); let car = parkCar(pc.x + 80, pc.y, pc.ang, 'sport', '#111111');
  yield* wait(1.5);
  yield* talkToContact();
  yield* wait(0.4);
  if (!(yield* getCar(car))) return;
  car = player.car;
  ev('phase', { name: 'drive_bank' });
  const park = { x: bank.doorX + 50, y: Math.round((bank.doorY + 60) / PITCH) * PITCH - 26 };
  yield* driveTo(park, 40, { arrive: 20, stopSpeed: 40 });
  yield* brakeStop(); yield* exitCar();
  ev('phase', { name: 'enter_bank' });
  const door = { x: bank.doorX, y: bank.doorY + 22 };
  selectWeapon('ak');
  yield* walkTo(door, 12, { run: true });
  yield* until(() => mission && mission.stage >= 1, 3);
  ev('phase', { name: 'vault' });
  // hold the vault, shoot whoever comes close
  while (mission && mission.stage === 1) {
    const foes = peds.filter(p => alive(p) && (p.cop || p.state === 'cop') && D(p, player) < 330 && losClear(player.x, player.y, p.x, p.y)).sort((a, b) => D(a, player) - D(b, player));
    const dd = D(player, door);
    if (dd > 30) setMove(door.x - player.x, door.y - player.y); else { BOT.mx = BOT.my = 0; }
    BOT.run = false;
    if (foes.length) {
      if (player.weapon !== 'minigun' && mission.data.prog > 0.4) selectWeapon('minigun');
      aimAt(foes[0].x, foes[0].y); BOT.fire = true;
    } else { BOT.fire = false; aimAt(door.x, door.y + 200); }
    yield;
  }
  BOT.fire = false;
  ev('phase', { name: 'escape' });
  selectWeapon('ak');
  if (!(yield* getCar(carFree(car) ? car : null))) return;
  const g = garageDrop();
  yield* driveTo(g, 36, { arrive: 70, stopSpeed: 190, max_t: 240 });
  yield* until(() => result, 6);
}
const MISSIONS = [m1, m2, m3, () => turf('tommy', 'molotov', 2), () => turf('ak', 'rpg', 2), m6];

// ---------- frame loop ----------
let ff = null;
if (!NOVIDEO) {
  ff = spawn('ffmpeg', ['-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', W + 'x' + H, '-r', '30', '-i', '-',
    '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '17', '-pix_fmt', 'yuv420p', OUT + '/raw.mp4'], { stdio: ['pipe', 'inherit', 'inherit'] });
}
function writeFrame(buf) { return new Promise(res => { if (ff.stdin.write(buf)) res(); else ff.stdin.once('drain', res); }); }
async function main() {
  startGame();
  cam.x = player.x - viewW / 2; cam.y = player.y - viewH / 2;
  const bot = MISSIONS[CH]();
  let botDone = false, dialogHold = 0;
  ev('begin', { title: STORY[CH].title });
  // let the world settle for a moment (traffic, peds)
  for (let i = 0; i < 60; i++) { VT += 1 / 30; runTimers(); update(1 / 30); }
  VT = 0; _timers.length = 0;
  while (frame < MAXF) {
    const dt = hiRate > 0 ? 1 / 120 : 1 / 30;
    if (hiRate > 0) hiRate -= dt; hiCd -= dt;
    VT += dt; runTimers();
    if (gameState === 'dialog' && dialog) {
      BOT.mx = BOT.my = 0; BOT.fire = false;
      const L = dialog.lines[dialog.i];
      if (dialog.t * 45 >= L[1].length) { dialogHold += dt; if (dialogHold > 1.1 + L[1].length * 0.012) { dialogHold = 0; advanceDialog(); } }
      dialog && (dialog.t += dt - 1 / 60);
    } else if (gameState === 'playing' && !botDone) {
      const r = bot.next(); if (r.done) { botDone = true; BOT.mx = BOT.my = 0; BOT.fire = false; }
    }
    keys['shift'] = BOT.run; mouse.down = BOT.fire;
    if (BOT.aimX !== null) { const s = worldToScreen(BOT.aimX, BOT.aimY); mouse.x = s.x; mouse.y = s.y; }
    if (BOT.god && player.health < 45 && player.state !== 'dead') player.health = 45;
    if (BOT.noBust) bustedMeter = 0;
    if (player.car && player.car.hp < player.car.maxHp * BOT.carFloor) player.car.hp = player.car.maxHp * BOT.carFloor;
    if (process.env.TRACE && frame % 30 === 0) { const q = P2(); console.log('T', frame, gameState, player.state, Math.round(q.x), Math.round(q.y), 'sp', Math.round(Math.hypot(q.vx, q.vy)), 'w', wanted, 'hp', player.car ? (player.car.hp / player.car.maxHp).toFixed(2) : '-', 'tgt', JSON.stringify(missionTargetPos() && { x: Math.round(missionTargetPos().x), y: Math.round(missionTargetPos().y) })); }
    const w0 = wanted;
    update(dt);
    if (wanted !== w0) ev('wanted', { w: wanted });
    let eng = 0, skid = 0, sir = 0;
    if (gameState === 'playing') { sir = Snd.sirenLevel || 0; if (player.state === 'driving') { eng = Snd.engineLevel || 0; skid = Snd.skidLevel || 0; } }
    Snd.update(dt, eng, skid, sir);
    render();
    if (ff) await writeFrame(Buffer.from(ctx.getImageData(0, 0, W, H).data.buffer));
    LOG.vt.push(+VT.toFixed(4));
    LOG.st = (LOG.st || '') + (gameState === 'dialog' ? 'T' : gameState !== 'playing' ? 'X' : player.anim ? 'A' : player.state === 'driving' ? 'D' : 'F');
    (LOG.sp = LOG.sp || []).push(Math.round(Math.hypot(P2().vx, P2().vy)));
    (LOG.w = LOG.w || []).push(wanted);
    frame++;
    if (process.env.SNAPS && frame % 150 === 0) snap(OUT + '/s' + frame + '.png');
    if (result === 'fail' && !endAt) endAt = VT + 3;
    if (result === 'pass' && !endAt && gameState === 'playing' && story.ch > CH && !dialog && mBanner === null && VT > 0) endAt = VT + 1.5;
    if ((result === 'pass' || botDone) && !endAt && frame > 0 && LOG.events.some(e => e.type === 'pass') && gameState === 'playing' && !dialog && !mBanner) endAt = VT + 1.5;
    if (endAt && VT >= endAt) break;
    if (botDone && !result && !mission && frame > 300) { result = 'fail'; ev('fail', { reason: 'bot gave up' }); endAt = VT + 1; }
  }
  if (!result) result = 'timeout';
  ev('end', { result });
  LOG.result = result; LOG.frames = frame; LOG.duration = VT;
  fs.writeFileSync(OUT + '/log.json', JSON.stringify(LOG));
  if (ff) { ff.stdin.end(); await new Promise(r => ff.on('close', r)); }
  if (AUDIO) {
    const buf = await AUDIO.startRendering();
    const n = Math.min(buf.length, Math.ceil(VT * 44100) + 4410), L = buf.getChannelData(0), R = buf.getChannelData(1);
    const wav = Buffer.alloc(44 + n * 4);
    wav.write('RIFF', 0); wav.writeUInt32LE(36 + n * 4, 4); wav.write('WAVEfmt ', 8); wav.writeUInt32LE(16, 16); wav.writeUInt16LE(1, 20); wav.writeUInt16LE(2, 22);
    wav.writeUInt32LE(44100, 24); wav.writeUInt32LE(44100 * 4, 28); wav.writeUInt16LE(4, 32); wav.writeUInt16LE(16, 34); wav.write('data', 36); wav.writeUInt32LE(n * 4, 40);
    for (let i = 0; i < n; i++) { wav.writeInt16LE(Math.round(clamp(L[i], -1, 1) * 32767), 44 + i * 4); wav.writeInt16LE(Math.round(clamp(R[i], -1, 1) * 32767), 46 + i * 4); }
    fs.writeFileSync(OUT + '/game.wav', wav);
  }
  console.log('RESULT', CH, result, 'frames', frame, 'sec', VT.toFixed(1), 'money', money);
  process.exit(result === 'pass' ? 0 : 2);
}
main().catch(e => { console.error(e); process.exit(3); });
