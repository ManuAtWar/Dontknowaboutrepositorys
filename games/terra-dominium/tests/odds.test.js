const { test } = require('node:test');
const assert = require('node:assert');
const { openGame, startAs } = require('./helpers');

test('stageOf erkennt die drei Stufen', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  const r = await g.page.evaluate(() => [
    { land: 60, air: 70, sea: 70 }, { land: 35, air: 40, sea: 40 }, { land: 100, air: 100, sea: 100 }, { land: 50, air: 70, sea: 70 },
  ].map(p => __td.ui.stageOf(p)));
  assert.deepEqual(r, ['normal', 'careful', 'all', null]);
  await g.close();
});

test('Ampel für Deutschland in Runde 1', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  const r = await g.page.evaluate(() => {
    const e = n => __td.ui.estimate(__td.idx(n), 'normal');
    return { pl: e('Polen'), lu: e('Luxemburg'), ch: e('Schweiz'), de: e('Deutschland'), au: e('Australien') };
  });
  assert.equal(r.pl.cls, 'r'); assert.equal(r.pl.word, 'riskant');
  assert.ok(r.pl.share > 0 && r.pl.share < 0.5);
  assert.equal(r.lu.cls, 'g'); assert.ok(r.lu.share > 0.9);
  assert.equal(r.ch.cls, 'y');
  assert.equal(r.de, null); assert.equal(r.au, null);
  await g.close();
});

test('setStage speichert die Stufe', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  await g.page.evaluate(() => __td.ui.setStage('all'));
  const saved = await g.page.evaluate(() => JSON.parse(localStorage.getItem('terra-dominium-v2')).prefs);
  assert.deepEqual(saved, { land: 100, air: 100, sea: 100 });
  await g.close();
});

test('Kartenampel für alle Ziele', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  const m = await g.page.evaluate(() => {
    const o = __td.ui.mapOdds(), reach = __td.C.map((_, t) => t).filter(t => __td.ui.estimate(t));
    return { o, reach, pl: __td.idx('Polen'), no: __td.idx('Norwegen'), cz: __td.idx('Tschechien') };
  });
  assert.equal(m.o[m.pl], 'r'); assert.equal(m.o[m.no], 'r'); assert.equal(m.o[m.cz], 'g');
  assert.deepEqual(Object.keys(m.o).map(Number).sort((a, b) => a - b), m.reach);
  await g.close();
});
