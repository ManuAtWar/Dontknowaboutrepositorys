const { test } = require('node:test');
const assert = require('node:assert');
const { openGame, startAs } = require('./helpers');

// A battle driven directly in the page: simulation steps plus R3 frames (like watchBattle, without the screen around it).
// opt: { a, d, secs, tod, terrain, measure (number of frames to time at the end), every (sim steps per frame) }
function fxRun(opt) {
  const { a = 'Österreich', d = 'Ungarn', secs = 30, tod, terrain = 'fields', measure = 0, every = 1, seed = 5 } = opt;
  const { makeBattle, stepBattle } = __td.sim, C = __td.C, R3 = __td.R3, ia = __td.idx(a), id = __td.idx(d);
  const spec = {
    att: { m: { ...C[ia].mil }, t: C[ia].t, tactic: 'keil', mods: {} },
    def: { m: { ...C[id].mil }, t: C[id].t, tactic: __td.sim.defTactic(terrain), mods: {} },
    terrain, sea: false, fort: { w: 1, a: 1 }, capital: false, seed,
  };
  const B = makeBattle(spec);
  document.querySelector('#battle').hidden = false;
  R3.setup({ terrain, tod, seed, fort: spec.fort, lookA: R3.lookFor(ia, '#f0b43c'), lookD: R3.lookFor(id, '#d8402f') });
  B.hooks = { add: u => R3.add(u), kill: u => R3.kill(u), shot() {}, boom() {} };
  const DT = 0.04, steps = Math.round(secs / DT), times = [];
  let maxFx = { blood: 0, craters: 0, debris: 0, corpses: 0 };
  for (let i = 0; i < steps && !B.over; i++) {
    stepBattle(B, DT);
    if (i % every) continue;
    const t0 = performance.now();
    R3.frame(DT * every, B);
    const ms = performance.now() - t0;
    if (i >= steps - measure * every) times.push(ms);
    const f = R3.debugFx();
    for (const k in maxFx) maxFx[k] = Math.max(maxFx[k], f[k]);
  }
  const res = { fx: R3.debugFx(), max: maxFx, time: B.time, units: B.units.length, mean: times.length ? times.reduce((s, t) => s + t, 0) / times.length : 0, n: times.length };
  R3.clear();
  return res;
}

test('Brutal: Blut und Krater nach 30 s Schlacht', async () => {
  const g = await openGame();
  assert.equal(await g.page.evaluate(() => __td.CFG.fx), 'brutal');
  const r = await g.page.evaluate(fxRun, { secs: 30 });
  console.log('brutal 30 s', JSON.stringify(r.fx));
  assert.ok(r.fx.blood > 0, 'blood ' + r.fx.blood);
  assert.ok(r.fx.craters > 0, 'craters ' + r.fx.craters);
  assert.ok(r.max.corpses > 0, 'corpses');
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Ohne Blut: kein Blut, aber Krater', async () => {
  const g = await openGame({ cfg: { v: 5, fx: 'clean' } });
  assert.equal(await g.page.evaluate(() => __td.CFG.fx), 'clean');
  const r = await g.page.evaluate(fxRun, { secs: 30 });
  console.log('clean 30 s', JSON.stringify(r.fx), JSON.stringify(r.max));
  assert.equal(r.max.blood, 0);
  assert.ok(r.fx.craters > 0, 'craters ' + r.fx.craters);
  assert.equal(r.fx.bloodSpawned, 0, 'no blood particles');
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Obergrenzen', async () => {
  const g = await openGame();
  const r = await g.page.evaluate(fxRun, { a: 'USA', d: 'China', secs: 150, every: 2 });
  console.log('Riesenschlacht 150 s', JSON.stringify(r.max), 'Zeit', r.time.toFixed(0));
  assert.ok(r.max.blood <= 120, 'blood ' + r.max.blood);
  assert.ok(r.max.craters <= 60, 'craters ' + r.max.craters);
  assert.ok(r.max.debris <= 200, 'debris ' + r.max.debris);
  assert.ok(r.max.corpses <= 160, 'corpses ' + r.max.corpses);
  assert.ok(r.max.blood > 30 && r.max.craters > 20 && r.max.debris > 30, JSON.stringify(r.max));
  assert.deepEqual(g.errors, []);
  await g.close();
});

for (const [name, view, tod] of [['Tag', { width: 1280, height: 800 }, 'day'], ['Nacht', { width: 1280, height: 800 }, 'night'], ['Nacht, Handy dpr 2', { width: 390, height: 844, dpr: 2 }, 'night']]) {
  test(`Bildzeit Riesenschlacht (${name})`, async () => {
    const g = await openGame(view);
    const r = await g.page.evaluate(fxRun, { a: 'USA', d: 'China', secs: 32, measure: 300, tod });
    console.log(`Bildzeit ${name}: ${r.mean.toFixed(2)} ms über ${r.n} Bilder, ${r.units} Einheiten`);
    assert.equal(r.n, 300);
    assert.ok(r.mean < 33, 'mean ' + r.mean);
    assert.deepEqual(g.errors, []);
    await g.close();
  });
}

test('Einstellung Effekte', async () => {
  // an older config (v4, no fx) is migrated to the default "brutal"
  const g = await openGame({ cfg: { v: 4, speed: 2, aggr: 1, money: 1, name: '', color: '#f0b43c' } });
  assert.deepEqual(await g.page.evaluate(() => ({ v: __td.CFG.v, fx: __td.CFG.fx, speed: __td.CFG.speed })), { v: 5, fx: 'brutal', speed: 2 });
  await startAs(g.page, 'Österreich');
  await g.page.click('#bnav [data-nav="menu"]');
  assert.equal((await g.page.textContent('#menu [data-cfg="fx"][data-v="brutal"]')).trim(), 'Brutal');
  assert.equal((await g.page.textContent('#menu [data-cfg="fx"][data-v="clean"]')).trim(), 'Ohne Blut');
  assert.equal(await g.page.getAttribute('#menu [data-cfg="fx"][data-v="brutal"]', 'aria-pressed'), 'true');
  await g.page.click('#menu [data-cfg="fx"][data-v="clean"]');
  const st = await g.page.evaluate(() => JSON.parse(localStorage.getItem('td-cfg')));
  assert.equal(st.fx, 'clean');
  assert.equal(st.v, 5);
  assert.equal(await g.page.getAttribute('#menu [data-cfg="fx"][data-v="clean"]', 'aria-pressed'), 'true');
  assert.deepEqual(g.errors, []);
  await g.close();
});
