// Everything you see in 3D: the kitchen, the food, steam and spice clouds.
import * as T from 'three';
import { RoomEnvironment } from './vendor/RoomEnvironment.js';
import { RoundedBoxGeometry } from './vendor/RoundedBoxGeometry.js';
import { REC, nextStep } from './logic.js';

let sd = 7;
export { T, gl };
const R = () => (sd = (sd * 16807) % 2147483647) / 2147483647;
export const rr = (a, b) => a + R() * (b - a);
export const canvas = document.getElementById('c');
const gl = new T.WebGLRenderer({ canvas, antialias: true, alpha: true, powerPreference: 'high-performance' });
gl.shadowMap.enabled = true; gl.shadowMap.type = T.PCFShadowMap; gl.shadowMap.autoUpdate = false;
gl.toneMapping = T.ACESFilmicToneMapping; gl.toneMappingExposure = .85;
export const scene = new T.Scene();
scene.background = new T.Color('#2a1710');
scene.environment = new T.PMREMGenerator(gl).fromScene(new RoomEnvironment(), .04).texture;
scene.environmentIntensity = .45;
const cam = new T.PerspectiveCamera(46, 1, .1, 120);
const sun = new T.DirectionalLight('#ffbe78', 2.8); sun.position.set(4.5, 7, -4.5); sun.castShadow = true;
sun.shadow.mapSize.set(2048, 2048); Object.assign(sun.shadow.camera, { left: -9, right: 9, top: 8, bottom: -8 });
sun.shadow.radius = 6; sun.shadow.bias = -.0005; sun.shadow.normalBias = .02; scene.add(sun);
const warm = new T.PointLight('#ff9a4a', 12, 14); warm.position.set(2, 4, 3); scene.add(warm);

export const env = () => scene.environment;
export const tex = (w, h, f) => { const c = document.createElement('canvas'); c.width = w; c.height = h; f(c.getContext('2d'), w, h); const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace; t.anisotropy = 4; t.wrapS = t.wrapT = T.RepeatWrapping; return t; };
export const M = o => new T.MeshStandardMaterial(o);
export const add = (g, m, x = 0, y = 0, z = 0, p = scene, sh = true) => { const o = new T.Mesh(g, m); o.position.set(x, y, z); o.castShadow = o.receiveShadow = sh; p.add(o); return o; };
export const blot = (c, n, w, h, cols, a, b, al) => { for (let i = 0; i < n; i++) { c.globalAlpha = rr(al / 3, al); c.fillStyle = cols[R() * cols.length | 0]; c.beginPath(); c.ellipse(R() * w, R() * h, rr(a, b), rr(a, b), R() * 3, 0, 7); c.fill(); } c.globalAlpha = 1; };
const lathe = (pts, seg = 64) => new T.LatheGeometry(pts.map(a => new T.Vector2(...a)), seg);
export const L = (pts, m, x, y, z, p, seg) => add(lathe(pts, seg), m, x, y, z, p);
export const inst = (g, m, list, p, sh = true) => { const o = new T.InstancedMesh(g, m, list.length), d = new T.Object3D(); list.forEach((a, i) => { d.position.set(...a.p); d.rotation.set(...(a.r || [0, 0, 0])); d.scale.set(...(a.s || [1, 1, 1])); d.updateMatrix(); o.setMatrixAt(i, d.matrix); if (a.c) o.setColorAt(i, new T.Color(a.c)); }); o.castShadow = o.receiveShadow = sh; p.add(o); return o; };
export const disc = (rad, y0 = 0, amp = .02, dome = 0, n = 48) => { const g = new T.PlaneGeometry(rad * 2, rad * 2, n, n), p = g.attributes.position; for (let i = 0; i < p.count; i++) { let X = p.getX(i), Y = p.getY(i); const m = Math.max(Math.abs(X), Math.abs(Y)), d0 = Math.hypot(X, Y); if (d0) { X *= m / d0; Y *= m / d0; } const d = Math.hypot(X, Y) / rad; p.setXYZ(i, X, Y, y0 + dome * Math.cos(d * 1.45) + amp * (Math.sin(X * 7 / rad * .9 + 1) * Math.cos(Y * 6 / rad) + .6 * Math.sin((X * 11 + Y * 9) / rad) + (dome ? rr(-.4, .4) : 0))); } g.computeVertexNormals(); g.rotateX(-Math.PI / 2); return g; };

export const steel = M({ color: '#d9dce0', metalness: 1, roughness: .24, side: 2 }), iron = M({ color: '#2a2a2e', metalness: .7, roughness: .42, side: 2 }), brass = M({ color: '#dba545', metalness: 1, roughness: .25, side: 2 });
const leaf = M({ color: '#2f8a2c', roughness: .6, side: 2 });

// ---------- themes: three kitchens ----------
const THEMES = [
  { sky: ['#7b3f86', '#e0607a', '#ff9d4f', '#ffd58a'], sun: '#ffbe78', tile: ['#1f7a78', '#23827f', '#1b6f6e'], line: '#f3dfb8', far: '#b9566f', near: '#7d2f55', orb: [1050, 560, '#fff0b0'] },
  { sky: ['#4aa3d8', '#8fd0ea', '#ffe9b0', '#ffd98a'], sun: '#ffe0b0', tile: ['#c4552b', '#cc5f33', '#b94d26'], line: '#ffe2b8', far: '#7fae58', near: '#4d8a3a', orb: [420, 260, '#fffbe0'], fields: 1 },
  { sky: ['#160f3d', '#35206b', '#7b3a8e', '#e07a7a'], sun: '#ffb27a', tile: ['#7a1646', '#86194d', '#6d123e'], line: '#f0bd58', far: '#4b2a78', near: '#1f1244', orb: [1120, 250, '#fff6d8'], lit: 1 },
];
const mkView = th => tex(1600, 900, (c, w, h) => {
  let q = c.createLinearGradient(0, 0, 0, h); th.sky.forEach((s, i) => q.addColorStop([0, .35, .62, .85][i], s)); c.fillStyle = q; c.fillRect(0, 0, w, h);
  if (th.lit) for (let i = 0; i < 160; i++) { c.fillStyle = '#fff'; c.globalAlpha = rr(.2, .9); c.fillRect(R() * w, R() * h * .55, 3, 3); } c.globalAlpha = 1;
  const [ox, oy, oc] = th.orb; q = c.createRadialGradient(ox, oy, 60, ox, oy, 420); q.addColorStop(0, oc); q.addColorStop(.08, oc + '66'); q.addColorStop(1, oc + '00'); c.fillStyle = q; c.fillRect(0, 0, w, h); c.fillStyle = oc; c.beginPath(); c.arc(ox, oy, 64, 0, 7); c.fill();
  if (th.fields) {
    [[560, '#a9c878', 40], [640, '#7fae58', 30], [730, '#5d9a44', 26], [810, '#447d33', 18]].forEach(([y, col, a], k) => { c.fillStyle = col; c.beginPath(); c.moveTo(0, h); for (let x = 0; x <= w; x += 20) c.lineTo(x, y + a * Math.sin(x / 190 + k * 2) + a * .4 * Math.sin(x / 70 + k)); c.lineTo(w, h); c.fill(); });
    for (let i = 0; i < 9; i++) { const x = 60 + i * 185 + rr(-40, 40), y = rr(640, 760); c.fillStyle = '#6b4527'; c.fillRect(x - 5, y - 150, 10, 150); c.strokeStyle = '#2f6b2a'; c.lineWidth = 11; c.lineCap = 'round'; for (let k = 0; k < 8; k++) { const a = -Math.PI * k / 7; c.beginPath(); c.moveTo(x, y - 150); c.quadraticCurveTo(x + 45 * Math.cos(a), y - 200 + 20 * Math.sin(a), x + 80 * Math.cos(a), y - 140 + 40 * Math.sin(a)); c.stroke(); } }
    return;
  }
  const dome = (x, y, r, col) => { c.fillStyle = col; c.beginPath(); c.moveTo(x - r, y); c.bezierCurveTo(x - r * 1.45, y - r * 1.1, x - r * .3, y - r * 1.35, x, y - r * 2); c.bezierCurveTo(x + r * .3, y - r * 1.35, x + r * 1.45, y - r * 1.1, x + r, y); c.fill(); c.fillRect(x - r, y - 2, r * 2, h); c.fillRect(x - 2, y - r * 2.4, 4, r); };
  [[120, 640, 50], [300, 600, 80], [480, 650, 46], [1300, 610, 70], [1480, 650, 50]].forEach(a => dome(...a, th.far)); [[560, 690, 60], [730, 640, 110], [900, 690, 60], [60, 740, 60], [1240, 730, 60], [1420, 700, 85]].forEach(a => dome(...a, th.near));
  c.fillStyle = th.near; c.fillRect(0, 760, w, 200); for (let i = 0; i < (th.lit ? 260 : 80); i++) { c.fillStyle = '#ffdf90'; c.globalAlpha = rr(.5, 1); c.fillRect(R() * w, rr(th.lit ? 700 : 765, 890), 6, 11); } c.globalAlpha = 1;
});
const mkTile = th => { const t = tex(1024, 512, (c, w, h) => { c.fillStyle = '#b9a58f'; c.fillRect(0, 0, w, h); for (let x = 0; x < 8; x++) for (let y = 0; y < 4; y++) { c.fillStyle = th.tile[R() * 3 | 0]; c.fillRect(x * 128 + 4, y * 128 + 4, 120, 120); c.strokeStyle = th.line; c.lineWidth = 5; c.beginPath(); for (let a = 0; a <= 64; a++) { const q = a / 64 * 6.283, r = 30 + 14 * Math.cos(q * 4); c.lineTo(x * 128 + 64 + r * Math.cos(q), y * 128 + 64 + r * Math.sin(q)); } c.stroke(); c.fillStyle = '#e8a030'; c.beginPath(); c.arc(x * 128 + 64, y * 128 + 64, 8, 0, 7); c.fill(); } }); t.repeat.set(14, 16); return t; };
export const wood = tex(2048, 1024, (c, w, h) => { for (let i = 0; i < 6; i++) { c.fillStyle = ['#7a4526', '#85502d', '#6d3c20', '#7f4a29', '#744022', '#8a5531'][i]; c.fillRect(0, i * h / 6, w, h / 6); for (let k = 0; k < 130; k++) { c.strokeStyle = R() < .5 ? '#3d1d0d' : '#b87a48'; c.globalAlpha = rr(.04, .22); c.lineWidth = rr(.5, 2.5); const y = i * h / 6 + R() * h / 6; c.beginPath(); c.moveTo(0, y); c.bezierCurveTo(w * .3, y + rr(-12, 12), w * .6, y + rr(-12, 12), w, y); c.stroke(); } c.globalAlpha = .8; c.fillStyle = '#2b140a'; c.fillRect(0, i * h / 6 - 2, w, 4); c.globalAlpha = 1; } });
wood.repeat.set(4, 2.6);
add(new T.BoxGeometry(80, .4, 24), M({ map: wood, roughness: .5 }), 0, -.2, 8.1);
const wallM = M({ roughness: .3 }), viewM = new T.MeshBasicMaterial({ toneMapped: false });
add(new T.BoxGeometry(84, 48, .3), wallM, 0, 23.9, -4).castShadow = false;
const WX = 1.2, WY = 3.3, WW = 7.4, WH = 4.6;
{ const v = new T.Mesh(new T.PlaneGeometry(WW, WH), viewM); v.position.set(WX, WY, -3.83); scene.add(v);
  const fr = M({ color: '#5a2413', roughness: .4 }); for (const d of [-1, 0, 1]) add(new RoundedBoxGeometry(d ? .2 : .1, WH + .2, .22, 2, .04), fr, WX + d * WW / 2, WY, -3.76).castShadow = false; for (const d of [-1, 1]) add(new RoundedBoxGeometry(WW + .5, .2, .4, 2, .04), fr, WX, WY + d * WH / 2, -3.7).castShadow = false; }
const cache = [];
export function setTheme(i) { const th = THEMES[i]; cache[i] ||= [mkTile(th), mkView(th)]; wallM.map = cache[i][0]; wallM.needsUpdate = true; viewM.map = cache[i][1]; viewM.needsUpdate = true; sun.color.set(th.sun); scene.environmentIntensity = i === 2 ? .36 : i === 1 ? .55 : .45; }

// marigold garlands
{ const list = [], cols = ['#ff9a0a', '#f56a00', '#ffc21a'];
  const fl = (x, y, z, k, m) => { for (let l = 0; l < 3; l++) for (let i = 0; i < 8 - l * 2; i++) { const a = i / (8 - l * 2) * 6.283 + l, q = k * (1 - l * .32); list.push({ p: [x + Math.cos(a) * q * .75, y + Math.sin(a) * q * .75, z + l * k * .3], s: [k * .42, k * .42, k * .42], c: cols[m] }); } };
  const drape = (x0, x1, y, sag) => { const n = Math.round((x1 - x0) / .18); for (let i = 0; i <= n; i++) { const t = i / n; fl(x0 + (x1 - x0) * t, y - sag * 4 * t * (1 - t), -3.45, .1, i % 4 === 0 ? 2 : i % 2); } };
  const a = WX - WW / 2, b = WX + WW / 2; drape(a - 6, a - 3, 4.5, .8); drape(a - 3, a, 4.5, .8); drape(a, WX, 4.9, .7); drape(WX, b, 4.9, .7); drape(b, b + 3, 4.5, .8); drape(b + 3, b + 6, 4.5, .8);
  for (const x of [a, b]) for (let i = 0; i < 14; i++) fl(x, 4.5 - i * .19, -3.45, .1, i % 3);
  inst(new T.SphereGeometry(1, 7, 5), M({ roughness: .8 }), list, scene, false); }

export const glowT = tex(128, 128, c => { const q = c.createRadialGradient(64, 64, 0, 64, 64, 64); q.addColorStop(0, 'rgba(255,255,255,1)'); q.addColorStop(.4, 'rgba(255,255,255,.4)'); q.addColorStop(1, 'rgba(255,255,255,0)'); c.fillStyle = q; c.fillRect(0, 0, 128, 128); });
const flames = [], diyas = [];
const diya = (x, z, y = 0) => { const g = new T.Group(); g.position.set(x, y, z); L([[0, 0], [.2, .02], [.36, .2], [.34, .22], [.18, .1], [0, .09]], M({ color: '#b5501f', roughness: .7, side: 2 }), 0, 0, 0, g, 24); const f = new T.Mesh(new T.SphereGeometry(.07, 10, 10), new T.MeshBasicMaterial({ color: '#fff0a8', toneMapped: false })); f.position.y = .36; g.add(f); flames.push(f); const s = new T.Sprite(new T.SpriteMaterial({ map: glowT, color: '#ff9a30', transparent: true, opacity: .55, depthWrite: false, blending: T.AdditiveBlending })); s.position.y = .42; s.scale.setScalar(1.4); g.add(s); scene.add(g); diyas.push(g); };
[[-7.6, -3.1], [7.5, -3.2], [-.9, -3.45, 1.02], [3.4, -3.45, 1.02], [-2, -3.45, 1.02], [4.4, -3.45, 1.02], [1.2, -3.45, 1.02], [-7.7, 1.9]].forEach(a => diya(...a));

// ---------- hob ----------
const HOB = [-3.05, -.15, 2.72], HZ = -1.55;
add(new RoundedBoxGeometry(9, .24, 3.05, 3, .1), M({ color: '#17181b', roughness: .16, metalness: .4 }), -.15, .1, HZ);
const fire = HOB.map(x => {
  add(new T.CylinderGeometry(.5, .57, .16, 32), iron, x, .3, HZ);
  for (let i = 0; i < 4; i++) { const b = add(new T.BoxGeometry(.9, .08, .1), iron, x + Math.cos(i * 1.571 + .78) * .85, .48, HZ + Math.sin(i * 1.571 + .78) * .85); b.rotation.y = -(i * 1.571 + .78); }
  const l = []; for (let i = 0; i < 28; i++) { const a = i / 28 * 6.283; l.push({ p: [Math.cos(a) * .7, 0, Math.sin(a) * .7], r: [Math.sin(a) * .7, 0, -Math.cos(a) * .7], c: i % 3 ? '#3f8cff' : '#9accff' }); }
  const o = inst(new T.ConeGeometry(.055, .34, 6), new T.MeshBasicMaterial({ transparent: true, opacity: .85, toneMapped: false }), l, scene, false); o.position.set(x, .38, HZ); return o;
});

// ---------- food ----------
const gravyT = (base, cols, dots, swirl) => tex(512, 512, (c, w, h) => { c.fillStyle = base; c.fillRect(0, 0, w, h); blot(c, 500, w, h, cols, 4, 24, .24); blot(c, 380, w, h, dots, 1, 3.5, .8); if (swirl) { c.strokeStyle = '#fff3dc'; c.lineCap = 'round'; c.globalAlpha = .9; c.lineWidth = 7; c.beginPath(); for (let i = 0; i < 260; i++) { const a = i / 260 * 15, r = 28 + i * .62; c.lineTo(w / 2 + r * Math.cos(a), h / 2 + r * Math.sin(a)); } c.stroke(); } });
const CUR = {
  shahi: ['#d9701c', ['#f09a35', '#b8480f', '#e88426'], ['#8f2f0a', '#ffcf70'], 1, 'paneer'],
  dal: ['#e2a51f', ['#f5c84a', '#c98410', '#eeb531'], ['#7a3d10', '#a3200f', '#5b3310'], 0, 'dal'],
  chole: ['#8a4218', ['#a85a24', '#6b2d0e', '#99501f'], ['#e0a050', '#4a1d08'], 0, 'chana'],
  palak: ['#3d7a22', ['#54952e', '#2b5e18', '#47862a'], ['#8dc050', '#dfe8b0'], 1, 'paneer'],
  aloo: ['#c98a1e', ['#e0a838', '#a86a10', '#d49a2c'], ['#5a3a10', '#2b1a0a'], 0, 'aloo'],
};
const curM = {}; for (const k in CUR) curM[k] = M({ map: gravyT(...CUR[k]), roughness: .28 });
const waterM = M({ color: '#d8b98a', roughness: .15 }), burntM = M({ color: '#1c1411', roughness: .95 });
const panT = tex(128, 128, (c, w, h) => { c.fillStyle = '#fff0cf'; c.fillRect(0, 0, w, h); blot(c, 70, w, h, ['#e9b765', '#fff8e6', '#c9802c'], 3, 18, .4); });
export const PG = { cube: new RoundedBoxGeometry(1, .74, 1, 2, .14), ball: new T.SphereGeometry(1, 12, 9), leaf: new T.CircleGeometry(1, 6), tom: new T.SphereGeometry(1, 20, 14) };
export const PM = { paneer: M({ map: panT, roughness: .5 }), tomato: M({ color: '#c21f10', roughness: .22 }), dal: M({ color: '#f0b52a', roughness: .5 }), chana: M({ color: '#dba860', roughness: .5 }), palak: M({ color: '#2f7a22', roughness: .55, side: 2 }), aloo: M({ roughness: .55 }) };
// pieces of one ingredient spread over a round area (rad) at height y
export function pieces(k, rad, p, amt = 1, y = 0, dome = 0, tint = null) {
  if (k === 'tomatoCut') { const o = pieces('aloo', rad, p, amt * 1.1, y, dome, ['#d8301a', '#b81c10', '#ef6a48']); return o; }
  const l = [], put = (n, f) => { for (let i = 0; i < n * amt; i++) { const a = R() * 6.283, d = Math.sqrt(R()) * rad; l.push(f(d * Math.cos(a), y + dome * (1 - (d / rad) ** 2), d * Math.sin(a), i)); } };
  if (k === 'paneer' || k === 'aloo') {
    const s = rad * .24, pts = []; for (let t = 0; t < 500 && pts.length < 17 * amt; t++) { const a = R() * 6.283, d = Math.sqrt(R()) * rad * .9, x = d * Math.cos(a), z = d * Math.sin(a); if (!pts.some(q => Math.hypot(q[0] - x, q[1] - z) < s * 1.3)) pts.push([x, z, d]); }
    pts.forEach(([x, z, d], i) => l.push({ p: [x, y + dome * (1 - (d / rad) ** 2) + rr(0, .04), z], r: [rr(-.3, .3), R() * 3, rr(-.3, .3)], s: [s, s, s], c: tint ? tint[i % 3] : k === 'aloo' ? (i % 3 === 0 ? '#fff6da' : '#e8bd4a') : '#ffffff' }));
    return inst(PG.cube, PM[k], l, p);
  }
  if (k === 'tomato') { put(6, (x, h, z, i) => { const a = i / 6 * 6.283, d = i ? rad * .58 : 0; return { p: [Math.cos(a) * d, h + rad * .22, Math.sin(a) * d], s: [rad * .36, rad * .31, rad * .36] }; }); return inst(PG.tom, PM.tomato, l, p); }
  if (k === 'palak') { put(46, (x, h, z) => ({ p: [x, h + rr(0, .12), z], r: [-1.57 + rr(-.8, .8), rr(-.7, .7), R() * 6], s: [rad * .2, rad * .34, 1] })); return inst(PG.leaf, PM.palak, l, p); }
  const s = rad * (k === 'dal' ? .06 : .11); put(k === 'dal' ? 190 : 75, (x, h, z) => ({ p: [x, h + rr(0, .05), z], s: [s, s * .8, s], r: [R(), R(), 0] })); return inst(PG.ball, PM[k], l, p);
}
const cori = (rad, n, p, y) => { const l = []; for (let i = 0; i < n; i++) { const a = R() * 6.283, d = Math.sqrt(R()) * rad, s = rr(.035, .075) * (rad > .8 ? 1 : .8); l.push({ p: [d * Math.cos(a), y + rr(0, .05), d * Math.sin(a)], r: [-1.57 + rr(-.5, .5), rr(-.4, .4), R() * 6], s: [s, s, 1] }); } return inst(PG.leaf, leaf, l, p, false); };
const bowlG = lathe([[0, 0], [.42, .02], [.56, .36], [.6, .37], [.59, .33], [.46, -.02]], 36), bowlD = disc(.52, .3, .008, 0, 24);
function katori(k) { const g = new T.Group(); add(bowlG, steel, 0, 0, 0, g); add(bowlD, curM[k], 0, 0, 0, g); pieces(CUR[k][4], .42, g, k === 'dal' ? .15 : k === 'chole' ? .45 : .38, .33); cori(.4, 14, g, .38); return g; }
const rotiBase = tex(512, 512, (c, w, h) => { c.fillStyle = '#e9d3a2'; c.fillRect(0, 0, w, h); blot(c, 160, w, h, ['#f7e6bd', '#dcc08a'], 6, 26, .25); });
const rotiSpot = tex(512, 512, (c, w, h) => { blot(c, 110, w, h, ['#a8641f', '#8a4a18'], 8, 26, .5); blot(c, 34, w, h, ['#5a2c0e', '#3d1d0a'], 3, 11, .85); });
const rotiG = disc(.6, 0, .012, 0, 30);
export function rotiMesh() { const g = new T.Group(), a = add(rotiG, M({ map: rotiBase, color: '#ecc88a', roughness: .85, side: 2 }), 0, 0, 0, g), b = add(rotiG, M({ map: rotiSpot, transparent: true, opacity: 1, roughness: .85, side: 2, depthWrite: false }), 0, .006, 0, g, false); g.userData = { a, b }; return g; }
const lasT = tex(64, 256, (c, w, h) => { const q = c.createLinearGradient(0, 0, 0, h); q.addColorStop(0, '#ffb52e'); q.addColorStop(1, '#f08a00'); c.fillStyle = q; c.fillRect(0, 0, w, h); blot(c, 40, w, h, ['#ffd070', '#e07800'], 1, 5, .25); });
const lasM = M({ map: lasT, roughness: .4, emissive: '#ff8a00', emissiveIntensity: .16 }), glassM = M({ color: '#ffffff', transparent: true, opacity: .16, roughness: .03, side: 2, depthWrite: false });
const lasG = lathe([[0, 0], [.27, 0], [.36, 1.1], [0, 1.12]], 32), glsG = lathe([[0, -.03], [.31, -.03], [.41, 1.3], [.385, 1.3], [.29, 0]], 32);
function glass() { const g = new T.Group(), a = add(lasG, lasM, 0, .02, 0, g), gl = add(glsG, glassM, 0, 0, 0, g, false), top = new T.Group(); gl.renderOrder = 2; cori(.24, 12, top, 1.14); add(new T.CylinderGeometry(.035, .035, 1.1, 8), M({ color: '#d6245f', roughness: .4 }), .16, 1.15, -.08, top).rotation.z = -.25; const line = add(new T.TorusGeometry(.385, .014, 6, 32), M({ color: '#d6245f' }), 0, .95, 0, g, false); line.rotation.x = 1.571; g.add(top); g.userData = { a, top, line }; return g; }
const riceG = new T.CapsuleGeometry(.018, .075, 2, 5), riceM = M({ roughness: .5 });
function ricePile(rad, h, n) { const g = new T.Group(), l = []; add(new T.SphereGeometry(rad * .96, 24, 10, 0, 6.283, 0, 1.571), M({ color: '#efe6d2', roughness: .8 }), 0, 0, 0, g).scale.y = h / rad * .9; for (let i = 0; i < n; i++) { const a = R() * 6.283, d = Math.sqrt(R()), y = h * Math.sqrt(1 - d * d * .98); l.push({ p: [d * rad * Math.cos(a), y, d * rad * Math.sin(a)], r: [R() * 3, R() * 3, 1.57], c: i % 15 ? '#fff7e6' : '#f5a81c' }); } inst(riceG, riceM, l, g); cori(rad * .5, 8, g, h); return g; }
const jamM = M({ color: '#6b2608', roughness: .16 }), syrM = M({ color: '#c9761c', roughness: .08 });
function jamun() { const g = new T.Group(); add(bowlG, steel, 0, 0, 0, g); add(bowlD, syrM, 0, -.04, 0, g); [[-.18, -.08], [.18, -.1], [0, .19]].forEach(([x, z]) => add(PG.tom, jamM, x, .37, z, g).scale.setScalar(.2)); cori(.2, 6, g, .56); return g; }

// thumbnails of every dish, for the order cards
export const thumb = {};
export function makeThumbs() {
  const s = new T.Scene(); s.environment = scene.environment; s.environmentIntensity = .9; const l = new T.DirectionalLight('#fff1da', 2.6); l.position.set(-2, 4, 3); s.add(l);
  const c = new T.PerspectiveCamera(25, 1.18, .1, 20), mk = { rice: () => { const g = new T.Group(); add(bowlG, brass, 0, 0, 0, g); const r = ricePile(.5, .32, 380); r.position.y = .3; g.add(r); return g; }, roti: () => { const g = new T.Group(); for (let i = 0; i < 3; i++) { const r = rotiMesh(); r.position.y = i * .07; r.rotation.y = i * 2; g.add(r); } return g; }, lassi: glass, jamun };
  gl.setPixelRatio(1); gl.setSize(236, 200, false);
  for (const k of [...Object.keys(REC), ...Object.keys(mk)]) {
    const g = REC[k] ? katori(k) : mk[k](); s.add(g); const tall = k === 'lassi'; if (tall) g.userData.line.visible = false;
    c.position.set(0, tall ? 2.2 : 2.3, tall ? 4.6 : 2); c.lookAt(0, tall ? .74 : .2, 0); gl.setClearColor(0, 0); gl.render(s, c); thumb[k] = canvas.toDataURL('image/png'); s.remove(g);
  }
}

// ---------- stations ----------
export const ST = {}; // id -> {p: Vector3 centre, r: tap radius, tag: Vector3}
const V = (x, y, z) => new T.Vector3(x, y, z);
const st = (id, x, y, z, r, tx = x, ty = y + .4, tz = z - .35) => ST[id] = { p: V(x, y, z), r, tag: V(tx, ty, tz), on: true };

const mains = ['tomato', 'paneer', 'dal', 'chana', 'palak', 'aloo'], ingG = {};
mains.forEach((k, i) => { const x = i % 2 ? -5.35 : -6.65, z = -2.55 + (i / 2 | 0) * 1.38, g = new T.Group(); g.position.set(x, 0, z); L([[0, 0], [.35, .02], [.56, .36], [.6, .37], [.58, .32], [.4, -.02]], i % 2 ? brass : steel, 0, 0, 0, g, 36); add(new T.CylinderGeometry(.5, .4, .2, 28), M({ color: { tomato: '#8f1408', paneer: '#e9d3a2', dal: '#c98f14', chana: '#a87838', palak: '#1f5a16', aloo: '#c99a30' }[k], roughness: .9 }), 0, .16, 0, g); const raw = new T.Group(), cut = new T.Group(); g.add(raw, cut); g.userData = { raw, cut }; const am = k === 'paneer' || k === 'aloo' ? .7 : .8;
  pieces(k === 'tomato' ? 'tomatoCut' : k, .46, cut, k === 'tomato' ? .7 : am, .27, .12);
  if (k === 'paneer') { const b = add(new RoundedBoxGeometry(.62, .3, .46, 3, .05), PM.paneer, 0, .42, 0, raw); b.rotation.y = .4; }
  else if (k === 'aloo') { [[-.2, .1], [.12, .22]].forEach(([x, z], q) => { const b = add(PG.tom, M({ color: '#b98a4e', roughness: .8 }), x, .42, z, raw); b.scale.set(.26, .18, .19); b.rotation.y = q; }); inst(PG.ball, M({ color: '#fbf3dc', roughness: .9 }), Array.from({ length: 16 }, () => ({ p: [.08 + rr(-.2, .2), .44 + rr(0, .14), -.2 + rr(-.13, .13)], s: [.1, .1, .1] })), raw); }
  else pieces(k, .46, raw, k === 'palak' ? 1.1 : am, .27, .12);
  scene.add(g); ingG[k] = g; st(k, x, .3, z, .72, x, .5, z - .42); });

const POTY = .53, PS = .8, pots = [0, 1].map(i => {
  const g = new T.Group(); g.position.set(HOB[i], POTY, HZ); scene.add(g);
  L([[0, 0], [.7, .04], [1.2, .3], [1.55, .72], [1.68, 1.05], [1.76, 1.07], [1.74, 1.0], [1.6, .68], [1.25, .24]], iron, 0, 0, 0, g).scale.setScalar(PS);
  for (const q of [-1, 1]) { const h = add(new T.TorusGeometry(.22, .055, 10, 24, 3.14), brass, q * 1.36, .82, 0, g); h.rotation.set(-1.57, 0, -q * 1.57); }
  const food = new T.Group(); food.position.y = .5; g.add(food); const gr = add(disc(1.18, 0, .018), waterM, 0, 0, 0, food);
  const ladle = new T.Group(), sp = add(new T.CylinderGeometry(.035, .045, 2.1, 10), M({ color: '#8a5228', roughness: .6 }), .33, .95, 0, ladle); sp.rotation.z = -.34; add(PG.ball, M({ color: '#8a5228', roughness: .6 }), 0, .02, 0, ladle).scale.set(.2, .06, .26); ladle.position.y = .5; g.add(ladle);
  const bub = []; for (let b = 0; b < 9; b++) { const m = add(PG.ball, gr.material, 0, 0, 0, food, false); bub.push({ m, t: R(), x: 0, z: 0 }); }
  st('pot' + i, HOB[i], 1.05, HZ, 1.5, HOB[i], 1.55, HZ - 1.1);
  return { g, food, gr, ladle, bub, key: '', ang: 0, tgt: 0, mix: null };
});
// tawa
const TX = HOB[2]; { const t = L([[0, 0], [1.45, .02], [1.62, .12], [1.66, .12], [1.5, -.04], [0, -.06]], iron, TX, .58, HZ); t.scale.setScalar(.88); const h = add(new T.CapsuleGeometry(.08, 1, 6, 12), M({ color: '#5a2f18', roughness: .5 }), TX + 1.75, .72, HZ - .85); h.rotation.set(0, .5, 1.571); }
const rotis = [0, 1, 2].map(i => { const m = rotiMesh(); m.visible = false; scene.add(m); return { m, fl: 0, last: null }; });
const rotiPos = [[[0, 0, 1.5]], [[-.66, .12, 1.05], [.66, -.12, 1.05]], [[-.68, .38, .98], [.68, .38, .98], [0, -.72, .98]]];
// dough board
const dough = new T.Group(); dough.position.set(5.15, 0, -.75); scene.add(dough); L([[0, 0], [.78, 0], [.8, .1], [0, .12]], M({ color: '#d9b27a', roughness: .7 }), 0, 0, 0, dough, 40); const peda = [[-.25, -.1], [.28, -.2], [.02, .3]].map(([x, z]) => add(PG.tom, M({ color: '#ecd9ae', roughness: .8 }), x, .3, z, dough)); peda.forEach(m => m.scale.set(.26, .21, .26)); const flour = add(disc(.52, .1, .015, .3, 24), M({ color: '#f0e2c0', roughness: 1 }), 0, .02, -.05, dough); { const p = add(new T.CapsuleGeometry(.075, .9, 6, 12), M({ color: '#a8713c', roughness: .5 }), .1, .2, .68, dough); p.rotation.set(0, .3, 1.571); }
st('dough', 5.15, .3, -.75, .8, 5.15, .5, -1.15);
// rice handi
const handi = new T.Group(); handi.position.set(6.55, 0, -2.6); scene.add(handi); L([[0, 0], [.55, .02], [.8, .45], [.7, .85], [.56, .98], [.68, 1.12], [.64, 1.12], [.5, .98]], brass, 0, 0, 0, handi, 48); const riceIn = ricePile(.52, .26, 420); riceIn.position.y = .92; handi.add(riceIn); const lid = new T.Group(); L([[0, .3], [.3, .24], [.66, .02], [.68, 0]], brass, 0, 1.13, 0, lid, 40); add(PG.ball, brass, 0, 1.47, 0, lid).scale.setScalar(.09); handi.add(lid);
st('rice', 6.55, .7, -2.6, .95, 6.55, 1.75, -2.6);
// gulab jamun bowls
const jam = [0, 1, 2, 3].map(i => { const g = jamun(); g.scale.setScalar(.82); g.position.set(6.35 + (i % 2) * 1.02, 0, -.75 + (i / 2 | 0) * .98); scene.add(g); return g; }); st('jamun', 6.85, .3, -.3, 1.05, 6.85, .55, -1.2);
// lassi glasses
const gls = [0, 1, 2].map(i => { const g = glass(); g.position.set([4.25, 5.2, 4.75][i], .03, [1.35, 1.45, 2.4][i]); scene.add(g); return g; }); const stream = gls.map(g => { const s = add(new T.CylinderGeometry(.06, .05, 2.4, 10), lasM, g.position.x, 2, g.position.z, scene, false); s.visible = false; return s; });
const lasTray = L([[0, 0], [1.15, 0], [1.25, .1], [1.3, .1], [1.2, -.02]], brass, 4.73, .01, 1.72, scene, 48); st('lassi', 4.73, .7, 1.75, 1.35, 4.73, .1, 3.75);
// thali
L([[0, 0], [1.75, 0], [1.92, .2], [2.02, .22], [2.02, .18], [1.86, -.04], [0, -.05]], steel, -3.1, .06, 2.1);
const bowls = [[-3.95, 1.35], [-2.65, 1.1], [-4.15, 2.65], [-3.2, 1.75]].map(([x, z], i) => { const g = new T.Group(); g.position.set(x, .09, z); scene.add(g); st('bowl' + i, x, .4, z, .62); return { g, k: null }; });
bowls[3].g.position.set(-3.15, .09, 3.35); st('bowl3', -3.15, .4, 3.35, .62);
const stack = Array.from({ length: 8 }, (_, i) => { const m = rotiMesh(); m.scale.setScalar(1.22); m.position.set(-2.1 + (i % 2) * .05, .14 + i * .065, 2.55); m.rotation.y = i * 1.9; m.visible = false; scene.add(m); return m; });
st('stack', -2.1, .4, 2.55, .8);
// masala dabba
const D = [1, .02, 2.2]; L([[0, 0], [1.6, 0], [1.68, .08], [1.68, .5], [1.73, .52], [1.73, .48], [1.72, 0], [1.6, -.04]], steel, ...D);
export const SP = { haldi: '#e59a00', mirch: '#c62410', dhania: '#b07d40', jeera: '#7a5628', kali: '#2e2018', namak: '#f4ecdc', garam: '#84431d' };
Object.entries({ haldi: ['#dd8f00', '#f2a900', '#b87400'], mirch: ['#b3200f', '#d8371c', '#8c1408'], dhania: ['#a8743a', '#c4935a', '#80531f'], jeera: ['#6b4a26', '#9c7440', '#3d2710'], kali: ['#2a1c14', '#4b3524', '#120b07'], namak: ['#f2ead8', '#ffffff', '#d8ccb4'], garam: ['#7d3f1b', '#a35c2c', '#54270d'] }).forEach(([k, c], i) => {
  const a = (i - 1) / 6 * 6.283, x = D[0] + (i ? 1.08 * Math.cos(a) : 0), z = D[2] + (i ? 1.08 * Math.sin(a) : 0), co = i === 3 || i === 4;
  L([[0, .04], [.42, .04], [.47, .38], [.5, .39], [.5, .36], [.45, 0]], steel, x, D[1], z, scene, 40);
  add(disc(.455, .24, .012, .15, 50), M({ map: tex(256, 256, (q, w, h) => { q.fillStyle = c[0]; q.fillRect(0, 0, w, h); blot(q, 4000, w, h, c, .6, co ? 5 : 2, .8); }), roughness: 1 }), x, 0, z); st(k, x, .3, z, .53, x, .42, z - .32);
});

// ---------- particles ----------
const parts = Array.from({ length: 130 }, () => { const s = new T.Sprite(new T.SpriteMaterial({ map: glowT, transparent: true, depthWrite: false })); s.visible = false; scene.add(s); return { s, t: 9, d: 1 }; }); let pi = 0;
const puff = o => { const p = parts[pi = (pi + 1) % parts.length]; Object.assign(p, { t: -(o.wait || 0), d: 1, a: .5, g: 0, s0: .3, s1: .9, v: [0, 0, 0], to: null, arc: 0 }, o); p.s.material.color.set(o.c); p.s.material.blending = o.add ? T.AdditiveBlending : T.NormalBlending; p.s.visible = false; };
const steam = (x, y, z, c = '#fff1e0', a = .16, k = 1) => puff({ p: [x + rr(-.6, .6) * k, y, z + rr(-.4, .4) * k], v: [rr(-.1, .1), rr(.6, 1), 0], d: rr(1.6, 2.6), a, s0: .5 * k, s1: 1.7 * k, c });
export const quality = { calm: matchMedia('(prefers-reduced-motion:reduce)').matches };
export function spiceFx(id, i) { const a = ST[id].p, b = pots[i].g.position, c = SP[id]; for (let k = 0; k < 16; k++) puff({ p: [a.x + rr(-.15, .15), .5, a.z + rr(-.15, .15)], to: [b.x + rr(-.5, .5), 1.15, b.z + rr(-.4, .4)], arc: 1.7, d: .5, wait: k * .018, a: .95, s0: .16, s1: .2, c }); for (let k = 0; k < 14; k++) puff({ p: [b.x + rr(-.7, .7), 1.25, b.z + rr(-.5, .5)], v: [rr(-.5, .5), rr(.5, 1.3), rr(-.1, .4)], d: rr(1, 1.9), wait: .5 + k * .02, a: .42, s0: .4, s1: 1.7, c }); }
export function burst(id, c = '#ffd35c', n = 14) { const b = ST[id].p; for (let k = 0; k < n; k++) puff({ p: [b.x, b.y + .3, b.z], v: [rr(-1.6, 1.6), rr(1, 2.8), rr(-.8, 1.2)], g: -4, d: rr(.5, .9), a: .95, s0: .2, s1: .05, c, add: true }); }
export const smoke = id => { const b = ST[id].p; for (let k = 0; k < 16; k++) puff({ p: [b.x + rr(-.6, .6), b.y + .2, b.z], v: [rr(-.3, .3), rr(.8, 1.6), 0], d: rr(1.4, 2.4), a: .6, s0: .5, s1: 2, c: '#1d1512', wait: k * .03 }); };
const tosses = [];
export function toss(id, i) { const g = new T.Group(); pieces(id === 'tomato' ? 'tomatoCut' : id, .4, g, id === 'dal' || id === 'chana' ? .5 : .5); scene.add(g); tosses.push({ g, a: ST[id].p.clone(), b: pots[i].g.position.clone().add(V(0, .6, 0)), t: 0 }); const b = pots[i].g.position; for (let k = 0; k < 8; k++) steam(b.x, 1.2, b.z, '#fff3e0', .3, 1.1); }
export const flipFx = j => { rotis[j].fl = 1; };

// ---------- camera ----------
let W = 1, H = 1, PR = 1;
const pv = V(0, 0, 0);
export const proj = v => { pv.copy(v).project(cam); return [(pv.x + 1) / 2 * W, (1 - pv.y) / 2 * H]; };
const edge = [[-7.35, .3, -2.5], [-5.1, .1, 2.1], [6.1, .3, 2], [7.5, .3, .3], [7.4, 1, -2.6]].map(a => V(...a)), low = V(-1, 0, 4.12);
export function resize() {
  W = canvas.clientWidth; H = canvas.clientHeight; if (!W || !H) return;
  gl.setPixelRatio(PR = Math.min(devicePixelRatio || 1, 2) * scale); gl.setSize(W, H, false); cam.aspect = W / H; cam.fov = 46; cam.updateProjectionMatrix();
  const room = H < 500 ? 166 : W < 640 ? 180 : 250, potTop = V(HOB[0], 1.55, HZ - 1.1);
  const el = W / H > 1.15 ? .66 : .9;
  for (let d = 6; d < 40; d += .4) {
    let lo = -9, hi = 5;
    for (let k = 0; k < 18; k++) { const z = (lo + hi) / 2; cam.position.set(0, .4 + d * Math.sin(el), z + d * Math.cos(el)); cam.lookAt(0, .4, z); cam.updateMatrixWorld(); if (pv.copy(low).project(cam).y < -.97) lo = z; else hi = z; }
    if (edge.every(e => Math.abs(pv.copy(e).project(cam).x) < .985) && proj(potTop)[1] > room) break;
  }
  gl.shadowMap.needsUpdate = true;
}
let scale = 1, ft = 16;
export const unit = () => proj(V(1.5, 0, 2))[0] - proj(V(.5, 0, 2))[0];
export function pick(x, y) {
  let b = null, bd = 1.12;
  for (const id in ST) { const s = ST[id]; if (!s.on) continue; const [a, c] = proj(s.p), e = proj(pv2.copy(s.p).add(offs(s.r))), r = Math.max(24, Math.hypot(e[0] - a, e[1] - c)), d = Math.hypot(x - a, y - c) / r; if (d < bd) { bd = d; b = id; } }
  return b;
}
const pv2 = V(0, 0, 0), ofv = V(0, 0, 0), offs = r => ofv.set(r, 0, 0);

// ---------- sync the kitchen to the game state ----------
export function setup(G) {
  const have = k => !G || G.have.includes(k);
  const need = new Set(); for (const k in REC) if (have(k)) REC[k].steps.forEach(s => need.add(s));
  mains.forEach(k => { ingG[k].visible = ST[k].on = need.has(k); });
  dough.visible = ST.dough.on = have('roti'); handi.visible = ST.rice.on = have('rice'); ST.jamun.on = have('jamun'); ST.lassi.on = lasTray.visible = have('lassi');
  pots.forEach((p, i) => { p.g.visible = ST['pot' + i].on = !G || i < G.pots.length; }); ST.stack.on = have('roti');
  if (G) { rotis.forEach((q, i) => { delete ST['roti' + i]; const l = rotiPos[G.rotis.length - 1][i]; if (l && have('roti')) { st('roti' + i, TX + l[0] * .95, .8, HZ + l[1], l[2] > 1.2 ? 1.35 : .85, TX + l[0] * .95, .9, HZ + l[1] - (l[2] > 1.2 ? 1.2 : .55)); q.m.scale.setScalar(l[2]); } }); }
  diyas.forEach((d, i) => { d.visible = !G || i < 2 + G.up.decor * 2; }); gl.shadowMap.needsUpdate = true;
}
export function stirTo(i, x, y) { const [a, b] = proj(ST['pot' + i].p); pots[i].tgt = Math.atan2(y - b, x - a); pots[i].man = .4; }
const lerpA = (a, b, k) => a + Math.atan2(Math.sin(b - a), Math.cos(b - a)) * k;
function syncPot(v, p, dt, t, i) {
  const active = p.st !== 'empty', key = active ? p.rec + '|' + p.step + '|' + p.st : '';
  fire[i].visible = p.st === 'prep' || p.st === 'simmer' || p.st === 'ready' && !p.calm;
  v.food.visible = v.ladle.visible = active;
  if (key !== v.key) {
    v.key = key; if (v.pcs) { v.food.remove(v.pcs); v.pcs.traverse(o => o.isInstancedMesh && o.dispose()); }
    v.pcs = new T.Group(); v.food.add(v.pcs);
    if (active) {
      const steps = REC[p.rec].steps, sI = steps.indexOf('stir'), mixed = p.step > sI || p.st !== 'prep';
      v.gr.material = p.st === 'burnt' ? burntM : mixed ? curM[p.rec] : waterM;
      if (!mixed) { pieces(steps[0] === 'tomato' ? 'tomatoCut' : steps[0], 1.02, v.pcs, steps[0] === 'dal' ? 1.4 : 1, .04); steps.slice(1, Math.min(p.step, sI)).forEach((s, q) => { const m = new T.Mesh(PG.ball, M({ color: SP[s], roughness: 1 })); m.position.set(q ? .45 : -.4, .14, q ? .2 : -.2); m.scale.set(.42, .1, .36); v.pcs.add(m); }); }
      else if (p.st !== 'burnt') { if (p.step >= steps.length) pieces(CUR[p.rec][4], 1.02, v.pcs, p.rec === 'dal' ? .2 : .85, .05); if (p.st === 'ready') cori(1, 46, v.pcs, .1); }
      v.gr.scale.setScalar(p.left === 1 ? .93 : 1); v.food.position.y = p.left === 1 ? .38 : .5; v.bub.forEach(b => b.m.material = v.gr.material);
    }
    gl.shadowMap.needsUpdate = true;
  }
  if (!active) return;
  v.man = (v.man || 0) - dt; if (v.man < 0 && p.st === 'simmer') v.tgt += dt * .8;
  const prev = v.ang; v.ang = lerpA(v.ang, v.tgt, Math.min(1, dt * 14)); const da = v.ang - prev; v.food.rotation.y -= da * .55;
  v.ladle.position.set(Math.cos(v.ang) * .68, .56, Math.sin(v.ang) * .62); v.ladle.rotation.y = -v.ang * .3;
  if (p.st !== 'burnt' && fire[i].visible) { const hot = p.st === 'prep' ? .5 : 1; v.bub.forEach(b => { b.t += dt * 1.6; if (b.t > 1) { b.t = -R() * .6 / hot; const a = R() * 6.283, d = Math.sqrt(R()); b.m.position.set(Math.cos(a) * d, .02, Math.sin(a) * d); } b.m.scale.setScalar(b.t > 0 ? .1 * Math.sin(b.t * 3.14) : .0001); }); if (R() < dt * (p.st === 'prep' ? 3 : 9)) steam(HOB[i], 1.3, HZ); } else v.bub.forEach(b => b.m.scale.setScalar(.0001));
  if (p.st === 'burnt' && R() < dt * 9) steam(HOB[i], 1.3, HZ, '#2a1d18', .45);
}
const cA = new T.Color('#fff6dd'), cB = new T.Color('#e8bf78'), cC = new T.Color('#241711');
let shT = 0;
export function frame(G, dt, t) {
  flames.forEach((f, i) => { const k = 1 + .14 * Math.sin(t * 11 + i * 2) + .08 * Math.sin(t * 23 + i); f.scale.set(1, 2 * k, 1); f.position.x = .015 * Math.sin(t * 7 + i); });
  fire.forEach((f, i) => { f.scale.y = 1 + .16 * Math.sin(t * 26 + i); });
  if (G) {
    G.pots.forEach((p, i) => syncPot(pots[i], p, dt, t, i)); if (G.pots.length < 2) fire[1].visible = false;
    fire[2].visible = G.rotis.some(Boolean);
    rotis.forEach((v, j) => {
      const q = G.rotis[j]; v.m.visible = !!q; if (!q) { v.fl = 0; return; }
      const s = ST['roti' + j]; v.fl = Math.max(0, v.fl - dt * 2.4); const k = 1 - v.fl;
      v.m.position.set(s.p.x, .67 + (v.fl ? Math.sin(k * 3.14) * 1.3 : 0), s.p.z); v.m.rotation.x = v.fl ? k * 6.283 : 0;
      const c = q.st === 'a' ? q.t / 3 * .35 : q.st === 'flip' ? .35 : q.st === 'b' ? .5 + q.t / 2.5 * .5 : 1, { a, b } = v.m.userData;
      if (q.st === 'burnt') { a.material.color.copy(cC); b.material.opacity = 1; } else { a.material.color.copy(cA).lerp(cB, c); b.material.opacity = q.side ? .35 + c * .65 : c * .3; }
      a.scale.y = b.scale.y = q.st === 'b' ? 1 + q.t * 2.4 : q.st === 'ready' ? 4 : 1;
      if (R() < dt * (q.st === 'burnt' ? 7 : 3)) steam(s.p.x, .95, s.p.z, q.st === 'burnt' ? '#2a1d18' : '#fff1e0', q.st === 'burnt' ? .4 : .14, .7);
    });
    stack.forEach((m, i) => { m.visible = i < G.stack; });
    bowls.forEach((b, i) => { const k = G.bowls[i] || null; ST['bowl' + i].on = !!k; if (k !== b.k) { b.k = k; if (b.m) { b.g.remove(b.m); b.m.traverse(o => o.isInstancedMesh && o.dispose()); } b.m = null; if (k) { b.m = katori(k); b.g.add(b.m); b.pop = 1; } gl.shadowMap.needsUpdate = true; } if (b.pop > 0) { b.pop = Math.max(0, b.pop - dt * 4); b.g.scale.setScalar(1.15 + .3 * Math.sin(b.pop * 3.14)); } });
    const lr = G.have.includes('lassi');
    gls.forEach((g, i) => { const f = G.glasses[i]; g.visible = lr && f !== undefined; if (!g.visible) { stream[i].visible = false; return; } const { a, top, line } = g.userData; a.visible = f > .01; a.scale.y = Math.max(.01, Math.min(1.02, f)); top.visible = f >= 1; line.visible = f < 1; stream[i].visible = G.pouring && f < 1; stream[i].position.x = g.position.x + .01 * Math.sin(t * 40); });
    mains.forEach(k => { const c = G.prep[k] > 0; ingG[k].userData.cut.visible = c; ingG[k].userData.raw.visible = !c; }); peda.forEach((m, i) => { m.visible = i < G.peda; }); flour.visible = !G.peda;
    riceIn.visible = G.rice.n > 0; lid.position.set(G.rice.n > 0 ? 1.12 : 0, G.rice.n > 0 ? -1.02 : G.rice.t >= 0 ? .03 * Math.abs(Math.sin(t * 22)) : 0, G.rice.n > 0 ? -.45 : 0); if (G.rice.t >= 0 && R() < dt * 9) steam(6.55, 1.4, -2.6, '#fff6ea', .25, .7);
    jam.forEach((g, i) => { g.visible = i < G.jamun.n; });
  }
  for (let i = tosses.length; i--;) { const q = tosses[i]; q.t += dt * 2.3; const k = Math.min(1, q.t); q.g.position.lerpVectors(q.a, q.b, k); q.g.position.y += Math.sin(k * 3.14) * 1.6; q.g.rotation.x = k * 3; if (k >= 1) { scene.remove(q.g); q.g.traverse(o => o.isInstancedMesh && o.dispose()); tosses.splice(i, 1); } }
  parts.forEach(p => { if (p.t > p.d) { p.s.visible = false; return; } if (!p.p) return; p.t += dt; if (p.t < 0) return; const k = Math.min(1, p.t / p.d), P = p.p; p.s.visible = true; if (p.to) p.s.position.set(P[0] + (p.to[0] - P[0]) * k, P[1] + (p.to[1] - P[1]) * k + Math.sin(k * 3.14) * p.arc, P[2] + (p.to[2] - P[2]) * k); else p.s.position.set(P[0] + p.v[0] * p.t, P[1] + p.v[1] * p.t + p.g * p.t * p.t / 2, P[2] + p.v[2] * p.t); p.s.scale.setScalar(p.s0 + (p.s1 - p.s0) * k); p.s.material.opacity = p.a * (p.to ? 1 : Math.sin(Math.min(1, k * 1.0 + .08) * 3.05)); });
  shT += dt; if (shT > .12) { shT = 0; gl.shadowMap.needsUpdate = true; }
  gl.render(scene, cam);
}
export const markShadow = () => { gl.shadowMap.needsUpdate = true; };
// drop the resolution a little when a device cannot keep up
export function pace(ms) { ft += (ms - ft) * .03; if (ft > 27 && scale > .5) { scale *= .82; ft = 16; resize(); return true; } }
