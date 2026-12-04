const { test } = require('node:test');
const assert = require('node:assert');
const { openGame, startAs, waitFor } = require('./helpers');

// Sterne, Titel und Feier-Fenster (Supermacht, Weltherrschaft).
async function game(name) { const g = await openGame(); await startAs(g.page, name, { history: false }); return g; }

function fakeRIn() {
  window.__fakeR = (winner, o = {}) => {
    const t = { inf: [10, winner ? 10 : 2], tank: [6, winner ? 6 : 1], art: [2, 2], heli: [0, 0], jet: [0, 0], bunker: [0, 0], aa: [0, 0] };
    const res = { A: {}, D: {} };
    Object.keys(t).forEach(k => { res.A[k] = { init: t[k][0], alive: Math.round(t[k][0] * (o.survA ?? 0.8)) }; res.D[k] = { init: t[k][0], alive: t[k][1] }; });
    return { winner, time: o.time ?? 50, timeout: false, survA: o.survA ?? 0.8, survD: winner ? 0.9 : 0.2, res, lossA: {}, lossD: {} };
  };
}

test('Jedes Land hat einen Kontinent', async () => {
  const g = await openGame();
  const r = await g.page.evaluate(() => {
    const { CONT, TITLES } = __td.meta, C = __td.C, n = k => CONT[C[__td.idx(k)].k];
    const per = {}; C.forEach(c => { per[CONT[c.k]] = (per[CONT[c.k]] || 0) + 1; });
    return { all: C.every(c => ['eu', 'as', 'af', 'na', 'sa', 'oc'].includes(CONT[c.k])), missing: C.filter(c => !CONT[c.k]).map(c => c.n),
      extra: Object.keys(CONT).filter(k => !C.some(c => c.k === k)), per, titles: Object.values(TITLES),
      edge: ['Russland', 'Türkei', 'Ägypten', 'Kuba', 'Panama', 'Kasachstan', 'Australien', 'Brasilien'].map(n) };
  });
  console.log('Kontinente', JSON.stringify(r.per));
  assert.ok(r.all, 'ohne Kontinent: ' + r.missing.join(', '));
  assert.deepEqual(r.extra, []);
  assert.deepEqual(r.edge, ['eu', 'as', 'af', 'na', 'na', 'as', 'oc', 'sa']);
  assert.deepEqual(r.titles, ['Herrscher über Europa', 'Herrscher über Asien', 'Herrscher über Afrika', 'Herrscher über Nordamerika', 'Herrscher über Südamerika', 'Herrscher über Ozeanien']);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Titel Europa: einmal verdient, nie verloren', async () => {
  const g = await game('Österreich');
  const r = await g.page.evaluate(() => {
    const S = __td.S, { CONT, checkTitles } = __td.meta;
    const eu = __td.C.map((c, i) => i).filter(i => CONT[__td.C[i].k] === 'eu');
    const none = checkTitles();
    eu.forEach(i => { S.owner[i] = S.P; });
    const got = checkTitles();
    const again = checkTitles();
    S.owner[eu.find(i => i !== S.P)] = eu.find(i => i !== S.P); // ein Land fällt ab
    checkTitles();
    const logs = S.log.filter(e => /^Neuer Titel/.test(e.text)).map(e => e.text);
    const tk = [...document.querySelectorAll('#ticker .tk')].map(e => e.textContent);
    return { none, got, again, titles: S.titles, logs, tk };
  });
  assert.deepEqual(r.none, []);
  assert.deepEqual(r.got, ['eu']);
  assert.deepEqual(r.again, []);
  assert.deepEqual(r.titles, ['eu']);
  assert.deepEqual(r.logs, ['Neuer Titel: Herrscher über Europa']);
  assert.ok(r.tk.includes('Neuer Titel: Herrscher über Europa'), r.tk.join(' | '));
  // der Bericht zeigt Titel und Sterne
  await g.page.evaluate(fakeRIn);
  const st = await g.page.evaluate(() => {
    const S = __td.S, f = __td.camp.fronts({ est: false }).find(x => x.kind === 'country');
    __td.camp.resolveAttack(f, __fakeR(0, { survA: 0.9, time: 40 }));
    __td.setTab('log');
    return { stars: S.stats.stars, txt: document.querySelector('#report').textContent };
  });
  assert.equal(st.stars, 3);
  assert.ok(/Sterne\s*★\s*3/.test(st.txt), st.txt.slice(0, 400));
  assert.ok(st.txt.includes('Herrscher über Europa'));
  assert.ok(st.txt.includes('Herrscher über Asien')); // noch offen, mit Fortschritt
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Supermacht-Fenster bei 60 %, nur einmal pro Spielstand', async () => {
  const g = await game('Österreich');
  await g.page.evaluate(() => {
    const S = __td.S, N = __td.C.length, need = Math.ceil(N * 0.6);
    let n = 1; for (let t = 0; t < N && n < need; t++) if (S.owner[t] !== S.P) { S.owner[t] = S.P; n++; }
    __td.endTurn();
  });
  await waitFor(g.page, () => document.querySelector('#celebrate'), 30000);
  const m = await g.page.evaluate(() => ({ h: document.querySelector('#celebrate h2').textContent, btn: document.querySelector('#celebrate .btn.primary').textContent,
    super: __td.S.superpower, saved: JSON.parse(localStorage.getItem('terra-dominium-v3')).celebrated }));
  assert.equal(m.h, 'Supermacht!');
  assert.equal(m.btn, 'Weiter erobern');
  assert.equal(m.super, true);
  assert.equal(m.saved.super, true);
  await g.page.click('#celebrate .btn.primary');
  assert.equal(await g.page.isVisible('#modal'), false);
  // der nächste Monat und ein neu geladener Spielstand zeigen es nicht noch einmal
  await g.page.evaluate(() => __td.endTurn());
  await g.page.waitForTimeout(1500);
  assert.equal(await g.page.evaluate(() => !!document.querySelector('#celebrate')), false);
  await g.page.reload(); await g.page.waitForFunction(() => window.__td);
  await g.page.click('#resume');
  await g.page.waitForTimeout(800);
  assert.equal(await g.page.evaluate(() => !!document.querySelector('#celebrate')), false);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Weltherrschaft: Fenster, „Neues Spiel“ führt zur Länderwahl', async () => {
  const g = await game('Österreich');
  await g.page.evaluate(() => { const S = __td.S; S.owner.forEach((_, t) => { S.owner[t] = S.P; }); __td.endTurn(); });
  await waitFor(g.page, () => document.querySelector('#celebrate'), 30000);
  const m = await g.page.evaluate(() => ({ h: document.querySelector('#celebrate h2').textContent, btn: document.querySelector('#celebrate .btn.primary').textContent,
    n: document.querySelectorAll('#celebrate').length, titles: __td.S.titles.length, won: __td.S.won }));
  assert.equal(m.h, 'Weltherrschaft!');
  assert.equal(m.btn, 'Neues Spiel');
  assert.equal(m.titles, 6);
  assert.equal(m.won, true);
  await g.page.click('#celebrate .btn.primary');
  const s = await g.page.evaluate(() => ({ start: !document.querySelector('#start').hidden, nav: document.querySelector('#bnav').hidden, S: __td.S,
    rows: document.querySelectorAll('#countryList .crow').length, save: localStorage.getItem('terra-dominium-v3') }));
  assert.equal(s.start, true);
  assert.equal(s.nav, true);
  assert.equal(s.S, null);
  assert.equal(s.rows, 196);
  assert.equal(s.save, null);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Feierfenster: das × lässt sich antippen', async () => {
  for (const w of [{ width: 1280, height: 800 }, { width: 390, height: 844 }]) {
    const g = await openGame(w);
    await startAs(g.page, 'Österreich', { history: false });
    await g.page.evaluate(() => {
      const S = __td.S, N = __td.C.length, need = Math.ceil(N * 0.6);
      let n = 1; for (let t = 0; t < N && n < need; t++) if (S.owner[t] !== S.P) { S.owner[t] = S.P; n++; }
      S.warn = null; __td.endTurn();
    });
    await waitFor(g.page, () => document.querySelector('#celebrate'), 30000);
    await g.page.waitForTimeout(1000); // the pop animation is over (the burst then lies at full size near the ×)
    const hit = await g.page.evaluate(() => {
      const b = document.querySelector('#modalX').getBoundingClientRect();
      return [[0.5, 0.5], [0.15, 0.5], [0.5, 0.85], [0.85, 0.85]].map(([fx, fy]) => document.elementFromPoint(b.x + b.width * fx, b.y + b.height * fy).id);
    });
    assert.deepEqual(hit, ['modalX', 'modalX', 'modalX', 'modalX'], JSON.stringify(w));
    // a real click: Playwright fails if the burst or the title lies on top of the ×
    await g.page.click('#modalX', { timeout: 3000 });
    assert.equal(await g.page.isVisible('#modal'), false);
    assert.deepEqual(g.errors, []);
    await g.close();
  }
});
