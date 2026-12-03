const { test } = require('node:test');
const assert = require('node:assert');
const { openGame, startAs } = require('./helpers');

test('Standard ist Einfach', async () => {
  const g = await openGame();
  assert.equal(await g.page.evaluate(() => document.documentElement.dataset.ui), 'simple');
  assert.equal(await g.page.evaluate(() => __td.CFG.battle), 'ask');
  await g.close();
});

test('alte Einstellungen bleiben, neue Felder ergänzt', async () => {
  const g = await openGame({ cfg: { v: 4, tempo: 'fast' } });
  assert.deepEqual(await g.page.evaluate(() => [__td.CFG.ui, __td.CFG.tempo]), ['simple', 'fast']);
  await g.close();
});

test('ungültige Werte fallen auf Standard zurück', async () => {
  const g = await openGame({ cfg: { v: 4, ui: 'quatsch', battle: 'x' } });
  assert.deepEqual(await g.page.evaluate(() => [__td.CFG.ui, __td.CFG.battle]), ['simple', 'ask']);
  await g.close();
});

test('Umschalten auf Profi und Schlacht-Einstellung werden gespeichert', async () => {
  const g = await openGame();
  await startAs(g.page, 'Deutschland');
  await g.page.evaluate(() => __td.showSettings());
  await g.page.click('[data-cfg="ui"][data-v="pro"]');
  await g.page.click('[data-cfg="battle"][data-v="quick"]');
  const cfg = await g.page.evaluate(() => JSON.parse(localStorage.getItem('td-cfg')));
  assert.equal(cfg.ui, 'pro'); assert.equal(cfg.battle, 'quick');
  assert.equal(await g.page.evaluate(() => document.documentElement.dataset.ui), 'pro');
  await g.close();
});

test('Ton lässt sich im Menü ausschalten', async () => {
  const g = await openGame();
  await startAs(g.page, 'Deutschland');
  await g.page.evaluate(() => __td.showSettings());
  await g.page.click('#cfgSnd');
  assert.equal(await g.page.getAttribute('#cfgSnd', 'aria-pressed'), 'false');
  assert.equal(await g.page.evaluate(() => localStorage.getItem('td-sound')), 'off');
  await g.close();
});
