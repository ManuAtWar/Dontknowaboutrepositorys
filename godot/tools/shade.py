#!/usr/bin/env python3
"""Rechnet Normal-Maps, Boden, Nebel und Effekt-Texturen (nach tools/bake2.js aufrufen; braucht numpy und Pillow)."""
import os, numpy as np
from PIL import Image, ImageFilter
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../art/')
rng = np.random.default_rng(4)
def box(a, r):
    c = np.cumsum(np.pad(a, ((r + 1, r), (0, 0)), 'edge'), 0, np.float64); return np.float32((c[2 * r + 1:] - c[:-2 * r - 1]) / (2 * r + 1))
def blur(a, r):
    for _ in range(2): a = box(box(a, r).T, r).T
    return a
def save(a, n): Image.fromarray(np.uint8(np.clip(a, 0, 255))).save(A + n + '.png', optimize=True)
def normal(h, k):
    gy, gx = np.gradient(h); n = np.dstack([-gx * k, gy * k, np.ones_like(h)]); n /= np.linalg.norm(n, axis=2, keepdims=True); return n * 127.5 + 127.5
def nmap(src, dst, r, k, lum=.12):
    im = np.asarray(Image.open(A + src + '.png').convert('RGBA'), np.float32) / 255; a = im[..., 3]; l = im[..., :3].mean(2) * a
    h = sum(np.minimum(1, blur(a, q)) * a * q for q in (r // 3 + 1, r, r * 2)) / r + blur(l, 1) * lum * 6
    save(normal(h, k), dst)
def noise(w, h, cx, cy, oct=5):
    o = np.zeros((h, w), np.float32); amp = 1; tot = 0
    for i in range(oct):
        g = rng.random((cy * 2 ** i + 1, cx * 2 ** i + 1)); o += amp * np.asarray(Image.fromarray(np.float32(g), 'F').resize((w, h), Image.BICUBIC)); tot += amp; amp *= .55
    return o / tot
# Figuren und Waffen
nmap('zom', 'zom_n', 9, 5); nmap('guns', 'guns_n', 5, 3)
im = np.asarray(Image.open(A + 'human.png').convert('RGBA'), np.float32) / 255; al = im[..., 3]
e = np.clip(blur(al, 7) * 1.0, 0, 1); lit = np.roll(np.roll(e, 5, 0), 4, 1) - np.roll(np.roll(e, -5, 0), -4, 1); sh = np.clip(.62 + .42 * np.clip((e - .45) * 2, 0, 1) + lit * .55, .35, 1.12)
wide = np.clip(np.asarray(Image.fromarray(np.uint8(al * 255)).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(.8)), np.float32) / 255, 0, 1)
rgb = im[..., :3] * sh[..., None] * al[..., None] + np.array([.085, .05, .045]) * (1 - al[..., None]); hu = np.dstack([rgb * 255, wide * 255]); hu[:, 192:384] = im[:, 192:384] * 255; save(hu, 'human2'); nmap('human2', 'human2_n', 9, 5)
for n in ('p_barrel', 'p_fire', 'p_car', 'p_grave', 's_house0', 's_house1', 's_fence', 's_spikes', 's_turret', *('s_wall%d' % i for i in range(1, 6)), *('s_door%d' % i for i in range(1, 9))):
    if os.path.exists(A + n + '.png'): nmap(n, n + '_n', 6, 3.2, .5)
# Boden mit Perspektive
W, H = 1024, 1024; yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); d = 1 / (.16 + .84 * yy / H); u = (xx / W - .5) * d; v = d * 2.2
def samp(t, su, sv): h, w = t.shape; m = lambda i, k: np.abs((i + k // 3) % (2 * k) - k).clip(0, k - 1); return t[m(np.int32(v * sv), h), m(np.int32(u * su), w)]
def tile(c, o): t = noise(1024, 1024, c, c, o); return (t - t.min()) / (np.ptp(t))
n1, n2, n3 = tile(6, 6), tile(24, 5), tile(90, 3); a = samp(n1, 620, 500); b_ = samp(n2, 760, 620); c_ = samp(n3, 900, 760)
base = np.array([104, 78, 58.]); grass = np.array([86, 80, 50.]); wet = np.array([52, 42, 38.])
g = np.clip((a - .5) * 5, 0, 1)[..., None]; w = np.clip((.31 - a) * 9, 0, 1)[..., None]; col = base * (1 - g) + grass * g; col = col * (1 - w) + wet * w
col *= (.62 + .5 * b_ + .34 * c_)[..., None]; hgt = a * 6 + b_ * 7 + c_ * 3.2
peb = c_ > .79; col[peb] *= 1.35; crack = np.abs(b_ - .5) < .014; col[crack] *= .55; hgt[crack] -= 2
col = np.asarray(Image.fromarray(np.uint8(np.clip(col, 0, 255))).filter(ImageFilter.GaussianBlur(.7)), np.float32); save(col, 'ground'); hgt *= (1 - .8 * w[..., 0]); save(normal(blur(hgt, 1), 1.0), 'ground_n')
# Nebel, kachelbar in x
f = noise(1024, 256, 6, 3, 5); f = np.clip((f - .4) * 3.2, 0, 1); f2 = np.roll(f, 512, 1); m = np.abs(np.linspace(-1, 1, 1024))[None]; f = f * (1 - m ** 2) + f2 * m ** 2; f *= (np.sin(np.linspace(0, np.pi, 256)) ** 1.3)[:, None]; save(np.dstack([np.full((256, 1024, 3), 255.), f * 255]), 'fog')
# Lichtkegel
N = 256; y, x = np.mgrid[0:N, 0:N] / (N - 1) * 2 - 1; r = np.hypot(x, y); q = np.clip(1 - r, 0, 1); save(np.dstack([q ** 1.9 * 255] * 3 + [np.full((N, N), 255.)]), 'light')
# Effekt-Atlas: 0 Rauch 1 Feuer 2-3 Blutfleck 4 Brandfleck 5 Mündungsfeuer 6 Ring 7 Spritzer
C = []; ang = np.arctan2(y, x)
def cell(rgb, a): C.append(np.dstack([np.broadcast_to(np.array(c_, np.float32), (N, N)) if np.isscalar(c_) else c_ for c_ in rgb] + [np.clip(a, 0, 1) * 255]))
def nz(c, o=4): t = noise(N, N, c, c, o); return (t - t.min()) / np.ptp(t)
s = nz(4); cell((s * 90 + 165,) * 3, np.clip((.95 - r - (1 - s) * .55) * 2.1, 0, 1) * .9)
s = nz(5); t = np.clip((.92 - r - (1 - s) * .5) * 2.6, 0, 1); cell((255, np.clip(70 + t * 200, 0, 255), np.clip(t * t * 170, 0, 255)), t)
for i in (0, 1):
    s = nz(5); R = .42 + .3 * nz(9)[N // 2][np.int32((ang / np.pi + 1) * 127)] ; t = np.clip((R - r) * 9, 0, 1)
    for j in range(26):
        a0 = rng.random() * 6.28; rr = .45 + rng.random() * .48; q = .02 + rng.random() * .06; t = np.maximum(t, np.clip((q - np.hypot(x - np.cos(a0) * rr, y - np.sin(a0) * rr)) * 40, 0, 1))
    hi = np.clip(1 - np.hypot(x + .15, y + .2) * 2.4, 0, 1) * 40; cell((74 + s * 40 + hi, 10 + s * 8 + hi * .3, 8 + s * 6 + hi * .25), t * .92)
s = nz(8); cell((12, 8, 6), np.clip((.9 - r - s * .35) * 1.6, 0, 1) * .85)
ray = np.abs(np.cos(ang * 4 + .3)) ** 9 * .75 + np.abs(np.cos(ang * 2.5)) ** 22 * .5 + .22; t = np.clip((ray - r) * 2.6, 0, 1); cell((255, np.clip(150 + t * 120, 0, 255), np.clip(40 + t * t * 215, 0, 255)), t)
cell((255, 230, 200), np.exp(-((r - .82) / .07) ** 2))
s = nz(7); t = np.zeros((N, N))
for j in range(40):
    a0 = rng.normal(0, .5); rr = rng.random() ** .7 * .9; q = .02 + (1 - rr) * .1 * rng.random(); t = np.maximum(t, np.clip((q - np.hypot((x + .8 - np.cos(a0) * rr * 1.7) * .6, y - np.sin(a0) * rr)) * 30, 0, 1))
cell((110, 14, 10), t)
save(np.vstack([np.hstack(C[:4]), np.hstack(C[4:])]), 'fxa')
