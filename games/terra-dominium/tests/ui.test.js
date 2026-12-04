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
  await g.page.waitForTimeout(500); // a tap in the first 0,4 s is ignored (double tap on "Weiter")
  await g.page.click('#defGo');
  await playToResult(g.page);
  assert.ok(['Sieg', 'Niederlage', 'Gehalten'].includes(await g.page.textContent('#btResult .outcome')));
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
  await g.page.click('#menuNew'); // second tap confirms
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

// ---------- fixes of the final review ----------
// starts a battle on the first open front and plays it to the result screen
const battleToResult = async page => {
  await openFront(page);
  await page.click('#prepGo');
  await playToResult(page);
};

test('Menü: „Neues Spiel“ fragt nach, zweites Tippen bestätigt', async () => {
  const g = await openGame({ width: 390, height: 844 });
  await startAs(g.page, 'Österreich');
  await g.page.click('#bnav [data-nav="menu"]');
  await g.page.click('#menuNew');
  assert.equal(await g.page.textContent('#menuNew'), 'Wirklich neu starten? Spielstand geht verloren');
  assert.equal(await g.page.isVisible('#start'), false);
  assert.ok(await g.page.evaluate(() => !!localStorage.getItem('terra-dominium-v3') && !!__td.S));
  // after 3 s the button is back to normal and needs two taps again
  await g.page.waitForTimeout(3300);
  assert.equal(await g.page.textContent('#menuNew'), 'Neues Spiel');
  await g.page.click('#menuNew');
  assert.equal(await g.page.isVisible('#start'), false);
  await g.page.click('#menuNew');
  assert.ok(await g.page.isVisible('#start'));
  assert.equal(await g.page.evaluate(() => localStorage.getItem('terra-dominium-v3')), null);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Verteidigungsfenster: nur „Verteidigen“ startet, Hintergrund und Esc nicht', async () => {
  const g = await openGame();
  await startAs(g.page, 'Österreich');
  await g.page.evaluate(() => { const S = __td.S; S.warn = { o: __td.idx('Deutschland'), t: S.P }; S.autoBuy = false; });
  await g.page.evaluate(() => __td.endTurn());
  await waitFor(g.page, () => !document.querySelector('#modal').hidden && document.querySelector('#defense'));
  assert.equal(await g.page.isVisible('#modalX'), false);
  // a double tap right after opening: ignored
  await g.page.click('#defGo');
  await g.page.mouse.click(5, 5); // backdrop
  await g.page.keyboard.press('Escape');
  await g.page.waitForTimeout(300);
  const st = await g.page.evaluate(() => ({ def: !!document.querySelector('#defense'), battle: !document.querySelector('#battle').hidden }));
  assert.deepEqual(st, { def: true, battle: false });
  await g.page.waitForTimeout(400);
  await g.page.click('#defense [data-tac="welle"]');
  await g.page.click('#defGo');
  await waitFor(g.page, () => !document.querySelector('#battle').hidden);
  assert.match(await g.page.textContent("#btTac"), /Taktik: Infanteriewelle/);
  assert.equal(await g.page.isVisible('#modalX'), false); // modal closed
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Neu laden auf dem Ergebnisbildschirm: kein Gratis-Kampf, Verteidigung bleibt fällig', async () => {
  const g = await openGame();
  await startAs(g.page, 'Österreich');
  await g.page.evaluate(() => { const S = __td.S; S.warn = { o: __td.idx('Deutschland'), t: S.P }; });
  await battleToResult(g.page);
  const before = await g.page.evaluate(() => { const s = JSON.parse(localStorage.getItem('terra-dominium-v3')); return { turn: s.turn, pend: s.pendEnd, battles: s.stats.battles }; });
  assert.deepEqual(before, { turn: 0, pend: true, battles: 1 });
  await g.page.reload(); await g.page.waitForFunction(() => window.__td);
  await g.page.click('#resume');
  // the month ends at once: next month, and the warned defence opens
  await waitFor(g.page, () => !document.querySelector('#modal').hidden && document.querySelector('#defense'));
  const s1 = await g.page.evaluate(() => ({ turn: __td.S.turn, pend: __td.S.pendEnd, def: __td.S.pendDef && __td.C[__td.S.pendDef.o].n }));
  assert.deepEqual(s1, { turn: 1, pend: false, def: 'Deutschland' });
  // reload during the defence window: it is still due
  await g.page.reload(); await g.page.waitForFunction(() => window.__td);
  await g.page.click('#resume');
  await waitFor(g.page, () => !document.querySelector('#modal').hidden && document.querySelector('#defense'));
  assert.equal(await g.page.evaluate(() => __td.S.turn), 1);
  await g.page.waitForTimeout(500);
  await g.page.click('#defGo');
  await playToResult(g.page);
  assert.equal(await g.page.evaluate(() => JSON.parse(localStorage.getItem('terra-dominium-v3')).pendDef), null);
  await g.page.click('#btDone');
  await waitFor(g.page, () => document.querySelector('#battle').hidden && !__td.busy);
  // and once more: a reload now neither repeats the defence nor ends another month
  await g.page.reload(); await g.page.waitForFunction(() => window.__td);
  await g.page.click('#resume');
  await g.page.waitForTimeout(800);
  assert.deepEqual(await g.page.evaluate(() => ({ turn: __td.S.turn, def: !!document.querySelector('#defense') })), { turn: 1, def: false });
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Angreifer an der 20-%-Grenze: Verteidigung zeigt „Gehalten“', async () => {
  const g = await openGame();
  await startAs(g.page, 'Österreich', { history: false });
  await g.page.evaluate(() => {
    const S = __td.S, de = __td.idx('Deutschland'), N = __td.C.length, cap = Math.floor(0.2 * N);
    // a few above the cap, in case an AI war takes one of them this month
    let n = 1; for (let t = 0; t < N && n < cap + 5; t++) if (S.owner[t] === t && t !== S.P && t !== de) { S.owner[t] = de; n++; }
    S.warn = { o: de, t: S.P }; S.autoBuy = false;
    __td.endTurn();
  });
  await waitFor(g.page, () => !document.querySelector('#modal').hidden && document.querySelector('#defense'));
  await g.page.waitForTimeout(500);
  await g.page.click('#defGo');
  await waitFor(g.page, () => !document.querySelector('#battle').hidden);
  await g.page.evaluate(() => __td.sim.battleResult(__td.TB, 0, false)); // the attacker wins the field; the next frame shows the result
  await waitFor(g.page, () => !document.querySelector('#btResult').hidden);
  const r = await g.page.evaluate(() => ({ head: document.querySelector('#btResult .outcome').textContent, cls: document.querySelector('#btResult .outcome').className,
    sub: document.querySelector('#btResult .sub').textContent, own: __td.S.owner[__td.S.P] === __td.S.P, wins: __td.S.stats.wins, losses: __td.S.stats.losses }));
  assert.equal(r.head, 'Gehalten');
  assert.match(r.cls, /\bwin\b/);
  assert.equal(r.sub, 'Der Angreifer ist zu ausgedehnt, um Österreich zu halten.');
  assert.equal(r.own, true);
  assert.equal(r.wins, 1);
  assert.equal(r.losses, 0);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Spiel beendet: Fronten zeigen die Bilanz mit „Neues Spiel“, Start nennt das Spiel beendet', async () => {
  const g = await openGame({ width: 390, height: 844 });
  await startAs(g.page, 'Österreich');
  await g.page.evaluate(() => { const S = __td.S; S.over = true; S.won = false; S.owner.forEach((_, t) => { if (S.owner[t] === S.P) S.owner[t] = __td.idx('Deutschland'); }); __td.setTab('fronts'); });
  const txt = await g.page.textContent('#fronts');
  assert.ok(txt.includes('Dein Reich ist gefallen'), txt);
  assert.ok(!txt.includes('Keine Front erreichbar'), txt);
  assert.ok(!txt.includes('Unter Menü'), txt);
  assert.equal(await g.page.locator('#btnWait').count(), 0);
  await g.page.evaluate(() => { localStorage.setItem('terra-dominium-v3', JSON.stringify(__td.S)); });
  await g.page.reload(); await g.page.waitForFunction(() => window.__td);
  const resume = await g.page.textContent('#resume');
  assert.match(resume, /^Beendetes Spiel ansehen: Österreich · Niederlage/);
  assert.doesNotMatch(resume, /fortsetzen/);
  await g.page.click('#resume');
  await g.page.waitForSelector('#overNew');
  await g.page.click('#overNew');
  assert.ok(await g.page.isVisible('#start'));
  assert.equal(await g.page.evaluate(() => localStorage.getItem('terra-dominium-v3')), null);
  // a won game: victory summary
  await startAs(g.page, 'Österreich');
  await g.page.evaluate(() => { const S = __td.S; S.over = true; S.won = true; S.celebrated = { super: true, world: true }; S.owner.forEach((_, t) => { S.owner[t] = S.P; }); __td.setTab('fronts'); });
  assert.ok((await g.page.textContent('#fronts')).includes('Weltherrschaft!'));
  assert.equal(await g.page.locator('#overNew').count(), 1);
  assert.equal(await g.page.evaluate(() => document.documentElement.scrollWidth), 390);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Monatsnachrichten: Lieferung und Nachrüstung als eine kurze Zeile, Einzelheiten im Bericht', async () => {
  const g = await openGame();
  await startAs(g.page, 'Deutschland', { history: false });
  await g.page.evaluate(() => { __td.S.autoBuy = true; __td.S.money = 10; __td.S.warn = null; __td.endTurn(); });
  await waitFor(g.page, () => !__td.busy, 30000);
  await g.page.waitForTimeout(2500); // last month's news are through
  // every ticker line of the month (the ticker keeps only the newest few)
  await g.page.evaluate(() => {
    window.__tk = [];
    new MutationObserver(ms => ms.forEach(m => m.addedNodes.forEach(n => { if (n.classList && n.classList.contains('tk')) __tk.push(n.textContent); })))
      .observe(document.querySelector('#ticker'), { childList: true });
    __td.S.warn = null; __td.endTurn();
  });
  await waitFor(g.page, () => !__td.busy, 30000);
  await g.page.waitForTimeout(6000);
  const r = await g.page.evaluate(() => ({ tk: __tk,
    log: __td.S.log.filter(e => e.turn === 1).map(e => e.text) }));
  console.log('Ticker', JSON.stringify(r.tk));
  assert.ok(r.tk.some(t => /Einnahmen \+.* · Nachschub: 1 Lieferung eingetroffen|Einnahmen \+.* · Nachschub: \d+ Lieferungen eingetroffen/.test(t)), JSON.stringify(r.tk));
  assert.ok(!r.tk.some(t => /^Lieferung:|^Automatisch nachgerüstet/.test(t)), JSON.stringify(r.tk));
  assert.ok(r.tk.every(t => t.length < 140), JSON.stringify(r.tk));
  // the AI wars of the month: one line, not one per war
  assert.ok(r.tk.filter(t => / erobert /.test(t)).length <= 1, JSON.stringify(r.tk));
  assert.ok(r.tk.length <= 4, JSON.stringify(r.tk));
  assert.ok(r.log.some(t => t.startsWith('Lieferung:')) && r.log.some(t => t.startsWith('Automatisch nachgerüstet')), JSON.stringify(r.log));
  assert.deepEqual(g.errors, []);
  await g.close();
});
