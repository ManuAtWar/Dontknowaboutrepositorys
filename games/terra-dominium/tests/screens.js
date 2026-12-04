// Visual review helper (not a test): screenshots of the whole game on phone (390×844) and desktop (1280×800)
// to tests/screens/: fronts, preparation, a battle on each of the 8 terrains by day plus one at night, result,
// army, research, report, menu and the two celebration windows.
// Run: node games/terra-dominium/tests/screens.js [filter]   (filter: only shots whose name contains it)
const path = require('path');
const { openGame, startAs, waitFor } = require('./helpers');
const OUT = path.join(__dirname, 'screens');
const TERRAINS = ['fields', 'steppe', 'desert', 'mountain', 'jungle', 'snow', 'city', 'beach'];

// a month may end in a counter-attack: fight it out instantly so the next battle can start
async function settle(page) {
  for (let i = 0; i < 4; i++) {
    await page.waitForTimeout(500);
    const st = await page.evaluate(() => ({ def: !!document.querySelector('#defGo'), bt: !document.querySelector('#battle').hidden, res: !document.querySelector('#battle').hidden && !document.querySelector('#btResult').hidden, cel: !!document.querySelector('#celebrate') }));
    if (st.cel) { await page.click('#celGo'); continue; }
    if (st.def) { await page.click('#defGo'); await page.waitForTimeout(300); continue; }
    if (st.bt && !st.res) { await page.click('#btInstant'); await waitFor(page, () => !document.querySelector('#btResult').hidden); continue; }
    if (st.res) { await page.click('#btDone'); continue; }
    if (!(await page.evaluate(() => __td.busy))) return;
  }
}

(async () => {
  const only = process.argv[2], shots = [];
  for (const [w, h, dev, who] of [[390, 844, 'phone', 'USA'], [1280, 800, 'desk', 'Österreich']]) {
    const g = await openGame({ width: w, height: h, dpr: dev === 'phone' ? 2 : 1, seed: 7 });
    const page = g.page;
    await startAs(page, who);
    if (who === 'USA') await page.evaluate(() => { ['Kanada', 'Guatemala', 'Kuba', 'Kolumbien', 'Venezuela', 'Brasilien', 'Peru'].forEach(n => { __td.S.owner[__td.idx(n)] = __td.S.P; }); __td.setTab('fronts'); });
    // the renderer picks day or night from the battle seed: these shots force it
    await page.evaluate(() => { const R3 = __td.R3, orig = R3.setup; R3.setup = o => orig({ ...o, tod: window.__tod || o.tod }); });
    const snap = async s => { const name = `${dev}-${s}`; if (only && !name.includes(only)) return; const f = path.join(OUT, name + '.png'); await page.screenshot({ path: f }); shots.push(f); };

    await waitFor(page, () => !document.querySelector('#fronts .amp-w'), 60000);
    await snap('01-fronts');
    await page.evaluate(() => { document.querySelector('#view').scrollTop = 99999; });
    await page.waitForTimeout(200);
    await snap('01b-fronts-end');
    await page.evaluate(() => { document.querySelector('#view').scrollTop = 0; });
    await page.click('#fronts .front:not([aria-disabled="true"])');
    await waitFor(page, () => document.querySelector('#prepGo') && !/amp-w/.test(document.querySelector('#prepGo').className), 15000);
    await page.waitForTimeout(400);
    await snap('02-prep');
    await page.click('#modalX');

    // one battle per terrain by day, then one at night; each ends in a retreat (the last one in a result screen)
    const runs = TERRAINS.map(t => ({ t, tod: 'day' })).concat([{ t: 'city', tod: 'night' }]);
    for (const [i, r] of runs.entries()) {
      await settle(page);
      const ok = await page.evaluate(({ t, tod }) => {
        window.__tod = tod;
        const S = __td.S;
        S.money += 50; S.warn = null;
        // a real fight: the open land front whose owner has the most tanks
        const all = __td.camp.fronts({ est: false }).filter(x => !x.locked), tanks = x => (S.pools[x.owner] && S.pools[x.owner].m.tank) || 0;
        const f = all.filter(x => x.kind === 'country' && x.rtype === 'land').sort((a, b) => tanks(b) - tanks(a))[0] || all[0];
        if (!f) return false;
        f.terrain = t;
        __td.ui.attack(f, Object.keys(__td.sim.TACTICS)[0], 'all');
        return true;
      }, r);
      if (!ok) { console.log('keine Front für', r.t); continue; }
      await waitFor(page, () => !document.querySelector('#battle').hidden);
      await page.waitForTimeout(r.t === 'beach' ? 7000 : 5500);
      await snap(`03-battle-${String(i + 1).padStart(2, '0')}-${r.t}-${r.tod}`);
      if (i < runs.length - 1) { await page.click('#btRetreat'); await waitFor(page, () => !document.querySelector('#btResult').hidden); await page.click('#btDone'); }
    }
    await page.click('#btInstant');
    await waitFor(page, () => !document.querySelector('#btResult').hidden);
    await page.waitForTimeout(700);
    await snap('04-result');
    await page.click('#btDone');
    await settle(page);
    await page.evaluate(() => { window.__tod = null; });

    await page.click('#bnav [data-nav="army"]'); await snap('05-army');
    await page.evaluate(() => { __td.S.money += 400; __td.setTab('research'); }); await snap('06-research');
    await page.evaluate(() => { document.querySelector('#view').scrollTop = 99999; }); await page.waitForTimeout(150); await snap('06b-research-end');
    // a European title for the report
    await page.evaluate(() => { const S = __td.S, { CONT, checkTitles } = __td.meta; __td.C.forEach((c, i) => { if (CONT[c.k] === 'eu' || CONT[c.k] === 'na') S.owner[i] = S.P; }); checkTitles(); __td.setTab('log'); });
    await page.waitForTimeout(300);
    await snap('07-report');
    await page.evaluate(() => { document.querySelector('#view').scrollTop = 420; }); await page.waitForTimeout(150); await snap('07b-report-titles');
    await page.click('#bnav [data-nav="menu"]'); await snap('08-menu');

    // celebrations: 60 % → superpower, all countries → world domination
    await page.evaluate(() => { const S = __td.S, N = __td.C.length, need = Math.ceil(N * 0.6); let n = S.owner.filter(o => o === S.P).length; for (let t = 0; t < N && n < need; t++) if (S.owner[t] !== S.P) { S.owner[t] = S.P; n++; } S.warn = null; __td.setTab('fronts'); __td.endTurn(); });
    await waitFor(page, () => document.querySelector('#celebrate'), 60000);
    await page.waitForTimeout(900);
    await snap('09-superpower');
    await page.click('#celGo');
    await settle(page);
    await page.evaluate(() => { const S = __td.S; S.owner.forEach((_, t) => { S.owner[t] = S.P; }); S.warn = null; __td.endTurn(); });
    await waitFor(page, () => document.querySelector('#celebrate'), 60000);
    await page.waitForTimeout(900);
    await snap('10-world');
    await page.click('#celGo');
    await page.waitForTimeout(400);
    await snap('11-start');
    if (g.errors.length) console.log('errors', dev, g.errors);
    await g.close();
  }
  console.log(shots.join('\n'));
})().catch(e => { console.error(e); process.exit(1); });
