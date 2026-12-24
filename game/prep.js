// The prep table: a close-up view where Divya cuts, washes, kneads, rolls and pounds by hand.
import { T, gl, env, tex, M, add, blot, L, inst, disc, steel, wood, PG, PM, pieces, rotiMesh, glowT, rr, markShadow } from './scene.js';
import { RoundedBoxGeometry } from './vendor/RoundedBoxGeometry.js';
import { PREP } from './logic.js';

const sc = new T.Scene(); sc.background = new T.Color('#3a1c10'); sc.environment = env(); sc.environmentIntensity = .5;
const cam = new T.PerspectiveCamera(40, 1, .1, 60);
const sun = new T.DirectionalLight('#ffc98c', 2.8); sun.position.set(3.5, 7, -2.5); sun.castShadow = true; sun.shadow.mapSize.set(1024, 1024); Object.assign(sun.shadow.camera, { left: -5, right: 5, top: 5, bottom: -5 }); sun.shadow.radius = 6; sun.shadow.normalBias = .02; sc.add(sun);
add(new T.BoxGeometry(50, .4, 40), M({ map: wood, roughness: .55 }), 0, -.2, 0, sc);
const boardT = tex(1024, 512, (c, w, h) => { c.fillStyle = '#d9a865'; c.fillRect(0, 0, w, h); for (let i = 0; i < 160; i++) { c.strokeStyle = i % 2 ? '#a8743a' : '#f0cf96'; c.globalAlpha = rr(.08, .3); c.lineWidth = rr(1, 4); const y = rr(0, h); c.beginPath(); c.moveTo(0, y); c.bezierCurveTo(w * .3, y + rr(-14, 14), w * .7, y + rr(-14, 14), w, y); c.stroke(); } c.globalAlpha = .35; c.strokeStyle = '#7a4d20'; c.lineWidth = 1.5; for (let i = 0; i < 40; i++) { const x = rr(200, 820), y = rr(60, 450); c.beginPath(); c.moveTo(x, y); c.lineTo(x + rr(-12, 12), y + rr(30, 110)); c.stroke(); } c.globalAlpha = 1; });
const G = {}; const grp = k => { const g = new T.Group(); g.visible = false; sc.add(g); return G[k] = g; };
const cutG = grp('cut'), washG = grp('wash'), kneadG = grp('knead'), rollG = grp('roll'), poundG = grp('pound');

// chopping board and knife
add(new RoundedBoxGeometry(5, .22, 3, 4, .1), M({ map: boardT, roughness: .6 }), 0, .11, 0, cutG);
const knife = new T.Group(); { const s = new T.Shape(); s.moveTo(-1.5, 0); s.quadraticCurveTo(-1.1, -.02, .7, 0); s.lineTo(.7, .46); s.lineTo(-.7, .44); s.quadraticCurveTo(-1.3, .32, -1.5, 0); const b = add(new T.ExtrudeGeometry(s, { depth: .03, bevelEnabled: false }), M({ color: '#e4e8ec', metalness: 1, roughness: .18 }), 0, 0, -.015, knife); const h = add(new RoundedBoxGeometry(1.15, .24, .14, 3, .06), M({ color: '#3b1d10', roughness: .4 }), 1.25, .32, 0, knife); for (const x of [.9, 1.25, 1.6]) { const r = add(new T.CylinderGeometry(.035, .035, .16, 10), M({ color: '#d9a441', metalness: 1, roughness: .3 }), x, .32, 0, knife); r.rotation.x = 1.571; } knife.rotation.y = Math.PI / 2; b.castShadow = h.castShadow = true; } cutG.add(knife);
const flesh = tex(256, 256, (c, w, h) => { c.fillStyle = '#e4482e'; c.fillRect(0, 0, w, h); c.fillStyle = '#f07a58'; c.beginPath(); c.arc(128, 128, 96, 0, 7); c.fill(); for (let i = 0; i < 5; i++) { const a = i / 5 * 6.283; c.fillStyle = '#d2381e'; c.beginPath(); c.ellipse(128 + 58 * Math.cos(a), 128 + 58 * Math.sin(a), 34, 24, a, 0, 7); c.fill(); c.fillStyle = '#ffd98a'; for (let k = 0; k < 6; k++) { c.beginPath(); c.ellipse(128 + rr(40, 76) * Math.cos(a + rr(-.3, .3)), 128 + rr(40, 76) * Math.sin(a + rr(-.3, .3)), 5, 3, a, 0, 7); c.fill(); } } });
const skin = { tomato: M({ color: '#c21f10', roughness: .2 }), aloo: M({ color: '#c0935a', roughness: .8 }) }, inside = { tomato: M({ map: flesh, roughness: .35, side: 2 }), aloo: M({ color: '#f5dd8e', roughness: .5, side: 2 }) };
let slices = [], scat = null, N = 6;
function buildCut(k) {
  slices.forEach(s => cutG.remove(s.g)); slices = []; if (scat) cutG.remove(scat); scat = null; N = PREP[k].moves;
  const sx = k === 'aloo' ? 1.25 : k === 'tomato' ? .95 : 1.15, sy = k === 'aloo' ? .6 : .78;
  for (let i = 0; i <= N; i++) {
    const a = -1 + 2 * i / (N + 1), b = -1 + 2 * (i + 1) / (N + 1), g = new T.Group(), mid = (a + b) / 2; cutG.add(g);
    if (k === 'tomato' || k === 'aloo') {
      const p = []; for (let q = 0; q <= 8; q++) { const t = a + (b - a) * q / 8; p.push(new T.Vector2(Math.sqrt(Math.max(0, 1 - t * t)) * sy, (t - mid) * sx)); }
      const o = add(new T.LatheGeometry(p, 40), skin[k], 0, 0, 0, g); o.rotation.z = -Math.PI / 2;
      for (const [e, t] of [[a, 1], [b, -1]]) { const r = Math.sqrt(Math.max(0, 1 - e * e)) * sy * .985; if (r > .05) { const c = add(new T.CircleGeometry(r, 36), inside[k], (e - mid) * sx * .99, 0, 0, g, false); c.rotation.y = t * -Math.PI / 2; } }
      if (k === 'tomato' && i === 0) { const s = add(new T.ConeGeometry(.12, .16, 5), M({ color: '#2f8a2c' }), -.2, 0, 0, g); s.rotation.z = 1.571; }
      g.position.set(mid * sx, .24 + sy, k === 'aloo' ? .42 : 0);
      if (k === 'aloo') inst(PG.ball, M({ color: '#fbf3dc', roughness: .95 }), Array.from({ length: 12 }, () => { const q = rr(.1, .17); return { p: [rr(-.16, .16), rr(-.28, .25) * Math.sqrt(1 - mid * mid), -1.08 + rr(-.36, .36) * Math.sqrt(1 - mid * mid)], s: [q, q, q] }; }), g);
    } else if (k === 'paneer') { const w = 2 * sx / (N + 1); add(new T.BoxGeometry(w * .995, .75, 1.35), PM.paneer, 0, 0, 0, g); g.position.set(mid * sx, .6, 0); }
    else { inst(PG.leaf, PM.palak, Array.from({ length: 26 }, () => ({ p: [rr(-.2, .2), rr(-.1, .35) * (1 - mid * mid * .5), rr(-.65, .65)], r: [-1.57 + rr(-.6, .6), rr(-.6, .6), rr(0, 6)], s: [rr(.16, .26), rr(.24, .36), 1] })), g); inst(new T.CylinderGeometry(.03, .03, 1, 5), M({ color: '#8fbf5a' }), Array.from({ length: 5 }, () => ({ p: [0, rr(-.1, .1), rr(-.4, .4)], r: [0, 0, 1.57], s: [1, .36, 1] })), g); g.position.set(mid * 1.35, .42, 0); }
    slices.push({ g, x: g.position.x, y: g.position.y, off: 0, tilt: 0 });
  }
}
// washing
L([[0, 0], [1.3, .02], [1.75, .8], [1.86, .84], [1.84, .78], [1.36, -.03]], steel, 0, .06, 0, washG); const swirl = new T.Group(); washG.add(swirl);
const waterM = M({ color: '#dfe9ea', transparent: true, opacity: .8, roughness: .06, metalness: .1, depthWrite: false }), water = add(disc(1.6, 0, .02), waterM, 0, .62, 0, washG, false); water.renderOrder = 3; let grains = null;
// kneading: a wide parat with atta that turns into smooth dough
L([[0, 0], [2, .02], [2.3, .42], [2.4, .45], [2.38, .4], [2.05, -.03]], M({ color: '#d59a55', metalness: .9, roughness: .3, side: 2 }), 0, .06, 0, kneadG);
const doughT = tex(256, 256, (c, w, h) => { c.fillStyle = '#ead6a8'; c.fillRect(0, 0, w, h); blot(c, 260, w, h, ['#fff3d2', '#d8bd84', '#c9a76a'], 2, 9, .3); }), doughM = M({ map: doughT, roughness: .8 }), kd = new T.Group(); kneadG.add(kd);
const kg = new T.SphereGeometry(1, 56, 40), k0 = kg.attributes.position.array.slice(), kball = add(kg, doughM, 0, 0, 0, kd); const lumps = [], crumbs = inst(PG.ball, doughM, Array.from({ length: 170 }, () => { const a = rr(0, 6.28), d = rr(.7, 1.9), s = rr(.03, .1); return { p: [d * Math.cos(a), .12, d * Math.sin(a)], s: [s, s * .8, s] }; }), kneadG); const wet = add(disc(.62, 0, .01), M({ color: '#cfe0e2', transparent: true, opacity: .75, roughness: .04 }), 0, .98, 0, kneadG, false);
for (let i = 0; i < 9; i++) lumps.push([rr(-1, 1), rr(-.2, 1), rr(-1, 1), rr(.12, .3)]);
let kx = 0, kz = 0, press = 0, kp = -1;
function shapeDough(p) { if (Math.abs(p - kp) < .02) return; kp = p; const r = 1 - p, a = kg.attributes.position; for (let i = 0; i < a.count; i++) { let x = k0[i * 3], y = k0[i * 3 + 1], z = k0[i * 3 + 2], d = 1; const n = Math.sin(x * 9 + z * 5) * Math.sin(y * 8 + x * 4) * .09 + Math.sin(x * 21 + y * 17) * Math.sin(z * 19) * .045; d += n * r * 1.6; for (const l of lumps) d += l[3] * r * .55 * Math.max(0, x * l[0] + y * l[1] + z * l[2] - .55); a.setXYZ(i, x * d, y * d, z * d); } a.needsUpdate = true; kg.computeVertexNormals(); }
// rolling: chakla and belan
L([[0, 0], [1.9, 0], [1.95, .1], [1.9, .2], [0, .2]], M({ map: boardT, roughness: .6 }), 0, .02, 0, rollG, 64); inst(PG.ball, M({ color: '#fff6e0', roughness: 1 }), Array.from({ length: 160 }, () => { const a = rr(0, 6.28), d = Math.sqrt(rr(0, 1)) * 1.8, s = rr(.008, .025); return { p: [d * Math.cos(a), .225, d * Math.sin(a)], s: [s, s * .3, s] }; }), rollG, false);
const chapati = rotiMesh(); chapati.userData.b.visible = false; chapati.userData.a.material.color.set('#f6ecd2'); rollG.add(chapati); const pedaM = add(PG.tom, doughM, 0, .4, 0, rollG);
const belan = new T.Group(); { const m = M({ color: '#a86a35', roughness: .45 }), c = add(new T.CapsuleGeometry(.17, 1.9, 8, 20), m, 0, 0, 0, belan); c.rotation.z = 1.571; for (const d of [-1, 1]) { const h = add(new T.CapsuleGeometry(.075, .5, 6, 12), m, d * 1.45, 0, 0, belan); h.rotation.z = 1.571; } for (const x of [-.6, .6]) { const q = add(new T.TorusGeometry(.172, .012, 6, 24), M({ color: '#5a2f18' }), x, 0, 0, belan); q.rotation.y = 1.571; } } rollG.add(belan);
// pounding: okhli
L([[0, .3], [.75, .34], [.95, .9], [1.05, 1.35], [1.22, 1.38], [1.25, 1.25], [1.12, .5], [.85, .2], [.95, 0], [0, 0]], M({ color: '#d5a54e', metalness: 1, roughness: .28, side: 2 }), 0, .02, 0, poundG); const pestle = new T.Group(); { const m = M({ color: '#d5a54e', metalness: 1, roughness: .28 }); add(new T.CylinderGeometry(.13, .2, 2.3, 20), m, 0, 1.25, 0, pestle); add(PG.tom, m, 0, .12, 0, pestle).scale.set(.3, .2, .3); add(PG.tom, m, 0, 2.45, 0, pestle).scale.setScalar(.22); } poundG.add(pestle);
const powder = add(disc(.86, 0, .025, .12), M({ color: '#7d3f1b', roughness: 1 }), 0, .8, 0, poundG), whole = new T.Group(); poundG.add(whole);
{ const mk = (g, col, n, s) => inst(g, M({ color: col, roughness: .8 }), Array.from({ length: n }, () => { const a = rr(0, 6.28), d = Math.sqrt(rr(0, 1)) * .72; return { p: [d * Math.cos(a), .95 + rr(0, .14), d * Math.sin(a)], r: [rr(0, 3), rr(0, 3), rr(0, 3)], s }; }), whole); mk(new T.CapsuleGeometry(.5, 1.4, 4, 8), '#8fa65a', 14, [.09, .09, .09]); mk(new T.CylinderGeometry(.5, .5, 5, 8), '#7a4420', 9, [.09, .09, .09]); mk(PG.ball, '#231611', 40, [.045, .045, .045]); mk(new T.CylinderGeometry(.3, .15, 1.6, 6), '#4a2614', 22, [.1, .1, .1]); }

// little puffs of flour, juice and water
const dots = Array.from({ length: 46 }, () => { const s = new T.Sprite(new T.SpriteMaterial({ map: glowT, transparent: true, depthWrite: false })); s.visible = false; sc.add(s); return { s, t: 9, d: 1 }; }); let di = 0;
const spray = (x, y, z, c, n, up = 1.6, sz = .14, al = .9, grow = 0) => { for (let i = 0; i < n; i++) { const p = dots[di = (di + 1) % dots.length]; Object.assign(p, { t: 0, d: rr(.35, .75) * (grow ? 2 : 1), x, y, z, vx: rr(-1.1, 1.1), vy: rr(.4, 1) * up, vz: rr(-.9, .9), sz: sz * rr(.6, 1.3), al, grow }); p.s.material.color.set(c); } };

// ---------- control ----------
let cur = null, out = 0, chop = 9, hold = null, W = 1, H = 1; const ray = new T.Raycaster(), pl = new T.Plane(new T.Vector3(0, 1, 0), -.5), v2 = new T.Vector2(), hit = new T.Vector3();
export const busy = () => cur;
export function fit(w, h) { W = w; H = h; cam.aspect = w / h; const s = Math.max(5.4 / (2 * Math.tan(.349) * cam.aspect), 8.4); cam.position.set(0, s * .86, s * .56); cam.lookAt(0, .3, -(h > w ? .3 : .75)); cam.updateProjectionMatrix(); cam.updateMatrixWorld(); }
export const at = (x, y) => { v2.set(x / W * 2 - 1, 1 - y / H * 2); ray.setFromCamera(v2, cam); return ray.ray.intersectPlane(pl, hit); };
export function open(k) {
  cur = { k, type: PREP[k].type, p: 0, n: 0 }; out = 0; chop = 9; hold = null; for (const q in G) G[q].visible = q === cur.type; markShadow();
  if (cur.type === 'cut') { buildCut(k); knife.position.set(-1, 2, .2); }
  if (cur.type === 'wash') { swirl.clear(); swirl.rotation.y = 0; grains = pieces(k, 1.25, swirl, k === 'dal' ? 3 : 1.6, .3); grains.scale.y = 1; }
  if (cur.type === 'knead') { kp = -1; kx = kz = press = 0; }
}
export const close = () => { cur = null; markShadow(); };
export function finish() { if (!cur) return; cur.p = 1; out = .001; if (cur.type === 'cut') { scat = new T.Group(); pieces(cur.k === 'tomato' ? 'tomatoCut' : cur.k, 1.25, scat, cur.k === 'palak' ? 2 : 1.5, .32, .25); scat.children.forEach(o => { if (cur.k === 'palak') o.scale.y = 1; }); cutG.add(scat); slices.forEach(s => { s.g.visible = false; }); } spray(0, .9, 0, '#ffd35c', 18, 3, .16); }
export function move(p, x, z, dx, dz) { // p = progress 0..1 from the rules
  if (!cur) return; cur.p = p; hold = [x, z];
  if (cur.type === 'cut') { cur.n = Math.round(p * N); chop = 0; const c = { tomato: '#e2341c', paneer: '#fff6df', palak: '#4f9a35', aloo: '#f2dc8c' }[cur.k]; spray(knife.position.x, .7, .1, c, 6, 1.6, .1); }
  if (cur.type === 'pound') { chop = 0; spray(0, 1.3, 0, '#a35c2c', 6, 1.5, .5, .28, 1); }
  if (cur.type === 'wash') { swirl.userData.v = (swirl.userData.v || 0) + (x * dz - z * dx) * -1.1; if (Math.random() < .2) spray(x, .7, z, '#eaf6f8', 2, 1.4, .09); }
  if (cur.type === 'knead') { kx += dx * .8; kz += dz * .8; press = 1; if (Math.random() < .12) spray(x, .5, z, '#fff4d8', 2, .8, .5, .3, 1); }
  if (cur.type === 'roll' && Math.random() < .1) spray(x, .4, z, '#fff4d8', 2, .7, .45, .3, 1);
}
const L1 = (a, b, k) => a + (b - a) * k; let bz = 0, sh = 0;
// returns true when the closing animation has finished
export function frame(dt, t) {
  const p = cur.p, k = Math.min(1, dt * 12); chop += dt;
  if (cur.type === 'cut') {
    slices.forEach((s, i) => { const done = i < cur.n; s.off = L1(s.off, (i - N / 2) * .02 + Math.min(i, cur.n) * .11 - cur.n * .055, k); s.tilt = L1(s.tilt, done && i < cur.n - 1 ? .12 : 0, k); s.g.position.x = s.x + s.off; s.g.rotation.z = s.tilt; });
    const nx = cur.n <= N && slices[Math.min(cur.n, N)] ? (slices[Math.min(cur.n, N)].x + slices[Math.min(cur.n + 1, N)].x) / 2 + slices[Math.min(cur.n, N)].off : 0, d = chop < .1 ? chop / .1 : chop < .26 ? 1 - (chop - .1) / .16 : 0;
    if (chop > .12) knife.position.x = L1(knife.position.x, nx, k); knife.position.y = L1(1.95, .26, d) + (out ? out * 5 : 0); knife.position.z = .1 + d * .25; knife.rotation.x = 0; knife.rotation.z = -.22 * (1 - d);
    if (scat) scat.position.y = Math.max(0, .5 * Math.sin(Math.min(1, out * 4) * 3.14));
  } else if (cur.type === 'wash') {
    const v = swirl.userData.v || 0; swirl.rotation.y += v * dt * 3; swirl.userData.v = v * Math.exp(-dt * 2.6); water.rotation.y = swirl.rotation.y * .6; water.position.y = .62 + .02 * Math.sin(t * 6) * Math.min(1, Math.abs(v)); waterM.color.set('#cdbf98').lerp(new T.Color('#bfe6ee'), p); waterM.opacity = L1(.86, .3, p);
  } else if (cur.type === 'knead') {
    shapeDough(Math.min(1, p * 1.15)); press = Math.max(0, press - dt * 3); kx *= Math.exp(-dt * 5); kz *= Math.exp(-dt * 5); const m = Math.min(1.1, Math.hypot(kx, kz)), a = Math.atan2(kz, kx), sq = .12 * press + m * .22, R0 = L1(1.28, 1.05, p), h = L1(.62, .82, p);
    kd.rotation.y = -a; kball.scale.set(R0 * (1 + m * .32 + sq * .3), h * (1 - sq), R0 * (1 - m * .12 + sq * .3)); kball.rotation.y = a + cur.n; kd.position.set(kx * .3, .12 + h * (1 - sq) * .72, kz * .3); doughM.color.set('#fff4dc').lerp(new T.Color('#f2d9a4'), p); doughM.roughness = L1(1, .55, p); crumbs.visible = p < .75; crumbs.scale.setScalar(1 - p * .75); crumbs.scale.y = 1; wet.visible = p < .16; wet.scale.setScalar(1 - p * 4); wet.position.y = .13 + h * 1.68;
  } else if (cur.type === 'roll') {
    if (hold) bz = L1(bz, Math.max(-1.6, Math.min(1.6, hold[1])), Math.min(1, dt * 20)); else bz = L1(bz, 1.2 + .2 * Math.sin(t * 3), k * .4);
    const r = L1(.5, 1.62, p); pedaM.visible = p < .22; pedaM.scale.set(L1(.42, .75, p * 4.5), L1(.3, .1, p * 4.5), L1(.42, .8, p * 4.5)); pedaM.position.y = .22 + pedaM.scale.y * .8; chapati.visible = p >= .18; chapati.scale.set(r / .6 * (1 + .1 * Math.sin(p * 19) * (1 - p)), 1.6, r / .6 * (1 - .1 * Math.sin(p * 19) * (1 - p))); chapati.position.y = .245;
    belan.position.set(0, p < .22 ? .42 + pedaM.scale.y * .9 : .43, bz); belan.children.forEach(c => { if (c.geometry.type === 'TorusGeometry') c.rotation.z = bz * 4; }); if (out) belan.position.y += out * 5;
  } else if (cur.type === 'pound') {
    const d = chop < .09 ? chop / .09 : chop < .3 ? 1 - (chop - .09) / .21 : 0; pestle.position.y = L1(1.55, .72, d) + (out ? out * 4 : 0); pestle.rotation.z = .1 + .04 * Math.sin(cur.n + p * 20); whole.scale.set(1, 1 - p * .75, 1); whole.position.y = p * .2; whole.visible = p < .95; powder.scale.set(1, 1, 1); powder.position.y = L1(.62, .84, p);
  }
  dots.forEach(q => { q.t += dt; q.s.visible = q.t < q.d; if (!q.s.visible) return; const f = q.t / q.d; q.s.position.set(q.x + q.vx * q.t, q.y + q.vy * q.t - (q.grow ? 0 : 3.4 * q.t * q.t), q.z + q.vz * q.t); q.s.scale.setScalar(q.sz * (1 + f * q.grow * 1.6)); q.s.material.opacity = q.al * (1 - f); });
  sh += dt; if (sh > .06) { sh = 0; markShadow(); }
  gl.render(sc, cam); if (out) { out += dt; if (out > .75) { close(); return true; } }
}
