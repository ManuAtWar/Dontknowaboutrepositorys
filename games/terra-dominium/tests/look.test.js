const { test } = require('node:test');
const assert = require('node:assert');
const { openGame, startAs, waitFor } = require('./helpers');

const TERRAINS = ['mountain', 'desert', 'jungle', 'snow', 'steppe', 'fields', 'city', 'beach'];

// draws one frame without units for every terrain and returns the mean colour of 4 horizontal strips
async function stripsOf(page, tod) {
  return page.evaluate(([ters, tod]) => {
    const R3 = __td.R3, B = { units: [], shots: [], shells: [], booms: [], strikes: [] };
    const cv = document.querySelector('#bt3d canvas') || (R3.setup({ terrain: 'fields', seed: 1, lookA: R3.lookFor(0, '#fff'), lookD: R3.lookFor(1, '#d8402f') }), document.querySelector('#bt3d canvas'));
    const out = {};
    for (const terrain of ters) {
      R3.setup({ terrain, tod, seed: 7, lookA: R3.lookFor(0, '#fff'), lookD: R3.lookFor(1, '#d8402f'), fort: { w: 0, a: 0 } });
      R3.frame(0, B);
      const d = cv.getContext('2d').getImageData(0, 0, cv.width, cv.height).data, h = cv.height / 4;
      const s = [0, 1, 2, 3].map(() => [0, 0, 0, 0]);
      for (let y = 0; y < cv.height; y += 2) for (let x = 0; x < cv.width; x += 2) {
        const i = (y * cv.width + x) * 4, k = Math.min(3, Math.floor(y / h));
        s[k][0] += d[i]; s[k][1] += d[i + 1]; s[k][2] += d[i + 2]; s[k][3]++;
      }
      out[terrain] = s.map(([r, g, b, n]) => [r / n, g / n, b / n]);
    }
    R3.clear();
    return out;
  }, [TERRAINS, tod]);
}

test('8 Gelände sehen verschieden aus', async () => {
  const g = await openGame({ width: 1000, height: 640 });
  const S = await stripsOf(g.page, 'day');
  const bad = [];
  for (let i = 0; i < TERRAINS.length; i++) for (let j = i + 1; j < TERRAINS.length; j++) {
    const a = S[TERRAINS[i]], b = S[TERRAINS[j]];
    const best = Math.max(...a.map((c, k) => Math.hypot(c[0] - b[k][0], c[1] - b[k][1], c[2] - b[k][2])));
    if (best < 12) bad.push(`${TERRAINS[i]}/${TERRAINS[j]} ${best.toFixed(1)}`);
  }
  assert.deepEqual(bad, []);
  // night is clearly darker than day
  const N = await stripsOf(g.page, 'night');
  const lum = s => s.reduce((t, c) => t + c[0] + c[1] + c[2], 0);
  for (const t of TERRAINS) assert.ok(lum(N[t]) < lum(S[t]) * 0.6, `${t} night ${lum(N[t]).toFixed(0)} day ${lum(S[t]).toFixed(0)}`);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Wetter je Gelände, mindestens 3 Parallax-Ebenen', async () => {
  const g = await openGame();
  const r = await g.page.evaluate(ters => {
    const R3 = __td.R3, out = {};
    for (const terrain of ters) {
      R3.setup({ terrain, seed: 3, lookA: R3.lookFor(0, '#fff'), lookD: R3.lookFor(1, '#d8402f') });
      const d = R3.debugBg();
      out[terrain] = { terrain: d.terrain, weather: d.weather, speeds: d.layers.map(l => l.speed) };
    }
    return out;
  }, TERRAINS);
  const want = { snow: 'snow', desert: 'dust', jungle: 'rain', mountain: 'fog', fields: null, steppe: null, city: null, beach: null };
  for (const t of TERRAINS) {
    assert.equal(r[t].terrain, t);
    assert.equal(r[t].weather, want[t], t);
    assert.ok(new Set(r[t].speeds).size >= 3, `${t} ${r[t].speeds}`);
  }
  await g.close();
});

test('Tageszeit aus dem Seed, Nacht ≤ 20 %', async () => {
  const g = await openGame();
  const r = await g.page.evaluate(() => {
    const R3 = __td.R3, cnt = { dawn: 0, day: 0, dusk: 0, night: 0 }, again = [];
    for (let s = 1; s <= 100; s++) {
      R3.setup({ terrain: 'fields', seed: s * 7919 + 13, lookA: R3.lookFor(0, '#fff'), lookD: R3.lookFor(1, '#d8402f') });
      const tod = R3.debugBg().tod; cnt[tod]++;
      if (s <= 10) { R3.setup({ terrain: 'city', seed: s * 7919 + 13, lookA: R3.lookFor(0, '#fff'), lookD: R3.lookFor(1, '#d8402f') }); again.push(R3.debugBg().tod === tod); }
    }
    return { cnt, again };
  });
  assert.ok(r.cnt.night <= 20, JSON.stringify(r.cnt));
  for (const k of ['dawn', 'day', 'dusk', 'night']) assert.ok(r.cnt[k] > 0, JSON.stringify(r.cnt));
  assert.ok(r.again.every(Boolean), 'gleicher Seed, gleiche Tageszeit');
  await g.close();
});

test('Echte Schlacht bekommt Gelände und Tageszeit aus der Front', async () => {
  const g = await openGame({ width: 390, height: 844 });
  await startAs(g.page, 'Österreich');
  await g.page.click('.front:not([aria-disabled="true"])');
  await waitFor(g.page, () => document.querySelector('#prepGo') && !/amp-w/.test(document.querySelector('#prepGo').className), 15000);
  await g.page.click('#prepGo');
  await waitFor(g.page, () => !document.querySelector('#battle').hidden);
  await g.page.waitForTimeout(1500);
  const r = await g.page.evaluate(() => ({ bg: __td.R3.debugBg(), ter: __td.TB.terrain }));
  assert.equal(r.bg.terrain, r.ter);
  assert.ok(['dawn', 'day', 'dusk', 'night'].includes(r.bg.tod));
  assert.deepEqual(g.errors, []);
  await g.close();
});
