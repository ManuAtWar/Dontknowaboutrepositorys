const { test } = require('node:test');
const assert = require('node:assert');
const { openGame, startAs } = require('./helpers');

// Wachstum des Imperiums: Forschung, Generäle, Länderfähigkeiten und die Abnahme-Kampagnen.
async function game(name) { const g = await openGame(); await startAs(g.page, name, { history: false }); return g; }

// Ein erfundenes Schlachtergebnis (Sieg/Niederlage des Angreifers) im Format von runBattle.
function fakeRIn() {
  window.__fakeR = (winner, o = {}) => {
    const t = { inf: [10, winner ? 10 : 2], tank: [6, winner ? 6 : 1], art: [2, 2], heli: [0, 0], jet: [0, 0], bunker: [0, 0], aa: [0, 0] };
    const res = { A: {}, D: {} };
    Object.keys(t).forEach(k => { res.A[k] = { init: t[k][0], alive: Math.round(t[k][0] * (o.survA ?? 0.8)) }; res.D[k] = { init: t[k][0], alive: t[k][1] }; });
    return { winner, time: o.time ?? 50, timeout: false, survA: o.survA ?? 0.8, survD: winner ? 0.9 : 0.2, res, lossA: o.lossA || {}, lossD: o.lossD || {} };
  };
}

test('Forschung Panzer Stufe 2 erhöht Siegquote', async () => {
  const g = await game('Österreich');
  const r = await g.page.evaluate(() => {
    const S = __td.S, cmp = __td.camp, hu = __td.idx('Ungarn');
    const f = cmp.fronts({ est: false }).find(x => x.kind === 'country' && x.t === hu);
    // ein knappes Duell: die Armee des Angreifers so skalieren, dass ohne Forschung etwa die Hälfte gewinnt
    const m0 = { ...S.pools[S.P].m };
    const wins = mul => { let w = 0; for (let s = 1; s <= 20; s++) if (__td.sim.runBattle(cmp.frontSpec(f, 'keil', 'all', s)).winner === 0) w++; return w; };
    let pick = 1, best = 99;
    for (const mul of [0.6, 0.8, 1, 1.2, 1.5, 2, 2.5, 3]) {
      Object.keys(m0).forEach(k => { S.pools[S.P].m[k] = m0[k] * mul; });
      const w = wins(); if (Math.abs(w - 10) < best) { best = Math.abs(w - 10); pick = mul; }
    }
    Object.keys(m0).forEach(k => { S.pools[S.P].m[k] = m0[k] * pick; });
    const base = wins();
    S.research.armor = 2;
    const mods = cmp.frontSpec(f, 'keil', 'all', 1).att.mods;
    const res = wins();
    return { pick, base, res, mods };
  });
  console.log('Forschung', JSON.stringify(r));
  assert.ok(Math.abs(r.mods.dmg.tank - 1.16) < 1e-9 && Math.abs(r.mods.dmg.art - 1.16) < 1e-9, JSON.stringify(r.mods));
  assert.ok(!r.mods.dmg.inf || r.mods.dmg.inf === 1);
  assert.ok(r.res >= r.base && r.res > r.base, JSON.stringify(r));
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Forschung kostet und ist bei 5 gedeckelt', async () => {
  const g = await game('Österreich');
  const r = await g.page.evaluate(() => {
    const S = __td.S, cmp = __td.camp;
    S.money = 0;
    const poor = cmp.buyResearch('inf');
    const c0 = cmp.researchCost('inf'), inc = __td.ui.income();
    S.money = 1e6;
    const costs = [], oks = [];
    for (let i = 0; i < 6; i++) { const c = cmp.researchCost('inf'), m = S.money; oks.push(cmp.buyResearch('inf')); costs.push(+(m - S.money).toFixed(6)); if (!oks[i]) costs[i] = c; }
    return { poor, c0, inc, oks, costs, lvl: S.research.inf, other: S.research.armor, G: __td.growth };
  });
  console.log('Forschungskosten', JSON.stringify(r));
  assert.equal(r.poor, false);
  assert.ok(Math.abs(r.c0 - Math.max(r.G.RES_MIN, r.inc * r.G.RES_K)) < 1e-9, JSON.stringify(r)); // an die Einnahmen gekoppelt
  assert.deepEqual(r.oks, [true, true, true, true, true, false]);
  for (let i = 1; i < 5; i++) assert.ok(r.costs[i] >= r.costs[i - 1], 'Kosten steigen');
  assert.equal(r.lvl, 5);
  assert.equal(r.other, 0);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Höchstens 2 Generäle im Einsatz', async () => {
  const g = await game('Österreich');
  const r = await g.page.evaluate(() => {
    const S = __td.S, cmp = __td.camp;
    S.money = 0;
    const poor = cmp.hireGeneral('blitz');
    S.money = 1e6;
    const h = ['blitz', 'eisen', 'luft'].map(k => cmp.hireGeneral(k));
    const again = cmp.hireGeneral('blitz');
    const on = () => S.generals.filter(x => x.on).map(x => x.k).sort().join(',');
    const on1 = on();
    const t1 = cmp.toggleGeneral('luft'), on2 = on();
    cmp.toggleGeneral('blitz'); const t2 = cmp.toggleGeneral('luft'), on3 = on();
    // Wirkung: Luftmarschall +1 Luftschlag, Eiserne Verteidigung nur bei Verteidigung
    const f = cmp.fronts({ est: false }).find(x => x.kind === 'country');
    const att = cmp.frontSpec(f, 'keil', 'all', 1).att.mods;
    const def = cmp.defenseSpec({ o: __td.idx('Deutschland'), t: S.P }, 'halten', 1).def.mods;
    return { poor, h, again, on1, t1, on2, t2, on3, att, def, cost: cmp.generalCost(), inc: __td.ui.income(), G: __td.growth };
  });
  console.log('Generäle', JSON.stringify(r));
  assert.equal(r.poor, false);
  assert.deepEqual(r.h, [true, true, true]);
  assert.equal(r.again, false);
  assert.equal(r.on1, 'blitz,eisen');
  assert.equal(r.t1, false);
  assert.equal(r.on2, 'blitz,eisen');
  assert.equal(r.t2, true);
  assert.equal(r.on3, 'eisen,luft');
  assert.equal(r.att.air, 1);
  assert.ok(!r.att.hp || r.att.hp === 1, 'Eiserne Verteidigung nicht im Angriff');
  assert.ok(Math.abs(r.def.hp - 1.5 * 1.25) < 1e-9, JSON.stringify(r.def)); // Kernland ×1,5 und Eiserne Verteidigung ×1,25
  assert.ok(Math.abs(r.cost - Math.max(r.G.GEN_MIN, r.inc * r.G.GEN_K)) < 1e-9);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Blitzkrieg macht Panzer in den ersten 30 s schneller, Feldarzt spart Infanterie', async () => {
  const g = await game('Österreich');
  await g.page.evaluate(fakeRIn);
  const r = await g.page.evaluate(() => {
    const S = __td.S, cmp = __td.camp, sim = __td.sim;
    const f = cmp.fronts({ est: false }).find(x => x.kind === 'country' && x.terrain === 'fields') || cmp.fronts({ est: false })[0];
    const tankX = (spec, T) => { const B = sim.makeBattle(spec); while (B.time < T && !B.over) sim.stepBattle(B, 0.04); const t = B.units.filter(u => u.side === 0 && u.ty === 'tank'); return t.length ? Math.max(...t.map(u => u.x)) : 0; };
    const x0 = tankX(cmp.frontSpec(f, 'keil', 'all', 3), 8);
    S.money = 1e6; cmp.hireGeneral('blitz'); cmp.hireGeneral('arzt');
    const spec = cmp.frontSpec(f, 'keil', 'all', 3), x1 = tankX(spec, 8);
    // Feldarzt: Infanterie-Verluste im Pool ×0,8
    const sol0 = S.pools[S.P].m.sol;
    cmp.resolveAttack(f, __fakeR(1, { lossA: { sol: 10, tank: 2 } }));
    return { x0, x1, speed: spec.att.mods.speed, speedT: spec.att.mods.speedT, dSol: sol0 - S.pools[S.P].m.sol };
  });
  console.log('Blitz/Arzt', JSON.stringify(r));
  assert.ok(r.x1 > r.x0, JSON.stringify(r));
  assert.equal(r.speed.tank, 1.25);
  assert.equal(r.speedT, 30);
  assert.ok(Math.abs(r.dSol - 8) < 1e-6, JSON.stringify(r));
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Fähigkeit beim Erobern von Israel', async () => {
  const g = await game('Ägypten');
  await g.page.evaluate(fakeRIn);
  const r = await g.page.evaluate(() => {
    const S = __td.S, cmp = __td.camp, il = __td.idx('Israel');
    const f = cmp.fronts({ est: false }).find(x => x.kind === 'country' && x.t === il);
    if (!f) return { f: null };
    const res = cmp.resolveAttack(f, __fakeR(0));
    const g2 = cmp.fronts({ est: false }).find(x => x.kind === 'country');
    const sp = cmp.frontSpec(g2, 'keil', 'all', 1);
    const dsp = cmp.defenseSpec({ o: __td.idx('Libyen'), t: S.P }, 'halten', 1);
    return { got: res.conquered.includes(il), ab: S.abilities.slice(), log: S.log.some(e => /Neue Fähigkeit/.test(e.text)),
      enemyStrike: sp.def.mods.strike, enemyArt: sp.def.mods.dmg && sp.def.mods.dmg.art, defEnemyStrike: dsp.att.mods.strike };
  });
  console.log('Israel', JSON.stringify(r));
  assert.equal(r.got, true, JSON.stringify(r));
  assert.deepEqual(r.ab, ['Israel']);
  assert.equal(r.log, true);
  assert.ok(Math.abs(r.enemyStrike - 0.7) < 1e-9 && Math.abs(r.enemyArt - 0.7) < 1e-9 && Math.abs(r.defEnemyStrike - 0.7) < 1e-9, JSON.stringify(r));
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Länderfähigkeiten wirken in der Schlacht und im Laden', async () => {
  const g = await game('Österreich');
  const r = await g.page.evaluate(() => {
    const S = __td.S, cmp = __td.camp;
    const f = cmp.fronts({ est: false }).find(x => x.kind === 'country');
    const a0 = cmp.frontSpec(f, 'keil', 'all', 1).att, p0 = __td.ui.pkgPrice('armor');
    S.abilities = ['Russland', 'USA', 'China', 'Deutschland', 'Türkei'];
    const a1 = cmp.frontSpec(f, 'keil', 'all', 1).att, p1 = __td.ui.pkgPrice('armor'), pi = __td.ui.pkgPrice('inf');
    return { sol0: a0.m.sol, sol1: a1.m.sol, mods: a1.mods, p0, p1, pi, pi0: p0 };
  });
  console.log('Fähigkeiten', JSON.stringify(r));
  assert.ok(Math.abs(r.sol1 - r.sol0 * 1.2) < 0.2, JSON.stringify(r));
  assert.equal(r.mods.bar, 1);
  assert.equal(r.mods.air, 1);
  assert.ok(Math.abs(r.mods.airStrike - 1.3) < 1e-9);
  assert.ok(Math.abs(r.p1 - r.p0 * 0.85) < 1e-6, JSON.stringify(r));
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Tab Forschung: Zweige, Generäle, Fähigkeiten', async () => {
  const g = await openGame({ width: 390, height: 844 });
  await startAs(g.page, 'Österreich', { history: false });
  await g.page.evaluate(() => { __td.S.money = 1e4; __td.S.abilities = ['USA']; });
  await g.page.click('#bnav [data-nav="research"]');
  assert.equal(await g.page.locator('#research [data-research]').count(), 3);
  assert.match(await g.page.textContent('#research [data-research="armor"]'), /Erforschen · .*Mrd \$/);
  assert.match(await g.page.textContent('#research'), /○○○○○/);
  await g.page.click('#research [data-research="armor"]');
  assert.equal(await g.page.evaluate(() => __td.S.research.armor), 1);
  assert.match(await g.page.textContent('#research'), /●○○○○/);
  assert.equal(await g.page.locator('#research [data-gen]').count(), 4);
  assert.match(await g.page.textContent('#research [data-gen="blitz"]'), /Anwerben · .*Mrd \$/);
  for (const k of ['blitz', 'eisen', 'luft']) await g.page.click(`#research [data-gen="${k}"]`);
  assert.equal(await g.page.evaluate(() => __td.S.generals.filter(x => x.on).length), 2);
  assert.match(await g.page.textContent('#research'), /im Einsatz/);
  assert.match(await g.page.textContent('#research'), /Trägerschlag/);
  assert.equal(await g.page.evaluate(() => document.documentElement.scrollWidth), 390);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Abnahme Österreich 40–60 Schlachten', { timeout: 900000 }, async () => {
  const g = await openGame();
  let lost = 0;
  for (const seed of [1, 2, 3]) {
    const r = await g.page.evaluate(s => __td.camp.simCampaign('Österreich', { seed: s, maxMonths: 200 }), seed);
    console.log('Österreich', seed, JSON.stringify(r));
    assert.equal(r.reached60, true, JSON.stringify(r));
    assert.ok(r.battles >= 40 && r.battles <= 60, JSON.stringify(r));
    assert.ok(r.maxStall <= 20, JSON.stringify(r));
    lost += r.defLost;
  }
  assert.ok(lost > 0, 'Verteidigungen müssen verlierbar sein'); // Gegenangriffe nehmen dem Spieler manchmal ein Land
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Abnahme Indien und USA 25–40 Schlachten', { timeout: 900000 }, async () => {
  const g = await openGame();
  let lost = 0;
  for (const name of ['Indien', 'USA']) for (const seed of [1, 2]) {
    const r = await g.page.evaluate(([n, s]) => __td.camp.simCampaign(n, { seed: s, maxMonths: 200 }), [name, seed]);
    console.log(name, seed, JSON.stringify(r));
    assert.equal(r.reached60, true, JSON.stringify(r));
    assert.ok(r.battles >= 25 && r.battles <= 40, JSON.stringify(r));
    assert.ok(r.maxStall <= 20, JSON.stringify(r));
    lost += r.defLost;
  }
  assert.ok(lost > 0, 'Verteidigungen müssen verlierbar sein'); // Gegenangriffe nehmen dem Spieler manchmal ein Land
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Kleiner Inselstart kommt voran', { timeout: 300000 }, async () => {
  const g = await openGame();
  const r = await g.page.evaluate(() => __td.camp.simCampaign('Grenada', { seed: 1, maxMonths: 20 }));
  console.log('Grenada', JSON.stringify(r));
  // früher blieb Grenada bei 3 Ländern stehen; jetzt kommt es binnen 20 Monaten (Stillstandsgrenze) deutlich weiter
  assert.ok(r.lands >= 5, JSON.stringify(r));
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Kleinststaaten erobern dank Freiwilligen (Island, Malta, Luxemburg, Grenada)', { timeout: 900000 }, async () => {
  const g = await openGame();
  for (const name of ['Island', 'Malta', 'Luxemburg', 'Grenada']) {
    const r = await g.page.evaluate(n => __td.camp.simCampaign(n, { seed: 1, maxMonths: 60 }), name);
    console.log(name, JSON.stringify({ ...r, research: undefined, abilities: undefined }));
    // mindestens eine Eroberung in den ersten 20 Monaten, nie länger als 20 Monate Stillstand
    assert.ok(r.firstGain >= 1 && r.firstGain <= 20, JSON.stringify(r));
    assert.ok(r.maxStall <= 20, JSON.stringify(r));
    assert.ok(r.battles > 0 && r.lands > 1, JSON.stringify(r));
  }
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Freiwillige: erst nach 9 Monaten ohne Eroberung, Meldung im Ticker, Zähler beginnt mit jeder Eroberung neu', async () => {
  const g = await game('Island');
  const r = await g.page.evaluate(() => {
    const S = __td.S, cmp = __td.camp, army = () => Object.values(S.pools[S.P].m).reduce((s, x) => s + x, 0);
    S.autoBuy = false;
    const out = [];
    for (let m = 0; m < 12; m++) {
      S.warn = null;
      const a0 = army(), { events } = cmp.endMonth();
      const v = events.find(e => e.kind === 'volunteers');
      out.push({ barren: S.barren, vol: !!v, text: v ? v.text : '', grew: army() > a0 });
    }
    // eine Eroberung setzt den Zähler zurück
    const f = cmp.fronts({ est: false }).find(x => x.kind === 'country');
    S.warn = null;
    cmp.resolveAttack(f, { winner: 0, time: 50, timeout: false, survA: 0.9, survD: 0, res: { A: {}, D: {} }, lossA: {}, lossD: {} });
    const { events } = cmp.endMonth();
    return { out, after: S.barren, volAfter: events.some(e => e.kind === 'volunteers') };
  });
  console.log('Freiwillige', JSON.stringify(r));
  r.out.slice(0, 8).forEach(x => assert.equal(x.vol, false, JSON.stringify(x)));
  assert.equal(r.out[8].barren, 9);
  assert.equal(r.out[8].vol, true);
  assert.ok(r.out[8].grew);
  assert.match(r.out[8].text, /^Freiwillige aus aller Welt schließen sich dir an/);
  assert.equal(r.after, 0);
  assert.equal(r.volAfter, false);
  assert.deepEqual(g.errors, []);
  await g.close();
});
