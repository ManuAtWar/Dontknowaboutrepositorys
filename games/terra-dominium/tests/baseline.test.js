const { test } = require('node:test');
const assert = require('node:assert');
const { openGame, startAs } = require('./helpers');

test('Spiel startet ohne Fehler', async () => {
  const g = await openGame({ cfg: { v: 4, ui: 'pro' } });
  await startAs(g.page, 'Deutschland');
  const [p, de] = await g.page.evaluate(() => [__td.S.P, __td.idx('Deutschland')]);
  assert.equal(p, de);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Schlacht-Knopf heißt „Schlacht ansehen“', async () => {
  const g = await openGame({ cfg: { v: 4, ui: 'pro' } });
  await startAs(g.page, 'Deutschland');
  await g.page.evaluate(() => __td.select(__td.idx('Polen')));
  const panel = await g.page.locator('#panel').innerText();
  assert.match(panel, /Schlacht ansehen/);
  assert.doesNotMatch(panel, /3D/);
  await g.page.click('#panel [data-act="invade"]');
  const modal = await g.page.locator('#modal').innerText();
  assert.match(modal, /Schlacht ansehen/);
  assert.doesNotMatch(modal, /3D/);
  await g.close();
});
