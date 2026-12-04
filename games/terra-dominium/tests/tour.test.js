const { test } = require('node:test');
const assert = require('node:assert');
const { openGame, startAs, waitFor } = require('./helpers');

const coachText = page => page.evaluate(() => { const c = document.querySelector('#coach'); return c && !c.hidden ? c.textContent : null; });
test('Deutschland: Niederlande empfohlen', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  const r = await g.page.evaluate(() => ({ tut: __td.S.tut, t: __td.S.tutTarget, nl: __td.idx('Niederlande') }));
  assert.equal(r.tut, 1); assert.equal(r.t, r.nl);
  assert.match(await coachText(g.page), /Niederlande/);
  await g.close();
});
test('Ganze Führung', async () => {
  const g = await openGame({ cfg: { v: 4, battle: 'quick' } }); await startAs(g.page, 'Deutschland');
  await g.page.evaluate(() => __td.select(__td.S.tutTarget));
  assert.match(await coachText(g.page), /Angreifen/);
  await g.page.click('#panel .sp-attack');
  await waitFor(g.page, () => __td.S.tut === 3 && !document.querySelector('#coach').hidden, 15000);
  assert.match(await coachText(g.page), /Runde beenden/);
  await g.page.click('#btnEnd');
  await waitFor(g.page, () => __td.S.tut === 4 && !__td.busy, 30000);
  assert.match(await coachText(g.page), /Armee/);
  await g.page.click('#coachDone');
  assert.equal(await g.page.evaluate(() => __td.S.tut), 'done');
  assert.equal(await coachText(g.page), null);
  await g.close();
});
test('Österreich: Slowenien empfohlen', async () => {
  const g = await openGame(); await startAs(g.page, 'Österreich');
  assert.ok(await g.page.evaluate(() => __td.S.tutTarget === __td.idx('Slowenien')));
  await g.close();
});
test('Zu schwach: Costa Rica und Island starten bei Schritt 4', async () => {
  for (const n of ['Costa Rica', 'Island']) {
    const g = await openGame(); await startAs(g.page, n);
    assert.equal(await g.page.evaluate(() => __td.S.tut), 4);
    assert.match(await coachText(g.page), /zu schwach/);
    assert.deepEqual(g.errors, []);
    await g.close();
  }
});
test('Überspringen', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  await g.page.click('#coachSkip');
  assert.equal(await g.page.evaluate(() => __td.S.tut), 'done');
  await g.close();
});
test('Neu laden setzt die Führung fort', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  await g.page.reload(); await g.page.waitForFunction(() => window.__td);
  await g.page.click('#resume'); await g.page.waitForTimeout(800);
  assert.match(await coachText(g.page), /Niederlande/);
  await g.close();
});
test('Profi: altes Einführungsfenster, keine Führung', async () => {
  const g = await openGame({ cfg: { v: 4, ui: 'pro' } });
  await g.page.evaluate(() => __td.startGame(__td.idx('Deutschland'))); await g.page.waitForTimeout(1200);
  assert.equal(await coachText(g.page), null);
  assert.match(await g.page.locator('#modal').innerText(), /Einsatzbefehl/i);
  await g.close();
});
test('Alter Spielstand ohne neue Felder', async () => {
  const g0 = await openGame(); await startAs(g0.page, 'Deutschland');
  const save = await g0.page.evaluate(() => { const s = JSON.parse(localStorage.getItem('terra-dominium-v3')); delete s.tut; delete s.tutTarget; delete s.autoBuy; return s; });
  await g0.close();
  const g = await openGame({ save });
  await g.page.click('#resume'); await g.page.waitForTimeout(800);
  assert.equal(await coachText(g.page), null);
  await g.page.evaluate(() => __td.select(__td.idx('Polen')));
  assert.equal(await g.page.locator('#panel .sp-attack').count(), 1);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Neu laden in Schritt 2 öffnet das Zielland wieder', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland');
  await g.page.evaluate(() => __td.select(__td.S.tutTarget));
  assert.equal(await g.page.evaluate(() => __td.S.tut), 2);
  await g.page.reload(); await g.page.waitForFunction(() => window.__td);
  await g.page.click('#resume'); await g.page.waitForTimeout(800);
  assert.equal(await g.page.locator('#panel .sp-attack').count(), 1);
  assert.match(await coachText(g.page), /Angreifen/);
  await g.close();
});

test('Sprechblase bleibt im Bild, auch wenn das Ziel aus dem Bild geschoben wird', async () => {
  const g = await openGame({ width: 390, height: 844 }); await startAs(g.page, 'Deutschland');
  await g.page.waitForTimeout(1000);
  for (let i = 0; i < 2; i++) { await g.page.mouse.move(200, 600); await g.page.mouse.down(); await g.page.mouse.move(200, 150, { steps: 8 }); await g.page.mouse.up(); }
  await g.page.waitForTimeout(300);
  const r = await g.page.evaluate(() => document.querySelector('.coach-bubble').getBoundingClientRect().toJSON());
  assert.ok(r.top >= 0 && r.bottom <= 844, JSON.stringify(r));
  await g.close();
});
