const { test } = require('node:test');
const assert = require('node:assert');
const { openGame } = require('./helpers');

// Hilfs-Spec: Pools direkt aus Stückzahlen, Gelände frei wählbar.
function specIn() {
  window.__ter = (terrain, seed, att, def, o = {}) => ({
    att: { m: att, t: 0.6, tactic: o.tA || 'keil', mods: {} },
    def: { m: def, t: 0.6, tactic: o.tD || __td.sim.defTactic(terrain), mods: {} },
    terrain, sea: !!o.sea, fort: { w: 0, a: 0 }, capital: false, seed,
  });
}
async function game() { const g = await openGame(); await g.page.evaluate(specIn); return g; }

test('Gelände-Zuordnung', async () => {
  const g = await game();
  const r = await g.page.evaluate(() => {
    const T = __td.terrain, i = __td.idx;
    return {
      ch: T.terrainOf(i('Schweiz'), 'land'), cn: T.terrainOf(i('China'), 'land'), eg: T.terrainOf(i('Ägypten'), 'land'),
      br: T.terrainOf(i('Brasilien'), 'land'), ru: T.terrainOf(i('Russland'), 'land'), ua: T.terrainOf(i('Ukraine'), 'land'),
      fr: T.terrainOf(i('Frankreich'), 'land'), jp: T.terrainOf(i('Japan'), 'sea'), cap: T.terrainOf(i('China'), 'capital'),
      keys: Object.keys(T.TERRAIN),
    };
  });
  assert.deepEqual([r.ch, r.cn, r.eg, r.br, r.ru, r.ua, r.fr, r.jp, r.cap],
    ['mountain', 'mountain', 'desert', 'jungle', 'snow', 'steppe', 'fields', 'beach', 'city']);
  assert.deepEqual(r.keys.sort(), ['beach', 'city', 'desert', 'fields', 'jungle', 'mountain', 'snow', 'steppe']);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Gebirge bremst Panzer', async () => {
  const g = await game();
  const r = await g.page.evaluate(() => {
    const mean = ter => { let s = 0; for (let k = 1; k <= 10; k++) s += __td.sim.runBattle(__ter(ter, k, { tank: 400 }, { sol: 60 }, { tD: 'halten' })).time; return s / 10; };
    return { mountain: mean('mountain'), steppe: mean('steppe') };
  });
  console.log('Panzer-Dauer', r);
  assert.ok(r.mountain > r.steppe * 1.1, JSON.stringify(r));
  await g.close();
});

test('Infanterie gewinnt im Gebirge öfter als auf Feldern', async () => {
  const g = await game();
  const r = await g.page.evaluate(() => {
    // Infanterie verteidigt gegen eine Panzerarmee, beide Taktiken fest
    const wins = ter => { let w = 0; for (let k = 1; k <= 100; k++) if (__td.sim.runBattle(__ter(ter, k, { tank: 3250 }, { sol: 3000 }, { tD: 'welle' })).winner === 1) w++; return w; };
    return { mountain: wins('mountain'), fields: wins('fields') };
  });
  console.log('Infanterie-Siege', r);
  assert.ok(r.mountain >= r.fields + 5, JSON.stringify(r));
  await g.close();
});

test('Stadt stärkt den Verteidiger', async () => {
  const g = await game();
  const r = await g.page.evaluate(() => {
    const m = { sol: 1500, tank: 150, art: 60 };
    const wins = ter => { let w = 0; for (let k = 1; k <= 30; k++) if (__td.sim.runBattle(__ter(ter, k, m, m, { tD: 'halten' })).winner === 1) w++; return w; };
    return { city: wins('city'), fields: wins('fields') };
  });
  console.log('Verteidiger-Siege', r);
  assert.ok(r.city > r.fields, JSON.stringify(r));
  await g.close();
});

test('Strand: Angreifer startet bei x ≤ 40', async () => {
  const g = await game();
  const mx = await g.page.evaluate(() => {
    let mx = 0;
    for (const seed of [1, 2, 3]) {
      const B = __td.sim.makeBattle(__ter('beach', seed, { sol: 500, tank: 50, art: 20 }, { sol: 500 }, { sea: true }));
      // Spawn-Position sofort nach dem Einsetzen (vor Bewegung): Schrittweite 0, nur Einsetzen
      let n = 0; while (n++ < 400 && !B.units.some(u => u.side === 0)) __td.sim.stepBattle(B, 0.001);
      mx = Math.max(mx, ...B.units.filter(u => u.side === 0).map(u => u.x));
    }
    return mx;
  });
  assert.ok(mx > 0 && mx <= 41, 'x ' + mx);
  await g.close();
});

test('Strand: Verteidiger schießt in den ersten 30 s stärker', async () => {
  const g = await game();
  const r = await g.page.evaluate(() => {
    // zwei Infanteristen in Reichweite, gleicher Seed: Schaden am Angreifer nach 1 s (t < 30) und nach 31 s (t ≥ 30)
    const dealt = (ter, t0) => {
      const B = __td.sim.makeBattle(__ter(ter, 5, { sol: 1 }, { sol: 1 }, { sea: true }));
      B.units.length = 0; B.time = t0;
      const mk = (side, x) => ({ side, ty: 'inf', x, y: 300, hp: 1e6, max: 1e6, cd: 0, dir: side ? -1 : 1, ent: true, ph: 0, aimX: null, aimY: null, tgt: null, retT: 0 });
      const a = mk(0, 500), d = mk(1, 540); B.units.push(a, d);
      for (let i = 0; i < 25; i++) __td.sim.stepBattle(B, 0.04);
      return 1e6 - a.hp;
    };
    return { early: dealt('beach', 5) / dealt('fields', 5), late: dealt('beach', 40) / dealt('fields', 40) };
  });
  console.log('Strand Schadensfaktor', r);
  assert.ok(Math.abs(r.early - 1.15) < 0.01, JSON.stringify(r));
  assert.ok(Math.abs(r.late - 1) < 0.01, JSON.stringify(r));
  await g.close();
});
