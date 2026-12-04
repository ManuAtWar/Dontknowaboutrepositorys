// Visual review helper (not a test): screenshots of fronts, preparation, battle and result to tests/screens/
// Run: node games/terra-dominium/tests/screens.js
const path = require('path');
const { openGame, startAs, waitFor } = require('./helpers');
const OUT = path.join(__dirname, 'screens');

(async () => {
  const shots = [];
  for (const [w, h, dev, who] of [[390, 844, 'phone', 'USA'], [1280, 800, 'desk', 'Österreich']]) {
    const g = await openGame({ width: w, height: h });
    await startAs(g.page, who);
    if (who === 'USA') await g.page.evaluate(() => { ['Kanada', 'Mexiko', 'Guatemala', 'Kuba', 'Kolumbien', 'Venezuela', 'Brasilien', 'Peru'].forEach(n => { __td.S.owner[__td.idx(n)] = __td.S.P; }); __td.setTab('fronts'); });
    const snap = async s => { const f = path.join(OUT, `${dev}-${s}.png`); await g.page.screenshot({ path: f }); shots.push(f); };
    await waitFor(g.page, () => !document.querySelector('#fronts .amp-w'), 60000);
    await snap('1-fronts');
    await g.page.click('#fronts .front:not([aria-disabled="true"])');
    await waitFor(g.page, () => document.querySelector('#prepGo') && !/amp-w/.test(document.querySelector('#prepGo').className), 15000);
    await g.page.waitForTimeout(400);
    await snap('2-prep');
    await g.page.click('#prepGo');
    await g.page.waitForTimeout(6000);
    await snap('3-battle');
    await g.page.click('#btInstant');
    await waitFor(g.page, () => !document.querySelector('#btResult').hidden);
    await g.page.waitForTimeout(700);
    await snap('4-result');
    await g.page.click('#btDone');
    await g.page.click('#bnav [data-nav="army"]'); await snap('5-army');
    await g.page.click('#bnav [data-nav="log"]'); await snap('6-report');
    if (g.errors.length) console.log('errors', dev, g.errors);
    await g.close();
  }
  console.log(shots.join('\n'));
})();
