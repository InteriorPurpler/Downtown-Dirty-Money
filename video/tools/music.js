// Procedural soundtrack + editing SFX for the playthrough videos (Web Audio, rendered offline).
// Dark hip-hop / synthwave groove in A minor.
const mtof = m => 440 * Math.pow(2, (m - 69) / 12);
let _s = 12345;
const rnd = () => { _s = (_s * 1664525 + 1013904223) >>> 0; return _s / 4294967296; };
const PROGS = {
  main: [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]],       // Am F C G
  dark: [[57, 60, 64], [57, 60, 64], [53, 57, 60], [52, 56, 59]],       // Am Am F E
  lift: [[53, 57, 60], [55, 59, 62], [57, 60, 64], [57, 60, 64]],       // F G Am Am
};
const BASS = { 57: 33, 53: 29, 48: 36, 55: 31, 52: 28 };
let NOISE = null;
function noiseBuf(ctx) {
  if (NOISE && NOISE.sampleRate === ctx.sampleRate) return NOISE;
  const b = ctx.createBuffer(1, ctx.sampleRate * 2, ctx.sampleRate), d = b.getChannelData(0);
  for (let i = 0; i < d.length; i++) d[i] = rnd() * 2 - 1;
  NOISE = b; return b;
}
function env(g, t, a, peak, dec, sus) {
  g.gain.setValueAtTime(0.0001, t);
  g.gain.exponentialRampToValueAtTime(peak, t + a);
  g.gain.exponentialRampToValueAtTime(Math.max(0.0001, sus || 0.0001), t + a + dec);
}
function kick(ctx, out, t, v) {
  const o = ctx.createOscillator(), g = ctx.createGain();
  o.frequency.setValueAtTime(160, t); o.frequency.exponentialRampToValueAtTime(42, t + 0.12);
  env(g, t, 0.003, 0.9 * v, 0.38); o.connect(g); g.connect(out); o.start(t); o.stop(t + 0.45);
  const c = ctx.createBufferSource(); c.buffer = noiseBuf(ctx); const f = ctx.createBiquadFilter(); f.type = 'highpass'; f.frequency.value = 2500;
  const cg = ctx.createGain(); env(cg, t, 0.001, 0.12 * v, 0.02); c.connect(f); f.connect(cg); cg.connect(out); c.start(t, rnd()); c.stop(t + 0.05);
}
function snare(ctx, out, t, v) {
  const s = ctx.createBufferSource(); s.buffer = noiseBuf(ctx);
  const f = ctx.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = 1900; f.Q.value = 0.8;
  const g = ctx.createGain(); env(g, t, 0.002, 0.45 * v, 0.2); s.connect(f); f.connect(g); g.connect(out); s.start(t, rnd()); s.stop(t + 0.3);
  const o = ctx.createOscillator(), og = ctx.createGain(); o.frequency.setValueAtTime(210, t); o.frequency.exponentialRampToValueAtTime(140, t + 0.08);
  env(og, t, 0.002, 0.25 * v, 0.1); o.connect(og); og.connect(out); o.start(t); o.stop(t + 0.15);
  // clap layer
  for (let k = 0; k < 3; k++) {
    const c = ctx.createBufferSource(); c.buffer = noiseBuf(ctx); const cf = ctx.createBiquadFilter(); cf.type = 'bandpass'; cf.frequency.value = 1200; cf.Q.value = 1.5;
    const cg = ctx.createGain(); env(cg, t + k * 0.011, 0.001, 0.22 * v, 0.06 + k * 0.03); c.connect(cf); cf.connect(cg); cg.connect(out); c.start(t + k * 0.011, rnd()); c.stop(t + 0.2);
  }
}
function hat(ctx, out, t, v, open) {
  const s = ctx.createBufferSource(); s.buffer = noiseBuf(ctx);
  const f = ctx.createBiquadFilter(); f.type = 'highpass'; f.frequency.value = 7800;
  const g = ctx.createGain(); env(g, t, 0.001, 0.13 * v, open ? 0.22 : 0.045); s.connect(f); f.connect(g); g.connect(out); s.start(t, rnd()); s.stop(t + 0.3);
}
function bass808(ctx, out, t, midi, len, v) {
  const o = ctx.createOscillator(), g = ctx.createGain(), sh = ctx.createWaveShaper();
  const curve = new Float32Array(256); for (let i = 0; i < 256; i++) { const x = i / 128 - 1; curve[i] = Math.tanh(x * 2.2); } sh.curve = curve;
  o.frequency.setValueAtTime(mtof(midi + 12), t); o.frequency.exponentialRampToValueAtTime(mtof(midi), t + 0.06);
  g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(0.5 * v, t + 0.01); g.gain.setValueAtTime(0.5 * v, t + len * 0.6); g.gain.exponentialRampToValueAtTime(0.0001, t + len);
  o.connect(sh); sh.connect(g); g.connect(out); o.start(t); o.stop(t + len + 0.05);
}
function pad(ctx, out, t, notes, len, v) {
  const f = ctx.createBiquadFilter(); f.type = 'lowpass'; f.frequency.setValueAtTime(700, t); f.frequency.linearRampToValueAtTime(1500, t + len * 0.5); f.frequency.linearRampToValueAtTime(800, t + len); f.Q.value = 2;
  const g = ctx.createGain(); g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(0.05 * v, t + 0.5); g.gain.setValueAtTime(0.05 * v, t + len - 0.25); g.gain.linearRampToValueAtTime(0.0001, t + len + 0.1);
  f.connect(g); g.connect(out);
  for (const n of notes) for (const det of [-9, 0, 8]) {
    const o = ctx.createOscillator(); o.type = 'sawtooth'; o.frequency.value = mtof(n); o.detune.value = det;
    const p = ctx.createStereoPanner(); p.pan.value = det / 12;
    o.connect(p); p.connect(f); o.start(t); o.stop(t + len + 0.15);
  }
}
function pluck(ctx, out, t, midi, v, pan) {
  const o = ctx.createOscillator(); o.type = 'square'; o.frequency.value = mtof(midi);
  const f = ctx.createBiquadFilter(); f.type = 'lowpass'; f.frequency.setValueAtTime(3200, t); f.frequency.exponentialRampToValueAtTime(400, t + 0.18); f.Q.value = 4;
  const g = ctx.createGain(); env(g, t, 0.003, 0.07 * v, 0.22);
  const p = ctx.createStereoPanner(); p.pan.value = pan || 0;
  o.connect(f); f.connect(g); g.connect(p); p.connect(out); o.start(t); o.stop(t + 0.3);
}
function lead(ctx, out, t, midi, len, v) {
  const o = ctx.createOscillator(); o.type = 'triangle'; o.frequency.value = mtof(midi);
  const o2 = ctx.createOscillator(); o2.type = 'sine'; o2.frequency.value = mtof(midi + 12);
  const vib = ctx.createOscillator(), vg = ctx.createGain(); vib.frequency.value = 5.5; vg.gain.value = 4; vib.connect(vg); vg.connect(o.frequency);
  const g = ctx.createGain(); g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(0.09 * v, t + 0.02); g.gain.exponentialRampToValueAtTime(0.0001, t + len);
  const g2 = ctx.createGain(); g2.gain.value = 0.3;
  o.connect(g); o2.connect(g2); g2.connect(g); g.connect(out);
  for (const x of [o, o2, vib]) { x.start(t); x.stop(t + len + 0.05); }
}
// sections: [{ bars, prog, kick, snare, hat, bass, pad, arp, lead, fill }]
function scheduleMusic(ctx, out, t0, sections, bpm, seed) {
  _s = seed || 777;
  const beat = 60 / bpm, bar = beat * 4, st = beat / 4;
  const bus = ctx.createGain(); bus.gain.value = 1; bus.connect(out);
  // simple stereo delay for the melodic layers
  const dl = ctx.createDelay(1); dl.delayTime.value = beat * 0.75; const fb = ctx.createGain(); fb.gain.value = 0.32; const dg = ctx.createGain(); dg.gain.value = 0.35;
  dl.connect(fb); fb.connect(dl); dl.connect(dg); dg.connect(bus);
  const mel = ctx.createGain(); mel.connect(bus); mel.connect(dl);
  let t = t0, barN = 0;
  const scale = [57, 60, 62, 64, 67, 69, 72, 74, 76];
  let li = 3;
  for (const S of sections) {
    const prog = PROGS[S.prog || 'main'];
    for (let b = 0; b < S.bars; b++, barN++) {
      const ch = prog[barN % prog.length], tb = t + b * bar;
      const last = b === S.bars - 1;
      if (S.pad) pad(ctx, mel, tb, ch, bar, S.pad);
      for (let k = 0; k < 16; k++) {
        const ts = tb + k * st + (k % 2 ? st * 0.08 : 0);   // light swing
        const kp = (barN % 2) ? [0, 3, 8, 10] : [0, 7, 10];
        if (S.kick && kp.includes(k) && !(last && S.fill && k > 8)) kick(ctx, bus, ts, S.kick);
        if (S.snare && (k === 4 || k === 12)) snare(ctx, bus, ts, S.snare);
        if (S.snare && last && S.fill && k >= 12) snare(ctx, bus, ts, S.snare * (0.5 + (k - 12) * 0.15));
        if (S.hat && (k % 2 === 0 || (barN % 4 === 3 && k >= 12))) hat(ctx, bus, ts, S.hat * (k % 4 === 2 ? 1 : 0.6), k === 14 && barN % 2 === 1);
        if (S.bass && kp.includes(k)) { const nx = kp.find(q => q > k); const len = ((nx === undefined ? 16 : nx) - k) * st; bass808(ctx, bus, ts, BASS[ch[0]] || 33, len, S.bass); }
        if (S.arp) { const seq = [0, 1, 2, 1, 0, 2, 1, 2]; const n = ch[seq[k % 8]] + (k >= 8 ? 12 : 0); pluck(ctx, mel, ts, n, S.arp, (k % 2 ? 0.35 : -0.35)); }
        if (S.lead && k % 2 === 0 && (barN % 2 === 0 || k < 8)) {
          if (rnd() < 0.62) { li = Math.max(0, Math.min(scale.length - 1, li + Math.floor(rnd() * 5) - 2)); let n = scale[li]; if (k === 0) n = ch[0] + 12; lead(ctx, mel, ts, n, st * (rnd() < 0.3 ? 4 : 2), S.lead); }
        }
      }
    }
    t += S.bars * bar;
  }
  return t;
}
// ----- editing SFX -----
function whoosh(ctx, out, t, dur, v) {
  const s = ctx.createBufferSource(); s.buffer = noiseBuf(ctx);
  const f = ctx.createBiquadFilter(); f.type = 'bandpass'; f.Q.value = 1.2;
  f.frequency.setValueAtTime(300, t); f.frequency.exponentialRampToValueAtTime(4500, t + dur * 0.6); f.frequency.exponentialRampToValueAtTime(800, t + dur);
  const g = ctx.createGain(); g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(0.5 * (v || 1), t + dur * 0.55); g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
  const p = ctx.createStereoPanner(); p.pan.setValueAtTime(-0.7, t); p.pan.linearRampToValueAtTime(0.7, t + dur);
  s.connect(f); f.connect(g); g.connect(p); p.connect(out); s.start(t, rnd()); s.stop(t + dur + 0.05);
}
function impact(ctx, out, t, v) {
  v = v || 1;
  const o = ctx.createOscillator(), g = ctx.createGain();
  o.frequency.setValueAtTime(120, t); o.frequency.exponentialRampToValueAtTime(30, t + 1.2);
  env(g, t, 0.005, 0.8 * v, 1.6); o.connect(g); g.connect(out); o.start(t); o.stop(t + 1.8);
  const s = ctx.createBufferSource(); s.buffer = noiseBuf(ctx); const f = ctx.createBiquadFilter(); f.type = 'lowpass'; f.frequency.setValueAtTime(5000, t); f.frequency.exponentialRampToValueAtTime(200, t + 1);
  const sg = ctx.createGain(); env(sg, t, 0.002, 0.45 * v, 1.1); s.connect(f); f.connect(sg); sg.connect(out); s.start(t, rnd()); s.stop(t + 1.3);
}
function riser(ctx, out, t, dur, v) {
  const s = ctx.createBufferSource(); s.buffer = noiseBuf(ctx); s.loop = true;
  const f = ctx.createBiquadFilter(); f.type = 'bandpass'; f.Q.value = 3; f.frequency.setValueAtTime(400, t); f.frequency.exponentialRampToValueAtTime(7000, t + dur);
  const g = ctx.createGain(); g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(0.3 * (v || 1), t + dur); g.gain.linearRampToValueAtTime(0.0001, t + dur + 0.05);
  const o = ctx.createOscillator(); o.type = 'sawtooth'; o.frequency.setValueAtTime(110, t); o.frequency.exponentialRampToValueAtTime(880, t + dur);
  const og = ctx.createGain(); og.gain.setValueAtTime(0.0001, t); og.gain.exponentialRampToValueAtTime(0.05 * (v || 1), t + dur); og.gain.linearRampToValueAtTime(0.0001, t + dur + 0.05);
  s.connect(f); f.connect(g); g.connect(out); o.connect(og); og.connect(out); s.start(t); s.stop(t + dur + 0.1); o.start(t); o.stop(t + dur + 0.1);
}
function tick(ctx, out, t, v) {
  const o = ctx.createOscillator(); o.type = 'square'; o.frequency.value = 1800;
  const g = ctx.createGain(); env(g, t, 0.001, 0.06 * (v || 1), 0.03); o.connect(g); g.connect(out); o.start(t); o.stop(t + 0.05);
}
function cash(ctx, out, t, v) {
  [1318, 1760, 2637].forEach((f, i) => { const o = ctx.createOscillator(); o.type = 'triangle'; o.frequency.value = f; const g = ctx.createGain(); env(g, t + i * 0.07, 0.002, 0.12 * (v || 1), 0.5); o.connect(g); g.connect(out); o.start(t + i * 0.07); o.stop(t + i * 0.07 + 0.6); });
}
function tapeStop(ctx, out, t, v) {
  const o = ctx.createOscillator(); o.type = 'sawtooth'; o.frequency.setValueAtTime(220, t); o.frequency.exponentialRampToValueAtTime(30, t + 0.6);
  const f = ctx.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = 900;
  const g = ctx.createGain(); env(g, t, 0.01, 0.12 * (v || 1), 0.6); o.connect(f); f.connect(g); g.connect(out); o.start(t); o.stop(t + 0.7);
}
module.exports = { scheduleMusic, whoosh, impact, riser, tick, cash, tapeStop };
