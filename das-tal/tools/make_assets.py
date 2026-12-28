"""Erzeugt alle Klaenge und Texturen des Spiels. Aufruf: python3 tools/make_assets.py"""
import numpy as np, os, wave
from scipy.signal import butter, sosfilt
from scipy.ndimage import gaussian_filter
from PIL import Image, ImageDraw
R = 22050; rng = np.random.default_rng(7)
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
def bp(x, lo, hi, o=2):
    return sosfilt(butter(o, [lo, hi], "band", fs=R, output="sos"), x)
def lp(x, f, o=2):
    return sosfilt(butter(o, f, "low", fs=R, output="sos"), x)
def loop(x, fade):
    n = int(fade * R); a, b = x[:n].copy(), x[-n:].copy(); t = np.linspace(0, np.pi / 2, n)
    y = x[:-n].copy(); y[:n] = a * np.sin(t) + b * np.cos(t); return y
def save(name, x, peak=.8):
    x = x / (np.abs(x).max() + 1e-9) * peak
    with wave.open(f"{A}/audio/{name}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
def slow(n, f):
    k = max(4, int(n / R * f)); return np.interp(np.linspace(0, k, n), np.arange(k + 1), rng.random(k + 1))
n = 14 * R
w = rng.normal(size=n)
save("wind", loop(bp(w, 90, 420) * (.35 + slow(n, .5)) + .25 * bp(w, 500, 1400) * slow(n, .7) ** 2, 2), .6)
n = 9 * R; w = rng.normal(size=n)
bub = np.zeros(n)
for _ in range(420):
    i = rng.integers(0, n - 2500); f = rng.uniform(350, 1100); t = np.arange(2200) / R
    bub[i:i + 2200] += np.sin(2 * np.pi * (f + 900 * t) * t) * np.exp(-t * 45) * rng.uniform(.1, .6)
save("fluss", loop(bp(w, 300, 1800) * .5 + bub * .6, 1), .5)
n = 8 * R; x = lp(rng.normal(size=n), 260) * 1.6 * (.6 + .5 * slow(n, 3))
for _ in range(150):
    i = rng.integers(0, n - 900); m = rng.integers(60, 800)
    x[i:i + m] += rng.normal(size=m) * np.exp(-np.arange(m) / (m * .16)) * rng.uniform(.2, 1.6)
save("feuer", loop(lp(x, 6000), .7), .7)
n = 10 * R; x = np.zeros(n)
for f, p, a in [(4100, .62, .5), (3650, .81, .35), (4700, 1.13, .25)]:
    t0 = rng.random() * p
    while t0 < 9.7:
        for k in range(4):
            i = int((t0 + k * .035) * R); t = np.arange(int(.024 * R)) / R
            if i + len(t) < n: x[i:i + len(t)] += a * np.sin(2 * np.pi * f * t) * np.sin(np.pi * t / t[-1])
        t0 += p * rng.uniform(.95, 1.08)
save("grillen", loop(x, .4), .35)
n = 16 * R; x = np.zeros(n)
for _ in range(16):
    i = rng.integers(0, n - R); f = rng.uniform(1900, 3400); up = rng.uniform(-900, 900); a = rng.uniform(.2, .8)
    for k in range(rng.integers(2, 6)):
        t = np.arange(int(rng.uniform(.06, .13) * R)) / R; j = i + int(k * .16 * R)
        if j + len(t) < n: x[j:j + len(t)] += a * np.sin(2 * np.pi * (f * t + up * t * t * 4)) * np.sin(np.pi * t / t[-1]) ** 2
save("voegel", loop(x, .5), .4)
for k in range(4):
    t = np.arange(int(.22 * R)) / R
    save(f"schritt{k}", bp(rng.normal(size=len(t)), 180 + k * 40, 2400) * np.exp(-t * 26) * np.minimum(1, t * 160) + .7 * np.sin(2 * np.pi * 70 * t) * np.exp(-t * 40), .5)
t = np.arange(int(.35 * R)) / R
save("nehmen", bp(rng.normal(size=len(t)), 700, 4200) * np.exp(-((t - .09) / .05) ** 2), .5)
save("stein", (sum(np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, d in [(2300, 60), (3710, 80), (5200, 110)]) + bp(rng.normal(size=len(t)), 1500, 6000) * np.exp(-t * 90) * 2), .7)
save("reiben", bp(rng.normal(size=len(t)), 900, 3200) * np.sin(np.pi * t / t[-1]) ** 2, .4)
t = np.arange(int(.9 * R)) / R
save("trinken", sum(np.where((t > o) & (t < o + .14), np.sin(2 * np.pi * (300 + 1500 * (t - o)) * (t - o)) * np.sin(np.pi * np.clip((t - o) / .14, 0, 1)), 0) for o in (.05, .3, .56)) + .2 * bp(rng.normal(size=len(t)), 500, 2500) * np.exp(-t * 3), .5)
t = np.arange(int(1.8 * R)) / R; f = 62 + 16 * np.sin(np.pi * t / 1.8)
ph = 2 * np.pi * np.cumsum(f) / R
save("knurren", lp((np.sign(np.sin(ph)) * .5 + rng.normal(size=len(t)) * .6) * (.6 + .4 * np.sin(2 * np.pi * 23 * t)), 520) * np.sin(np.pi * t / 1.8) ** .7, .7)
# Musik: ruhige Flaeche und sparsame, gezupfte Toene (a-Moll-Pentatonik)
n = 64 * R; t = np.arange(n) / R; x = np.zeros(n)
for b, ch in enumerate([(110, 164.8, 220, 261.6), (87.3, 130.8, 220, 261.6), (98, 146.8, 196, 293.7), (82.4, 164.8, 196, 246.9)] * 2):
    e = np.exp(-(((t - b * 8 - 4.5) / 4.2) ** 4))
    for j, f in enumerate(ch):
        for dt in (-.35, .3): x += e * np.sin(2 * np.pi * (f + dt) * t + j) * [.3, .2, .13, .1][j] * (1 + .2 * np.sin(2 * np.pi * .13 * t + j))
x += .05 * lp(rng.normal(size=n), 500)
def pluck(f, d=3.5):
    m = int(R / f); buf = lp(rng.uniform(-1, 1, m), 3200); y = np.zeros(int(d * R)); y[:m] = buf
    for i in range(m, len(y)): y[i] = .4985 * (y[i - m] + y[i - m - 1 if i > m else 0])
    return y * np.minimum(1, np.arange(len(y)) / 60)
sc = [220, 261.6, 293.7, 329.6, 392, 440]; p = 2; q = 2.
while q < 58:
    p = int(np.clip(p + rng.choice([-2, -1, 1, 2]), 0, 5)); y = pluck(sc[p]); i = int(q * R); x[i:i + len(y)] += y[:n - i] * .32
    q += rng.choice([1, 1, 2, 3, 4])
wet = x.copy()
for d, g_ in [(.31, .35), (.47, .28), (.73, .2)]:
    k = int(d * R); wet[k:] += g_ * lp(x, 1800)[:-k]
save("musik", loop(wet, 3), .6)

# Textur: Blattbueschel mit Alpha
def leaves(name, cnt, ln, wd, seed):
    r = np.random.default_rng(seed); S = 512; im = Image.new("L", (S, S), 0); sh = Image.new("L", (S, S), 150); d, ds = ImageDraw.Draw(im), ImageDraw.Draw(sh)
    for _ in range(cnt):
        a = r.uniform(0, 2 * np.pi); q = np.sqrt(r.random()) * S * .39; x, y = S / 2 + np.cos(a) * q, S / 2 + np.sin(a) * q; o = a + r.normal(0, .9); l, w = ln * r.uniform(.7, 1.2), wd * r.uniform(.8, 1.2)
        u = np.array([np.cos(o), np.sin(o)]); v = np.array([-u[1], u[0]])
        pts = [tuple(np.array([x, y]) + u * l * s + v * w * k) for s, k in [(-.5, 0), (-.2, .5), (.15, .45), (.5, 0), (.15, -.45), (-.2, -.5)]]
        d.polygon(pts, fill=255); ds.polygon(pts, fill=int(r.uniform(135, 255)))
    c = np.asarray(sh.convert("L"), float); m = np.asarray(im)
    out = np.dstack([c, c, c, m]).astype("uint8"); Image.fromarray(out, "RGBA").resize((256, 256), Image.LANCZOS).save(f"{A}/textures/{name}.png")
leaves("laub", 230, 46, 20, 1); leaves("akazie", 520, 26, 11, 2)
# kachelbares Rauschen: vier Kanaele unterschiedlicher Feinheit
def tile(s, seed):
    x = gaussian_filter(np.random.default_rng(seed).normal(size=(256, 256)), s, mode="wrap"); x = (x - x.mean()) / x.std(); return np.clip(x * .2 + .5, 0, 1)
ch = [tile(22, 1) * .6 + tile(9, 2) * .28 + tile(4, 3) * .12, tile(7, 4) * .6 + tile(3, 5) * .4, tile(2.2, 6) * .6 + tile(1, 7) * .4, tile(13, 8)]
Image.fromarray((np.dstack(ch) * 255).astype("uint8"), "RGBA").save(f"{A}/textures/rauschen.png")
g = np.hypot(*np.mgrid[-1:1:64j, -1:1:64j]); a = np.clip(1 - g, 0, 1) ** 1.6
Image.fromarray(np.dstack([np.full((64, 64), 255)] * 3 + [a * 255]).astype("uint8"), "RGBA").save(f"{A}/textures/weich.png")
