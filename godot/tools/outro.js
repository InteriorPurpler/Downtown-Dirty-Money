const fs=require('fs');
const {OfflineAudioContext}=require('node-web-audio-api');
const html=fs.readFileSync('/home/user/Downtown-Dirty-Money/index.html','utf8').split('\n');
const code=html.slice(194,296).join('\n');
const OutroMusic=eval(code.replace(/^const OutroMusic = /,'').replace(/;\s*$/,''));
(async()=>{
  const SR=44100, END=OutroMusic.LEN, t0=0.03, v=0.42;
  const ctx=new OfflineAudioContext(2, Math.ceil(SR*(END+0.2)), SR);
  const out=ctx.createGain();
  out.gain.setValueAtTime(0.0001,t0); out.gain.exponentialRampToValueAtTime(v,t0+0.04);
  out.gain.setValueAtTime(v,t0+END-0.9); out.gain.linearRampToValueAtTime(0.0001,t0+END);
  out.connect(ctx.destination);
  OutroMusic.play(ctx,out,t0,0);
  const buf=await ctx.startRendering();
  const L=buf.getChannelData(0),R=buf.getChannelData(1),n=L.length;
  const b=Buffer.alloc(44+n*4);
  b.write('RIFF',0);b.writeUInt32LE(36+n*4,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(2,22);
  b.writeUInt32LE(SR,24);b.writeUInt32LE(SR*4,28);b.writeUInt16LE(4,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(n*4,40);
  let peak=0;
  for(let i=0;i<n;i++){peak=Math.max(peak,Math.abs(L[i]),Math.abs(R[i]));b.writeInt16LE(Math.max(-32768,Math.min(32767,Math.round(L[i]*32767))),44+i*4);b.writeInt16LE(Math.max(-32768,Math.min(32767,Math.round(R[i]*32767))),46+i*4);}
  fs.writeFileSync('/home/user/Downtown-Dirty-Money/godot/assets/audio/outro.wav',b);
  console.log('ok',n/SR,'peak',peak);
})();
