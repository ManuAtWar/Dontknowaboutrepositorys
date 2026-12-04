const { test } = require('node:test');
const assert = require('node:assert');
const { openGame, startAs, waitFor } = require('./helpers');

test('Paketwert und Inhalt für Deutschland', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland', { history: false });
  const r = await g.page.evaluate(() => { const u = __td.ui, v = u.pkgValue(); return { v, inf: u.pkgContents('inf', v), armor: u.pkgContents('armor', v), air: u.pkgContents('air', v), navy: u.pkgContents('navy', v) }; });
  assert.equal(r.v, 1.8);
  assert.deepEqual(r.inf, { sol: 30 });
  assert.deepEqual(r.armor, { tank: 90, afv: 157, art: 36, mlrs: 25 });
  assert.deepEqual(r.air, { ftr: 14, heli: 13 });
  assert.deepEqual(r.navy, { ff: 1 });
  await g.close();
});
test('Paket kaufen und zu wenig Geld', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland', { history: false });
  const r = await g.page.evaluate(() => {
    const u = __td.ui, m0 = __td.S.money, ok = u.buyPkg('inf'), m1 = __td.S.money, q = JSON.stringify(__td.S.queue);
    __td.S.money = 0; const no = u.buyPkg('armor');
    return { spent: m0 - m1, ok, q, no, q2: JSON.stringify(__td.S.queue) };
  });
  assert.ok(r.ok); assert.ok(Math.abs(r.spent - 1.8) < 1e-9);
  assert.equal(r.q, '[{"k":"sol","n":30}]'); assert.equal(r.no, false); assert.equal(r.q2, r.q);
  await g.close();
});
test('Ohne Küste keine Marine', async () => {
  const g = await openGame(); await startAs(g.page, 'Österreich', { history: false });
  const r = await g.page.evaluate(() => { const u = __td.ui; __td.S.money = 10; __td.S.autoBuy = true; const nav = u.buyPkg('navy'); const ar = u.autoRestock(); return { coast: u.hasCoast(), nav, ar, keys: __td.S.queue.map(o => o.k) }; });
  assert.equal(r.coast, false); assert.equal(r.nav, false); assert.ok(r.ar);
  assert.ok(!r.keys.some(k => ['amph', 'ff', 'cor', 'ss'].includes(k)));
  await g.close();
});
test('Automatisch nachrüsten: Bestellung am Rundenende, Lieferung in der nächsten Runde', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland', { history: false });
  await g.page.evaluate(() => { __td.S.autoBuy = true; __td.S.money = 10; __td.endTurn(); });
  await waitFor(g.page, () => !__td.busy, 30000);
  const r = await g.page.evaluate(() => ({ log: __td.S.log.some(e => e.text.startsWith('Automatisch nachgerüstet')), tank: __td.S.queue.some(o => o.k === 'tank') }));
  assert.ok(r.log); assert.ok(r.tank);
  // a warned counter-attack would open the (interactive) defence window: none here
  await g.page.evaluate(() => { __td.S.warn = null; __td.endTurn(); });
  await waitFor(g.page, () => !__td.busy, 30000);
  assert.ok(await g.page.evaluate(() => __td.S.log.some(e => e.text.startsWith('Lieferung:') && e.text.includes('Kampfpanzer'))));
  await g.close();
});
test('Einfach-Einkauf: 4 Karten, Kaufen legt Panzer in die Bestellung', async () => {
  const g = await openGame(); await startAs(g.page, 'Deutschland', { history: false });
  await g.page.click('#bnav [data-nav="army"]');
  assert.equal(await g.page.locator('#army .pk').count(), 4);
  assert.equal(await g.page.locator('#army #proShop, #army [data-econ]').count(), 0);
  await g.page.click('#army .pk[data-pk="armor"] [data-pk-buy][data-times="1"]');
  assert.ok(await g.page.evaluate(() => __td.S.queue.some(o => o.k === 'tank')));
  await g.close();
});
test('USA am Handy: kein Überlauf', async () => {
  const g = await openGame({ width: 390, height: 844 }); await startAs(g.page, 'USA', { history: false });
  await g.page.click('#bnav [data-nav="army"]');
  assert.ok(await g.page.evaluate(() => { const s = document.querySelector('#view'); return s.scrollWidth <= s.clientWidth + 1 && document.documentElement.scrollWidth <= 390; }));
  await g.close();
});
test('Costa Rica: Pakete zu teuer, Knöpfe aus', async () => {
  const g = await openGame(); await startAs(g.page, 'Costa Rica', { history: false });
  await g.page.click('#bnav [data-nav="army"]');
  assert.equal(await g.page.locator('#army [data-pk-buy]:disabled').count(), 8);
  assert.deepEqual(g.errors, []);
  await g.close();
});
