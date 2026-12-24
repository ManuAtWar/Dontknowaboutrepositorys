// Rules of the game. No drawing in here, so it can be tested on its own.
export const REC = {
  shahi: { n: 'Shahi paneer', steps: ['tomato', 'mirch', 'garam', 'stir', 'paneer'], price: 34, at: 0 },
  dal: { n: 'Dal tadka', steps: ['dal', 'haldi', 'jeera', 'stir'], price: 24, at: 3 },
  chole: { n: 'Chole', steps: ['chana', 'dhania', 'mirch', 'stir'], price: 28, at: 5 },
  palak: { n: 'Palak paneer', steps: ['palak', 'jeera', 'namak', 'stir', 'paneer'], price: 36, at: 10 },
  aloo: { n: 'Aloo gobi', steps: ['aloo', 'haldi', 'kali', 'stir'], price: 30, at: 16 },
};
export const EXTRA = {
  roti: { n: 'Roti', price: 9, at: 1 }, lassi: { n: 'Mango lassi', price: 16, at: 2 },
  rice: { n: 'Rice', price: 13, at: 4 }, jamun: { n: 'Gulab jamun', price: 18, at: 8 },
};
export const ING = {
  tomato: 'Tomatoes', paneer: 'Paneer', dal: 'Dal', chana: 'Chickpeas', palak: 'Spinach', aloo: 'Aloo & gobi',
  haldi: 'Haldi', mirch: 'Lal mirch', dhania: 'Dhania', jeera: 'Jeera', kali: 'Kali mirch', namak: 'Namak', garam: 'Garam masala',
};
export const nameOf = k => (REC[k] || EXTRA[k]).n;
export const priceOf = k => (REC[k] || EXTRA[k]).price;
export const UPS = [
  { k: 'lassi', n: 'Mango lassi glasses', d: ['One lassi at a time', 'Pour two lassis at once', 'Pour three lassis at once'], c: [150, 440] },
  { k: 'pot', n: 'Second kadhai', d: ['One kadhai on the stove', 'Cook two curries at once'], c: [540] },
  { k: 'tawa', n: 'Bigger tawa', d: ['One roti at a time', 'Two rotis at once', 'Three rotis at once'], c: [240, 650] },
  { k: 'flame', n: 'Stronger flame', d: ['Normal flame', 'Curry cooks 20% faster', 'Curry cooks 40% faster', 'Curry cooks 55% faster'], c: [190, 480, 950] },
  { k: 'thali', n: 'Royal thali', d: ['Holds 2 curries, 4 rotis', 'Holds 3 curries, 6 rotis', 'Holds 4 curries, 8 rotis'], c: [220, 580] },
  { k: 'ladle', n: 'Magic ladle', d: ['Normal stirring', 'Stir a third less', 'Stir half as much'], c: [170, 440] },
  { k: 'safe', n: 'Heavy cast iron', d: ['Food burns quickly', 'More time before burning', 'Much more time', 'Almost never burns'], c: [150, 410, 820] },
  { k: 'rice', n: 'Bigger rice handi', d: ['One portion of rice', 'Two portions', 'Three portions'], c: [200, 510], at: 4 },
  { k: 'jamun', n: 'Sweet counter', d: ['Two gulab jamun bowls', 'Three bowls', 'Four bowls, made faster'], c: [270, 610], at: 8 },
  { k: 'knife', n: 'Sharper knife', d: ['Prep makes 2 portions', 'Prep makes 3 portions', 'Prep makes 4 portions'], c: [150, 400] },
  { k: 'hands', n: 'Strong hands', d: ['One ata makes 4 rotis', 'One ata makes 6, less kneading', 'One ata makes 8, even less kneading'], c: [150, 380], at: 1 },
  { k: 'recipe', n: 'Grandma’s recipes', d: ['Normal prices', 'Earn 10% more', 'Earn 20% more', 'Earn 30% more'], c: [310, 710, 1360] },
  { k: 'decor', n: 'Festive kitchen', d: ['A few diyas', 'Guests wait 12% longer', 'Guests wait 24% longer', 'Guests wait 36% longer'], c: [260, 600, 1190] },
];
// Work done by hand at the prep table before an ingredient can be used.
export const PREP = {
  tomato: { n: 'Tamatar katna', how: 'Swipe across the tomato to cut it', type: 'cut', moves: 6 },
  paneer: { n: 'Paneer katna', how: 'Swipe to cut the paneer into cubes', type: 'cut', moves: 6 },
  palak: { n: 'Palak katna', how: 'Swipe to chop the spinach', type: 'cut', moves: 6 },
  aloo: { n: 'Sabzi katna', how: 'Swipe to cut the potato and gobi', type: 'cut', moves: 7 },
  dal: { n: 'Dal dhona', how: 'Swirl round and round until the water is clear', type: 'wash', moves: 1 },
  chana: { n: 'Chana dhona', how: 'Swirl round and round until the water is clear', type: 'wash', moves: 1 },
  garam: { n: 'Masala kootna', how: 'Tap, tap, tap to pound the spices', type: 'pound', moves: 7, at: 2 },
  ata: { n: 'Ata goondna', how: 'Push and pull the dough until it is smooth', type: 'knead', moves: 1 },
  belna: { n: 'Roti belna', how: 'Roll up and down until the roti is round', type: 'roll', moves: 1 },
};
export const stockName = k => PREP[k].type === 'cut' ? 'cut' : PREP[k].type === 'wash' ? 'washed' : 'pounded';
export const LEVELS = 24;
const NAMES = ['Meera', 'Rohan', 'Anaya', 'Kabir', 'Priya', 'Arjun', 'Leela', 'Dev', 'Nani ji', 'Vikram', 'Sara', 'Imran', 'Tara', 'Dada ji', 'Zoya', 'Neel'];
export const unlocked = i => [...Object.entries(REC), ...Object.entries(EXTRA)].filter(([, v]) => v.at <= i).map(e => e[0]);
export const newAt = i => [...Object.entries(REC), ...Object.entries(EXTRA)].filter(([, v]) => v.at === i).map(e => e[0]);
const rngOf = s => () => { s |= 0; s = s + 0x6D2B79F5 | 0; let t = Math.imul(s ^ s >>> 15, 1 | s); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };

export function newGame(i, up) {
  const r = rngOf(i * 977 + 13), have = unlocked(i), cur = have.filter(k => REC[k]), ext = have.filter(k => EXTRA[k]), fresh = newAt(i);
  const n = 5 + Math.round(i * .45), guests = [];
  let base = 0;
  for (let g = 0; g < n; g++) {
    const items = {}, cnt = 1 + (i > 0 && r() < .35 + i * .03 ? 1 : 0) + (i > 3 && r() < i * .032 ? 1 : 0);
    const add = k => { items[k] = k === 'roti' ? 1 + (r() < .55) + (i > 8 && r() < .3) : k === 'lassi' ? 1 + (i > 3 && r() < .35) + (i > 7 && r() < .3) : 1; };
    if (g % 2 === 0 && fresh.length) add(fresh[0]);
    else if (r() < .75 || !ext.length) add(cur[r() * cur.length | 0]);
    let guard = 0;
    while (Object.keys(items).length < cnt && ext.length && guard++ < 20) add(ext[r() * ext.length | 0]);
    if (!Object.keys(items).length) add(ext[r() * ext.length | 0]);
    for (const k in items) base += items[k] * priceOf(k);
    guests.push({ name: NAMES[(g * 5 + i * 3) % NAMES.length], look: (g * 5 + i * 3) % NAMES.length, items });
  }
  const G = {
    i, up, have, t: 0, guests, n, next: 0, wait: 1, tickets: [null, null, null], pots: [], rotis: [], stack: 0, bowls: [], glasses: [],
    pouring: false, work: null, peda: 0, prep: { tomato: 0, paneer: 0, palak: 0, aloo: 0, dal: 0, chana: 0, garam: i < PREP.garam.at ? 99 : 0 }, rice: { n: 0, t: -1 }, jamun: { n: 0, t: 0 }, coins: 0, combo: 0, comboT: 0, served: 0, lost: 0, burnt: 0, over: false, ev: [],
    gap: Math.max(7, 16 - i * .42), pat: Math.max(48, 92 - i * 1.9) * (1 + .12 * up.decor), goal: [.6, 1, 1.26].map(q => Math.round(base * q / 5) * 5),
    cook: 5 * [1, .8, .6, .45][up.flame], safe: [9, 13, 19, 45][up.safe], stirHand: [1, .75, .55][up.hands], stirNeed: [1, .67, .5][up.ladle],
    capB: 2 + up.thali, capR: 4 + 2 * up.thali, capJ: 2 + up.jamun,
  };
  for (let p = 0; p <= up.pot; p++) G.pots.push({ rec: null, step: 0, stir: 0, t: 0, st: 'empty', left: 0 });
  for (let p = 0; p <= up.tawa; p++) G.rotis.push(null);
  for (let p = 0; p <= up.lassi; p++) G.glasses.push(0);
  G.jamun.n = have.includes('jamun') ? G.capJ : 0;
  return G;
}
const say = (G, t, d) => G.ev.push({ t, ...d });
export const nextStep = p => p.st === 'prep' ? REC[p.rec].steps[p.step] : null;

export function stockOf(G, k) {
  if (REC[k]) return G.bowls.filter(b => b === k).length;
  return k === 'roti' ? G.stack : k === 'lassi' ? G.glasses.filter(f => f >= 1).length : k === 'rice' ? G.rice.n : G.jamun.n;
}
function take(G, k) {
  if (REC[k]) G.bowls.splice(G.bowls.indexOf(k), 1);
  else if (k === 'roti') G.stack--;
  else if (k === 'lassi') G.glasses[G.glasses.findIndex(f => f >= 1)] = 0;
  else if (k === 'rice') G.rice.n--;
  else G.jamun.n--;
}
export const canServe = (G, tk) => !!tk && tk.st === 'wait' && Object.keys(tk.need).some(k => tk.need[k] > 0 && stockOf(G, k) > 0);

function advance(G, pi) {
  const p = G.pots[pi], s = REC[p.rec].steps;
  p.step++;
  if (p.step >= s.length) { p.st = 'simmer'; p.t = 0; say(G, 'simmer', { pi }); }
}
export function stir(G, pi, amt) {
  const p = G.pots[pi]; if (!p) return false;
  if (nextStep(p) === 'stir') { p.stir += amt / G.stirNeed; if (p.stir >= 1) { p.stir = 1; advance(G, pi); say(G, 'good', { id: 'pot' + pi }); } return true; }
  if (p.st === 'simmer') { p.t += amt * .8; return true; }
  return p.st === 'prep';
}
export function pour(G, on) {
  if (on && !G.have.includes('lassi')) return;
  if (on && G.glasses.every(f => f >= 1)) { say(G, 'no', { id: 'lassi', m: 'Glasses are full' }); return; }
  G.pouring = on;
  if (!on) {
    let ok = 0;
    G.glasses.forEach((f, j) => { if (f >= .74 && f < 1) { G.glasses[j] = 1; ok++; } });
    if (ok) say(G, 'good', { id: 'lassi', m: ok > 1 ? ok + ' lassis!' : 'Perfect pour!' });
  }
}
// ---------- the prep table ----------
const begin = (G, k) => { G.work = { k, p: 0, n: 0 }; G.pouring = false; say(G, 'work', { k }); return true; };
export const dropWork = G => { G.work = null; };
// amt 1 = one full move (a cut, a tap); washing, kneading and rolling send small parts of the whole job.
export function work(G, amt) {
  const w = G.work; if (!w) return false; const P = PREP[w.k];
  w.p = Math.min(1, w.p + amt / P.moves / (P.type === 'knead' ? G.stirHand : 1)); w.n++;
  if (w.p < .999) return true;
  G.work = null; let made = 2 + G.up.knife;
  if (w.k === 'ata') G.peda = made = 4 + 2 * G.up.hands;
  else if (w.k === 'belna') { made = 0; G.rotis.forEach((q, j) => { if (!q && G.peda > 0 && made < w.max) { G.rotis[j] = { st: 'a', t: 0, side: 0 }; G.peda--; made++; } }); }
  else G.prep[w.k] = made = made + (w.k === 'garam' ? 2 : 0);
  say(G, 'made', { k: w.k, made }); return true;
}
// Tap on a station. Returns true when something happened.
export function act(G, id) {
  if (G.over || G.work && !id.startsWith('tk')) return false;
  const no = m => { say(G, 'no', { id, m }); return false; };
  if (id.startsWith('tk')) return serve(G, +id[2]);
  if (id.startsWith('pot')) {
    const pi = +id[3], p = G.pots[pi]; if (!p) return false;
    if (p.st === 'burnt') { p.st = 'empty'; p.rec = null; say(G, 'clear', { id }); return true; }
    if (p.st === 'ready') {
      if (G.bowls.length >= G.capB) return no('Thali is full');
      G.bowls.push(p.rec); p.left--; p.t = 0; p.calm = true; say(G, 'scoop', { pi, k: p.rec });
      if (!p.left) { p.st = 'empty'; p.rec = null; }
      return true;
    }
    if (p.st === 'empty') return no('Add an ingredient first');
    return stir(G, pi, .2);
  }
  if (id.startsWith('roti')) {
    const j = +id[4], q = G.rotis[j]; if (!q) return id === 'roti0' ? act(G, 'dough') : false;
    if (q.st === 'burnt') { G.rotis[j] = null; say(G, 'clear', { id }); return true; }
    if (q.st === 'flip') { q.st = 'b'; q.t = 0; q.side = 1; say(G, 'flip', { j }); return true; }
    if (q.st === 'ready') {
      if (G.stack >= G.capR) return no('Roti stack is full');
      G.rotis[j] = null; G.stack++; say(G, 'roti', { j }); return true;
    }
    return no('Not yet, still cooking');
  }
  if (id === 'dough') {
    if (!G.peda) return begin(G, 'ata');
    const free = G.rotis.filter(q => !q).length; if (!free) return no('Tawa is full');
    const want = G.tickets.reduce((a, t) => a + (t && t.st === 'wait' && t.need.roti || 0), 0) - G.stack - (G.rotis.length - free);
    begin(G, 'belna'); G.work.max = Math.max(1, Math.min(free, G.peda, Math.max(1, want))); return true;
  }
  if (id === 'rice') {
    if (G.rice.n > 0) return no('Rice is ready');
    if (G.rice.t >= 0) return no('Still steaming');
    G.rice.t = 0; say(G, 'ricego', {}); return true;
  }
  if (id === 'jamun') return no(G.jamun.n ? 'Tap an order to serve' : 'More are coming');
  if (id.startsWith('bowl')) {
    const j = +id[4], k = G.bowls[j]; if (!k) return false;
    const w = G.tickets.findIndex(t => t && t.st === 'wait' && t.need[k] > 0);
    if (w >= 0) return serve(G, w);
    if (G.binAsk === k && G.t - G.binT < 2.5) { G.bowls.splice(j, 1); G.binAsk = null; say(G, 'clear', { id }); return true; }
    G.binAsk = k; G.binT = G.t; return no('Tap again to throw away');
  }
  if (ING[id]) {
    let pi = G.pots.findIndex(p => nextStep(p) === id);
    if (id in G.prep && !G.prep[id]) return begin(G, id);
    if (pi >= 0) { if (id in G.prep) G.prep[id]--; advance(G, pi); say(G, 'add', { id, pi }); return true; }
    const rec = Object.keys(REC).find(k => REC[k].steps[0] === id);
    if (rec) {
      pi = G.pots.findIndex(p => p.st === 'empty'); if (pi < 0) return no('Kadhai is busy');
      G.prep[id]--;
      Object.assign(G.pots[pi], { rec, step: 1, stir: 0, t: 0, st: 'prep', left: 2, calm: false }); say(G, 'add', { id, pi }); return true;
    }
    const w = G.pots.map(nextStep).find(Boolean);
    return no(w ? w === 'stir' ? 'Stir the kadhai now' : 'Needs ' + ING[w] : 'Start with a main ingredient');
  }
  return false;
}
function serve(G, j) {
  const tk = G.tickets[j]; if (!canServe(G, tk)) { if (tk && tk.st === 'wait') say(G, 'no', { id: 'tk' + j, m: 'Nothing ready yet' }); return false; }
  const got = []; let pay = 0;
  for (const k in tk.need) while (tk.need[k] > 0 && stockOf(G, k) > 0) { take(G, k); tk.need[k]--; got.push(k); pay += priceOf(k) * (1 + .1 * G.up.recipe); }
  pay = Math.round(pay); tk.paid += pay; G.coins += pay;
  const done = Object.values(tk.need).every(v => !v); let tip = 0;
  if (done) {
    G.combo = G.comboT > 0 ? Math.min(6, G.combo + 1) : 1; G.comboT = 14;
    tip = Math.round(tk.paid * .4 * Math.max(0, tk.pat / tk.max)) + (G.combo - 1) * 4;
    G.coins += tip; G.served++; tk.st = 'happy'; tk.t = 0;
  } else tk.pat = Math.min(tk.max, tk.pat + tk.max * .15);
  say(G, 'serve', { j, got, pay, tip, done, combo: G.combo }); return true;
}
export function step(G, dt) {
  if (G.over) return;
  G.t += dt; G.comboT -= dt; if (G.comboT <= 0) G.combo = 0;
  G.wait -= dt;
  const free = G.tickets.indexOf(null);
  if (G.next < G.n && free >= 0 && (G.wait <= 0 || G.tickets.every(t => !t))) {
    const g = G.guests[G.next++];
    G.tickets[free] = { ...g, need: { ...g.items }, pat: G.pat, max: G.pat, st: 'wait', t: 0, paid: 0, id: G.next };
    G.wait = G.gap; say(G, 'guest', { j: free });
  }
  // while your hands are busy, guests are more patient and nothing burns
  const calm = G.work ? .5 : 1, hot = G.work ? 0 : dt;
  G.tickets.forEach((t, j) => {
    if (!t) return; t.t += dt;
    if (t.st === 'wait') { t.pat -= dt * calm; if (t.pat <= 0) { t.st = 'sad'; t.t = 0; G.lost++; G.combo = 0; say(G, 'left', { j }); } }
    else if (t.t > 1.1) G.tickets[j] = null;
  });
  G.pots.forEach((p, pi) => {
    if (p.st === 'simmer') { p.t += dt; if (p.t >= G.cook) { p.st = 'ready'; p.t = 0; say(G, 'ready', { id: 'pot' + pi }); } }
    else if (p.st === 'ready' && !p.calm) { p.t += hot; if (p.t > G.safe + 5) { p.st = 'burnt'; G.burnt++; say(G, 'burn', { id: 'pot' + pi }); } }
  });
  G.rotis.forEach((q, j) => {
    if (!q || q.st === 'burnt') return; q.t += q.st === 'flip' || q.st === 'ready' ? hot : dt;
    if (q.st === 'a' && q.t > 3) { q.st = 'flip'; q.t = 0; say(G, 'ding', { id: 'roti' + j }); }
    else if (q.st === 'b' && q.t > 2.5) { q.st = 'ready'; q.t = 0; say(G, 'ready', { id: 'roti' + j }); }
    else if ((q.st === 'flip' || q.st === 'ready') && q.t > G.safe) { q.st = 'burnt'; G.burnt++; say(G, 'burn', { id: 'roti' + j }); }
  });
  if (G.pouring) {
    let spill = false;
    G.glasses.forEach((f, j) => { if (f < 1) { f += dt * .62; if (f >= 1.12) { f = 0; spill = true; } G.glasses[j] = f < 1 ? f : f === 0 ? 0 : Math.min(f, .999); if (f >= 1) { G.over1 = (G.over1 || 0) + dt; if (G.over1 > .28) { spill = true; } } } });
    if (spill) { G.glasses = G.glasses.map(f => f >= 1 ? f : 0); G.pouring = false; G.over1 = 0; say(G, 'spill', { id: 'lassi' }); }
  } else G.over1 = 0;
  if (G.rice.t >= 0) { G.rice.t += dt; if (G.rice.t > 7) { G.rice.t = -1; G.rice.n = 1 + G.up.rice; say(G, 'ready', { id: 'rice' }); } }
  if (G.have.includes('jamun') && G.jamun.n < G.capJ) { G.jamun.t += dt; if (G.jamun.t > (G.up.jamun > 1 ? 6 : 10)) { G.jamun.t = 0; G.jamun.n++; } }
  if (G.next >= G.n && G.tickets.every(t => !t)) { G.over = true; say(G, 'end', {}); }
}
export const starsOf = G => G.goal.filter(g => G.coins >= g).length;
// The most useful next move: used for the glowing hints and by the tests.
export function best(G) {
  if (G.work) return 'work';
  const need = {}; G.tickets.forEach(t => { if (t && t.st === 'wait') for (const k in t.need) need[k] = (need[k] || 0) + t.need[k]; });
  let j = G.pots.findIndex(p => p.st === 'burnt'); if (j >= 0) return 'pot' + j;
  j = G.rotis.findIndex(q => q && q.st === 'burnt'); if (j >= 0) return 'roti' + j;
  const s = G.tickets.map((t, k) => [t, k]).filter(e => canServe(G, e[0])).sort((a, b) => a[0].pat - b[0].pat); if (s.length) return 'tk' + s[0][1];
  j = G.rotis.findIndex(q => q && (q.st === 'flip' || q.st === 'ready' && G.stack < G.capR)); if (j >= 0) return 'roti' + j;
  j = G.pots.findIndex(p => p.st === 'ready' && need[p.rec] > 0); if (j >= 0) return G.bowls.length < G.capB ? 'pot' + j : 'bowl0';
  for (let k = 0; k < G.pots.length; k++) { const n = nextStep(G.pots[k]); if (n) return n === 'stir' ? 'stir' + k : n; }
  if ((need.lassi || 0) > stockOf(G, 'lassi') && G.glasses.some(f => f < 1)) return 'lassi';
  if ((need.roti || 0) > G.stack + G.rotis.filter(Boolean).length && G.rotis.includes(null)) return 'dough';
  if ((need.rice || 0) > G.rice.n && G.rice.t < 0 && !G.rice.n) return 'rice';
  const want = Object.keys(REC).filter(k => (need[k] || 0) > G.pots.reduce((a, p) => a + (p.rec === k ? p.left : 0), 0) + stockOf(G, k));
  if (want.length) {
    if (G.pots.some(p => p.st === 'empty')) return REC[want[0]].steps[0];
    j = G.pots.findIndex(p => p.st === 'ready'); if (j >= 0) return G.bowls.length < G.capB ? 'pot' + j : 'bowl0';
  }
  return null;
}
