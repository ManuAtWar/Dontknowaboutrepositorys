// Visual review helper (not a test): writes 20 screenshots to tests/screens/
// Run: node games/terra-dominium/tests/screens.js
const path = require('path');
const { openGame, startAs } = require('./helpers');
const OUT = path.join(__dirname, 'screens');
const pick = n => __td.select(__td.idx(n));

(async () => {
  const shots = [];
  for (const [w, h, dev] of [[390, 844, 'phone'], [1280, 800, 'desk']]) {
    for (const ui of ['simple', 'pro']) {
      const name = s => path.join(OUT, `${dev}-${ui}-${s}.png`);
      const fresh = async (cfg = {}) => { const g = await openGame({ width: w, height: h, cfg: { v: 4, ui, ...cfg } }); await startAs(g.page, 'Deutschland'); return g; };
      const snap = async (g, s) => { await g.page.waitForTimeout(500); await g.page.screenshot({ path: name(s) }); shots.push(name(s)); };

      // 1 map with Poland's panel
      let g = await fresh();
      await g.page.evaluate(() => { if (__td.S.tut !== undefined) __td.S.tut = 'done'; });
      await g.page.evaluate(pick, 'Polen'); await snap(g, '1-polen');
      // 2 attack choice (simple) / attack planner (pro)
      if (ui === 'simple') await g.page.click('#panel .sp-attack'); else await g.page.click('#panel [data-act="invade"]');
      await snap(g, '2-choice');
      await g.page.evaluate(() => document.querySelector('#modalX').click());
      // 3 shop
      await g.page.evaluate(() => __td.showForces()); await snap(g, '3-shop');
      await g.close();

      // 4 guided first round, step 1 (pro: the old intro window)
      g = await openGame({ width: w, height: h, cfg: { v: 4, ui } });
      await g.page.evaluate(() => __td.startGame(__td.idx('Deutschland'))); await g.page.waitForTimeout(1500);
      await snap(g, '4-tour');
      await g.close();

      // 5 running battle after 5 s
      g = await fresh({ battle: 'watch' });
      await g.page.evaluate(() => { __td.S.tut = 'done'; });
      await g.page.evaluate(pick, 'Polen');
      if (ui === 'simple') await g.page.click('#panel .sp-attack'); else await g.page.click('#panel [data-act="tac"]');
      await g.page.waitForTimeout(5000); await snap(g, '5-battle');
      if (g.errors.length) console.log('errors', dev, ui, g.errors);
      await g.close();
    }
  }
  console.log(shots.length + ' screenshots in ' + OUT);
})();
