# Malt die Oberflaechen der Natur: Rinde, Stein, Akazienzweig, Buschzweig.
# Aufruf: blender -b --factory-startup --python-exit-code 1 --python tools/natur_bauen.py -- <Zielordner>
import sys
import numpy as np
import bpy

OUT = sys.argv[sys.argv.index('--') + 1]
rng = np.random.default_rng(7)


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def norm(a):
    lo, hi = np.percentile(a, [0.5, 99.5])
    return np.clip((a - lo) / (hi - lo), 0, 1)


def noise(n, lx, ly, power=1.8):
    """Kachelbares Rauschen; lx, ly: groesste Struktur als Anteil der Kachel"""
    f = np.fft.fft2(rng.standard_normal((n, n)))
    fy = np.fft.fftfreq(n, 1 / n)[:, None] * ly
    fx = np.fft.fftfreq(n, 1 / n)[None, :] * lx
    r = np.sqrt(fx * fx + fy * fy)
    return norm(np.real(np.fft.ifft2(f / (1 + r ** power))))


def cells(n, cnt, sx, sy, warp):
    """Kachelbare Zellen: Abstand zur Grenze und Zellwert. sx, sy strecken die Zellen"""
    P = rng.random((cnt, 2))
    val = rng.random(cnt)
    y, x = np.mgrid[0:n, 0:n] / n
    x = x + (noise(n, .25, .25) - .5) * warp
    y = y + (noise(n, .25, .25) - .5) * warp
    d1 = np.full((n, n), 9.); d2 = d1.copy(); v = np.zeros((n, n))
    for (px, py), c in zip(P, val):
        dx = x - px; dx -= np.round(dx)
        dy = y - py; dy -= np.round(dy)
        d = np.hypot(dx * sx, dy * sy)
        near = d < d1
        d2 = np.where(near, d1, np.minimum(d2, d))
        v = np.where(near, c, v)
        d1 = np.where(near, d, d1)
    return d2 - d1, v


def save(name, rgba):
    h, w = rgba.shape[:2]
    im = bpy.data.images.new(name, w, h, alpha=True)
    im.colorspace_settings.name = 'Non-Color'
    im.alpha_mode = 'CHANNEL_PACKED'
    im.pixels.foreach_set(rgba[::-1].astype(np.float32).ravel())
    im.filepath_raw = OUT + '/' + name + '.png'
    im.file_format = 'PNG'
    im.save()


def stack(r, g, b, a=None):
    return np.dstack([r, g, b, np.ones_like(r) if a is None else a])


N = 512
# Rinde: laengliche Platten mit tiefen Furchen. r Hoehe, g Farbton, b Flechten
edge, val = cells(N, 70, 5.5, 1.0, .035)
edge2, _ = cells(N, 220, 4.0, 1.0, .03)
plate = ss(.0, .20, edge)
fine = noise(N, .03, .22)
h = plate * (.62 + .22 * val) + .10 * ss(0, .05, edge2) + .20 * (fine - .5) + .10 * (noise(N, .05, .05) - .5)
save('rinde', stack(norm(h), .5 * val + .5 * noise(N, .2, .4), ss(.62, .80, noise(N, .22, .22)) * plate))

# Stein: Koerner, Kluefte, Flecken. r Hoehe, g Farbton, b Flechten
e1, v1 = cells(N, 9, 1, 1.5, .22)
e2, _ = cells(N, 60, 1, 1.3, .12)
grain = noise(N, .012, .012, 1.2)
big = noise(N, .45, .45, 2.0)
h = .45 * big + .20 * v1 + .30 * noise(N, .09, .09) + .16 * grain - .42 * (1 - ss(0, .022, e1)) - .10 * (1 - ss(0, .02, e2))
li = noise(N, .3, .3) + .35 * (noise(N, .05, .05) - .5)
save('stein', stack(norm(h), .55 * noise(N, .3, .16) + .45 * grain, ss(.70, .80, li)))


# Zweige: r Helligkeit, b Blatt (1) oder Holz (0), a Umriss
class Card:
    def __init__(self, n):
        self.n = n
        self.y, self.x = np.mgrid[0:n, 0:n] / n
        self.l = np.zeros((n, n)); self.b = np.ones((n, n)); self.a = np.zeros((n, n))

    def box(self, x0, y0, x1, y1):
        c = lambda v: int(np.clip(v * self.n, 0, self.n))
        return np.s_[c(y0):c(y1) + 1, c(x0):c(x1) + 1]

    def put(self, s, m, l, b):
        self.l[s] = np.where(m, l, self.l[s]); self.b[s] = np.where(m, b, self.b[s]); self.a[s] = np.where(m, 1, self.a[s])

    def leaf(self, px, py, ang, ln, wd, shade, vein):
        s = self.box(px - ln, py - ln, px + ln, py + ln)
        dx, dy = self.x[s] - px, self.y[s] - py
        u = (dx * np.cos(ang) + dy * np.sin(ang)) / ln
        v = (-dx * np.sin(ang) + dy * np.cos(ang)) / wd
        prof = np.sqrt(np.clip(u, 0, 1)) * np.sqrt(np.clip(1 - u, 0, 1)) * 2 * (1.12 - .35 * u)
        m = (u > 0) & (u < 1) & (np.abs(v) < prof)
        l = shade * (1 + .16 * np.sign(v)) * (1 - .25 * (1 - ss(0, .3, prof - np.abs(v))))
        if vein:
            l = l * (1 + .35 * (1 - ss(.03, .11, np.abs(v)))) * (1 + .09 * np.sin((u * 9 + np.abs(v) * 1.6) * 6.28))
        self.put(s, m, np.clip(l, 0, 1), 1.)

    def line(self, p, q, w0, w1, shade):
        s = self.box(min(p[0], q[0]) - w0, min(p[1], q[1]) - w0, max(p[0], q[0]) + w0, max(p[1], q[1]) + w0)
        d = np.subtract(q, p); L = np.hypot(*d) + 1e-9
        dx, dy = self.x[s] - p[0], self.y[s] - p[1]
        t = np.clip((dx * d[0] + dy * d[1]) / L ** 2, 0, 1)
        r = np.hypot(dx - t * d[0], dy - t * d[1])
        self.put(s, r < w0 + (w1 - w0) * t, shade, 0.)

    def save(self, name, out):
        k = self.n // out
        f = lambda z: z.reshape(out, k, out, k).mean((1, 3))
        a = f(self.a); w = np.maximum(a, 1e-6)
        l = np.where(a > 0, f(self.l * self.a) / w, .6); b = np.where(a > 0, f(self.b * self.a) / w, 1)
        save(name, stack(l, l, b, a))


def curve(p, ang, ln, bend, n):
    pts = [np.array(p, float)]; angs = [ang]
    for i in range(n):
        ang += bend / n
        pts.append(pts[-1] + np.array([np.cos(ang), np.sin(ang)]) * ln / n); angs.append(ang)
    return pts, angs


# Akazie: Fiederblaetter aus vielen winzigen Blaettchen an duennen Zweigen
c = Card(2048)
for i in range(15):
    a = 2 * np.pi * i / 15 + rng.normal() * .15
    pts, angs = curve((.5, .5), a, rng.uniform(.33, .46), rng.normal() * .5, 9)
    for k in range(9):
        c.line(pts[k], pts[k + 1], .0042 * (1 - k / 11), .0042 * (1 - (k + 1) / 11), .5)
    for k in range(2, 10):
        for sd in (-1, 1):
            f, fa = curve(pts[k], angs[k] + sd * rng.uniform(.7, 1.2), rng.uniform(.065, .11), -sd * .4, 11)
            sh = rng.uniform(.38, .95)
            c.line(f[0], f[-1], .0013, .0008, .55)
            for q in range(1, 12):
                for s2 in (-1, 1):
                    c.leaf(*f[q], fa[q] + s2 * 1.05, .0185 * (1 - .035 * q), .0043, np.clip(sh + rng.normal() * .07, .2, 1), False)
r = np.hypot(c.x - .5, c.y - .5); c.a[r > .495] = 0
c.save('zweig_akazie', 512)

# Busch: ledrige Blaetter mit Adern
c = Card(2048)
for i in range(13):
    a = 2 * np.pi * i / 13 + rng.normal() * .2
    pts, angs = curve((.5, .5), a, rng.uniform(.28, .41), rng.normal() * .7, 8)
    for k in range(8):
        c.line(pts[k], pts[k + 1], .0062 * (1 - k / 10), .0062 * (1 - (k + 1) / 10), .5)
    for k in range(2, 9):
        for sd in ((-1, 1) if k < 8 else (0,)):
            c.leaf(*pts[k], angs[k] + sd * rng.uniform(.55, 1.15), rng.uniform(.060, .090), rng.uniform(.014, .020), rng.uniform(.40, .98), True)
c.save('zweig_busch', 512)
print('FERTIG')
