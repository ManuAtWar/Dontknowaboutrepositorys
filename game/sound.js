// All sound is made live: sizzle, taps, coins and a soft sitar-and-tabla tune.
let ac, master, mus, sfxG, siz, por, noise;
export const mute = { music: false, sfx: false };
export function wake() {
  if (ac) { if (ac.state !== 'running') ac.resume().catch(() => {}); return; }
  const AC = window.AudioContext || window.webkitAudioContext; if (!AC) return;
  ac = new AC(); master = ac.createDynamicsCompressor(); master.connect(ac.destination);
  mus = ac.createGain(); mus.gain.value = mute.music ? 0 : .5; mus.connect(master); sfxG = ac.createGain(); sfxG.gain.value = mute.sfx ? 0 : .8; sfxG.connect(master);
  noise = ac.createBuffer(1, ac.sampleRate * 2, ac.sampleRate); const d = noise.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = (Math.random() * 2 - 1) * (Math.random() < .004 ? 2.2 : .5);
  siz = loop(5200, .7, 'bandpass'); por = loop(900, 2, 'bandpass'); next = ac.currentTime + .1; setInterval(music, 90);
}
function loop(f, q, type) { const s = ac.createBufferSource(), b = ac.createBiquadFilter(), g = ac.createGain(); s.buffer = noise; s.loop = true; b.type = type; b.frequency.value = f; b.Q.value = q; g.gain.value = 0; s.connect(b).connect(g).connect(sfxG); s.start(); return g.gain; }
export function heat(n, pour) { if (!ac) return; siz.setTargetAtTime(Math.min(.3, n * .085), ac.currentTime, .15); por.setTargetAtTime(pour ? .5 : 0, ac.currentTime, .05); }
export function setMute() { if (!ac) return; mus.gain.value = mute.music ? 0 : .5; sfxG.gain.value = mute.sfx ? 0 : .8; }
export const sleep = on => { if (ac) (on ? ac.suspend() : ac.resume()).catch(() => {}); };
function tone(f, t, d, v, type = 'sine', to = f, out = sfxG) { const o = ac.createOscillator(), g = ac.createGain(); o.type = type; o.frequency.setValueAtTime(f, t); o.frequency.exponentialRampToValueAtTime(to, t + d); g.gain.setValueAtTime(.0001, t); g.gain.exponentialRampToValueAtTime(v, t + .008); g.gain.exponentialRampToValueAtTime(.0001, t + d); o.connect(g).connect(out); o.start(t); o.stop(t + d + .02); }
function hiss(t, d, v, f) { const s = ac.createBufferSource(), b = ac.createBiquadFilter(), g = ac.createGain(); s.buffer = noise; b.type = 'bandpass'; b.frequency.value = f; g.gain.setValueAtTime(v, t); g.gain.exponentialRampToValueAtTime(.0001, t + d); s.connect(b).connect(g).connect(sfxG); s.start(t, Math.random()); s.stop(t + d); }
export function sfx(k) {
  if (!ac || mute.sfx) return; const t = ac.currentTime;
  ({ chop: () => { tone(190, t + .06, .07, .4, 'square', 80); hiss(t + .05, .07, .9, 3000); }, pound: () => { tone(620, t + .07, .35, .2, 'triangle', 590); tone(120, t + .06, .12, .5, 'sine', 60); }, wash: () => hiss(t, .4, .5, 1100), knead: () => { tone(110, t, .2, .3, 'sine', 70); hiss(t, .18, .2, 500); }, roll: () => { tone(95, t, .22, .25, 'sine', 80); hiss(t, .25, .18, 800); }, tap: () => tone(520, t, .08, .2, 'triangle', 760), add: () => { tone(230, t + .4, .12, .3, 'sine', 90); hiss(t + .42, .7, .7, 4800); }, spice: () => { hiss(t, .18, .25, 7500); hiss(t + .5, .6, .5, 5200); }, no: () => { tone(210, t, .12, .22, 'square', 170); }, ready: () => { [784, 988, 1175].forEach((f, i) => tone(f, t + i * .09, .5, .2)); }, ding: () => { tone(1320, t, .5, .22); }, good: () => { tone(660, t, .16, .22, 'triangle'); tone(990, t + .09, .25, .22, 'triangle'); }, flip: () => { tone(300, t, .22, .2, 'sine', 800); hiss(t + .4, .5, .7, 4600); }, coin: () => { tone(1568, t, .1, .18); tone(2093, t + .08, .35, .18); }, happy: () => [523, 659, 784, 1047].forEach((f, i) => tone(f, t + i * .07, .3, .18, 'triangle')), burn: () => { tone(300, t, .5, .25, 'sawtooth', 90); hiss(t, 1, .6, 1500); }, sad: () => { tone(392, t, .25, .2, 'triangle', 330); tone(294, t + .22, .5, .2, 'triangle', 220); }, guest: () => { tone(1047, t, .5, .1); tone(1397, t + .12, .6, .1); }, spill: () => { hiss(t, .5, .8, 700); tone(260, t, .3, .2, 'sine', 90); }, win: () => [523, 659, 784, 1047, 1319, 1568].forEach((f, i) => tone(f, t + i * .11, .6, .2, 'triangle')) }[k] || (() => {}))();
}
let next = 0, bar = 0; const RAGA = [0, 2, 4, 7, 9, 12, 14, 16], TUNE = [[2, , 3, , 4, 3, 2, 1], [0, , 2, , 3, , , ,], [4, , 5, 4, 3, , 2, 3], [1, , 2, 1, 0, , , ,], [5, , 6, , 7, 6, 5, 4], [3, 4, 5, , 4, , , ,], [4, 3, 2, , 3, 2, 1, ,], [0, , 1, 2, 0, , , ,]];
function pluck(f, t, v) { const o = ac.createOscillator(), b = ac.createBiquadFilter(), g = ac.createGain(); o.type = 'sawtooth'; o.frequency.setValueAtTime(f * 1.02, t); o.frequency.exponentialRampToValueAtTime(f, t + .06); b.type = 'lowpass'; b.Q.value = 6; b.frequency.setValueAtTime(f * 7, t); b.frequency.exponentialRampToValueAtTime(f * 1.3, t + .5); g.gain.setValueAtTime(.0001, t); g.gain.exponentialRampToValueAtTime(v, t + .006); g.gain.exponentialRampToValueAtTime(.0001, t + .85); o.connect(b).connect(g).connect(mus); o.start(t); o.stop(t + .9); }
function music() {
  if (ac.state !== 'running' || mute.music) { next = ac.currentTime + .1; return; } if (next < ac.currentTime) next = ac.currentTime + .05;
  while (next < ac.currentTime + .3) {
    const e = .23, n = TUNE[bar >> 3 & 7][bar & 7], root = 196; if (n !== undefined) pluck(root * 2 ** (RAGA[n] / 12), next, .13);
    if (bar % 8 === 0) { tone(root / 2, next, 1.8, .16, 'triangle', root / 2, mus); tone(root * .75, next, 1.8, .06, 'triangle', root * .75, mus); }
    if ([0, 3, 6].includes(bar % 8)) tone(150, next, .28, .32, 'sine', 72, mus); if ([2, 4, 5, 7].includes(bar % 8)) tone(420, next, .07, .1, 'sine', 380, mus);
    next += e; bar++;
  }
}
