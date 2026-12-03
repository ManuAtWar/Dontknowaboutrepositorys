const { test } = require('node:test');
const assert = require('node:assert');
const { openGame, startAs } = require('./helpers');

const shown = (page, sel) => page.evaluate(s => { const el = document.querySelector(s); return !!el && getComputedStyle(el).display !== 'none' && !el.hidden; }, sel);
const exists = (page, sel) => page.evaluate(s => !!document.querySelector(s), sel);

test('Einfach: schlanke Leiste und Navigation', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  for (const s of ['.st-income', '.st-pop', '.st-rival', '#btnForces', '#btnLog', '#btnCfg', '#powers', '#zoomctl', '#legend']) assert.equal(await shown(g.page, s), false, s);
  assert.equal(await shown(g.page, '#bnav'), true);
  assert.equal(await g.page.locator('#bnav [data-nav]').count(), 4);
  assert.match(await g.page.locator('#hudMoneyInc').innerText(), /^\(\+/);
  await g.close();
});

test('Navigationsknöpfe', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  await g.page.click('#bnav [data-nav="army"]'); assert.equal(await g.page.evaluate(() => document.querySelector('#modal').hidden), false);
  await g.page.evaluate(() => document.querySelector('#modalX').click());
  await g.page.click('#bnav [data-nav="log"]'); const t = await g.page.locator('#modal').innerText();
  assert.match(t, /Weltmächte/i); assert.match(t, /Lagebericht/i);
  await g.page.evaluate(() => document.querySelector('#modalX').click());
  await g.page.click('#bnav [data-nav="menu"]'); assert.match(await g.page.locator('#modal').innerText(), /Spieleinstellungen/);
  await g.page.evaluate(() => document.querySelector('#modalX').click());
  await g.page.evaluate(() => __td.select(__td.idx('Polen')));
  await g.page.click('#bnav [data-nav="map"]');
  assert.equal(await g.page.evaluate(() => document.querySelector('#panel').classList.contains('open')), false);
  await g.close();
});

test('Handy: Name ganz sichtbar, Länderfenster lässt Karte frei', async () => {
  const g = await openGame({ width: 390, height: 844 }); await startAs(g.page, 'Deutschland');
  await g.page.evaluate(() => __td.select(__td.idx('Polen'))); await g.page.waitForTimeout(400);
  const r = await g.page.evaluate(() => { const p = document.querySelector('#panel').getBoundingClientRect(), n = document.querySelector('#bnav').getBoundingClientRect(), nm = document.querySelector('#hudName'); return { h: p.height, pb: p.bottom, nt: n.top, sw: document.documentElement.scrollWidth, cut: nm.scrollWidth - nm.clientWidth }; });
  assert.ok(r.h <= 0.45 * 844 + 1, 'panel height ' + r.h); assert.ok(r.pb <= r.nt + 1, 'panel bottom ' + r.pb + ' nav top ' + r.nt); assert.ok(r.sw <= 390, 'scroll width ' + r.sw); assert.ok(r.cut <= 1, 'name cut ' + r.cut);
  await g.close();
});

test('Nachrichtenstreifen höchstens 2', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  await g.page.evaluate(() => { for (let i = 0; i < 4; i++) __td.ui.ticker('info', 'Meldung ' + i); });
  assert.ok(await g.page.locator('#ticker > .tk').count() <= 2);
  await g.close();
});

test('Profi: alte Leiste, keine Navigation', async () => {
  const g = await openGame({ cfg: { v: 4, ui: 'pro' } }); await startAs(g.page, 'Deutschland');
  assert.equal(await exists(g.page, '#bnav'), true);
  assert.equal(await shown(g.page, '#bnav'), false);
  await g.page.evaluate(() => __td.select(null));
  assert.equal(await shown(g.page, '.st-rival'), true);
  assert.equal(await shown(g.page, '#powers'), true);
  await g.close();
});

test('Moduswechsel bei offenem Länderfenster', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  assert.equal(await shown(g.page, '#bnav'), true);
  await g.page.evaluate(() => { __td.select(__td.idx('Polen')); __td.showSettings(); });
  await g.page.click('[data-cfg="ui"][data-v="pro"]');
  assert.equal(await g.page.locator('#panel [data-act="quick"]').count(), 1);
  assert.equal(await shown(g.page, '#bnav'), false);
  await g.close();
});

test('Startbildschirm ohne Navigation', async () => {
  const g = await openGame();
  assert.equal(await exists(g.page, '#bnav'), true);
  assert.equal(await shown(g.page, '#bnav'), false);
  await g.close();
});
