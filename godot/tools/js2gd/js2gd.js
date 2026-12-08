// js2gd — транслятор кода игры (index.html) в GDScript 4 по разделам/модулям.
const fs = require('fs'), acorn = require(process.env.ACORN || 'acorn');
const ROOT = require('path').resolve(__dirname, '../../..');
const OUT = ROOT + '/godot/scripts/';
const html = fs.readFileSync(ROOT + '/index.html', 'utf8');
const m0 = html.match(/<script>([\s\S]*?)<\/script>/);
let SRC = m0[1];
const PRE = [
  ['if (npc && p.gang && --p.hp > 0) {', 'if (npc && p.gang) p.hp--; if (npc && p.gang && p.hp > 0) {'],
  ['(b.hit = b.hit || []).push(p);', 'b.hit = b.hit || []; b.hit.push(p);'],
  ['(b.hit = b.hit || []).push(c);', 'b.hit = b.hit || []; b.hit.push(c);'],
  ['marks.push(...missionMarks());', 'for (const mk of missionMarks()) marks.push(mk);'],
  [".replace(/[«»]/g, '')", ".replace('«', '').replace('»', '')"],
  ["if (!lightCv || lightCv.width !== W || lightCv.height !== H) { lightCv = document.createElement('canvas'); lightCv.width = W; lightCv.height = H; lightCtx = lightCv.getContext('2d'); }", 'lightLayerBegin(W, H);'],
  ['ctx.drawImage(lightCv, 0, 0, viewW, viewH);', 'drawLightLayer();'],
  ["const det = document.getElementById('btnDet'); if (det) det.classList.toggle('off', !c4n);", ''],
];
for (const [a, b] of PRE) { const k = SRC.split(a).length - 1; if (k !== 1) throw new Error('PRE ' + k + ' ' + a); SRC = SRC.replace(a, b); }
const OFF = html.slice(0, m0.index + 8).split('\n').length - 1;
const comments = [];
const AST = acorn.parse(SRC, { ecmaVersion: 2022, locations: true, onComment: comments });
// ---- поля сущностей в массивах (bullets, particles, …): объединение ключей всех литералов и всех чтений ----
// В JS отсутствующее поле — undefined; в словаре GDScript чтение через точку упадёт, поэтому литералы,
// которые кладутся в массив, получают полный набор ключей (недостающие = null).
const ARR_KEYS = {};
const PUSH_LIT = new Map();   // ObjectExpression -> имя массива
(function scan(n, env) {
  if (!n || typeof n.type !== 'string') return;
  const add = (arr, k) => { (ARR_KEYS[arr] = ARR_KEYS[arr] || new Set()).add(k); };
  if (n.type === 'CallExpression' && n.callee.type === 'MemberExpression' && !n.callee.computed && /^(push|unshift)$/.test(n.callee.property.name) && n.callee.object.type === 'Identifier') {
    const arr = n.callee.object.name;
    for (const a of n.arguments) if (a.type === 'ObjectExpression') {
      PUSH_LIT.set(a, arr);
      for (const p of a.properties) if (p.type === 'Property' && !p.computed) add(arr, p.key.type === 'Identifier' ? p.key.name : String(p.key.value));
    }
  }
  let env2 = env;
  if (n.type === 'ForOfStatement' && n.right.type === 'Identifier' && n.left.type === 'VariableDeclaration' && n.left.declarations[0].id.type === 'Identifier')
    env2 = Object.assign({}, env, { [n.left.declarations[0].id.name]: n.right.name });
  if (n.type === 'VariableDeclarator' && n.id.type === 'Identifier' && n.init && n.init.type === 'MemberExpression' && n.init.computed && n.init.object.type === 'Identifier')
    env[n.id.name] = n.init.object.name;
  if (n.type === 'MemberExpression' && !n.computed && n.object.type === 'Identifier' && env[n.object.name]) add(env[n.object.name], n.property.name);
  for (const k in n) { if (k === 'loc') continue; const v = n[k];
    if (Array.isArray(v)) v.forEach(x => scan(x, n.type === 'BlockStatement' || /Function/.test(n.type) ? Object.assign({}, env2) : env2));
    else if (v && typeof v.type === 'string') scan(v, env2); }
})(AST, {});
for (const k of Object.keys(ARR_KEYS)) if (![...PUSH_LIT.values()].includes(k)) delete ARR_KEYS[k];
// поля, которых нет хотя бы в одном литерале своего массива (будут null)
const NULLABLE = new Set(['pierce', 'z0', 'hitCd', 'crashCd', 'lastPlayerHit', 'aggro', 'burnT', 'stuck', 'downT', 'getUpAt', 'smokeT']);
for (const [lit, arr] of PUSH_LIT) { const have = new Set(lit.properties.map(p => p.key && (p.key.type === 'Identifier' ? p.key.name : String(p.key.value)))); for (const k of ARR_KEYS[arr]) if (!have.has(k)) NULLABLE.add(k); }
// ручные модули: дописать недостающие ключи в однострочные литералы G.<массив>.append({ … })
{
  const HANDS = ['world/city.gd', 'fx/fx.gd', 'combat/damage.gd', 'physics/phys.gd', 'vehicles/cars.gd', 'ai/traffic.gd', 'ai/police.gd'];
  const snake = s => s.replace(/([a-z0-9])([A-Z])/g, '$1_$2').toLowerCase();
  for (const f of HANDS) {
    const fp = ROOT + '/godot/scripts/' + f; let t = fs.readFileSync(fp, 'utf8'), n = 0;
    t = t.replace(/G\.(\w+)\.append\(\{ (.*) \}\)$/gm, (m, arr, body) => {
      const js = Object.keys(ARR_KEYS).find(k => snake(k) === arr); if (!js) return m;
      const have = new Set([...body.matchAll(/"(\w+)":/g)].map(x => x[1]));
      const miss = [...ARR_KEYS[js]].filter(k => !have.has(k) && !/^(length|push|splice|indexOf|includes|filter)$/.test(k));
      if (!miss.length) return m; n++;
      return 'G.' + arr + '.append({ ' + body + ', ' + miss.map(k => JSON.stringify(k) + ': null').join(', ') + ' })';
    });
    if (n) { fs.writeFileSync(fp, t); console.log('filled', f, n); }
  }
}
const LN = n => n.loc.start.line + OFF;
const LE = n => n.loc.end.line + OFF;
const warns = [];
const warn = (n, msg) => warns.push((n && n.loc ? LN(n) : '?') + ': ' + msg);

// ---------- существующие (вручную портированные) модули ----------
const EXIST = {
  'core/game.gd': 'G', 'world/city.gd': 'City', 'fx/fx.gd': 'Fx', 'combat/damage.gd': 'Damage',
  'physics/phys.gd': 'Phys', 'vehicles/cars.gd': 'Cars', 'ai/traffic.gd': 'Traffic', 'ai/police.gd': 'Police',
  'core/util.gd': 'U', 'core/ent.gd': 'Ent',
};
const HAND = JSON.parse(process.env.HAND || '{}'); // доп. ручные модули path->name
Object.assign(EXIST, HAND);
const SYM = {}; // gdName -> [{mod,kind,params,min}]
for (const [p, mod] of Object.entries(EXIST)) {
  if (!fs.existsSync(OUT + p)) continue;
  const t = fs.readFileSync(OUT + p, 'utf8');
  for (const mm of t.matchAll(/^(?:static )?func ([A-Za-z_0-9]+)\(([^)]*)\)/mg)) {
    const ps = mm[2].trim() ? mm[2].split(',') : [];
    (SYM[mm[1]] = SYM[mm[1]] || []).push({ mod, kind: 'func', max: ps.length, min: ps.filter(x => !x.includes('=')).length });
  }
  for (const mm of t.matchAll(/^(?:var|const) ([A-Za-z_0-9]+)/mg)) (SYM[mm[1]] = SYM[mm[1]] || []).push({ mod, kind: 'var' });
}
// поля сущностей (объявлены в Ent — читаем напрямую)
const ENT_FIELDS = new Set();
{ const t = fs.readFileSync(OUT + 'core/ent.gd', 'utf8'); for (const mm of t.matchAll(/^\t+var ([A-Za-z_0-9]+)/mg)) ENT_FIELDS.add(mm[1]); }

// ---------- карта модулей по строкам ----------
const RANGES = JSON.parse(fs.readFileSync(__dirname + '/ranges.json', 'utf8')); // [[from,to,Mod,path]]
const modOfLine = l => { for (const r of RANGES) if (l >= r[0] && l <= r[1]) return r; return null; };

const KW = new Set(('if elif else for while match break continue pass return class class_name extends is in as self signal func static const enum var breakpoint preload await yield assert void PI TAU INF NAN not and or true false null super '
  + 'name owner range str len max min abs sign floor round ceil sin cos tan sqrt pow exp log print int float bool String Color Vector2 Array Dictionary set get step type char hash load lerp clamp wrapf typeof is_instance_valid tr rad_to_deg deg_to_rad seed randf randi fmod posmod snapped ease atan atan2 asin acos').split(' '));
const toSnake = s => {
  if (s === 'fmt$') return 'fmt_money';
  if (/^[A-Z0-9_]+$/.test(s) || /^[A-Z]/.test(s)) return s; // константы и Заглавные — как есть
  return s.replace(/\$/g, '_s').replace(/([a-z0-9])([A-Z])/g, '$1_$2').replace(/([A-Z]+)([A-Z][a-z])/g, '$1_$2').toLowerCase();
};

// ручные соответствия глобалов JS
const MANUAL = {
  TAU: 'TAU', rand: 'U.rand', randi: 'U.ri', clamp: 'clamp', lerp: 'lerpf', choice: 'U.choice', dist2: 'U.dist2',
  angDiff: 'U.ang_diff', lerpAngle: 'U.lerp_angle', easeIO: 'U.ease_io', easeOut3: 'U.ease_out3', easeBack: 'U.ease_back',
  hexA: 'U.hex_a', 'fmt$': 'U.fmt_money', shadeColor: 'U.shade_color', rectsOverlap: 'U.rects_overlap',
  makeCar: 'Ent.make_car', makePlayer: 'Ent.make_player', makePed: 'Ent.make_ped', UMBRELLAS: 'Ent.UMBRELLAS',
  ctx: 'G.ctx', skidCtx: 'G.skids', groundCanvas: 'G.ground', skidCanvas: 'G.skids', viewW: 'G.view_w', viewH: 'G.view_h',
  keys: 'Inp.keys', mouse: 'Inp.mouse', isTouch: 'Inp.is_touch', touchBtn: 'Inp.touch_btn', touchMove: 'Inp.touch_move', moveInput: 'Inp.move_input',
  Snd: 'Snd', OutroMusic: 'OutroMusic', carLocal: 'Phys.car_local', pointInBuilding: 'Phys.point_in_building',
  lightCtx: 'light_ctx', lightCv: 'light_ctx', lightLayerBegin: 'light_layer_begin', drawLightLayer: 'draw_light_layer',
};
const MANUAL_FUNCS = new Set(['rand', 'randi', 'clamp', 'lerp', 'choice', 'dist2', 'angDiff', 'lerpAngle', 'easeIO', 'easeOut3', 'easeBack', 'hexA', 'fmt$', 'shadeColor', 'rectsOverlap', 'makeCar', 'makePlayer', 'makePed', 'moveInput', 'carLocal', 'pointInBuilding']);

// ---------- таблица глобалов ----------
const GLOBAL = {}; // js -> {mod, name, kind, emit, node, min}
const isFnInit = d => d.init && (d.init.type === 'ArrowFunctionExpression' || d.init.type === 'FunctionExpression');
for (const n of AST.body) {
  const decl = [];
  if (n.type === 'FunctionDeclaration') decl.push([n.id.name, 'func', n]);
  else if (n.type === 'VariableDeclaration') for (const d of n.declarations) if (d.id.type === 'Identifier') decl.push([d.id.name, isFnInit(d) ? 'func' : 'var', d]);
  for (const [js, kind, node] of decl) {
    if (MANUAL[js]) continue;
    const gd = toSnake(js);
    const r = modOfLine(LN(n));
    const ex = SYM[gd];
    if (ex && (!r || !r[4])) { // r[4] = force (переписать даже если есть)
      const e = ex.find(e => e.kind === kind) || ex[0];
      if (ex.length > 1 && !(r && ex.find(e2 => e2.mod === r[2]))) warn(n, 'ambiguous ' + gd + ' ' + ex.map(e => e.mod));
      const e2 = (r && ex.find(e2 => e2.mod === r[2])) || e;
      GLOBAL[js] = { mod: e2.mod, name: gd, kind, emit: false, min: e2.min, max: e2.max };
      continue;
    }
    if (!r) { warn(n, 'no module for ' + js); GLOBAL[js] = { mod: 'MISSING', name: gd, kind, emit: false }; continue; }
    GLOBAL[js] = { mod: r[2], name: gd, kind, emit: true, node };
  }
}
// минимальное число аргументов на вызовах
const MINARGS = {};
(function walk(n) {
  if (!n || typeof n.type !== 'string') return;
  if (n.type === 'CallExpression' && n.callee.type === 'Identifier') {
    const k = n.callee.name; MINARGS[k] = Math.min(MINARGS[k] ?? 99, n.arguments.length);
  }
  for (const k in n) { if (k === 'loc') continue; const v = n[k]; if (Array.isArray(v)) v.forEach(walk); else if (v && typeof v.type === 'string') walk(v); }
})(AST);

// ---------- комментарии ----------
const cmt = comments.map(c => ({ line: c.loc.start.line + OFF, endLine: c.loc.end.line + OFF, start: c.start, end: c.end, text: c.value, block: c.type === 'Block', used: false }));
const fmtComment = c => c.text.split('\n').map(s => '# ' + s.replace(/^\s*\*?\s?/, '').trim()).filter(s => s !== '# ' || !c.block);

// ---------- генератор ----------
const AUTOLOADS = new Set([...require('fs').readFileSync(__dirname + '/../../project.godot', 'utf8').matchAll(/^(\w+)="\*res:/gm)].map(m => m[1]));
const CANVAS_OBJ = new Set(['ctx', 'g', 'skidCtx', 'lightCtx']);
// свойства/методы Canvas2D: всё, к чему обращаются через ctx.* в исходнике
const CANVAS_PROPS = new Set([...html.matchAll(/\bctx\.([a-zA-Z]+)/g)].map(m => m[1]));
['clearRect','drawImage','getImageData','putImageData','createLinearGradient','createRadialGradient','setTransform','resetTransform','measureText','fillText','strokeText','roundRect'].forEach(p => CANVAS_PROPS.add(p));
const isCanvas = (o, p) => o.type === 'Identifier' && CANVAS_OBJ.has(o.name) && (o.name !== 'g' || CANVAS_PROPS.has(p));
const CANVAS_RENAME = { font: 'font_str', globalCompositeOperation: 'composite' };
const P = { prim: 100, pow: 90, un: 80, mul: 70, add: 60, shift: 55, band: 50, bxor: 45, bor: 40, cmp: 30, not: 25, and: 20, or: 15, tern: 5, lam: 1 };
const BINP = { '*': 'mul', '/': 'mul', '%': 'mul', '+': 'add', '-': 'add', '<<': 'shift', '>>': 'shift', '>>>': 'shift', '&': 'band', '^': 'bxor', '|': 'bor', '<': 'cmp', '>': 'cmp', '<=': 'cmp', '>=': 'cmp', '==': 'cmp', '!=': 'cmp', '===': 'cmp', '!==': 'cmp', '**': 'pow', in: 'cmp', instanceof: 'cmp' };
const E = (s, p = P.prim) => ({ s, p });
const par = (e, min) => e.p < min ? '(' + e.s + ')' : e.s;

class Gen {
  constructor(mod) { this.mod = mod; this.lines = []; this.ind = 0; this.scopes = []; this.loopUpd = []; this.fnScopes = []; }
  out(s) { this.lines.push('\t'.repeat(this.ind) + s); }
  pushScope() { this.scopes.push(new Map()); }
  popScope() { this.scopes.pop(); }
  lookup(js) { for (let i = this.scopes.length - 1; i >= 0; i--) if (this.scopes[i].has(js)) return this.scopes[i].get(js); return null; }
  declare(js, isLam) {
    let base = toSnake(js); if (KW.has(base) || AUTOLOADS.has(base) || /^(U|C2D|Ent|Obj)$/.test(base)) base += '_';
    let gd = base, k = 2;
    const used = () => { for (const s of this.scopes) for (const v of s.values()) if (v.gd === gd) return true; return false; };
    while (used()) gd = base + (k++);
    const rec = { gd, lam: !!isLam };
    this.scopes[this.scopes.length - 1].set(js, rec);
    return gd;
  }
  // ---- комментарии ----
  emitCommentsBefore(pos) {
    for (const c of cmt) if (!c.used && c.end <= pos && c.start >= (this.cmtFrom ?? 0)) { c.used = true; for (const l of fmtComment(c)) this.out(l); }
  }
  trailing(node) {
    const endLine = node.loc.end.line + OFF;
    for (const c of cmt) if (!c.used && c.line === endLine && c.start >= node.end && c.start < node.end + 400) {
      const between = SRC.slice(node.end, c.start);
      if (/\n/.test(between)) continue;
      if (/[^\s;}]/.test(between)) continue;
      c.used = true; if (this.lines.length) this.lines[this.lines.length - 1] += '  # ' + c.text.trim().replace(/\n/g, ' ');
    }
  }
  // ---- выражения ----
  id(n) {
    const js = n.name;
    const loc = this.lookup(js); if (loc) return loc.gd;
    if (js === 'undefined') return 'null';
    if (js === 'Infinity') return 'INF';
    if (js === 'NaN') return 'NAN';
    if (MANUAL[js]) return MANUAL[js];
    const g = GLOBAL[js];
    if (g) return g.mod === this.mod ? g.name : g.mod + '.' + g.name;
    warn(n, 'unknown id ' + js); return js;
  }
  isLamCallee(n) {
    if (n.type !== 'Identifier') return false;
    const loc = this.lookup(n.name); return !!loc; // любые локальные вызовы — Callable
  }
  stringy(n) {
    if (!n) return false;
    if (n.type === 'Literal' && typeof n.value === 'string') return true;
    if (n.type === 'TemplateLiteral') return true;
    if (n.type === 'BinaryExpression' && n.operator === '+') return this.stringy(n.left) || this.stringy(n.right);
    if (n.type === 'CallExpression') {
      const c = n.callee;
      if (c.type === 'Identifier' && /^(String|fmt\$|clockStr|fmtPlay|fmtDate|repRank|spacedText)$/.test(c.name)) return true;
      if (c.type === 'MemberExpression' && !c.computed && /^(toFixed|toUpperCase|toLowerCase|join|repeat|padStart|padEnd|toString|trim|slice|substr|toLocaleString|replace)$/.test(c.property.name)) return true;
    }
    if (n.type === 'ConditionalExpression') return this.stringy(n.consequent) || this.stringy(n.alternate);
    return false;
  }
  booleanish(n) {
    if (!n) return false;
    if (n.type === 'BinaryExpression' && BINP[n.operator] === 'cmp') return true;
    if (n.type === 'UnaryExpression' && n.operator === '!') return true;
    if (n.type === 'Literal' && typeof n.value === 'boolean') return true;
    if (n.type === 'LogicalExpression' && n.operator !== '??') return this.booleanish(n.left) && this.booleanish(n.right);
    if (n.type === 'CallExpression') {
      const c = n.callee;
      if (c.type === 'MemberExpression' && !c.computed && /^(includes|some|every|startsWith|endsWith|has)$/.test(c.property.name)) return true;
      if (c.type === 'Identifier' && /^(is|has|in|los|point|near|at|any)[A-Z]/.test(c.name)) return true;
    }
    return false;
  }
  simple(n) { return n.type === 'Identifier' || n.type === 'ThisExpression' || (n.type === 'MemberExpression' && this.simple(n.object) && (!n.computed || n.property.type === 'Literal' || n.property.type === 'Identifier')); }
  args(list) { return list.map(a => a.type === 'SpreadElement' ? (warn(a, 'spread arg'), this.ex(a.argument).s) : this.ex(a, P.lam).s); }
  idx(n) { // индекс массива: целое
    const s = this.ex(n).s;
    if (n.type === 'CallExpression' && n.callee.type === 'MemberExpression' && n.callee.object.name === 'Math' && /^(floor|round|ceil|trunc)$/.test(n.callee.property.name)) return 'int(' + s + ')';
    if (n.type === 'BinaryExpression' && n.operator === '|') return s;
    return s;
  }
  ex(n, ctx) { // ctx: 'test' — контекст условия
    const t = this['x' + n.type]; if (!t) { warn(n, 'expr ' + n.type); return E('null'); }
    return t.call(this, n, ctx);
  }
  xIdentifier(n) { return E(this.id(n)); }
  xThisExpression(n) { warn(n, 'this'); return E('self'); }
  xLiteral(n) {
    if (n.regex) { warn(n, 'regex'); return E(JSON.stringify(n.regex.pattern)); }
    if (n.value === null) return E('null');
    if (typeof n.value === 'string') return E(JSON.stringify(n.value));
    if (typeof n.value === 'boolean') return E(String(n.value));
    let r = n.raw; if (r[0] === '.') r = '0' + r; return E(r);
  }
  xTemplateLiteral(n) {
    const parts = [];
    n.quasis.forEach((q, i) => { if (q.value.cooked) parts.push(JSON.stringify(q.value.cooked)); if (i < n.expressions.length) parts.push(this.ex(n.expressions[i]).s); });
    if (!n.expressions.length) return E(parts[0] || '""');
    return E('U.cat(' + parts.join(', ') + ')');
  }
  xArrayExpression(n) {
    if (n.elements.some(e => e && e.type === 'SpreadElement')) {
      const segs = []; let cur = [];
      for (const e of n.elements) { if (e.type === 'SpreadElement') { if (cur.length) segs.push('[' + cur.join(', ') + ']'); cur = []; segs.push(this.ex(e.argument, P.add).s); } else cur.push(this.ex(e).s); }
      if (cur.length) segs.push('[' + cur.join(', ') + ']');
      return E(segs.join(' + '), P.add);
    }
    return E('[' + n.elements.map(e => e ? this.ex(e).s : 'null').join(', ') + ']');
  }
  xObjectExpression(n) {
    const items = [], spreads = [];
    for (const p of n.properties) {
      if (p.type === 'SpreadElement') { spreads.push(this.ex(p.argument).s); continue; }
      let key = p.computed ? this.ex(p.key).s : JSON.stringify(p.key.type === 'Identifier' ? p.key.name : String(p.key.value));
      let val;
      if (p.method || (p.value.type === 'FunctionExpression' || p.value.type === 'ArrowFunctionExpression')) val = this.lambda(p.value).s;
      else val = this.ex(p.value).s;
      items.push(key + ': ' + val);
    }
    const arr = PUSH_LIT.get(n);
    if (arr && !spreads.length) {
      const have = new Set(n.properties.map(p => p.key && (p.key.type === 'Identifier' ? p.key.name : String(p.key.value))));
      for (const k of ARR_KEYS[arr]) if (!have.has(k) && !/^(length|push|splice|indexOf|includes|filter)$/.test(k)) items.push(JSON.stringify(k) + ': null');
    }
    let s = items.length ? '{ ' + items.join(', ') + ' }' : '{}';
    if (spreads.length) s = 'U.merged(' + spreads.join(', ') + ', ' + s + ')';
    return E(s);
  }
  xUnaryExpression(n, ctx) {
    const a = n.argument;
    switch (n.operator) {
      case '!': {
        if (a.type === 'UnaryExpression' && a.operator === '!') return E('not not ' + par(this.ex(a.argument, 'test'), P.not), P.not);
        return E('not ' + par(this.ex(a, 'test'), P.not), P.not);
      }
      case '-': return E('-' + par(this.ex(a), P.un), P.un);
      case '+': return E('U.num(' + this.ex(a).s + ')');
      case '~': if (a.type === 'UnaryExpression' && a.operator === '~') return E('int(' + this.ex(a.argument).s + ')'); return E('~int(' + this.ex(a).s + ')', P.un);
      case 'typeof': return E('U.js_typeof(' + this.ex(a).s + ')');
      case 'void': return E('null');
      case 'delete': warn(n, 'delete expr'); return E('null');
    }
    warn(n, 'unary ' + n.operator); return E('null');
  }
  xBinaryExpression(n) {
    const op = n.operator;
    if (op === '+' && (this.stringy(n.left) || this.stringy(n.right))) {
      const chain = []; let cur = n;
      while (cur.type === 'BinaryExpression' && cur.operator === '+') { chain.unshift(cur.right); cur = cur.left; }
      chain.unshift(cur);
      let k = chain.findIndex(c => this.stringy(c));
      let items;
      if (k <= 1) items = chain.map(c => this.ex(c).s);
      else {
        let pre = this.ex(chain[0]).s; for (let i = 1; i < k; i++) pre += ' + ' + par(this.ex(chain[i]), P.add + 1);
        items = [pre].concat(chain.slice(k).map(c => this.ex(c).s));
      }
      return E('U.cat(' + items.join(', ') + ')');
    }
    if (op === 'in') return E(par(this.ex(n.right), P.prim) + '.has(' + this.ex(n.left).s + ')');
    if (op === 'instanceof') return E(par(this.ex(n.left), P.cmp + 1) + ' is ' + this.ex(n.right).s, P.cmp);
    const pp = P[BINP[op]];
    let L = this.ex(n.left), R = this.ex(n.right);
    if (op === '**') return E('pow(' + L.s + ', ' + R.s + ')');
    if (op === '%') return E('U.jmod(' + L.s + ', ' + R.s + ')');
    if (op === '|' && n.right.type === 'Literal' && n.right.value === 0) return E('int(' + L.s + ')');
    if (op === '>>>' || op === '>>' || op === '<<' || op === '&' || op === '^' || op === '|') return E('int(' + L.s + ') ' + (op === '>>>' ? '>>' : op) + ' int(' + R.s + ')', pp);
    if (op === '/') {
      const isNum = x => x.type === 'Literal' && typeof x.value === 'number';
      const isInt = x => isNum(x) && /^\d+$/.test(x.raw);
      if (isInt(n.right)) R = E(n.right.raw + '.0');
      else if (isInt(n.left)) L = E(n.left.raw + '.0');
      else if (!isNum(n.right) && !isNum(n.left) && !this.floaty(n.left) && !this.floaty(n.right)) R = E('float(' + R.s + ')');
    }
    // x.f == null / x.f === undefined: поле может отсутствовать → безопасное чтение
    const isNil = x => (x.type === 'Literal' && x.value === null) || (x.type === 'Identifier' && x.name === 'undefined');
    const memb = x => x.type === 'MemberExpression' && !x.computed && x.property.type === 'Identifier' && x.property.name !== 'length' && !this.isModuleObj(x.object) && !(x.object.type === 'Identifier' && GLOBAL[x.object.name] && !this.lookup(x.object.name) && x.object.name !== 'player');
    if (/^[!=]==?$/.test(op) && (isNil(n.left) || isNil(n.right))) {
      const m = isNil(n.left) ? n.right : n.left;
      if (memb(m)) { const v = 'U.g(' + this.ex(m.object).s + ', ' + JSON.stringify(m.property.name) + ')'; if (isNil(n.left)) R = E(v); else L = E(v); }
    }
    // сравнение поля, которое у части записей отсутствует (null): в JS undefined > 0 → false
    if (/^[<>]=?$/.test(op)) {
      if (memb(n.left) && NULLABLE.has(n.left.property.name)) L = E('U.nn(' + L.s + ')');
      if (memb(n.right) && NULLABLE.has(n.right.property.name)) R = E('U.nn(' + R.s + ')');
    }
    let o = op === '===' ? '==' : op === '!==' ? '!=' : op;
    // сравнение — неассоциативно: оборачиваем
    const lmin = BINP[op] === 'cmp' ? P.cmp + 1 : pp, rmin = pp + 1;
    return E(par(L, lmin) + ' ' + o + ' ' + par(R, rmin), pp);
  }
  floaty(n) { // заведомо float
    if (n.type === 'CallExpression' && n.callee.type === 'MemberExpression' && n.callee.object.name === 'Math' && /^(sin|cos|sqrt|hypot|atan2|random|exp|log|tan|atan|asin|acos)$/.test(n.callee.property.name)) return true;
    if (n.type === 'CallExpression' && n.callee.type === 'Identifier' && /^(rand|dist2|angDiff)$/.test(n.callee.name)) return true;
    if (n.type === 'MemberExpression' && !n.computed && /^(dt|x|y|vx|vy|angle|t|speed|life|maxLife|hp|zoom)$/.test(n.property.name)) return false;
    if (n.type === 'Identifier' && /^(dt|TAU|PI)$/.test(n.name)) return true;
    if (n.type === 'BinaryExpression' && n.operator === '*' ) return this.floaty(n.left) || this.floaty(n.right);
    return false;
  }
  xLogicalExpression(n, ctx) {
    const op = n.operator;
    if (op === '??') {
      if (this.simple(n.left)) { const a = this.exTest(n.left); return E(a + ' if ' + a + ' != null else ' + par(this.ex(n.right), P.tern + 1), P.tern); }
      return E('U.nz(' + this.ex(n.left).s + ', ' + this.ex(n.right).s + ')');
    }
    const test = ctx === 'test' || (this.booleanish(n.left) && this.booleanish(n.right)) || (op === '&&' && this.booleanish(n.right));
    if (test || (op === '||' && this.booleanish(n.right))) {
      const pp = op === '&&' ? P.and : P.or;
      return E(par(this.ex(n.left, 'test'), pp) + (op === '&&' ? ' and ' : ' or ') + par(this.ex(n.right, 'test'), pp + 1), pp);
    }
    if (op === '||') {
      const L = n.left;
      if (L.type === 'MemberExpression' && !L.computed && !ENT_FIELDS.has(L.property.name) && !this.isModuleObj(L.object))
        return E('U.gor(' + this.ex(L.object).s + ', ' + JSON.stringify(L.property.name) + ', ' + this.ex(n.right).s + ')');
      if (this.simple(L)) { const a = this.ex(L, 'test').s; return E(a + ' if ' + a + ' else ' + par(this.ex(n.right), P.tern + 1), P.tern); }
      return E('U.orv(' + this.ex(L).s + ', ' + this.ex(n.right).s + ')');
    }
    // && в значении
    if (this.simple(n.left)) { const a = this.ex(n.left, 'test').s; return E(par(this.ex(n.right), P.tern + 1) + ' if ' + a + ' else ' + a, P.tern); }
    return E(par(this.ex(n.left, 'test'), P.and) + ' and ' + par(this.ex(n.right, 'test'), P.and + 1), P.and);
  }
  exTest(n) { return this.ex(n, 'test').s; }
  xConditionalExpression(n) {
    return E(par(this.ex(n.consequent), P.tern + 1) + ' if ' + par(this.ex(n.test, 'test'), P.tern + 1) + ' else ' + par(this.ex(n.alternate), P.tern), P.tern);
  }
  isModuleObj(o) {
    if (o.type !== 'Identifier') return false;
    if (this.lookup(o.name)) return false;
    return /^(Math|Snd|OutroMusic|JSON|Object|Date|Number|performance|localStorage|document|window|Array|String|console)$/.test(o.name);
  }
  xMemberExpression(n, ctx) {
    const o = n.object;
    if (n.computed && o.type === 'Identifier' && o.name === 'keys' && !this.lookup('keys')) return E('Inp.key(' + this.ex(n.property).s + ')');
    if (n.computed) {
      const k = n.property;
      // чтение по нечисловому ключу: в JS отсутствующий ключ → undefined, в GDScript — ошибка
      const numeric = ctx !== 'test' && ((k.type === 'Literal' && typeof k.value === 'number') || (k.type === 'BinaryExpression' && !/^[+-]$/.test(k.operator)) || k.type === 'UpdateExpression' ||
        (k.type === 'Identifier' && /^(i|j|k|n|m|q|ii|jj|idx|cur|seg|lane|row|col|si|li|wi|ci|pi|bi|ni|f|frame|ix|iy|gx|gy|cx|cy|tx|ty)$/.test(k.name)) ||
        (k.type === 'CallExpression' && k.callee.type === 'MemberExpression' && k.callee.object.name === 'Math') ||
        (k.type === 'CallExpression' && k.callee.type === 'Identifier' && /^(randi|repRank)$/.test(k.callee.name)) ||
        (k.type === 'MemberExpression' && !k.computed && /^(ch|i|idx|seg|lane|stage|cp)$/.test(k.property.name)));
      if (!this.lval && !numeric) return E('U.at(' + this.ex(o).s + ', ' + this.ex(k).s + ')');
      return E(par(this.ex(o), P.prim) + '[' + this.idx(k) + ']');
    }
    const p = n.property.name;
    if (o.type === 'Identifier' && !this.lookup(o.name)) {
      if (o.name === 'Math') { const M = { PI: 'PI', E: 'exp(1.0)', SQRT2: 'sqrt(2.0)', LN2: 'log(2.0)' }; return E(M[p] || (warn(n, 'Math.' + p), p)); }
      if (o.name === 'Snd' || o.name === 'OutroMusic') return E(o.name + '.' + toSnake(p));
      if (o.name === 'Number' && p === 'MAX_SAFE_INTEGER') return E('9007199254740991');
    }
    if (p === 'length') return E('len(' + this.ex(o).s + ')');
    let os = par(this.ex(o), P.prim);
    if (isCanvas(o, p)) return E(os + '.' + (CANVAS_RENAME[p] || toSnake(p)));
    const entObj = ENT_FIELDS.has(p) && /^(G\.player|p|q|c|c2|car|ped|o|b|pr|victim|driver|cop|pc|other|v|t|tgt|a|bb|prop|crew|g|gg|occ)(\.car)?$/.test(this.ex(o).s);
    if (ctx === 'test' && !entObj && !this.isModuleObj(o) && !(o.type === 'Identifier' && GLOBAL[o.name] && GLOBAL[o.name].kind === 'func'))
      return E('U.g(' + this.ex(o).s + ', ' + JSON.stringify(p) + ')');
    return E(os + '.' + p);
  }
  xChainExpression(n, ctx) { return this.ex(n.expression, ctx); }
  xSequenceExpression(n) { warn(n, 'sequence expr'); return this.ex(n.expressions[n.expressions.length - 1]); }
  xAssignmentExpression(n) { warn(n, 'assignment in expression'); return E('(' + this.assignStr(n) + ')'); }
  xUpdateExpression(n) { warn(n, 'update in expression'); return E(this.ex(n.argument).s); }
  xNewExpression(n) {
    const c = n.callee.name;
    if (c === 'Set' || c === 'Map') return E('{}');
    if (c === 'Date') return E('U.date(' + this.args(n.arguments).join(', ') + ')');
    if (c === 'Array') return E('U.new_array(' + this.args(n.arguments).join(', ') + ')');
    warn(n, 'new ' + c); return E('null');
  }
  xArrowFunctionExpression(n) { return this.lambda(n); }
  xFunctionExpression(n) { return this.lambda(n); }
  lambda(n) {
    this.pushScope();
    const ps = n.params.map(p => this.param(p));
    if (n.body.type !== 'BlockStatement') {
      const s = 'func(' + ps.map(p => p.decl).join(', ') + '): return ' + this.ex(n.body).s;
      this.popScope();
      return E(s, P.lam);
    }
    const sub = new Gen(this.mod); sub.scopes = this.scopes; sub.ind = this.ind + 1; sub.cmtFrom = n.start;
    for (const p of ps) if (p.pre) sub.out(p.pre);
    sub.block(n.body.body);
    if (!sub.lines.length) sub.out('pass');
    this.popScope();
    return E('func(' + ps.map(p => p.decl).join(', ') + '):\n' + sub.lines.join('\n') + '\n' + '\t'.repeat(this.ind), P.lam);
  }
  param(p, idx, min) {
    if (p.type === 'Identifier') return { decl: this.declare(p.name) };
    if (p.type === 'AssignmentPattern' && p.left.type === 'Identifier') { const nm = this.declare(p.left.name); return { decl: nm + ' = ' + this.ex(p.right).s }; }
    if (p.type === 'ObjectPattern' || p.type === 'ArrayPattern') {
      const tmp = this.declare('_arg');
      const pre = p.type === 'ObjectPattern'
        ? p.properties.map(q => 'var ' + this.declare(q.value.name || q.value.left.name) + ' = ' + tmp + '.' + q.key.name).join('; ')
        : p.elements.map((q, i) => q ? 'var ' + this.declare(q.name) + ' = ' + tmp + '[' + i + ']' : '').filter(Boolean).join('; ');
      return { decl: tmp, pre };
    }
    warn(p, 'param ' + p.type); return { decl: '_p' };
  }
  xCallExpression(n, ctx) {
    const c = n.callee, A = n.arguments;
    if (c.type === 'Identifier' && !this.lookup(c.name)) {
      const nm = c.name;
      if (nm === 'rr' || nm === 'starPath') return E(par(this.ex(A[0]), P.prim) + '.' + (nm === 'rr' ? 'rr' : 'star_path') + '(' + this.args(A.slice(1)).join(', ') + ')');
      if (nm === 'String') return E('U.cat(' + this.args(A).join(', ') + ')');
      if (nm === 'Number' || nm === 'parseFloat') return E('U.num(' + this.args(A).join(', ') + ')');
      if (nm === 'parseInt') return E('int(' + this.args(A.slice(0, 1)).join(', ') + ')');
      if (nm === 'isNaN') return E('is_nan(' + this.args(A).join(', ') + ')');
      if (nm === 'Boolean') return E('not not ' + par(this.ex(A[0]), P.not), P.not);
      if (nm === 'setTimeout') return E('U.later(' + this.ex(A[1]).s + ', ' + this.ex(A[0], P.lam).s + ')');
      if (nm === 'requestAnimationFrame' || nm === 'clearTimeout' || nm === 'setTimeout') { warn(n, nm); return E('null'); }
      const g = GLOBAL[nm];
      let args = this.args(A);
      if (g && g.max !== undefined && args.length > g.max) { warn(n, `extra args to ${nm}`); args = args.slice(0, g.max); }
      if (g && g.min !== undefined && args.length < g.min) warn(n, `too few args to ${nm} (${args.length}<${g.min})`);
      return E(this.id(c) + '(' + args.join(', ') + ')');
    }
    if (c.type === 'Identifier') return E(this.id(c) + '.call(' + this.args(A).join(', ') + ')');
    if (c.type === 'MemberExpression') {
      const o = c.object, isMod = this.isModuleObj(o);
      const p = c.computed ? null : c.property.name;
      // корень MT → Callable
      let root = c; while (root.type === 'MemberExpression') root = root.object;
      if (root.type === 'Identifier' && root.name === 'MT') return E(this.ex(c).s + '.call(' + this.args(A).join(', ') + ')');
      if (c.computed) return E(this.ex(c).s + '.call(' + this.args(A).join(', ') + ')');
      const args = () => this.args(A);
      if (isMod) {
        const on = o.name;
        if (on === 'Math') {
          const a = args();
          switch (p) {
            case 'random': return E('randf()');
            case 'hypot': return a.length === 2 ? E('U.hyp(' + a.join(', ') + ')') : E('sqrt(' + a.map(x => 'pow(' + x + ', 2)').join(' + ') + ')');
            case 'max': case 'min':
              if (A.length === 1 && A[0].type === 'SpreadElement') return E(par(this.ex(A[0].argument), P.prim) + '.' + p + '()');
              if (a.length === 1) return E(a[0]);
              return E(p + '(' + a.join(', ') + ')');
            case 'trunc': return E('float(int(' + a[0] + '))');
            case 'log2': return E('(log(' + a[0] + ') / log(2.0))');
            case 'log10': return E('(log(' + a[0] + ') / log(10.0))');
            case 'cbrt': return E('pow(' + a[0] + ', 1.0 / 3.0)');
            default: return E(p + '(' + a.join(', ') + ')');
          }
        }
        if (on === 'Snd' || on === 'OutroMusic') return E(on + '.' + toSnake(p) + '(' + args().join(', ') + ')');
        if (on === 'JSON') return E(p === 'parse' ? 'JSON.parse_string(' + args()[0] + ')' : 'JSON.stringify(' + args()[0] + ')');
        if (on === 'Object') {
          const a = args();
          if (p === 'keys') return E(par(this.ex(A[0]), P.prim) + '.keys()');
          if (p === 'values') return E(par(this.ex(A[0]), P.prim) + '.values()');
          if (p === 'entries') return E('U.entries(' + a[0] + ')');
          if (p === 'assign') return E('U.assign(' + a.join(', ') + ')');
          if (p === 'freeze') return E(a[0]);
        }
        if (on === 'performance' && p === 'now') return E('U.now_ms()');
        if (on === 'Date' && p === 'now') return E('U.epoch_ms()');
        if (on === 'localStorage') return E('Store.' + toSnake(p) + '(' + args().join(', ') + ')');
        if (on === 'Array' && p === 'isArray') return E(par(this.ex(A[0]), P.cmp + 1) + ' is Array', P.cmp);
        if (on === 'Array' && p === 'from') return E('U.array_from(' + args().join(', ') + ')');
        if (on === 'console') return E('print(' + args().join(', ') + ')');
        warn(n, 'module call ' + on + '.' + p);
        return E(on + '.' + p + '(' + args().join(', ') + ')');
      }
      const os = par(this.ex(o), P.prim);
      if (isCanvas(o, p)) {
        if (p === 'measureText') return E(os + '.measure_text(' + args().join(', ') + ')'); // .width — убирается ниже
        if (p === 'drawImage') { const src = A[0].type === 'Identifier' ? A[0].name : ''; return E(os + '.draw_layer(' + this.ex(A[0]).s + ')'); }
        return E(os + '.' + toSnake(p) + '(' + args().join(', ') + ')');
      }
      const a = () => args();
      const cb = i => A[i] ? this.ex(A[i], P.lam).s : '';
      switch (p) {
        case 'push': if (A.length === 1) return E(os + '.append(' + a()[0] + ')'); return E(os + '.append_array([' + a().join(', ') + '])');
        case 'pop': return E(os + '.pop_back()');
        case 'shift': return E(os + '.pop_front()');
        case 'unshift': return E(os + '.push_front(' + a()[0] + ')');
        case 'splice': {
          const aa = a();
          if (aa.length === 2 && A[1].type === 'Literal' && A[1].value === 1) return E(os + '.remove_at(' + aa[0] + ')');
          if (aa.length === 3 && A[1].type === 'Literal' && A[1].value === 0) return E(os + '.insert(' + aa[0] + ', ' + aa[2] + ')');
          return E('U.splice(' + [os].concat(aa).join(', ') + ')');
        }
        case 'slice': return E('U.slice(' + [this.ex(o).s].concat(a()).join(', ') + ')');
        case 'indexOf': return E(os + '.find(' + a().join(', ') + ')');
        case 'lastIndexOf': return E(os + '.rfind(' + a().join(', ') + ')');
        case 'includes': return E(os + '.has(' + a()[0] + ')');
        case 'concat': return E(os + ' + ' + par(this.ex(A[0]), P.add + 1), P.add);
        case 'join': return E('U.join(' + this.ex(o).s + (A.length ? ', ' + a()[0] : '') + ')');
        case 'filter': return E(os + '.filter(' + cb(0) + ')');
        case 'map': return E(os + '.map(' + cb(0) + ')');
        case 'some': return E(os + '.any(' + cb(0) + ')');
        case 'every': return E(os + '.all(' + cb(0) + ')');
        case 'find': return E('U.find(' + this.ex(o).s + ', ' + cb(0) + ')');
        case 'findIndex': return E('U.find_index(' + this.ex(o).s + ', ' + cb(0) + ')');
        case 'reduce': if (A[0].params && A[0].params.length > 2) return E('U.reduce_i(' + this.ex(o).s + ', ' + cb(0) + ', ' + this.ex(A[1]).s + ')');
        case 'reduce': return E(os + '.reduce(' + cb(0) + (A[1] ? ', ' + this.ex(A[1]).s : '') + ')');
        case 'sort': if (!A.length) return E(os + '.sort()'); return E('U.sorted(' + this.ex(o).s + ', ' + cb(0) + ')');
        case 'reverse': return E('U.reversed(' + this.ex(o).s + ')');
        case 'fill': return E('U.fill(' + [this.ex(o).s].concat(a()).join(', ') + ')');
        case 'forEach': warn(n, 'forEach in expr'); return E(os + '.map(' + cb(0) + ')');
        case 'toFixed': return E('U.to_fixed(' + this.ex(o).s + ', ' + (a()[0] || '0') + ')');
        case 'padStart': return E('U.pad_start(' + [this.ex(o).s].concat(a()).join(', ') + ')');
        case 'toUpperCase': return E('U.cat(' + this.ex(o).s + ').to_upper()');
        case 'toLowerCase': return E('str(' + this.ex(o).s + ').to_lower()');
        case 'toLocaleString': return E('U.locale(' + this.ex(o).s + ')');
        case 'startsWith': return E(os + '.begins_with(' + a()[0] + ')');
        case 'endsWith': return E(os + '.ends_with(' + a()[0] + ')');
        case 'trim': return E(os + '.strip_edges()');
        case 'toString': return E('U.cat(' + this.ex(o).s + ')');
        case 'charAt': return E(os + '[' + a()[0] + ']');
        case 'charCodeAt': return E(os + '.unicode_at(' + (a()[0] || '0') + ')');
        case 'has': return E(os + '.has(' + a()[0] + ')');
        case 'add': return E(os + '[' + a()[0] + '] = true');
        case 'delete': return E(os + '.erase(' + a()[0] + ')');
      }
      return E(os + '.' + p + '(' + a().join(', ') + ')');
    }
    return E(this.ex(c).s + '.call(' + this.args(A).join(', ') + ')');
  }
  // ---- присваивание ----
  target(n) {
    if (n.type === 'MemberExpression' && n.computed) {
      const o = this.ex(n.object), k = this.idx(n.property);
      return par(o, P.prim) + '[' + k + ']';
    }
    if (n.type === 'MemberExpression' && !n.computed && isCanvas(n.object, n.property.name))
      return this.ex(n.object).s + '.' + (CANVAS_RENAME[n.property.name] || toSnake(n.property.name));
    if (n.type === 'MemberExpression' && !n.computed && n.property.name === 'length') { warn(n, 'assign length'); return this.ex(n.object).s + '.length'; }
    return this.ex(n).s;
  }
  assignStr(n) {
    const op = n.operator;
    const T = this.target(n.left);
    if (n.right.type === 'AssignmentExpression') warn(n, 'chained');
    const R = this.ex(n.right).s;
    if (op === '=' ) return T + ' = ' + R;
    if (op === '**=') return T + ' = pow(' + T + ', ' + R + ')';
    if (op === '%=') return T + ' = U.jmod(' + T + ', ' + R + ')';
    if (op === '||=' || op === '??=' || op === '&&=') return null;
    if (op === '/=' && n.right.type === 'Literal' && /^\d+$/.test(n.right.raw)) return T + ' /= ' + n.right.raw + '.0';
    if (op === '+=' && this.stringy(n.right)) return T + ' = U.cat(' + T + ', ' + R + ')';
    if (op === '|=' || op === '&=' || op === '>>=' || op === '<<=' || op === '^=') return T + ' = int(' + T + ') ' + op.slice(0, -1) + ' int(' + R + ')';
    return T + ' ' + op + ' ' + R;
  }
  // ---- инструкции ----
  block(list) { for (const s of list) this.stmt(s); }
  body(s) { // тело if/for — новый уровень
    this.ind++; this.pushScope();
    const before = this.lines.length;
    if (s.type === 'BlockStatement') this.block(s.body); else this.stmt(s);
    if (this.lines.length === before) this.out('pass');
    this.popScope(); this.ind--;
  }
  stmt(s) {
    this.emitCommentsBefore(s.start);
    const f = this['s' + s.type]; if (!f) { warn(s, 'stmt ' + s.type); this.out('pass  # TODO ' + s.type); return; }
    f.call(this, s);
    this.trailing(s);
  }
  sEmptyStatement() { }
  sBlockStatement(s) { this.pushScope(); this.block(s.body); this.popScope(); }
  sExpressionStatement(s) { this.exprStmt(s.expression); }
  exprStmt(e) {
    switch (e.type) {
      case 'AssignmentExpression': {
        if (e.left.type === 'MemberExpression' && !e.left.computed && e.left.property.name === 'length') {
          const o = this.ex(e.left.object).s;
          this.out(e.right.type === 'Literal' && e.right.value === 0 ? o + '.clear()' : o + '.resize(' + this.ex(e.right).s + ')'); return;
        }
        if (e.right.type === 'AssignmentExpression') { // a = b = c
          const chain = [e.left]; let r = e.right;
          while (r.type === 'AssignmentExpression' && r.operator === '=') { chain.push(r.left); r = r.right; }
          const last = chain.pop();
          this.out(this.target(last) + ' = ' + this.ex(r).s);
          const lv = this.ex(last).s;
          for (let i = chain.length - 1; i >= 0; i--) this.out(this.target(chain[i]) + ' = ' + lv);
          return;
        }
        const op = e.operator;
        if (op === '||=' || op === '??=' || op === '&&=') {
          const T = this.target(e.left);
          const test = op === '||=' ? 'not ' + par(this.ex(e.left, 'test'), P.not) : op === '??=' ? this.ex(e.left, 'test').s + ' == null' : this.ex(e.left, 'test').s;
          this.out('if ' + test + ': ' + T + ' = ' + this.ex(e.right).s); return;
        }
        this.out(this.assignStr(e)); return;
      }
      case 'UpdateExpression': this.out(this.target(e.argument) + (e.operator === '++' ? ' += 1' : ' -= 1')); return;
      case 'SequenceExpression': for (const x of e.expressions) this.exprStmt(x); return;
      case 'LogicalExpression':
        if (e.operator === '&&') { this.out('if ' + this.exTest(e.left) + ':'); this.ind++; this.exprStmt(e.right); this.ind--; return; }
        if (e.operator === '||') { this.out('if not ' + par(this.ex(e.left, 'test'), P.not) + ':'); this.ind++; this.exprStmt(e.right); this.ind--; return; }
        break;
      case 'ConditionalExpression':
        this.out('if ' + this.exTest(e.test) + ':'); this.ind++; this.exprStmt(e.consequent); this.ind--;
        this.out('else:'); this.ind++; this.exprStmt(e.alternate); this.ind--; return;
      case 'CallExpression': {
        const c = e.callee;
        if (c.type === 'MemberExpression' && !c.computed && c.property.name === 'forEach') { this.forEachStmt(c.object, e.arguments[0]); return; }
        if (c.type === 'MemberExpression' && !c.computed && c.property.name === 'reverse') { this.out(this.ex(c.object).s + '.reverse()'); return; }
        if (c.type === 'MemberExpression' && !c.computed && c.property.name === 'sort' && e.arguments.length) {
          const fn = e.arguments[0];
          this.out(par(this.ex(c.object), P.prim) + '.sort_custom(' + this.cmpLambda(fn) + ')'); return;
        }
        if (c.type === 'MemberExpression' && !c.computed && c.property.name === 'push' && e.arguments.length > 1) {
          const os = par(this.ex(c.object), P.prim); for (const a of e.arguments) this.out(os + '.append(' + this.ex(a).s + ')'); return;
        }
        break;
      }
      case 'UnaryExpression': if (e.operator === 'delete') {
        const m = e.argument; this.out(this.ex(m.object).s + '.erase(' + (m.computed ? this.ex(m.property).s : JSON.stringify(m.property.name)) + ')'); return;
      }
    }
    this.out(this.ex(e).s);
  }
  cmpLambda(fn) {
    this.pushScope();
    const ps = fn.params.map(p => this.param(p).decl);
    let s;
    if (fn.body.type !== 'BlockStatement') s = 'func(' + ps.join(', ') + '): return ' + par(this.ex(fn.body), P.cmp + 1) + ' < 0';
    else { warn(fn, 'block comparator'); s = this.lambda(fn).s; }
    this.popScope(); return s;
  }
  forEachStmt(arr, fn) {
    if (!fn || (fn.type !== 'ArrowFunctionExpression' && fn.type !== 'FunctionExpression')) { this.out('for _e in ' + this.ex(arr).s + ': ' + this.ex(fn).s + '.call(_e)'); return; }
    this.pushScope();
    const arrS = this.ex(arr).s;
    const p0 = fn.params[0], p1 = fn.params[1];
    let head;
    let pre = [];
    if (p1) {
      const i = this.declare(p1.name);
      head = 'for ' + i + ' in len(' + arrS + '):';
      if (p0.type === 'Identifier') pre.push('var ' + this.declare(p0.name) + ' = ' + arrS + '[' + i + ']');
      else if (p0.type === 'ArrayPattern') p0.elements.forEach((q, k) => q && pre.push('var ' + this.declare(q.name) + ' = ' + arrS + '[' + i + '][' + k + ']'));
    } else if (p0 && p0.type === 'ArrayPattern') {
      const e = this.declare('_e'); head = 'for ' + e + ' in ' + arrS + ':';
      p0.elements.forEach((q, k) => q && pre.push('var ' + this.declare(q.name) + ' = ' + e + '[' + k + ']'));
    } else head = 'for ' + (p0 ? this.declare(p0.name) : '_e') + ' in ' + arrS + ':';
    this.out(head); this.ind++;
    pre.forEach(l => this.out(l));
    if (fn.body.type === 'BlockStatement') { const b = this.lines.length; this.loopUpd.push(null); this.block(fn.body.body); this.loopUpd.pop(); if (this.lines.length === b && !pre.length) this.out('pass'); }
    else this.exprStmt(fn.body);
    this.ind--; this.popScope();
  }
  sVariableDeclaration(s) {
    for (const d of s.declarations) {
      if (d.id.type === 'Identifier') {
        if (isFnInit(d)) { const nm = this.declare(d.id.name, true); this.out('var ' + nm + ' = ' + this.lambda(d.init).s); continue; }
        const init = d.init ? this.ex(d.init).s : 'null';
        const nm = this.declare(d.id.name);
        this.out('var ' + nm + ' = ' + init);
      } else if (d.id.type === 'ObjectPattern') {
        const src = this.ex(d.init).s; let base = src;
        if (!this.simple(d.init)) { base = this.declare('_o'); this.out('var ' + base + ' = ' + src); }
        for (const q of d.id.properties) {
          const v = q.value.type === 'AssignmentPattern' ? q.value.left.name : q.value.name;
          const key = q.key.name;
          const dflt = q.value.type === 'AssignmentPattern' ? this.ex(q.value.right).s : null;
          const nm = this.declare(v);
          this.out('var ' + nm + ' = ' + (dflt ? 'U.gor(' + base + ', "' + key + '", ' + dflt + ')' : base + '.' + key));
        }
      } else if (d.id.type === 'ArrayPattern') {
        const src = this.ex(d.init).s; let base = src;
        if (!this.simple(d.init)) { base = this.declare('_a'); this.out('var ' + base + ' = ' + src); }
        d.id.elements.forEach((q, i) => { if (q) this.out('var ' + this.declare(q.name) + ' = ' + base + '[' + i + ']'); });
      }
    }
  }
  sFunctionDeclaration(s) { const nm = this.declare(s.id.name, true); this.out('var ' + nm + ' = ' + this.lambda(s).s); }
  sReturnStatement(s) { this.out(s.argument ? 'return ' + this.ex(s.argument).s : 'return'); }
  sIfStatement(s) {
    this.out('if ' + this.exTest(s.test) + ':');
    this.body(s.consequent);
    let alt = s.alternate;
    while (alt) {
      this.emitCommentsBefore(alt.start);
      if (alt.type === 'IfStatement') { this.out('elif ' + this.exTest(alt.test) + ':'); this.body(alt.consequent); alt = alt.alternate; }
      else { this.out('else:'); this.body(alt); alt = null; }
    }
  }
  sBreakStatement(s) { if (s.label) warn(s, 'label break'); this.out('break'); }
  sContinueStatement(s) {
    if (s.label) warn(s, 'label continue');
    const u = this.loopUpd[this.loopUpd.length - 1];
    if (u) for (const x of u) this.exprStmt(x);
    this.out('continue');
  }
  sThrowStatement(s) { this.out('push_error(str(' + this.ex(s.argument).s + '))'); this.out('return'); }
  sTryStatement(s) { this.pushScope(); this.block(s.block.body); this.popScope(); }
  sWhileStatement(s) {
    this.out('while ' + this.exTest(s.test) + ':');
    this.loopUpd.push(null); this.body(s.body); this.loopUpd.pop();
  }
  sDoWhileStatement(s) {
    this.out('while true:'); this.loopUpd.push(null);
    this.ind++; this.pushScope();
    if (s.body.type === 'BlockStatement') this.block(s.body.body); else this.stmt(s.body);
    this.out('if not ' + par(this.ex(s.test, 'test'), P.not) + ': break');
    this.popScope(); this.ind--; this.loopUpd.pop();
  }
  sForOfStatement(s) {
    this.pushScope();
    const arr = this.ex(s.right).s;
    const L = s.left.type === 'VariableDeclaration' ? s.left.declarations[0].id : s.left;
    if (L.type === 'Identifier') { this.out('for ' + this.declare(L.name) + ' in ' + arr + ':'); this.loopUpd.push(null); this.body(s.body); this.loopUpd.pop(); }
    else {
      const e = this.declare('_e'); this.out('for ' + e + ' in ' + arr + ':');
      this.ind++;
      if (L.type === 'ArrayPattern') L.elements.forEach((q, k) => q && this.out('var ' + this.declare(q.name) + ' = ' + e + '[' + k + ']'));
      else L.properties.forEach(q => this.out('var ' + this.declare(q.value.name) + ' = ' + e + '.' + q.key.name));
      this.ind--;
      this.loopUpd.push(null); this.body(s.body); this.loopUpd.pop();
    }
    this.popScope();
  }
  sForInStatement(s) {
    this.pushScope();
    const L = s.left.type === 'VariableDeclaration' ? s.left.declarations[0].id : s.left;
    this.out('for ' + this.declare(L.name) + ' in ' + this.ex(s.right).s + ':');
    this.loopUpd.push(null); this.body(s.body); this.loopUpd.pop();
    this.popScope();
  }
  assigns(node, name) { // присваивается ли переменная в теле
    let found = false;
    (function w(n) {
      if (!n || found || typeof n.type !== 'string') return;
      if (n.type === 'AssignmentExpression' && n.left.type === 'Identifier' && n.left.name === name) found = true;
      if (n.type === 'UpdateExpression' && n.argument.type === 'Identifier' && n.argument.name === name) found = true;
      for (const k in n) { if (k === 'loc') continue; const v = n[k]; if (Array.isArray(v)) v.forEach(w); else if (v && typeof v.type === 'string') w(v); }
    })(node);
    return found;
  }
  mutatesArrays(node) {
    let found = false;
    (function w(n) {
      if (!n || found || typeof n.type !== 'string') return;
      if (n.type === 'CallExpression' && n.callee.type === 'MemberExpression' && !n.callee.computed && /^(splice|push|pop|shift|unshift)$/.test(n.callee.property.name)) found = true;
      for (const k in n) { if (k === 'loc') continue; const v = n[k]; if (Array.isArray(v)) v.forEach(w); else if (v && typeof v.type === 'string') w(v); }
    })(node);
    return found;
  }
  intish(n) { return (n.type === 'Literal' && /^\d+$/.test(n.raw)) || (n.type === 'MemberExpression' && !n.computed && n.property.name === 'length') || (n.type === 'BinaryExpression' && /^[+-]$/.test(n.operator) && this.intish(n.left) && this.intish(n.right)) || (n.type === 'Identifier' && /^(CELLS|n|count|N|cols|rows)$/.test(n.name)); }
  sForStatement(s) {
    this.pushScope();
    const init = s.init, test = s.test, upd = s.update;
    let ok = init && init.type === 'VariableDeclaration' && init.declarations.length === 1 && init.declarations[0].id.type === 'Identifier' && test && test.type === 'BinaryExpression' && upd;
    let v, step = null;
    if (ok) {
      v = init.declarations[0].id.name;
      ok = test.left.type === 'Identifier' && test.left.name === v && /^(<|<=|>|>=)$/.test(test.operator);
      if (ok) {
        if (upd.type === 'UpdateExpression' && upd.argument.name === v) step = upd.operator === '++' ? 1 : -1;
        else if (upd.type === 'AssignmentExpression' && upd.left.name === v && /^[+-]=$/.test(upd.operator) && upd.right.type === 'Literal') step = (upd.operator === '+=' ? 1 : -1) * upd.right.value;
        ok = step !== null && Number.isInteger(step) && !this.assigns(s.body, v) && ((step > 0) === /</.test(test.operator));
        if (ok && step > 0 && this.mutatesArrays(s.body) && /length/.test(SRC.slice(test.right.start, test.right.end))) ok = false;
      }
    }
    if (ok) {
      const a = this.ex(init.declarations[0].init);
      const as = this.intish(init.declarations[0].init) ? a.s : 'int(' + a.s + ')';
      const bnode = test.right;
      let bs = this.ex(bnode).s;
      const nm = this.declare(v);
      let endS;
      if (test.operator === '<') endS = this.intish(bnode) ? bs : 'ceili(' + bs + ')';
      else if (test.operator === '<=') endS = this.intish(bnode) ? (bnode.type === 'Literal' ? String(bnode.value + 1) : par(this.ex(bnode), P.add + 1) + ' + 1') : 'floori(' + bs + ') + 1';
      else if (test.operator === '>=') endS = bnode.type === 'Literal' ? String(bnode.value - 1) : (this.intish(bnode) ? par(this.ex(bnode), P.add + 1) + ' - 1' : 'ceili(' + bs + ') - 1');
      else endS = this.intish(bnode) ? bs : 'floori(' + bs + ')';
      let r;
      if (step === 1 && (as === '0')) r = 'range(' + endS + ')';
      else if (step === 1) r = 'range(' + as + ', ' + endS + ')';
      else r = 'range(' + as + ', ' + endS + ', ' + step + ')';
      this.out('for ' + nm + ' in ' + r + ':');
      this.loopUpd.push(null); this.body(s.body); this.loopUpd.pop();
    } else {
      if (init) { if (init.type === 'VariableDeclaration') this.sVariableDeclaration(init); else this.exprStmt(init); }
      this.out('while ' + (test ? this.exTest(test) : 'true') + ':');
      const ups = upd ? (upd.type === 'SequenceExpression' ? upd.expressions : [upd]) : [];
      this.loopUpd.push(ups);
      this.ind++; this.pushScope();
      if (s.body.type === 'BlockStatement') this.block(s.body.body); else this.stmt(s.body);
      for (const u of ups) this.exprStmt(u);
      this.popScope(); this.ind--;
      this.loopUpd.pop();
    }
    this.popScope();
  }
  sSwitchStatement(s) {
    let d = this.ex(s.discriminant).s;
    if (!this.simple(s.discriminant)) { const t = this.declare('_sw'); this.out('var ' + t + ' = ' + d); d = t; }
    let first = true, pend = [];
    for (const c of s.cases) {
      if (!c.test) { if (pend.length) warn(c, 'fallthrough into default'); this.out('else:'); this.caseBody(c.consequent); continue; }
      pend.push(this.ex(c.test).s);
      if (!c.consequent.length) continue;
      this.out((first ? 'if ' : 'elif ') + pend.map(v => d + ' == ' + v).join(' or ') + ':');
      first = false; pend = [];
      this.caseBody(c.consequent);
    }
  }
  caseBody(list) {
    const l = list.slice(); if (l.length && l[l.length - 1].type === 'BreakStatement') l.pop();
    if (l.length === 1 && l[0].type === 'BlockStatement') { const b = l[0].body.slice(); if (b.length && b[b.length - 1].type === 'BreakStatement') b.pop(); l.splice(0, 1, ...b); }
    this.ind++; this.pushScope(); const b = this.lines.length; this.block(l); if (this.lines.length === b) this.out('pass'); this.popScope(); this.ind--;
  }
  sLabeledStatement(s) { warn(s, 'label'); this.stmt(s.body); }

  // ---- верхний уровень ----
  func(name, fn, jsName) {
    this.pushScope();
    const min = jsName && MINARGS[jsName] !== undefined ? MINARGS[jsName] : 99;
    const ps = fn.params.map((p, i) => {
      const r = this.param(p);
      if (i >= min && !r.decl.includes('=')) r.decl += ' = null';
      return r;
    });
    // если после параметра с умолчанием идёт без — тоже null
    let seen = false; for (const r of ps) { if (r.decl.includes('=')) seen = true; else if (seen) r.decl += ' = null'; }
    this.out('func ' + name + '(' + ps.map(p => p.decl).join(', ') + '):');
    this.ind++;
    for (const p of ps) if (p.pre) this.out(p.pre);
    const b = this.lines.length;
    if (fn.body.type === 'BlockStatement') { this.cmtFrom = fn.body.start; this.block(fn.body.body); }
    else this.out('return ' + this.ex(fn.body).s);
    if (this.lines.length === b) this.out('pass');
    this.ind--; this.popScope();
    // хвостовые комментарии внутри тела
    for (const c of cmt) if (!c.used && c.start > fn.start && c.end < fn.end) c.used = true;
  }
}

// ---------- сборка модулей ----------
const PREV = new Map(); AST.body.forEach((n, i) => PREV.set(n, i ? AST.body[i - 1].end : 0));
const mods = {}; // name -> {path, items: []}
for (const r of RANGES) if (!mods[r[2]]) mods[r[2]] = { path: r[3], parts: [], init: [] };
const SKIP = new Set(JSON.parse(fs.readFileSync(__dirname + '/skip.json', 'utf8')));
for (const n of AST.body) {
  const L = LN(n), r = modOfLine(L);
  if (!r) continue;
  const M = mods[r[2]];
  if (n.type === 'FunctionDeclaration') { const g = GLOBAL[n.id.name]; if (g && g.emit && !SKIP.has(n.id.name)) M.parts.push({ kind: 'func', node: n, js: n.id.name }); else if (SKIP.has(n.id.name)) M.parts.push({ kind: 'skip', js: n.id.name, node: n }); }
  else if (n.type === 'VariableDeclaration') {
    for (const d of n.declarations) { const g = GLOBAL[d.id.name]; if (g && g.emit && !SKIP.has(d.id.name)) M.parts.push({ kind: isFnInit(d) ? 'func' : 'var', node: d, js: d.id.name, isConst: n.kind === 'const', stmt: n }); }
  }
  else M.init.push(n);
}
const header = JSON.parse(fs.readFileSync(__dirname + '/headers.json', 'utf8'));
for (const [name, M] of Object.entries(mods)) {
  if (!M.parts.length && !M.init.length) continue;
  const G = new Gen(name);
  G.out(header[name] || ('## ' + name));
  G.out('extends Node'); G.out('');
  const vars = [], funcs = [];
  for (const p of M.parts) {
    if (p.kind === 'var') {
      const nm = toSnake(p.js);
      const g2 = new Gen(name); g2.scopes = [new Map()]; g2.cmtFrom = PREV.get(p.stmt);
      g2.emitCommentsBefore(p.stmt.start);
      vars.push(...g2.lines);
      const d = p.node;
      if (d.init && d.init.type === 'ObjectExpression' && p.js === 'MT') {
        // объект методов → функции + словарь Callable
        const dict = [];
        for (const prop of d.init.properties) {
          const k = prop.key.name; const sub = [];
          for (const mp of prop.value.properties) {
            const fname = k + '_' + toSnake(mp.key.name);
            funcs.push({ fname, fn: mp.value, js: null });
            sub.push(JSON.stringify(mp.key.name) + ': ' + fname);
          }
          dict.push('\t' + JSON.stringify(k) + ': { ' + sub.join(', ') + ' },');
        }
        vars.push('var MT = {'); vars.push(...dict); vars.push('}');
        continue;
      }
      const prim = d.init && (d.init.type === 'Literal' || (d.init.type === 'UnaryExpression' && d.init.argument.type === 'Literal'));
      const val = d.init ? g2.ex(d.init).s : 'null';
      vars.push((p.isConst && prim ? 'const ' : 'var ') + nm + ' = ' + val);
      g2.trailing(d);
      if (g2.lines.length) vars[vars.length - 1] += g2.lines[g2.lines.length - 1].replace(/^.*?(  # .*)?$/, '$1');
    } else if (p.kind === 'func') {
      const fn = p.node.type === 'FunctionDeclaration' ? p.node : p.node.init;
      funcs.push({ fname: toSnake(p.js), fn, js: p.js, start: (p.stmt || p.node).start, from: PREV.get(p.stmt || p.node) });
    } else if (p.kind === 'skip') funcs.push({ skip: true, fname: toSnake(p.js), js: p.js });
  }
  G.lines.push(...vars); G.out('');
  if (M.init.length) {
    G.out('func _init() -> void:'); G.ind++;
    G.pushScope();
    for (const s of M.init) G.stmt(s);
    G.popScope(); G.ind--; G.out('');
  }
  for (const f of funcs) {
    if (f.skip) { G.out('# ' + f.fname + ' — см. ручную реализацию'); G.out(''); continue; }
    G.cmtFrom = f.start ?? f.fn.start;
    if (f.start !== undefined) { G.cmtFrom = f.from; G.emitCommentsBefore(f.start); }
    G.func(f.fname, f.fn, f.js);
    G.out('');
  }
  const ex = __dirname + '/extra/' + name + '.gd';
  if (fs.existsSync(ex)) { G.out('# ---------- вручную: замена DOM / браузерных API ----------'); G.lines.push(...fs.readFileSync(ex, 'utf8').trimEnd().split('\n')); }
  const outPath = OUT + M.path;
  fs.mkdirSync(require('path').dirname(outPath), { recursive: true });
  let text = G.lines.join('\n').replace(/\n{3,}/g, '\n\n') + '\n';
  text = text.replace(/\n(\t+) +(?=\S)/g, '\n$1');   // после многострочной лямбды: без смеси табов и пробелов
  text = text.replace(/\.addColorStop\(/g, '.add_color_stop(').replace(/\.toLowerCase\(\)/g, '.to_lower()');
  // таблицы данных: добавить отсутствующие поля (null), чтобы w.tracer и т.п. читались как undefined в JS
  const FILL = { 'WEAPONS': 'WEAPONS, GEAR', 'GW': 'GW', 'GANGS': 'GANGS', 'SCENE_THEME': 'SCENE_THEME', 'CONTACTS': 'CONTACTS', 'STORY': 'STORY, STORY.map(func(d): return d.o)' };
  for (const [v, list] of Object.entries(FILL)) {
    const re = new RegExp('^(var ' + (v === 'WEAPONS' ? 'GEAR' : v) + ' = .*)$', 'm');
    if (re.test(text)) text = text.replace(re, '$1\nvar _filled_' + v + ' = U.fill_keys([' + list + '])');
  }
  // отсечение невидимого и пространственная сетка (в браузере дешевле нарисовать всё, в GDScript — нет)
  text = text.replace(/^(\t+)for bd in G\.buildings:$/m, '$1for bd in Phys.near_buildings(b.x, b.y):');
  text = text.replace(/^(\t)for c in G\.cars:\n\t\tdraw_car\(c\)$/m, '$1for c in G.cars:\n\t\tif Cam.on_screen(c.x, c.y, 90): draw_car(c)');
  text = text.replace(/^(\t)for p in G\.peds:\n\t\tPeople\.draw_ped\(p\)$/m, '$1for p in G.peds:\n\t\tif Cam.on_screen(p.x, p.y, 70): People.draw_ped(p)');
  text = text.replace(/^(\t)for pt in G\.car_parts:\n/m, '$1for pt in G.car_parts:\n\t\tif not Cam.on_screen(pt.x, pt.y, 60): continue\n');
  text = text.replace(/^(\t)for m in G\.pickups:\n/m, '$1for m in G.pickups:\n\t\tif not Cam.on_screen(m.x, m.y, 40): continue\n');
  text = text.replace(/^(\t)for c in G\.crates:\n/m, '$1for c in G.crates:\n\t\tif not Cam.on_screen(c.x, c.y, 60): continue\n');
  text = text.replace('if not p.alive or abs(p.x - vx) > R or abs(p.y - vy) > R:', 'if not p.alive or not Cam.on_screen(p.x, p.y, 120):');
  // особые здания (гараж, банк) — сущности Bld, как остальные дома
  text = text.replace(/^(\t\tvar [gb] = )(\{ "x": .*"(?:garageB|bankB)": true \})$/gm, '$1Ent.Bld.new().fill($2)');
  text = text.replace('draw_ped(U.assign({}, A.victim,', 'draw_ped(U.assign(Ent.Ped.new(), A.victim,');   // копия водителя — как сущность (поля без значения → null)
  // clip() в Godot — отдельный проход отрисовки (CanvasGroup); для повреждений машины он нужен, только когда виден моторный отсек
  text = text.replace('\tG.ctx.save()\n\tcar_body_path(c)\n\tG.ctx.clip()\n',
    '\tvar bay = U.g(d, "hoodOff") or d.hood > 0.6\n' +
    '\tif not bay and d.hood <= 0.15 and d.holes.is_empty() and not d.dent.any(func(v): return v >= 1.4):\n\t\treturn\n' +
    '\tG.ctx.save()\n\tif bay:\n\t\tcar_body_path(c)\n\t\tG.ctx.clip()\n');
  text = text.replace(/\bpose\.after\(\)/g, 'pose.after.call()');
  text = text.replace(/(U\.later\([^\n]*?func\(\)): return /g, '$1: ');           // колбэк таймера ничего не возвращает
  text = text.replace(/\.measure_text\(((?:[^()]|\([^()]*\))*)\)\.width/g, '.measure_text($1)');   // C2D.measure_text сразу даёт ширину
  // кузов целой машины (корпус, обводка, линия капота, стёкла) — из кэша геометрии C2D: один раз записали, дальше одна нативная операция
  text = text.replace(/\n\tG\.ctx\.fill_style = body\n\tif dm:\n\t\tP = CarDraw\.car_body_path\(c\)\n([\s\S]*?)\tif dm:\n\t\tCarDraw\.draw_car_glass_damage\(c\)\n/, (m, mid) => {
    const block = ('\tG.ctx.fill_style = body\n\tif dm:\n\t\tP = CarDraw.car_body_path(c)\n' + mid + '\tif dm:\n\t\tCarDraw.draw_car_glass_damage(c)\n')
      .split('\n').map(l => l ? '\t' + l : l).join('\n');
    return '\n\tif dm or not G.ctx.geo_begin("%s|%s|%s" % [body, c.len, c.wid]):\n' + block + '\t\tG.ctx.geo_end()\n';
  });
  // дождевые струи — шейдером (fx/weather_fx.gd) вместо ~380 линий за кадр
  text = text.replace(/\t\tvar want = floor\(380 \* k\)\n[\s\S]*?\t\tG\.ctx\.stroke\(\)\n\telse:\n\t\train_drops\.clear\(\)\n/, '\t\tWeatherFx.draw_rain(k, weather.wind)\n');
  // пуля против пропсов — через сетку Phys (раньше перебор всех ~560 пропсов на каждую пулю в каждом кадре)
  text = text.replace('\t\tif not dead:\n\t\t\tfor p in G.props:\n', '\t\tif not dead:\n\t\t\tfor p in Phys.props_around(b.x, b.y):\n');
  // источники света: только светящиеся пропсы из ячеек сетки в поле зрения (раньше — все ~600 пропсов каждый кадр)
  text = text.replace('\tvar wet = 1 + weather.rainK * 0.25\n\tfor p in G.props:\n',
    '\tvar wet = 1 + weather.rainK * 0.25\n\tfor p in Phys.light_props_in(G.cam.x + G.view_w / 2.0, G.cam.y + G.view_h / 2.0, G.view_w / 2.0 / float(G.cam.zoom) + 140, G.view_h / 2.0 / float(G.cam.zoom) + 140):\n');
  // отрисовка пропсов: только из ячеек сетки в поле зрения, в исходном порядке
  text = text.replace('\tfor p in G.props:\n\t\tif not p.alive or not Cam.on_screen(p.x, p.y, 120):\n', '\tfor p in Phys.props_visible(120):\n\t\tif not p.alive or not Cam.on_screen(p.x, p.y, 120):\n');
  fs.writeFileSync(outPath, text);
  console.log('wrote', M.path, G.lines.length);
}
fs.writeFileSync(process.env.WARNS || '/tmp/js2gd_warns.txt', warns.join('\n'));
console.log('warnings', warns.length);
