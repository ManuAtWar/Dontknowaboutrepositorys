const { test } = require('node:test');
const assert = require('node:assert');
const { openGame, startAs, waitFor } = require('./helpers');

// deterministic dice so a whole campaign can be replayed
const seed = (page, s) => page.evaluate(s => { let a = s * 2654435761 >>> 0; Math.random = () => { a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; }, s);
const playRound = async page => {
  await page.evaluate(() => { for (let k = 0; k < 3; k++) { const rec = __td.ui.recommendTarget(); if (!rec) break; __td.select(rec.t); const b = document.querySelector('#panel .sp-attack'); if (!b || b.disabled) break; b.click(); } __td.select(null); });
  await page.evaluate(() => __td.endTurn()); await waitFor(page, () => !__td.busy, 60000);
};

test('Neues Spiel im Einfach-Modus: automatisch nachrüsten ist an', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  assert.equal(await g.page.evaluate(() => __td.S.autoBuy), true);
  await g.close();
  const p = await openGame({ cfg: { v: 4, ui: 'pro' } }); await startAs(p.page, 'Deutschland');
  assert.equal(!!(await p.page.evaluate(() => __td.S.autoBuy)), false);
  await p.close();
});

test('Indien hält sein Kernland 12 Runden lang und wird vor Angriffen gewarnt', { timeout: 240000 }, async () => {
  const g = await openGame({ cfg: { v: 4, battle: 'quick', aiShow: 'none' } });
  await seed(g.page, 4); await startAs(g.page, 'Indien'); await g.page.evaluate(() => { __td.S.tut = 'done'; });
  for (let r = 0; r < 12; r++) await playRound(g.page);
  const r = await g.page.evaluate(() => ({ home: __td.S.owner[__td.S.P] === __td.S.P, warn: __td.S.log.filter(e => /Kernland/.test(e.text)).map(e => e.text), atk: __td.S.log.filter(e => / greift Indien an/.test(e.text)).length }));
  assert.equal(r.home, true);
  if (r.atk) assert.ok(r.warn.length >= r.atk, JSON.stringify(r));
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Klare Überlegenheit erobert auf einen Schlag: Indien nimmt Pakistan mit „Alles rein“', async () => {
  const g = await openGame(); await startAs(g.page, 'Indien');
  const r = await g.page.evaluate(() => { const t = __td.idx('Pakistan'), e = __td.ui.estimate(t, 'all'), n = __td.ui.estimate(t, 'normal'); return { ratio: e.rep.ratio, gain: e.gain, cls: e.cls, nGain: n.gain }; });
  assert.ok(r.ratio > 1.4, JSON.stringify(r)); assert.equal(Math.round(r.gain), 100); assert.equal(r.cls, 'g');
  assert.ok(r.nGain < 30, 'knappe Kämpfe bleiben zäh ' + JSON.stringify(r));
  await g.close();
});
