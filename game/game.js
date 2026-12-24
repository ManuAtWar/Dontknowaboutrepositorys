import * as L from './logic.js';
import * as S from './scene.js';
import * as A from './sound.js';
import * as P from './prep.js';

// The three letters shown after each kitchen is finished. They can also be changed in the game under "Love notes".
const NOTES = [
  'Divya,\n\nEvery home smells better with you in it. This little kitchen is for you.',
  'Divya,\n\nWherever the road goes, I want to stop and eat with you.',
  'Divya,\n\nThis palace is yours. Shahi paneer for the queen of my kitchen, and of my heart.',
];
const CH = [['Home kitchen', 'Sunset in the city', '#1b6f6e'], ['Highway dhaba', 'Fields and fresh rotis', '#b94d26'], ['Divya’s palace', 'Her own dream restaurant', '#6d123e']];
const $ = s => document.querySelector(s), ui = $('#ui'), hud = $('#hud'), tags = $('#tags'), fly = $('#fly');
const esc = s => String(s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

// ---------- saved progress ----------
const KEY = 'divya-kitchen-1';
let D = { coins: 0, stars: Array(L.LEVELS).fill(0), up: {}, notes: [...NOTES], music: true, sfx: true, seen: [] };
try { const o = JSON.parse(localStorage.getItem(KEY)); if (o) D = { ...D, ...o }; } catch {}
L.UPS.forEach(u => D.up[u.k] ??= 0);
const save = () => { try { localStorage.setItem(KEY, JSON.stringify(D)); } catch {} };
A.mute.music = !D.music; A.mute.sfx = !D.sfx;
const open = i => i === 0 || D.stars[i - 1] > 0;

// ---------- drawings ----------
const star = on => `<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 1.8l3.1 6.6 7.1.9-5.2 5 1.3 7.2L12 18l-6.3 3.5L7 14.3l-5.2-5 7.1-.9z" fill="${on ? '#ffb51c' : '#e3d3c2'}" stroke="${on ? '#b86a05' : '#c4ae9a'}" stroke-width="1.3" stroke-linejoin="round"/></svg>`;
const coin = '<i class="coin-i"></i>';
const DIVYA = `<svg class="who" viewBox="0 0 200 200" role="img" aria-label="Divya, the chef"><defs><clipPath id="k"><circle cx="100" cy="100" r="100"/></clipPath></defs><g clip-path="url(#k)"><rect width="200" height="200" fill="#f7a93b"/><circle cx="100" cy="92" r="78" fill="#ffc766"/>
<path d="M48 92C44 40 74 22 102 22s58 20 53 72c-2 26 8 48 4 72-20 12-100 12-116 0-4-26 8-46 5-74z" fill="#2a1512"/>
<path d="M22 204c2-36 34-46 56-50h44c24 4 54 14 56 50z" fill="#c2255c"/><path d="M80 150l20 26 20-26 8 6-28 40-28-40z" fill="#f3c066"/><path d="M85 128h30v28c-8 12-22 12-30 0z" fill="#c98a5e"/><path d="M85 138c10 9 22 8 30 0v9c-9 8-21 8-30 0z" fill="#a96a42" opacity=".55"/>
<path d="M62 86c0-34 18-46 38-46s38 12 38 46c0 32-20 54-38 54S62 118 62 86z" fill="#dba274"/>
<path d="M60 92c-3-38 16-56 42-56 24 0 42 18 38 56-6-24-20-38-38-42-20 6-36 18-42 42z" fill="#2a1512"/><path d="M100 36v16" stroke="#c2255c" stroke-width="3"/>
<path d="M72 80q9-7 19-2M109 78q10-5 19 2" stroke="#2a1512" stroke-width="3.4" fill="none" stroke-linecap="round"/>
<g fill="#fff"><ellipse cx="82" cy="91" rx="9" ry="6.6"/><ellipse cx="118" cy="91" rx="9" ry="6.6"/></g><circle cx="82.500" cy="91" r="5.6" fill="#3b1a10"/><circle cx="117.500" cy="91" r="5.600" fill="#3b1a10"/><circle cx="84.500" cy="89" r="1.900" fill="#fff"/><circle cx="119.500" cy="89" r="1.900" fill="#fff"/>
<path d="M72 89q9-9 20-1M108 88q11-8 20 1" stroke="#1c0b08" stroke-width="3" fill="none" stroke-linecap="round"/>
<circle cx="100" cy="73" r="3.300" fill="#c2142f"/><path d="M100 92q-4 12 1 14" stroke="#a96a42" stroke-width="2.400" fill="none" stroke-linecap="round"/>
<path d="M84 114q16 15 32 0-16 4-32 0z" fill="#fff" stroke="#b3283e" stroke-width="3.400" stroke-linejoin="round"/><ellipse cx="73" cy="106" rx="8" ry="5" fill="#ee7a63" opacity=".45"/><ellipse cx="127" cy="106" rx="8" ry="5" fill="#ee7a63" opacity=".45"/>
<g fill="#ffd35c" stroke="#b97a10"><circle cx="60" cy="108" r="4.500"/><path d="M53 114h14l-7 12z"/><circle cx="140" cy="108" r="4.500"/><path d="M133 114h14l-7 12z"/></g>
<path d="M58 44c-10-30 10-34 20-26 6-16 38-16 44 0 14-8 30 0 18 28-24-10-56-10-82-2z" fill="#fffaf0" stroke="#e6cfb0" stroke-width="2"/><path d="M58 44c26-9 58-9 82 1l-2 11c-24-9-52-9-78 0z" fill="#f3e3cc"/></g></svg>`;
const SK = ['#e0ac82', '#c98a5e', '#a8683f', '#d79a6e'], HR = ['#241310', '#3a1d12', '#1b1b22', '#c9c4bf'], CL = ['#e0672a', '#2a7f8f', '#a3204f', '#5b7f2a', '#6a4aa8', '#d99a1c'];
function face(i, m) {
  const f = [0, 2, 4, 6, 8, 10, 12, 14].includes(i), old = i === 8 || i === 13, s = SK[i % 4], h = old ? HR[3] : HR[i % 3], c = CL[i % 6];
  const mouth = m > .55 ? 'M24 41q8 8 16 0' : m > .28 ? 'M25 43h14' : 'M24 46q8-8 16 0';
  return `<svg viewBox="0 0 64 64" aria-hidden="true">${f ? `<path d="M12 30C10 8 54 8 52 30l3 24H9z" fill="${h}"/>` : ''}<path d="M6 66c2-14 14-16 26-16s24 2 26 16z" fill="${c}"/><rect x="26" y="42" width="12" height="13" rx="5" fill="${s}"/><ellipse cx="32" cy="31" rx="16" ry="18" fill="${s}"/>${i === 11 ? `<path d="M14 26C12 6 52 6 50 26 40 16 24 16 14 26z" fill="${c}"/>` : `<path d="M15 29C12 8 52 8 49 29 46 18 ${f ? '40 17 32 17 24 17 18 20' : '36 22 26 17 22 18 17 22'} 15 29z" fill="${h}"/>`}<circle cx="25.500" cy="31" r="2.400" fill="#24120c"/><circle cx="38.500" cy="31" r="2.400" fill="#24120c"/><path d="M21 ${m < .28 ? '24l8 3' : '26q4-3 8-1'}M43 ${m < .28 ? '24l-8 3' : '26q-4-3-8-1'}" stroke="${old ? '#8d857f' : '#24120c'}" stroke-width="2" fill="none" stroke-linecap="round"/>${f ? '<circle cx="32" cy="22" r="1.700" fill="#c2142f"/>' : i % 3 === 1 || old ? `<path d="M23 39q9-5 18 0-9-1-18 0z" fill="${h}" stroke="${h}" stroke-width="2"/>` : ''}<path d="${mouth}" stroke="#8c2f22" stroke-width="2.600" fill="none" stroke-linecap="round"/></svg>`;
}

// ---------- name tags ----------
const T = {};
function tag(id, name, sub) {
  let t = T[id]; if (!t) { const e = document.createElement('div'); e.innerHTML = '<span></span><small></small><div class="bar"><u></u></div>'; tags.append(e); t = T[id] = { e, n: e.children[0], s: e.children[1], b: e.children[2], u: e.children[2].firstChild, k: '' }; }
  t.n.textContent = name; t.s.textContent = sub || ''; t.s.hidden = !sub; t.b.hidden = true; t.e.className = 'tag'; t.k = ''; place(id); return t;
}
function place(id) { const t = T[id], s = S.ST[id]; if (!t || !s) return; const [x, y] = S.proj(s.tag); const w = t.e.offsetWidth, W = tags.clientWidth; t.e.style.transform = `translate(${Math.round(Math.max(3, Math.min(W - w - 3, x - w / 2)))}px,${Math.round(y - t.e.offsetHeight)}px)`; }
function dyn(id, name, sub, cls, bar) { const t = T[id] || tag(id, name, sub), k = name + sub + cls; if (t.k !== k) { t.n.textContent = name; t.s.textContent = sub || ''; t.s.hidden = !sub; t.e.className = 'tag ' + cls; t.b.hidden = bar == null; t.k = k; place(id); } if (bar != null) { t.u.style.width = Math.round(bar * 100) + '%'; t.u.style.background = cls === 'bad' ? '#ff5a2d' : bar > .99 ? '#2f9a45' : '#f2a010'; } }
const SUBS = { haldi: 'turmeric', mirch: 'red chilli', dhania: 'coriander', jeera: 'cumin', kali: 'black pepper', namak: 'salt', garam: 'spice mix' };
const spices = Object.keys(SUBS);
function makeTags() { const small = S.unit() < 78; tags.className = S.unit() < 45 ? 'tiny' : ''; tags.innerHTML = ''; for (const k in T) delete T[k]; for (const id in S.ST) { if (!S.ST[id].on) continue; if (L.ING[id]) tag(id, small ? L.ING[id].replace(/ (mirch|masala|& gobi)$/, '') : L.ING[id], small ? '' : SUBS[id]); if (T[id]) T[id].base = T[id].n.textContent; } }
const placeAll = () => { for (const id in T) place(id); };
addEventListener('resize', () => { S.resize(); P.fit(innerWidth, innerHeight); if (G && !hud.hidden) makeTags(); placeAll(); });
document.fonts?.ready.then(placeAll);

// ---------- playing ----------
let G = null, run = false, hintT = 0, hintId = null, teach = false, cards = [], held = null, shown = 0;
function pop(x, y, txt, c = '') { const e = document.createElement('div'); e.className = 'pop ' + c; e.textContent = txt; e.style.left = Math.max(60, Math.min(innerWidth - 60, x)) + 'px'; e.style.top = y + 'px'; fly.append(e); setTimeout(() => e.remove(), 1100); }
function popAt(id, txt, c) { if (id.startsWith('tk')) { const r = $('#tickets').children[+id[2]]?.getBoundingClientRect(); if (r) pop(r.x + r.width / 2, r.bottom + 14, txt, c); return; } const s = S.ST[id]; if (s) { const [x, y] = S.proj(s.p); pop(x, y - 20, txt, c); } }
function banner(t, ms = 1600) { const b = $('#banner'); b.textContent = t; b.hidden = false; clearTimeout(banner.t); banner.t = setTimeout(() => b.hidden = true, ms); }
function start(i) {
  G = L.newGame(i, D.up); run = true; hintT = 0; hintId = null; closePrep(); teach = i < 3 || L.newAt(i).length > 0; cards = [null, null, null]; shown = 0;
  S.setTheme(i >> 3); S.setup(G); makeTags(); ui.innerHTML = ''; ui.className = ''; hud.hidden = false; $('#tickets').innerHTML = '<div></div><div></div><div></div>';
  $('#hlvl').textContent = 'Level ' + (i + 1); hudUp(); banner(CH[i >> 3][0]);
}
function hudUp() { $('#hcoin').textContent = shown; const n = G.goal.find(g => G.coins < g); $('#hgoal').textContent = n ? '/ ' + n : ''; $('#hguest').textContent = `Guests ${Math.min(G.n, G.served + G.lost)}/${G.n}`; const c = $('#hcombo'); c.hidden = G.combo < 2; c.textContent = 'Combo ×' + G.combo; }
function drawCards() {
  const box = $('#tickets');
  G.tickets.forEach((t, j) => {
    const old = box.children[j], key = t ? t.id + ':' + t.st + JSON.stringify(t.need) + Object.keys(t.need).map(k => Math.min(t.need[k], L.stockOf(G, k))) : '';
    if (!t) { if (cards[j] !== '') { old.replaceWith(document.createElement('div')); cards[j] = ''; } return; }
    const mood = t.pat / t.max, mk = mood > .55 ? 2 : mood > .28 ? 1 : 0;
    if (cards[j] !== key + mk) {
      let e = old; if (old.dataset.id !== String(t.id)) { e = document.createElement('button'); e.dataset.id = t.id; old.replaceWith(e); }
      e.innerHTML = `${face(t.look, t.st === 'happy' ? 1 : t.st === 'sad' ? 0 : mood)}<b>${esc(t.name)}</b><span class="its">${Object.keys(t.items).map(k => `<span class="it ${t.need[k] ? '' : 'done'}"><img src="${S.thumb[k]}" alt="">${t.need[k] > 1 ? `<i>${t.need[k]}</i>` : ''}${L.nameOf(k).replace('Mango ', '')}</span>`).join('')}</span><span class="bar"><u></u></span>`;
      e.setAttribute('aria-label', `${t.name} wants ${Object.keys(t.need).filter(k => t.need[k]).map(k => t.need[k] + ' ' + L.nameOf(k)).join(', ')}`);
      cards[j] = key + mk;
    }
    const e = box.children[j]; e.className = 'tk ' + (t.st === 'wait' ? L.canServe(G, t) ? 'ok' : '' : t.st) + (hintId === 'tk' + j ? ' hint' : '');
    const u = e.lastChild.firstChild; u.style.width = Math.max(0, mood * 100) + '%'; u.style.background = mood > .55 ? '#2f9a45' : mood > .28 ? '#f2a010' : '#d5321f';
  });
}
function drawTags() {
  for (const k in G.prep) if (T[k] && k !== 'garam') dyn(k, T[k].base, G.prep[k] ? L.stockName(k) + ' ×' + G.prep[k] : L.PREP[k].type === 'cut' ? 'cut first' : 'wash first', G.prep[k] ? 'good' : '');
  if (T.garam && G.prep.garam < 50) dyn('garam', T.garam.base, G.prep.garam ? 'pounded ×' + G.prep.garam : 'pound first', G.prep.garam ? 'good' : '');
  if (G.have.includes('roti')) dyn('dough', G.peda ? 'Peda ×' + G.peda : 'Ata', G.peda ? 'tap to roll' : 'tap to knead', G.peda ? 'good' : '');
  G.pots.forEach((p, i) => {
    const id = 'pot' + i, n = L.nextStep(p), nm = p.rec ? L.nameOf(p.rec) : '';
    if (p.st === 'empty') dyn(id, 'Kadhai', 'empty', '');
    else if (n === 'stir') dyn(id, 'Stir round and round', nm, 'act', p.stir);
    else if (n) dyn(id, 'Add ' + L.ING[n].toLowerCase(), nm, 'act');
    else if (p.st === 'simmer') dyn(id, nm, 'cooking', '', Math.min(1, p.t / G.cook));
    else if (p.st === 'ready') { const w = !p.calm && p.t > G.safe * .6; dyn(id, w ? 'Take it off, quick!' : nm + ' ready', w ? nm : `tap to serve up (${p.left})`, w ? 'bad' : 'good', w ? 1 - p.t / (G.safe + 5) : null); }
    else dyn(id, 'Burnt', 'tap to clean', 'bad');
  });
  if (G.have.includes('roti')) G.rotis.forEach((q, j) => {
    const id = 'roti' + j; if (!q) return dyn(id, 'Tawa', '', '');
    if (q.st === 'a') dyn(id, 'Roti', '', '', q.t / 3); else if (q.st === 'b') dyn(id, 'Puffing up', '', '', q.t / 2.5);
    else if (q.st === 'burnt') dyn(id, 'Burnt', 'tap to clean', 'bad');
    else { const w = q.t > G.safe * .6; dyn(id, q.st === 'flip' ? 'Flip!' : 'Take!', '', w ? 'bad' : q.st === 'flip' ? 'act' : 'good', w ? 1 - q.t / G.safe : null); }
  });
  if (G.have.includes('lassi')) { const f = Math.max(0, ...G.glasses.filter(f => f < 1)), full = G.glasses.every(f => f >= 1); dyn('lassi', 'Mango lassi', G.pouring ? f >= .74 ? 'let go!' : 'keep holding' : full ? 'ready to serve' : 'press and hold', full ? 'good' : G.pouring && f >= .74 ? 'good' : G.pouring ? 'act' : '', full ? null : Math.min(1, f)); }
  if (G.have.includes('rice')) dyn('rice', 'Rice', G.rice.n ? `ready (${G.rice.n})` : G.rice.t >= 0 ? 'steaming' : 'tap to cook', G.rice.n ? 'good' : '', G.rice.t >= 0 ? G.rice.t / 7 : null);
  if (G.have.includes('jamun')) dyn('jamun', 'Gulab jamun', G.jamun.n ? `ready (${G.jamun.n})` : 'coming soon', G.jamun.n ? 'good' : '');
  if (G.have.includes('roti')) dyn('stack', `Rotis ${G.stack}/${G.capR}`, '', G.stack ? 'good' : '');
  G.bowls.forEach((k, i) => dyn('bowl' + i, L.nameOf(k), '', '')); for (let i = 0; i < 4; i++) if (T['bowl' + i]) T['bowl' + i].e.hidden = !G.bowls[i];
}
const from = { roti: 'stack', lassi: 'lassi', rice: 'rice', jamun: 'jamun' };
function events() {
  for (const e of G.ev.splice(0)) {
    if (e.t === 'work') { A.sfx('tap'); openPrep(e.k); }
    else if (e.t === 'made') prepDone(e);
    else if (e.t === 'no') { A.sfx('no'); popAt(e.id, e.m, 'n'); }
    else if (e.t === 'add') { S.toss && (spices.includes(e.id) ? (A.sfx('spice'), S.spiceFx(e.id, e.pi)) : (A.sfx('add'), S.toss(e.id, e.pi))); }
    else if (e.t === 'good') { A.sfx('good'); S.burst(e.id); if (e.m) popAt(e.id, e.m, 'g'); }
    else if (e.t === 'ready') { A.sfx('ready'); S.burst(e.id); }
    else if (e.t === 'ding') A.sfx('ding');
    else if (e.t === 'flip') { A.sfx('flip'); S.flipFx(e.j); }
    else if (e.t === 'dough') A.sfx('add');
    else if (e.t === 'scoop' || e.t === 'roti' || e.t === 'ricego' || e.t === 'clear') A.sfx('tap');
    else if (e.t === 'burn') { A.sfx('burn'); S.smoke(e.id); popAt(e.id, 'Burnt!', 'n'); }
    else if (e.t === 'spill') { A.sfx('spill'); popAt('lassi', 'Too full! Try again', 'n'); held = null; }
    else if (e.t === 'guest') A.sfx('guest');
    else if (e.t === 'left') { A.sfx('sad'); popAt('tk' + e.j, 'Too slow…', 'n'); }
    else if (e.t === 'serve') {
      A.sfx(e.done ? 'happy' : 'coin'); const r = $('#tickets').children[e.j].getBoundingClientRect();
      e.got.forEach((k, i) => { const [x, y] = S.proj((S.ST[from[k]] || S.ST.bowl0).p), im = new Image(); im.src = S.thumb[k]; im.style.transform = `translate(${x - 38}px,${y - 33}px)`; fly.append(im); im.getBoundingClientRect(); setTimeout(() => im.style.transform = `translate(${r.x + r.width / 2 - 38}px,${r.y + 20}px) scale(.7)`, 20 + i * 60); setTimeout(() => im.remove(), 470 + i * 60); });
      popAt('tk' + e.j, '+' + (e.pay + e.tip), 'g'); if (e.done && e.combo > 1) setTimeout(() => popAt('tk' + e.j, 'Combo ×' + e.combo), 350);
    } else if (e.t === 'end') setTimeout(finish, 700);
  }
}
// the prep table: panel, gestures
const pan = $('#prep'); let prevP = null, trail = 0;
function openPrep(k) { P.open(k); prevP = null; held = null; pan.hidden = false; tags.hidden = true; pan.className = L.PREP[k].type; $('#pn').textContent = L.PREP[k].n; $('#ph').textContent = L.PREP[k].how; $('#pb').style.width = '0%'; }
function closePrep() { pan.hidden = true; tags.hidden = false; prevP = null; if (P.busy()) P.close(); }
function prepDone(e) { A.sfx('good'); P.finish(); $('#pb').style.width = '100%'; pop(innerWidth / 2, innerHeight * .5, e.k === 'ata' ? `Soft dough for ${e.made} rotis!` : e.k === 'belna' ? 'Gol gol roti!' : `${e.made} portions ${L.stockName(e.k)}!`, 'g'); }
function prepMove(x, y, down) {
  const w = G.work; if (!w) return; const ty = L.PREP[w.k].type, h = P.at(x, y); if (!h) return; const px = h.x, pz = h.z;
  const [ox, oz] = prevP || [px, pz], dx = px - ox, dz = pz - oz, d = Math.hypot(dx, dz); prevP = [px, pz]; let amt = 0;
  if (ty === 'cut') { trail += d; if (down || trail > 1.5) { trail = 0; amt = 1; A.sfx('chop'); } }
  else if (ty === 'pound') { if (down) { amt = 1; A.sfx('pound'); } }
  else if (d) { amt = Math.min(.05, d * (ty === 'knead' ? .034 : ty === 'wash' ? .042 : .055)); trail += d; if (trail > 1.3) { trail = 0; A.sfx(ty); } }
  if (amt) { pan.classList.add('go'); L.work(G, amt); const p = G.work ? G.work.p : 1; P.move(p, px, pz, dx, dz); $('#pb').style.width = p * 100 + '%'; } else P.move(w.p + 0, px, pz, 0, 0);
}
$('#pback').onclick = () => { if (G) L.dropWork(G); closePrep(); };
// hint ring around the next useful thing
const ring = document.createElement('div'); ring.style.cssText = 'position:absolute;left:0;top:0;border:5px solid #ffd35c;border-radius:50%;box-shadow:0 0 22px #ffb51c,inset 0 0 18px #ffb51c88;pointer-events:none'; ring.hidden = true; $('#vig').append(ring);
function hints(t) {
  if (P.busy()) { ring.hidden = true; hintId = null; hintT = G.t; return; }
  const b = teach || G.t - hintT > 6 ? L.best(G) : null; hintId = b; const s = b && S.ST[b.replace('stir', 'pot')];
  ring.hidden = !s; if (!s) return; const [x, y] = S.proj(s.p), [x2] = S.proj({ ...s.p, x: s.p.x + s.r, copy: 0 }), r = Math.max(26, Math.abs(x2 - x)) * (1 + .07 * Math.sin(t * 7));
  ring.style.width = ring.style.height = r * 2 + 'px'; ring.style.transform = `translate(${x - r}px,${y - r * .82}px) scaleY(.82)`; ring.style.transformOrigin = 'center';
}
// touch
const cv = S.canvas; let last = null;
cv.addEventListener('pointerdown', e => {
  A.wake(); if (!run || G.over || held) return; e.preventDefault(); try { cv.setPointerCapture(e.pointerId); } catch {}
  if (P.busy()) { if (G.work) { held = { id: 'prep', p: e.pointerId }; prevP = null; trail = 0; prepMove(e.clientX, e.clientY, true); } return; }
  let id = S.pick(e.clientX, e.clientY); if (!id) return; hintT = G.t;
  if (id === 'stack') { const w = G.tickets.findIndex(t => t && t.st === 'wait' && t.need.roti > 0 && G.stack); id = w >= 0 ? 'tk' + w : 'stack'; if (id === 'stack') return; }
  if (id === 'lassi') { const w = G.glasses.every(f => f >= 1) ? G.tickets.findIndex(t => t && t.st === 'wait' && t.need.lassi > 0) : -1; if (w >= 0) { L.act(G, 'tk' + w); return; } held = { id, p: e.pointerId }; L.pour(G, true); return; }
  if (id === 'rice' && G.rice.n || id === 'jamun' && G.jamun.n) { const w = G.tickets.findIndex(t => t && t.st === 'wait' && t.need[id] > 0); if (w >= 0) { L.act(G, 'tk' + w); return; } }
  if (id.startsWith('pot')) { const p = G.pots[+id[3]]; held = { id, p: e.pointerId, i: +id[3] }; last = [e.clientX, e.clientY]; if (p.st === 'ready' || p.st === 'burnt' || p.st === 'empty') { L.act(G, id); held = null; } else { S.stirTo(held.i, e.clientX, e.clientY); L.stir(G, held.i, .1); } return; }
  L.act(G, id);
});
cv.addEventListener('pointermove', e => {
  if (held && held.id === 'prep' && held.p === e.pointerId && run) { prepMove(e.clientX, e.clientY, false); return; }
  if (!held || held.p !== e.pointerId || held.i === undefined || !run) return;
  const d = Math.hypot(e.clientX - last[0], e.clientY - last[1]); if (d < 3) return; last = [e.clientX, e.clientY]; hintT = G.t;
  const s = S.ST['pot' + held.i], a = S.proj(s.p)[0], r = Math.abs(S.proj({ ...s.p, x: s.p.x + s.r })[0] - a) || 60;
  S.stirTo(held.i, e.clientX, e.clientY); L.stir(G, held.i, Math.min(.12, d / r / 9));
});
const up = e => { if (!held || held.p !== e.pointerId) return; if (held.id === 'lassi' && G) L.pour(G, false); held = null; };
cv.addEventListener('pointerup', up); cv.addEventListener('pointercancel', up);
$('#tickets').addEventListener('pointerdown', e => { A.wake(); const b = e.target.closest('.tk'); if (!b || !run) return; hintT = G.t; L.act(G, 'tk' + [...b.parentNode.children].indexOf(b)); });
$('#tickets').addEventListener('keydown', e => { const b = e.target.closest('.tk'); if (b && run && (e.key === 'Enter' || e.key === ' ')) L.act(G, 'tk' + [...b.parentNode.children].indexOf(b)); });
$('#bpause').onclick = () => pause();
addEventListener('keydown', e => { if (e.key === 'Escape' || e.key === 'p') { if (run) pause(); else if (ui.querySelector('[data-a=resume]')) act.resume(); } });
document.addEventListener('visibilitychange', () => { if (document.hidden) { if (run) pause(); A.sleep(true); } else A.sleep(false); });

let pt = 0;
function loop(ms) {
  requestAnimationFrame(loop); const raw = ms - pt; pt = ms; const dt = Math.min(.05, raw / 1000), t = ms / 1000;
  if (run && G) { L.step(G, dt); events(); if (shown < G.coins) shown = Math.min(G.coins, shown + Math.ceil((G.coins - shown) * .2)); hints(t); hudUp(); drawCards(); drawTags(); } else ring.hidden = true;
  A.heat(run && G ? G.pots.filter(p => p.st === 'simmer' || p.st === 'prep' || p.st === 'ready' && !p.calm).length + G.rotis.filter(Boolean).length * .7 : 0, run && G && G.pouring);
  if (P.busy() && G) { if (P.frame(run ? dt : 0, t)) closePrep(); } else S.frame(G || demo, run || !G ? dt : 0, t); if (raw < 200 && S.pace(raw)) placeAll();
}

// ---------- screens ----------
const screen = (html, dim = 1) => { run = false; held = null; if (G) G.pouring = false; ui.className = dim ? 'dim' : ''; ui.innerHTML = html; ui.scrollTop = 0; };
const leave = () => { closePrep(); G = null; hud.hidden = true; tags.innerHTML = ''; for (const k in T) delete T[k]; fly.innerHTML = ''; };
const total = () => D.stars.reduce((a, b) => a + b, 0), nextLv = () => { const i = D.stars.indexOf(0); return i < 0 ? L.LEVELS - 1 : i; };
const soundBtns = () => `<button class="btn alt" data-a="music">Music ${D.music ? 'on' : 'off'}</button><button class="btn alt" data-a="sfx">Sounds ${D.sfx ? 'on' : 'off'}</button>`;
// a cooked, still kitchen behind the menus
const demo = L.newGame(23, Object.fromEntries(L.UPS.map(u => [u.k, u.c.length])));
demo.pots[0] = { rec: 'shahi', step: 5, st: 'ready', t: 0, left: 2 }; demo.pots[1] = { rec: 'dal', step: 4, st: 'ready', t: 0, left: 2 };
Object.assign(demo, { peda: 3, prep: { tomato: 1, paneer: 1, palak: 1, aloo: 1, dal: 1, chana: 1, garam: 1 }, bowls: ['shahi', 'chole', 'palak', 'aloo'], stack: 5, glasses: [1, 1, 1], rice: { n: 2, t: -1 }, rotis: [{ st: 'ready', t: 0, side: 1 }, { st: 'ready', t: 0, side: 1 }, null] });
function title() { leave(); S.setTheme(Math.min(2, nextLv() >> 3)); S.setup(demo); screen(`<div class="title"><h1>Cooking Fever <span>Divya’s Adventures</span></h1>${DIVYA}<div class="btns"><button class="btn" data-a="map" style="font-size:28px;padding:10px 54px">Play</button></div><div class="btns"><button class="btn alt" data-a="notes">Love notes</button>${soundBtns()}</div></div>`, 0); }
function map() {
  leave(); S.setup(demo); const cur = nextLv();
  screen(`<div class="card wide"><div class="head"><h2>Divya’s journey</h2><div class="pill">${star(1).replace('<svg', '<svg width="20"')} ${total()}/${L.LEVELS * 3}</div><div class="pill">${coin}${D.coins}</div></div><div class="chaps">${CH.map((c, h) => `<section class="chap" style="background:${c[2]}"><b>${c[0]}</b><span>${c[1]}</span><div class="lv">${Array.from({ length: 8 }, (_, k) => { const i = h * 8 + k; return `<button data-a="intro" data-i="${i}" ${open(i) ? '' : 'disabled'} class="${i === cur ? 'cur' : ''}" aria-label="Level ${i + 1}">${i + 1}<span class="st">${open(i) ? [1, 2, 3].map(s => star(D.stars[i] >= s)).join('') : ''}</span></button>`; }).join('')}</div></section>`).join('')}</div><div class="btns"><button class="btn alt" data-a="title">Back</button><button class="btn" data-a="shop">Upgrade the kitchen</button></div></div>`);
}
function shop() {
  const y = ui.querySelector('.shop')?.scrollTop || 0;
  screen(`<div class="card wide"><div class="head"><h2>Kitchen upgrades</h2><div class="pill">${coin}${D.coins}</div></div><div class="shop">${L.UPS.map(u => { const l = D.up[u.k], max = l >= u.c.length, lock = (u.at || 0) > nextLv(); return `<div class="up"><div><b>${u.n}</b><p>${lock ? `Opens at level ${u.at + 1}` : max ? u.d[l] : 'Next: ' + u.d[l + 1].toLowerCase()}</p><div class="pips">${u.c.map((_, i) => `<i class="${i < l ? 'on' : ''}"></i>`).join('')}</div></div><button class="buy" data-a="buy" data-k="${u.k}" ${max || lock || D.coins < u.c[l] ? 'disabled' : ''} aria-label="Buy ${u.n}">${max ? 'Best' : lock ? 'Locked' : coin + u.c[l]}</button></div>`; }).join('')}</div><div class="btns"><button class="btn alt" data-a="map">Levels</button><button class="btn" data-a="intro" data-i="${nextLv()}">Cook level ${nextLv() + 1}</button></div></div>`);
  ui.querySelector('.shop').scrollTop = y;
}
const HOW = { roti: 'Knead the ata, roll it round, flip it on the tawa', lassi: 'Press and hold. Let go at the pink line', rice: 'Tap the brass handi and let it steam', jamun: 'Always fresh. Tap an order to serve' };
function intro(i) {
  leave(); S.setup(demo); S.setTheme(i >> 3); const n = L.newAt(i), g = L.newGame(i, D.up);
  const how = k => HOW[k] || L.REC[k].steps.map(s => s === 'stir' ? 'stir' : (L.PREP[s] && s !== 'garam' ? (L.PREP[s].type === 'cut' ? 'cut ' : 'wash ') : '') + L.ING[s].toLowerCase()).join(', ');
  screen(`<div class="card"><h2>Level ${i + 1}</h2><p>${CH[i >> 3][0]}, ${g.n} guests</p>${n.length ? `<div class="newd">${n.map(k => `<div><img src="${S.thumb[k]}" alt="">${i ? 'New: ' : ''}${L.nameOf(k)}${k === 'shahi' ? ', Divya’s special' : ''}<small>${how(k)}</small></div>`).join('')}</div>` : ''}${innerWidth < 600 && innerHeight > innerWidth ? '<p><b>Turn your phone sideways for a bigger kitchen.</b></p>' : ''}${i === 0 ? '<p>Follow the golden ring. Cut an ingredient with swipes, then tap it again to put it in the kadhai. Drag round the kadhai to stir, and tap the order card to serve.</p>' : ''}<div class="kv"><span>Pass the level</span><b>${g.goal[0]} coins</b></div><div class="kv"><span>Three stars</span><b>${g.goal[2]} coins</b></div><div class="btns"><button class="btn alt" data-a="map">Levels</button><button class="btn" data-a="go" data-i="${i}">Start cooking</button></div></div>`);
}
function pause() { screen(`<div class="card"><h2>Paused</h2><div class="btns"><button class="btn" data-a="resume">Keep cooking</button><button class="btn alt" data-a="intro" data-i="${G.i}">Restart</button><button class="btn alt" data-a="map">Levels</button></div><div class="btns">${soundBtns()}</div></div>`); }
function finish() {
  if (!G) return; const g = G, s = L.starsOf(g), perfect = !g.lost && !g.burnt && s > 0, got = (s ? g.coins : Math.round(g.coins / 2)) + (perfect ? 40 : 0);
  const first = !D.stars[g.i]; D.coins += got; D.stars[g.i] = Math.max(D.stars[g.i], s); save(); A.sfx(s ? 'win' : 'sad');
  const letter = s && first && g.i % 8 === 7;
  screen(`<div class="card"><h2>${s === 3 ? 'Wah, Divya!' : s ? 'Well cooked!' : 'So close!'}</h2><div class="stars">${[1, 2, 3].map(k => star(s >= k)).join('')}</div><div class="kv"><span>Earned</span><b>${g.coins} coins</b></div><div class="kv"><span>Happy guests</span><b>${g.served} of ${g.n}</b></div>${perfect ? '<div class="kv"><span>Nobody left, nothing burnt</span><b>+40 coins</b></div>' : ''}${s ? s < 3 ? `<p>Three stars needs ${g.goal[2]} coins.</p>` : '' : `<p>You need ${g.goal[0]} coins to pass. You keep ${got} coins for upgrades.</p>`}<div class="btns">${letter ? `<button class="btn" data-a="letter" data-i="${g.i >> 3}">There’s a letter for you</button>` : `<button class="btn alt" data-a="intro" data-i="${g.i}">Again</button><button class="btn alt" data-a="shop">Upgrades</button>${s && g.i < L.LEVELS - 1 ? `<button class="btn" data-a="intro" data-i="${g.i + 1}">Next level</button>` : ''}`}</div></div>`);
  if (letter && !D.seen.includes(g.i >> 3)) { D.seen.push(g.i >> 3); save(); } leaveSoft();
}
function leaveSoft() { hud.hidden = true; }
function letter(i) { leave(); screen(`<div style="width:min(520px,100%)"><div class="card note" id="lt"></div><div class="btns"><button class="btn" data-a="map">${i < 2 ? 'Open the next kitchen' : 'Back to the levels'}</button></div></div>`); $('#lt').textContent = D.notes[i]; }
function notes() { screen(`<div class="card" style="text-align:left"><h2>Love notes</h2><p>Divya finds one letter after finishing each kitchen. Write them here before you hand her the game on this device.</p>${CH.map((c, i) => `<label for="n${i}">After ${c[0].toLowerCase()}</label><textarea id="n${i}" rows="3" maxlength="600"></textarea>`).join('')}<div class="btns"><button class="btn" data-a="title">Done</button></div></div>`); D.notes.forEach((n, i) => { const t = $('#n' + i); t.value = n; t.oninput = () => { D.notes[i] = t.value; save(); }; }); }
const act = {
  title, map, shop, notes, intro: b => intro(+b.dataset.i), go: b => start(+b.dataset.i), letter: b => letter(+b.dataset.i),
  resume() { ui.innerHTML = ''; ui.className = ''; run = true; },
  buy(b) { const u = L.UPS.find(u => u.k === b.dataset.k), l = D.up[u.k]; if (l < u.c.length && D.coins >= u.c[l]) { D.coins -= u.c[l]; D.up[u.k]++; save(); A.sfx('happy'); shop(); } },
  music(b) { D.music = !D.music; A.mute.music = !D.music; A.setMute(); save(); b.textContent = 'Music ' + (D.music ? 'on' : 'off'); },
  sfx(b) { D.sfx = !D.sfx; A.mute.sfx = !D.sfx; A.setMute(); save(); b.textContent = 'Sounds ' + (D.sfx ? 'on' : 'off'); },
};
ui.addEventListener('click', e => { const b = e.target.closest('[data-a]'); if (!b || b.disabled) return; A.wake(); if (b.dataset.a !== 'buy') A.sfx('tap'); act[b.dataset.a](b); });

S.makeThumbs(); S.resize(); P.fit(innerWidth, innerHeight); title(); $('#load').remove(); requestAnimationFrame(loop);
window.kitchen = { P, get G() { return G; }, L, S, D, start, intro, map, shop, finish, letter, pause }; // for testing
