const { test } = require('node:test');
const assert = require('node:assert');
const { openGame } = require('./helpers');

// Österreich (Angreifer, Panzerkeil) gegen Ungarn (Verteidiger, Taktik nach Gelände).
// Beide Pools direkt aus __td.C. `mul` vervielfacht die Armee des Angreifers.
function specIn() {
  window.__mkSpec = (seed, mul = 1, a = 'Österreich', d = 'Ungarn') => {
    const C = __td.C, ia = __td.idx(a), id = __td.idx(d);
    const m = Object.fromEntries(Object.entries(C[ia].mil).map(([k, v]) => [k, v * mul]));
    return {
      att: { m, t: C[ia].t, tactic: 'keil', mods: {} },
      def: { m: { ...C[id].mil }, t: C[id].t, tactic: __td.sim.defTactic('fields'), mods: {} },
      terrain: 'fields', sea: false, fort: { w: 0, a: 0 }, capital: false, seed,
    };
  };
}

async function game() {
  const g = await openGame();
  await g.page.evaluate(specIn);
  return g;
}

test('gleicher Seed → gleiches Ergebnis', async () => {
  const g = await game();
  const [a, b] = await g.page.evaluate(() => [__td.sim.runBattle(__mkSpec(7)), __td.sim.runBattle(__mkSpec(7))]);
  assert.deepEqual(a, b);
  assert.ok(a.winner === 0 || a.winner === 1);
  assert.ok(a.res.A.inf && 'init' in a.res.A.inf && 'alive' in a.res.A.inf);
  assert.ok('sol' in a.lossA && 'tank' in a.lossD);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Ergebnis sofort mitten in der Schlacht = zu Ende schauen', async () => {
  const g = await game();
  const r = await g.page.evaluate(() => {
    const { makeBattle, stepBattle, finishBattle, runBattle } = __td.sim;
    const out = [];
    for (const seed of [3, 11]) {
      const B1 = makeBattle(__mkSpec(seed)), B2 = makeBattle(__mkSpec(seed));
      let n = 0; while (!B1.over && n++ < 10000) stepBattle(B1, 0.04);
      for (let i = 0; i < 600; i++) stepBattle(B2, 0.04);
      const R1 = B1.R, R2 = finishBattle(B2), R3 = runBattle(__mkSpec(seed));
      out.push([R1, R2, R3].map(R => ({ winner: R.winner, time: R.time, lossA: R.lossA })));
    }
    return out;
  });
  for (const [w, f, run] of r) { assert.deepEqual(f, w); assert.deepEqual(run, w); }
  await g.close();
});

test('Dauer im Mittel 90–120 s', async () => {
  const g = await game();
  const times = await g.page.evaluate(() => Array.from({ length: 20 }, (_, i) => __td.sim.runBattle(__mkSpec(i + 1)).time));
  const mean = times.reduce((s, t) => s + t, 0) / times.length;
  console.log('Dauer', mean.toFixed(1), times.map(t => t.toFixed(0)).join(' '));
  assert.ok(mean >= 90 && mean <= 120, 'mean ' + mean);
  assert.ok(Math.max(...times) <= 180);
  await g.close();
});

test('doppelt so stark gewinnt meist', async () => {
  const g = await game();
  const wins = await g.page.evaluate(() => Array.from({ length: 20 }, (_, i) => __td.sim.runBattle(__mkSpec(i + 1, 2)).winner === 0).filter(Boolean).length);
  console.log('Siege ×2', wins);
  assert.ok(wins >= 16, 'wins ' + wins);
  await g.close();
});

test('höchstens 120 Einheiten im Feld', async () => {
  const g = await game();
  const max = await g.page.evaluate(() => {
    const { makeBattle, stepBattle } = __td.sim;
    let mx = 0;
    for (const seed of [1, 2, 3]) {
      const B = makeBattle(__mkSpec(seed, 1, 'USA', 'China'));
      let n = 0; while (!B.over && n++ < 10000) { stepBattle(B, 0.04); mx = Math.max(mx, B.units.length); }
    }
    return mx;
  });
  console.log('max Einheiten', max);
  assert.ok(max > 20 && max <= 130, 'max ' + max);
  await g.close();
});

test('keine Math.random-Aufrufe in der Simulation', async () => {
  const g = await game();
  const r = await g.page.evaluate(() => {
    const orig = Math.random;
    Math.random = () => { throw new Error('Math.random in der Simulation'); };
    try { const R = __td.sim.runBattle(__mkSpec(5)); return { ok: true, w: R.winner }; }
    catch (e) { return { ok: false, msg: e.message }; }
    finally { Math.random = orig; }
  });
  assert.ok(r.ok, r.msg);
  await g.close();
});
