const { test } = require('node:test');
const assert = require('node:assert');
const { openGame, startAs, waitFor } = require('./helpers');

// clicks the first card of a front with the given terrain (or any open front)
const openFront = async (page, sel = '.front:not([aria-disabled="true"])') => {
  await page.click(sel);
  await waitFor(page, () => !document.querySelector('#modal').hidden && document.querySelector('#prep'));
};
const playToResult = async page => {
  await waitFor(page, () => !document.querySelector('#battle').hidden);
  await page.click('#btInstant');
  await waitFor(page, () => !document.querySelector('#btResult').hidden);
};

test('Start: keine Karte, Fronten sichtbar', async () => {
  const g = await openGame();
  const reqs = [];
  g.page.on('request', r => reqs.push(r.url()));
  await startAs(g.page, 'Österreich');
  const r = await g.page.evaluate(() => ({
    canvas: document.querySelector('canvas#cvBase') === null && document.querySelector('canvas#map') === null,
    fronts: document.querySelectorAll('#fronts .front').length,
    topo: 'TD_TOPO' in window, d3: 'd3' in window,
    nav: [...document.querySelectorAll('#bnav [data-nav]')].map(b => b.dataset.nav + ':' + b.textContent.trim()),
    hud: ['hudName', 'hudMoney', 'hudMoneyInc', 'hudLands', 'hudDate'].every(id => document.getElementById(id) && document.getElementById(id).textContent.trim() !== '–'),
  }));
  assert.ok(r.canvas);
  assert.ok(r.fronts >= 3, `fronts ${r.fronts}`);
  assert.equal(r.topo, false); assert.equal(r.d3, false);
  assert.deepEqual(r.nav, ['fronts:Fronten', 'army:Armee', 'research:Forschung', 'log:Bericht', 'menu:Menü']);
  assert.ok(r.hud);
  assert.ok(!reqs.some(u => /d3|topojson/.test(u)), reqs.join(' '));
  // the traffic lights fill in without blocking the list
  await waitFor(g.page, () => !document.querySelector('#fronts .amp-w'), 30000);
  const card = await g.page.evaluate(() => { const c = document.querySelector('#fronts .front'); return { amp: !!c.querySelector('.amp-g, .amp-y, .amp-r'), bar: c.querySelector('.front-vs > i').style.width, loot: /\+.*Mrd \$\/Monat/.test(c.textContent) }; });
  assert.ok(card.amp && card.loot && /%$/.test(card.bar), JSON.stringify(card));
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('v2-Spielstand zeigt Hinweis', async () => {
  const g = await openGame();
  await g.page.evaluate(() => { localStorage.setItem('terra-dominium-v2', '{"v":2}'); localStorage.removeItem('td-v2-note'); location.reload(); });
  await g.page.waitForFunction(() => window.__td && document.readyState === 'complete');
  assert.ok((await g.page.textContent('#start')).includes('Neue Version: Bitte starte ein neues Spiel.'));
  assert.ok(await g.page.isVisible('#v2Note'));
  // only once
  await g.page.reload(); await g.page.waitForFunction(() => window.__td);
  assert.equal(await g.page.isVisible('#v2Note'), false);
  await g.close();
});

test('Front → Vorbereitung → Schlacht → Ergebnis → Weiter', async () => {
  const g = await openGame();
  await startAs(g.page, 'Österreich');
  await openFront(g.page);
  const prep = await g.page.evaluate(() => ({
    title: document.querySelector('#prep h2').textContent, terrain: document.querySelector('#prepTerrain').textContent,
    tacs: document.querySelectorAll('#prep [data-tac][aria-pressed]').length, stages: [...document.querySelectorAll('#prep [data-stage]')].map(b => b.dataset.stage),
  }));
  assert.match(prep.title, /^(Angriff auf |Hauptstadt von )/);
  assert.ok(prep.terrain.includes(':'));
  assert.equal(prep.tacs, 4);
  assert.deepEqual(prep.stages, ['careful', 'normal', 'all']);
  await g.page.click('#prep [data-tac="keil"]');
  assert.equal(await g.page.getAttribute('#prep [data-tac="keil"]', 'aria-pressed'), 'true');
  await waitFor(g.page, () => /amp-[gyr]/.test(document.querySelector('#prepGo').className) && document.querySelector('#prepGo').textContent.startsWith('⚔ Angreifen · '), 15000);
  await g.page.click('#prepGo');
  await waitFor(g.page, () => !document.querySelector('#battle').hidden);
  const bt = await g.page.evaluate(() => ({ cards: !!document.querySelector('#btCards'), abil: !!document.querySelector('#btAbil'), instant: document.querySelector('#btInstant').textContent, retreat: document.querySelector('#btRetreat').textContent, sp: document.querySelectorAll('#btSpeed [data-sp]').length, time: document.querySelector('#btTime').textContent }));
  assert.match(bt.time, /^(3:00|2:5\d)$/); // the clock may already tick when the machine is busy
  assert.deepEqual({ ...bt, time: '3:00' }, { cards: false, abil: false, instant: 'Ergebnis sofort', retreat: 'Rückzug', sp: 3, time: '3:00' });
  await g.page.click('#btInstant');
  await waitFor(g.page, () => !document.querySelector('#btResult').hidden);
  const res = await g.page.evaluate(() => ({ head: document.querySelector('#btResult .outcome').textContent, txt: document.querySelector('#btResult').textContent, done: document.querySelector('#btDone').textContent }));
  assert.ok(['Sieg', 'Niederlage'].includes(res.head), res.head);
  assert.ok(res.txt.includes('Verluste') && res.txt.includes('Beute'));
  if (res.head === 'Sieg') assert.ok(await g.page.locator('#btResult .stars').count() === 1);
  assert.equal(res.done, 'Weiter');
  await g.page.click('#btDone');
  await waitFor(g.page, () => document.querySelector('#battle').hidden);
  assert.equal(await g.page.evaluate(() => __td.S.turn), 1);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Ergebnis sofort = Ende ansehen (dieselbe Schlacht)', async () => {
  const g = await openGame();
  await startAs(g.page, 'Österreich');
  const r = await g.page.evaluate(() => {
    const f = __td.camp.fronts({ est: false }).find(x => !x.locked);
    const spec = __td.camp.frontSpec(f, 'keil', 'all', 4242);
    const a = __td.sim.makeBattle(spec); for (let i = 0; i < 300; i++) __td.sim.stepBattle(a, 0.04); __td.sim.finishBattle(a);
    const b = __td.sim.runBattle(spec);
    return [JSON.stringify(a.R), JSON.stringify(b)];
  });
  assert.equal(r[0], r[1]);
  await g.close();
});

test('Rückzug beendet die Schlacht als Rückzug', async () => {
  const g = await openGame();
  await startAs(g.page, 'Österreich');
  await openFront(g.page);
  await g.page.click('#prepGo');
  await waitFor(g.page, () => !document.querySelector('#battle').hidden);
  await g.page.click('#btRetreat');
  await waitFor(g.page, () => !document.querySelector('#btResult').hidden);
  assert.equal(await g.page.textContent('#btResult .outcome'), 'Rückzug');
  await g.close();
});

test('Taktik-Hinweis „stark hier“', async () => {
  const g = await openGame();
  await startAs(g.page, 'Österreich');
  // Schweiz is mountain terrain and borders Österreich
  await openFront(g.page, `.front[data-kind="country"][data-t="${await g.page.evaluate(() => __td.idx('Schweiz'))}"]`);
  const r = await g.page.evaluate(() => Object.fromEntries([...document.querySelectorAll('#prep [data-tac]')].map(b => [b.dataset.tac, b.textContent.includes('stark hier')])));
  assert.deepEqual(r, { keil: false, luft: false, welle: true, halten: false });
  assert.ok((await g.page.textContent('#prepTerrain')).includes('Gebirge'));
  await g.close();
});

test('Gesperrte Boss-Hauptstadt ist nicht angreifbar', async () => {
  const g = await openGame();
  await startAs(g.page, 'Polen');
  // Russland gets Belarus and Ukraine: a multi-country boss next door
  await g.page.evaluate(() => { const S = __td.S, r = __td.idx('Russland'); ['Belarus', 'Ukraine'].forEach(n => { S.owner[__td.idx(n)] = r; }); __td.setTab('fronts'); });
  const locked = g.page.locator('.front[data-kind="capital"][aria-disabled="true"]');
  assert.ok(await locked.count() >= 1);
  assert.ok((await locked.first().textContent()).includes('Boss'));
  await locked.first().click({ force: true });
  await g.page.waitForTimeout(200);
  assert.equal(await g.page.isVisible('#prep'), false);
  await g.close();
});

test('Verteidigung', async () => {
  const g = await openGame();
  await startAs(g.page, 'Österreich');
  await g.page.evaluate(() => { const S = __td.S; S.warn = { o: __td.idx('Deutschland'), t: S.P }; });
  await openFront(g.page);
  await g.page.click('#prepGo');
  await playToResult(g.page);
  await g.page.click('#btDone');
  await waitFor(g.page, () => !document.querySelector('#modal').hidden && document.querySelector('#defense'));
  assert.ok((await g.page.textContent('#defense h2')).includes('Deutschland greift Österreich an!'));
  assert.equal(await g.page.locator('#defense [data-tac]').count(), 4);
  await g.page.click('#defense [data-tac="welle"]');
  assert.equal(await g.page.textContent('#defGo'), 'Verteidigen');
  await g.page.click('#defGo');
  await playToResult(g.page);
  assert.ok(['Sieg', 'Niederlage'].includes(await g.page.textContent('#btResult .outcome')));
  await g.page.click('#btDone');
  await waitFor(g.page, () => document.querySelector('#battle').hidden && !__td.busy);
  assert.equal(await g.page.evaluate(() => __td.S.turn), 1);
  assert.ok(await g.page.locator('#ticker .tk').count() >= 1);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Handy: USA mit 30 Fronten ohne Überlauf', async () => {
  const g = await openGame({ width: 390, height: 844 });
  await startAs(g.page, 'USA');
  // late game: the USA hold the Americas
  await g.page.evaluate(() => {
    const S = __td.S;
    ['Kanada', 'Mexiko', 'Guatemala', 'Kuba', 'Kolumbien', 'Venezuela', 'Brasilien', 'Peru', 'Panama', 'Honduras', 'Nicaragua', 'Ecuador', 'Bolivien'].forEach(n => { const i = __td.idx(n); if (i >= 0) S.owner[i] = S.P; });
    __td.setTab('fronts');
  });
  const n = await g.page.locator('#fronts .front').count();
  assert.ok(n >= 30, `fronts ${n}`);
  const ov = await g.page.evaluate(() => {
    const v = document.querySelector('#view');
    return { doc: document.documentElement.scrollWidth, view: v.scrollWidth - v.clientWidth, scrolls: v.scrollHeight > v.clientHeight,
      cards: [...document.querySelectorAll('.front')].every(c => c.getBoundingClientRect().right <= 390 + 0.5 && c.scrollWidth <= c.clientWidth + 1) };
  });
  assert.ok(ov.doc <= 390 && ov.view <= 0 && ov.cards, JSON.stringify(ov));
  assert.ok(ov.scrolls);
  await g.page.locator('#fronts .front:not([aria-disabled="true"])').last().scrollIntoViewIfNeeded();
  await openFront(g.page, '#fronts .front:not([aria-disabled="true"]) >> nth=-1');
  await waitFor(g.page, () => !/amp-w/.test(document.querySelector('#prepGo').className), 15000);
  const fit = await g.page.evaluate(() => { const s = document.querySelector('#modal .sheet').getBoundingClientRect(), b = document.querySelector('#prepGo').getBoundingClientRect(); return { h: s.height, w: s.right, go: b.bottom, sw: document.documentElement.scrollWidth }; });
  assert.ok(fit.h <= 844 && fit.go <= 844 && fit.w <= 390 && fit.sw <= 390, JSON.stringify(fit));
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Navigationsknöpfe', async () => {
  const g = await openGame({ width: 390, height: 844 });
  await startAs(g.page, 'Deutschland');
  await g.page.click('#bnav [data-nav="army"]');
  assert.equal(await g.page.locator('#army .pk').count(), 4);
  await g.page.click('#bnav [data-nav="research"]');
  assert.ok(await g.page.isVisible('#research'));
  await g.page.click('#bnav [data-nav="log"]');
  const rep = await g.page.textContent('#view');
  for (const w of ['Lagebericht', 'Länder', 'Siege', 'Niederlagen', 'Größte Schlacht', 'Weltmächte', 'Tagebuch']) assert.ok(rep.includes(w), w);
  await g.page.click('#bnav [data-nav="menu"]');
  const menu = await g.page.textContent('#view');
  for (const w of ['Neues Spiel', 'Ton', 'Tempo']) assert.ok(menu.includes(w), w);
  await g.page.click('#menu [data-cfg="speed"][data-v="2"]');
  assert.equal(await g.page.evaluate(() => __td.CFG.speed), 2);
  await g.page.click('#menuNew');
  assert.ok(await g.page.isVisible('#start'));
  assert.equal(await g.page.evaluate(() => document.documentElement.scrollWidth), 390);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Handy-Schlacht: eigene Einheiten sind im Bild', async () => {
  const g = await openGame({ width: 390, height: 844 });
  await startAs(g.page, 'Deutschland');
  await openFront(g.page);
  await g.page.click('#prepGo');
  await waitFor(g.page, () => !document.querySelector('#battle').hidden);
  // sample several moments: from 3 s on, some own unit must always be inside the canvas
  const seen = [];
  for (let i = 0; i < 4; i++) {
    await g.page.waitForTimeout(i ? 1500 : 3000);
    seen.push(await g.page.evaluate(() => {
      const B = __td.TB; if (!B || B.over) return null;
      const me = B.meta.player, own = B.units.filter(u => u.side === me && u.hp > 0);
      return own.some(u => { const p = __td.project(u.x, u.y); return p.x >= 0 && p.x <= p.w; });
    }));
  }
  assert.ok(seen.every(v => v !== false), JSON.stringify(seen));
  assert.ok(seen.some(v => v === true), JSON.stringify(seen));
  await g.close();
});

test('Keine Schätzungen, solange die Vorbereitung offen ist', async () => {
  const g = await openGame({ width: 390, height: 844 });
  await startAs(g.page, 'USA');
  await openFront(g.page);
  await waitFor(g.page, () => !/amp-w/.test(document.querySelector('#prepGo').className), 15000);
  const n0 = await g.page.evaluate(() => __td.estCalls);
  await g.page.waitForTimeout(1000);
  const n1 = await g.page.evaluate(() => __td.estCalls);
  assert.equal(n1, n0);
  // closed again: the list continues
  await g.page.click('#modalX');
  await waitFor(g.page, () => __td.estCalls > 0, 5000);
  await g.page.waitForTimeout(1500);
  assert.ok(await g.page.evaluate(n => __td.estCalls > n, n1));
  await g.close();
});
