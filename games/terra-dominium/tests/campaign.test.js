const { test } = require('node:test');
const assert = require('node:assert');
const { openGame, startAs } = require('./helpers');

// Kampagne ohne Karte: Fronten, Reiche, Bosse, Monatszug (reine Logik auf S, über __td.camp).
async function game(name) { const g = await openGame(); await startAs(g.page, name); return g; }

// Ein erfundenes Schlachtergebnis (Sieg/Niederlage des Angreifers) im Format von runBattle.
function fakeRIn() {
  window.__fakeR = (winner, o = {}) => {
    const t = { inf: [10, winner ? 10 : 2], tank: [6, winner ? 6 : 1], art: [2, 2], heli: [0, 0], jet: [0, 0], bunker: [0, 0], aa: [0, 0] };
    const res = { A: {}, D: {} };
    Object.keys(t).forEach(k => { res.A[k] = { init: t[k][0], alive: Math.round(t[k][0] * (o.survA ?? 0.8)) }; res.D[k] = { init: t[k][0], alive: t[k][1] }; });
    return { winner, time: o.time ?? 50, timeout: false, survA: o.survA ?? 0.8, survD: winner ? 0.9 : 0.2, res, lossA: {}, lossD: {} };
  };
}

test('Österreich: Fronten mit Gelände, sortiert', async () => {
  const g = await game('Österreich');
  const r = await g.page.evaluate(() => {
    const f = __td.camp.fronts(), T = __td.terrain.TERRAIN;
    return { n: f.length, ok: f.every(x => T[x.terrain] && ['country', 'capital'].includes(x.kind) && ['g', 'y', 'r'].includes(x.est.cls) && x.reward > 0),
      shares: f.map(x => x.est.share), names: f.map(x => __td.C[x.t].n) };
  });
  console.log('Fronten Österreich', r.names.join(', '), r.shares.map(s => s.toFixed(2)).join(' '));
  assert.ok(r.n >= 5, JSON.stringify(r));
  assert.ok(r.ok);
  for (let i = 1; i < r.shares.length; i++) assert.ok(r.shares[i - 1] >= r.shares[i], 'absteigend');
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Inselstart Grenada hat eine Front', async () => {
  const g = await game('Grenada');
  const r = await g.page.evaluate(() => __td.camp.fronts().map(f => ({ t: __td.C[f.t].n, rtype: f.rtype, terrain: f.terrain })));
  console.log('Grenada', JSON.stringify(r));
  assert.ok(r.length >= 1);
  // Kiribati hat keine Meerenge: Landungsschiffe werden aufgefüllt, bis der nächste Seeweg reicht
  const k = await g.page.evaluate(() => { const i = __td.idx('Kiribati'); __td.startGame(i); const a0 = __td.S.pools[i].m.amph;
    const f = __td.camp.fronts({ est: false }); return { a0, a1: __td.S.pools[i].m.amph, n: f.length, sea: f.every(x => x.rtype === 'sea' && x.terrain === 'beach') }; });
  console.log('Kiribati', JSON.stringify(k));
  assert.equal(k.a0, 0);
  assert.ok(k.a1 > 0 && k.n >= 1 && k.sea, JSON.stringify(k));
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Hauptstadt erobert ganzes Reich', async () => {
  const g = await game('Österreich');
  await g.page.evaluate(fakeRIn);
  const r = await g.page.evaluate(() => {
    const S = __td.S, i = __td.idx, hu = i('Ungarn'), ro = i('Rumänien'), rs = i('Serbien');
    S.owner[ro] = hu; S.owner[rs] = hu;
    const cap = __td.camp.fronts({ est: false }).find(f => f.kind === 'capital' && f.owner === hu);
    if (!cap) return { cap: null };
    const before = S.stats.battles;
    const res = __td.camp.resolveAttack(cap, __fakeR(0, { survA: 0.9, time: 40 }));
    return { cap: cap.t === hu, terrain: cap.terrain, locked: cap.locked, owners: [hu, ro, rs].map(t => S.owner[t] === S.P),
      conquered: res.conquered.length, stars: res.stars, battles: S.stats.battles - before, wins: S.stats.wins, pool: !!S.pools[hu] };
  });
  console.log('Hauptstadt', JSON.stringify(r));
  assert.equal(r.cap, true);
  assert.equal(r.terrain, 'city');
  assert.equal(r.locked, false);
  assert.deepEqual(r.owners, [true, true, true]);
  assert.equal(r.conquered, 3);
  assert.equal(r.stars, 3);
  assert.equal(r.battles, 1);
  assert.equal(r.pool, false);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Reich ohne Kernland: Hauptstadt = größtes Land', async () => {
  const g = await game('Österreich');
  const r = await g.page.evaluate(() => {
    const S = __td.S, i = __td.idx, C = __td.C, hu = i('Ungarn'), ro = i('Rumänien'), rs = i('Serbien'), sk = i('Slowakei');
    S.owner[ro] = hu; S.owner[rs] = hu; S.owner[hu] = sk;
    const big = Math.max(C[ro].bud, C[ro].gdp * 0.004) >= Math.max(C[rs].bud, C[rs].gdp * 0.004) ? ro : rs;
    return { cap: __td.camp.realmCapital(hu), big, core: __td.camp.realmCapital(sk) === sk };
  });
  assert.equal(r.cap, r.big);
  assert.equal(r.core, true);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Boss-Hauptstadt erst nach Grenzschlacht', async () => {
  const g = await game('Kanada');
  await g.page.evaluate(fakeRIn);
  const r = await g.page.evaluate(() => {
    const S = __td.S, i = __td.idx, us = i('USA'), cam = __td.camp;
    ['Mexiko', 'Kuba', 'Guatemala'].forEach(n => { S.owner[i(n)] = us; });
    const capOf = () => cam.fronts({ est: false }).find(f => f.kind === 'capital' && f.owner === us);
    const out = { boss: cam.isBoss(us), small: cam.isBoss(i('Österreich')) };
    const c0 = capOf(); out.locked0 = c0 && c0.locked; out.text = c0 && c0.lockText;
    const before = __td.S.pools[us].m.sol;
    const border = cam.fronts({ est: false }).find(f => f.kind === 'country' && f.owner === us);
    cam.resolveAttack(border, __fakeR(0));
    out.cut = S.pools[us].m.sol / before;
    out.until = S.boss[us] && S.boss[us].until - S.turn;
    const c1 = capOf(); out.locked1 = c1 && c1.locked;
    for (let k = 0; k < 3; k++) cam.endMonth();
    const c3 = capOf(); out.locked3 = c3 && c3.locked;
    cam.endMonth();
    const c4 = capOf(); out.locked4 = c4 && c4.locked;
    return out;
  });
  console.log('Boss', JSON.stringify(r));
  assert.equal(r.boss, true);
  assert.equal(r.small, false);
  assert.equal(r.locked0, true);
  assert.equal(r.text, 'Erst die Grenzschlacht gewinnen');
  assert.ok(r.cut <= 0.7 + 1e-6, 'Grenzschlacht nimmt 30 %');
  assert.equal(r.until, 3);
  assert.equal(r.locked1, false);
  assert.equal(r.locked3, false);
  assert.equal(r.locked4, true);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('KI-Reich wächst nicht über 20 %', async () => {
  const g = await game('Österreich');
  const r = await g.page.evaluate(() => {
    const S = __td.S, C = __td.C, N = C.length, ru = __td.idx('Russland');
    // ein Reich steht schon an der Grenze: Russland mit floor(20 %) = 39 Ländern
    const capN = Math.floor(0.2 * N);
    C.map((c, t) => t).filter(t => t !== ru && t !== S.P).slice(0, capN - 1).forEach(t => { S.owner[t] = ru; delete S.pools[t]; });
    let max = 0, who = -1, ruMax = 0;
    for (let k = 0; k < 60; k++) {
      __td.camp.endMonth();
      const cnt = {};
      S.owner.forEach(o => { if (o !== S.P) cnt[o] = (cnt[o] || 0) + 1; });
      for (const [o, n] of Object.entries(cnt)) if (+o !== ru && n > max) { max = n; who = +o; }
      ruMax = Math.max(ruMax, cnt[ru] || 0);
    }
    return { max, ruMax, capN, lim: 0.2 * N, who: C[who].n, realms: new Set(S.owner).size };
  });
  console.log('KI-Reiche', JSON.stringify(r));
  assert.ok(r.max <= r.lim, JSON.stringify(r));
  assert.ok(r.ruMax <= r.lim, JSON.stringify(r));
  assert.ok(r.max >= 3, 'KI-Reiche wachsen überhaupt');
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Warnung einen Monat vor Gegenangriff', async () => {
  const g = await game('Österreich');
  const r = await g.page.evaluate(() => {
    let prev = [], defs = 0, bad = [];
    const last = {};
    for (let k = 0; k < 60; k++) {
      const turn = __td.S.turn;
      const { events, defense } = __td.camp.endMonth();
      if (defense) {
        defs++;
        if (!prev.some(e => e.kind === 'warn' && e.o === defense.o && e.t === defense.t)) bad.push({ k, defense });
        if (last[defense.o] != null && turn - last[defense.o] < 3) bad.push({ k, gap: turn - last[defense.o] });
        last[defense.o] = turn;
      }
      prev = events;
    }
    const w = __td.S.log.find(l => /zieht Truppen an deiner Grenze zu/.test(l.text));
    return { defs, bad, text: w && w.text };
  });
  console.log('Gegenangriffe', JSON.stringify(r));
  assert.ok(r.defs >= 1);
  assert.deepEqual(r.bad, []);
  assert.match(r.text, /^⚠ .+ zieht Truppen an deiner Grenze zu .+ zusammen\.$/);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Verteidigung: Kernland mit allem ×1,5, Grenzland mit Frontarmee', async () => {
  const g = await game('Österreich');
  await g.page.evaluate(fakeRIn);
  const r = await g.page.evaluate(() => {
    const S = __td.S, i = __td.idx, de = i('Deutschland'), sl = i('Slowenien'), cam = __td.camp;
    S.owner[sl] = S.P;
    const home = cam.defenseSpec({ o: de, t: S.P }, 'halten', 1), front = cam.defenseSpec({ o: i('Italien'), t: sl }, 'halten', 1);
    const out = { homeHp: home.def.mods.hp, homeSol: home.def.m.sol === S.pools[S.P].m.sol, frontHp: front.def.mods.hp || 1,
      frontShare: front.def.m.sol / S.pools[S.P].m.sol, tac: home.def.tactic };
    out.held = cam.resolveDefense({ o: i('Italien'), t: sl }, __fakeR(1)).lost;
    out.lost = cam.resolveDefense({ o: i('Italien'), t: sl }, __fakeR(0)).lost;
    out.slOwner = S.owner[sl] === i('Italien');
    out.over0 = S.over;
    cam.resolveDefense({ o: de, t: S.P }, __fakeR(0));
    out.over1 = S.over; out.won = S.won; out.P = S.P === i('Österreich');
    return out;
  });
  console.log('Verteidigung', JSON.stringify(r));
  assert.equal(r.homeHp, 1.5);
  assert.equal(r.homeSol, true);
  assert.equal(r.frontHp, 1);
  assert.ok(r.frontShare < 1);
  assert.equal(r.tac, 'halten');
  assert.deepEqual([r.held, r.lost, r.slOwner, r.over0, r.over1, r.won, r.P], [false, true, true, false, true, false, true]);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Supermacht bei 60 %', async () => {
  const g = await game('Österreich');
  await g.page.evaluate(fakeRIn);
  const r = await g.page.evaluate(() => {
    const S = __td.S, C = __td.C, N = C.length, cam = __td.camp, need = Math.ceil(0.6 * N);
    const f = cam.fronts({ est: false }).find(x => x.kind === 'country');
    C.map((c, t) => t).filter(t => t !== S.P && t !== f.t).slice(0, need - 2).forEach(t => { S.owner[t] = S.P; });
    const before = S.superpower;
    cam.resolveAttack(f, __fakeR(0));
    const n = S.owner.filter(o => o === S.P).length;
    return { before, after: S.superpower, n, need, over: S.over, log: S.log.some(l => /^Supermacht!/.test(l.text)) };
  });
  console.log('Supermacht', JSON.stringify(r));
  assert.equal(r.before, false);
  assert.equal(r.n, r.need);
  assert.equal(r.after, true);
  assert.equal(r.over, false);
  assert.equal(r.log, true);
  assert.deepEqual(g.errors, []);
  await g.close();
});

test('Österreich erreicht 60 %', { timeout: 600000 }, async () => {
  const g = await openGame();
  const r = await g.page.evaluate(() => __td.camp.simCampaign('Österreich', { seed: 1, maxMonths: 200 }));
  console.log('Kampagne Österreich', JSON.stringify(r));
  assert.equal(r.reached60, true, JSON.stringify(r));
  assert.ok(r.maxStall <= 20, JSON.stringify(r));
  assert.deepEqual(g.errors, []);
  await g.close();
});
