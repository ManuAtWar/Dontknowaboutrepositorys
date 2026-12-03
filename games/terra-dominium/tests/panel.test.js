const { test } = require('node:test');
const assert = require('node:assert');
const { openGame, startAs, waitFor } = require('./helpers');

const panelOf = (page, name) => page.evaluate(n => __td.select(__td.idx(n)), name);

test('Polen: rote Ampel, Stufe Normal, Details zu', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland'); await panelOf(g.page, 'Polen');
  assert.ok(await g.page.locator('#panel .sp-attack.amp-r').isVisible());
  assert.match(await g.page.locator('#panel .sp-attack').innerText(), /riskant/);
  assert.equal(await g.page.getAttribute('#panel [data-stage="normal"]', 'aria-pressed'), 'true');
  const w = await g.page.evaluate(() => parseFloat(document.querySelector('#panel .sp-vs > i').style.width));
  assert.ok(w > 0 && w < 50);
  const d = await g.page.evaluate(() => { const el = document.querySelector('#panel details.sp-more'); return [el.open, el.textContent.includes('Kampfpanzer')]; });
  assert.deepEqual(d, [false, true]);
  await g.close();
});

test('Stufe Alles rein', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland'); await panelOf(g.page, 'Polen');
  await g.page.click('#panel [data-stage="all"]');
  assert.equal(await g.page.evaluate(() => __td.S.prefs.land), 100);
  assert.equal(await g.page.getAttribute('#panel [data-stage="all"]', 'aria-pressed'), 'true');
  await g.close();
});

test('Eigene Werte: keine Stufe markiert', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  await g.page.evaluate(() => { __td.S.prefs = { land: 50, air: 70, sea: 70 }; __td.select(__td.idx('Polen')); });
  assert.equal(await g.page.locator('#panel .sp-stages [data-stage]').count(), 3);
  assert.equal(await g.page.locator('#panel .sp-stages [aria-pressed="true"]').count(), 0);
  await g.close();
});

test('Angriff sofort auswerten', async () => {
  const g = await openGame({ cfg: { v: 4, battle: 'quick' } }); await startAs(g.page, 'Deutschland'); await panelOf(g.page, 'Polen');
  await g.page.click('#panel .sp-attack');
  await waitFor(g.page, () => __td.S.log[0].text.includes('Polen'));
  assert.equal(await g.page.evaluate(() => document.querySelector('#battle').hidden), true);
  await g.close();
});

test('Angriff ansehen', async () => {
  const g = await openGame({ cfg: { v: 4, battle: 'watch' } }); await startAs(g.page, 'Deutschland'); await panelOf(g.page, 'Polen');
  await g.page.click('#panel .sp-attack');
  assert.equal(await g.page.evaluate(() => document.querySelector('#battle').hidden), false);
  await g.close();
});

test('Nachfragen und „Nicht mehr fragen“', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland'); await panelOf(g.page, 'Polen');
  await g.page.click('#panel .sp-attack');
  assert.ok(await g.page.locator('#chWatch').isVisible());
  await g.page.check('#chRemember'); await g.page.click('#chQuick');
  assert.equal(await g.page.evaluate(() => JSON.parse(localStorage.getItem('td-cfg')).battle), 'quick');
  await waitFor(g.page, () => __td.S.log[0].text.includes('Polen'));
  await g.close();
});

test('Nur Luftschlag', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland'); await panelOf(g.page, 'Polen');
  await g.page.click('#panel details.sp-more > summary'); await g.page.click('#panel [data-act="airquick"]');
  await waitFor(g.page, () => __td.S.log[0].text.startsWith('Luftschlag auf Polen'));
  await g.close();
});

test('Eigenes Land: Armee verstärken und 3 Befestigungen', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland'); await panelOf(g.page, 'Deutschland');
  assert.equal(await g.page.locator('#panel [data-act="army"]').count(), 1);
  assert.equal(await g.page.locator('#panel [data-act="fort"]').count(), 3);
  await g.close();
});

test('Profi-Fenster unverändert', async () => {
  const g = await openGame({ cfg: { v: 4, ui: 'pro' } }); await startAs(g.page, 'Deutschland'); await panelOf(g.page, 'Polen');
  for (const a of ['quick', 'tac', 'invade', 'air']) assert.equal(await g.page.locator(`#panel [data-act="${a}"]`).count(), 1);
  assert.equal(await g.page.locator('#panel .sp-attack').count(), 0);
  await g.close();
});

test('Ohne Luftwaffe: Luftschlag meldet fehlende Einheiten', async () => {
  const g = await openGame(); await startAs(g.page, 'Costa Rica'); await panelOf(g.page, 'Nicaragua');
  await g.page.click('#panel details.sp-more > summary'); await g.page.click('#panel [data-act="airquick"]');
  assert.match(await g.page.locator('#ticker').innerText(), /Keine einsatzbereiten Einheiten/);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Während der KI-Runde ist Angreifen gesperrt', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  await g.page.evaluate(() => { __td.endTurn(); __td.select(__td.idx('Polen')); });
  assert.equal(await g.page.evaluate(() => __td.busy), true);
  assert.equal(await g.page.locator('#panel .sp-attack').isDisabled(), true);
  await g.close();
});
