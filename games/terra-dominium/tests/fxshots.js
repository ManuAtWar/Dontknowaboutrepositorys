// Visual review helper (not a test): battle effects and units, phone and desktop, day and night, brutal and without blood.
// Run: node games/terra-dominium/tests/fxshots.js   -> tests/screens/fx-*.png
const path = require('path');
const { openGame } = require('./helpers');
const OUT = path.join(__dirname, 'screens');

// runs a battle in the page for `secs` and leaves it on screen (zoom > 1: close-up near the front)
function stage({ a, d, secs, tod, terrain, zoom, seed }) {
  const { makeBattle, stepBattle } = __td.sim, C = __td.C, R3 = __td.R3, ia = __td.idx(a), id = __td.idx(d);
  const spec = { att: { m: { ...C[ia].mil }, t: C[ia].t, tactic: 'keil', mods: {} }, def: { m: { ...C[id].mil }, t: C[id].t, tactic: __td.sim.defTactic(terrain), mods: {} }, terrain, sea: false, fort: { w: 1, a: 1 }, capital: false, seed };
  const B = makeBattle(spec);
  document.querySelector('#start').hidden = true; document.querySelector('#battle').hidden = false;
  R3.setup({ terrain, tod, seed, fort: spec.fort, lookA: R3.lookFor(ia, '#f0b43c'), lookD: R3.lookFor(id, '#d8402f') });
  B.hooks = { add: u => R3.add(u), kill: u => R3.kill(u), shot() {}, boom() {} };
  for (let i = 0; i < secs / 0.04 && !B.over; i++) { stepBattle(B, 0.04); R3.frame(0.04, B); }
  if (zoom) { R3.cam.zoom = zoom; R3.cam.auto = false; R3.cam.autoT = 99; let a0 = -1e9; for (const u of B.units) if (u.side === 0 && !u.ty.match(/heli|jet/)) a0 = Math.max(a0, u.x); R3.cam.x = a0 + 20; }
  for (let i = 0; i < 3; i++) { stepBattle(B, 0.04); R3.frame(0.04, B); }
  window.__stageB = B;
  return R3.debugFx();
}

// a model sheet: every unit type in its poses at full zoom, plus fallen soldiers and a burning wreck
function sheet({ tod, a, d }) {
  const R3 = __td.R3, ia = __td.idx(a), id = __td.idx(d);
  document.querySelector('#start').hidden = true; document.querySelector('#battle').hidden = false;
  R3.setup({ terrain: 'steppe', tod, seed: 3, lookA: R3.lookFor(ia, '#f0b43c'), lookD: R3.lookFor(id, '#d8402f') });
  const mk = (side, ty, x, y, o = {}) => ({ side, ty, x, y, hp: 100, max: 100, dir: side ? -1 : 1, aimX: null, aimY: null, ...o });
  const units = [
    mk(0, 'inf', 400, 300), mk(0, 'inf', 420, 330), mk(0, 'inf', 440, 300, { aimX: 600, aimY: 300 }), mk(0, 'inf', 380, 360, { aimX: 600, aimY: 300 }),
    mk(1, 'inf', 640, 300), mk(1, 'inf', 620, 340, { aimX: 400, aimY: 300 }), mk(1, 'inf', 660, 360),
    mk(0, 'tank', 470, 420, { hp: 60 }), mk(1, 'tank', 640, 440), mk(0, 'art', 380, 470), mk(1, 'art', 700, 470),
    mk(0, 'heli', 450, 260), mk(1, 'heli', 600, 230), mk(0, 'jet', 520, 200), mk(1, 'jet', 700, 180),
  ];
  const B = { units, shots: [], shells: [], booms: [], strikes: [] }; window.__sheetB = B;
  R3.cam.auto = false; R3.cam.autoT = 99; R3.cam.zoom = 1.7; R3.cam.x = 540;
  const walkers = [units[0], units[1], units[4], units[6], units[7], units[9]];
  for (let i = 0; i < 40; i++) { for (const u of walkers) u.x += u.dir * 0.8; R3.frame(0.04, B); }
  // fallen soldiers: one shot, one thrown by a blast, a destroyed tank
  const dead = [mk(1, 'inf', 590, 380), mk(1, 'inf', 560, 395), mk(1, 'tank', 720, 400)];
  B.units.push(...dead); R3.frame(0.04, B);
  B.booms.push({ x: 545, y: 395, t: 0, dur: .9, s: .9 });
  for (const u of dead) { B.units.splice(B.units.indexOf(u), 1); R3.kill(u); }
  // a burst of hits on the right soldiers, captured mid-spray
  for (let i = 0; i < 4; i++) { B.shots = [units[5], units[6]].map(u => ({ x0: u.x - 100, y0: u.y, x1: u.x, y1: u.y, t: 0, side: 0, tl: 0 })); R3.frame(0.04, B); }
  B.shots = [];
  for (let i = 0; i < 2; i++) R3.frame(0.04, B);
  return R3.debugFx();
}

(async () => {
  const shots = [];
  for (const tod of ['day', 'night']) {
    if (process.argv[2] && !('sheet-' + tod).includes(process.argv[2])) continue;
    const g = await openGame({ width: 1280, height: 800, dpr: 2 });
    for (const n of ['a', 'b', 'air']) {
      const r = await g.page.evaluate(sheet, { tod, a: n === 'b' ? 'Deutschland' : 'USA', d: n === 'b' ? 'Russland' : 'China' });
      if (n === 'air') await g.page.evaluate(() => { const R3 = __td.R3; R3.cam.zoom = 1; R3.cam.x = 540; R3.frame(0.04, window.__sheetB); });
      const f = path.join(OUT, `fx-sheet-${tod}-${n}.png`); await g.page.screenshot({ path: f }); shots.push(f + ' ' + JSON.stringify(r));
    }
    if (g.errors.length) console.log('errors', g.errors);
    await g.close();
  }
  const only = process.argv[2];
  const cases = [];
  for (const [dev, view] of [['phone', { width: 390, height: 844, dpr: 2 }], ['desk', { width: 1280, height: 800 }]])
    for (const tod of ['day', 'night']) for (const fx of ['brutal', 'clean']) cases.push({ dev, view, tod, fx });
  cases.push({ dev: 'desk', view: { width: 1280, height: 800, dpr: 2 }, tod: 'day', fx: 'brutal', zoom: 2.4, name: 'close' });
  cases.push({ dev: 'desk', view: { width: 1280, height: 800 }, tod: 'day', fx: 'brutal', zoom: 2.4, name: 'close-early', secs: 14, view: { width: 1280, height: 800, dpr: 2 } });
  cases.push({ dev: 'desk', view: { width: 1280, height: 800 }, tod: 'night', fx: 'brutal', zoom: 1.6, name: 'close-night' });
  cases.push({ dev: 'desk', view: { width: 1280, height: 800, dpr: 2 }, tod: 'day', fx: 'brutal', zoom: 1.8, name: 'late', secs: 70 });
  cases.push({ dev: 'desk', view: { width: 1280, height: 800, dpr: 2 }, tod: 'day', fx: 'clean', zoom: 1.8, name: 'late', secs: 70 });
  for (const c of cases) {
    const name = `fx-${c.dev}-${c.name || c.tod}-${c.fx}`;
    if (only && !name.includes(only)) continue;
    const g = await openGame({ ...c.view, cfg: { v: 5, fx: c.fx } });
    const r = await g.page.evaluate(stage, { a: 'USA', d: 'China', secs: c.secs || 24, tod: c.tod, terrain: c.tod === 'night' ? 'desert' : 'fields', zoom: c.zoom, seed: 5 });
    const f = path.join(OUT, name + '.png');
    await g.page.screenshot({ path: f });
    shots.push(f + ' ' + JSON.stringify(r));
    if (c.zoom) {
      // detail crops around one soldier of each side and the nearest fallen
      const pts = await g.page.evaluate(() => { const B = window.__stageB, out = []; for (const side of [0, 1]) { const u = B.units.find(u => u.ty === 'inf' && u.side === side && (() => { const p = __td.R3.project(u.x, u.y); return p.x > 120 && p.x < p.w - 120 && p.y > 140 && p.y < p.h - 60; })()); if (u) out.push(__td.R3.project(u.x, u.y)); } return out; });
      for (const [i, p] of pts.entries()) { const fc = path.join(OUT, `${name}-crop${i}.png`); await g.page.screenshot({ path: fc, clip: { x: Math.max(0, p.x - 110), y: Math.max(0, p.y - 110), width: 220, height: 140 } }); shots.push(fc); }
    }
    if (g.errors.length) console.log('errors', name, g.errors);
    await g.close();
  }
  console.log(shots.join('\n'));
})();
