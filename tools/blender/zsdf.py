"""Totenwacht – Zombie-Modellierung als Distanzfeld (SDF).

Der Körper wird wie beim digitalen Bildhauern aus Muskeln, Knochen und Gelenken
zusammengesetzt (weiche Vereinigung), Augenhöhlen, Mund und Wunden werden
herausgeschnitten. Daraus entstehen mit Marching Cubes hochaufgelöste Meshes,
die tools/blender/build_zombie.py in Blender weiterverarbeitet (Retopo per
Decimate, UVs, Texturen backen, Rig, Animationen, glTF-Export).

Koordinaten wie in Blender: Z oben, die Figur schaut nach -Y, Einheit Meter.
"""
import numpy as np
from scipy.ndimage import map_coordinates
from skimage.measure import marching_cubes


class Grid:
    def __init__(self, lo, hi, h):
        self.lo = np.array(lo, np.float32); self.h = h
        self.n = (np.ceil((np.array(hi) - self.lo) / h).astype(int) + 1)
        xs = [self.lo[i] + np.arange(self.n[i], dtype=np.float32) * h for i in range(3)]
        self.X, self.Y, self.Z = np.meshgrid(*xs, indexing='ij')

    def mesh(self, d):
        d = np.pad(d, 1, constant_values=1.0)  # geschlossene Flächen am Rand
        v, f, _, _ = marching_cubes(d, 0.0, spacing=(self.h,) * 3)
        return (v + self.lo - self.h).astype(np.float32), f.astype(np.int32)


# ---------- Primitive ----------
def _p(G, c):
    return G.X - c[0], G.Y - c[1], G.Z - c[2]


def ell(G, c, r, rot=None):
    x, y, z = _p(G, c)
    if rot is not None:
        R = np.asarray(rot, np.float32).T
        x, y, z = (R[0, 0] * x + R[0, 1] * y + R[0, 2] * z, R[1, 0] * x + R[1, 1] * y + R[1, 2] * z, R[2, 0] * x + R[2, 1] * y + R[2, 2] * z)
    k0 = np.sqrt((x / r[0]) ** 2 + (y / r[1]) ** 2 + (z / r[2]) ** 2)
    k1 = np.sqrt((x / r[0] ** 2) ** 2 + (y / r[1] ** 2) ** 2 + (z / r[2] ** 2) ** 2) + 1e-9
    return k0 * (k0 - 1) / k1


def cone(G, a, b, ra, rb=None):
    rb = ra if rb is None else rb
    a = np.asarray(a, np.float32); b = np.asarray(b, np.float32); ba = b - a
    px, py, pz = _p(G, a)
    h = np.clip((px * ba[0] + py * ba[1] + pz * ba[2]) / float(ba @ ba), 0, 1)
    return np.sqrt((px - ba[0] * h) ** 2 + (py - ba[1] * h) ** 2 + (pz - ba[2] * h) ** 2) - (ra + (rb - ra) * h)


def chain(G, pts, radii, k=.004):
    d = None
    for i in range(len(pts) - 1):
        s = cone(G, pts[i], pts[i + 1], radii[i], radii[i + 1])
        d = s if d is None else smin(d, s, k)
    return d


def plane(G, n, off):
    """Halbraum: negativ wo n·p < off."""
    return G.X * n[0] + G.Y * n[1] + G.Z * n[2] - off


def smin(a, b, k):
    if k <= 0: return np.minimum(a, b)
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def cut(d, s, k=.006):
    return smax(d, -s, k)


def U(*ds, k=.02):
    d = ds[0]
    for s in ds[1:]: d = smin(d, s, k)
    return d


class Noise:
    """Glatte 3D-Wertrauschen (trikubisch interpoliert), deterministisch."""
    def __init__(self, G, freq, seed, size=None):
        rng = np.random.default_rng(seed)
        ext = (G.n - 1) * G.h * freq + 4
        self.lat = rng.random(tuple(int(e) + 1 for e in ext)).astype(np.float32) * 2 - 1
        self.G = G; self.f = freq

    def __call__(self):
        G = self.G; f = self.f
        c = np.stack([(G.X - G.lo[0]) * f + 1, (G.Y - G.lo[1]) * f + 1, (G.Z - G.lo[2]) * f + 1])
        return map_coordinates(self.lat, c.reshape(3, -1), order=3, mode='wrap').reshape(G.X.shape)


def fbm(G, f, seed, octaves=3):
    s = 0; a = 1; tot = 0
    for o in range(octaves):
        s = s + Noise(G, f * 2 ** o, seed + o)() * a; tot += a; a *= .5
    return s / tot


# ---------- Skelett / Proportionen ----------
def joints():
    J = {'hips': (0, 0, 1.00), 'spine': (0, .005, 1.12), 'spine1': (0, .01, 1.26), 'spine2': (0, .01, 1.40),
         'neck': (0, .02, 1.50), 'head': (0, .015, 1.61), 'headtop': (0, .02, 1.82)}
    for s, sx in (('L', 1), ('R', -1)):
        J.update({f'clav{s}': (sx * .025, -.01, 1.47), f'shoulder{s}': (sx * .185, .015, 1.445), f'elbow{s}': (sx * .24, .035, 1.18),
                  f'wrist{s}': (sx * .272, 0, .955), f'hand{s}': (sx * .28, -.005, .87), f'fing{s}': (sx * .28, -.005, .78),
                  f'upleg{s}': (sx * .095, 0, .955), f'knee{s}': (sx * .105, -.01, .52), f'ankle{s}': (sx * .11, .03, .09),
                  f'toe{s}': (sx * .115, -.1, .025), f'toeend{s}': (sx * .115, -.16, .025)})
    return {k: np.array(v, np.float32) for k, v in J.items()}


J = joints()


def _rotz(a):
    c, s = np.cos(a), np.sin(a); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]], np.float32)


def _roty(a):
    c, s = np.cos(a), np.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]], np.float32)


def _rotx(a):
    c, s = np.cos(a), np.sin(a); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]], np.float32)


# ---------- Körperteile ----------
def torso(G):
    d = U(ell(G, (0, .0, 1.31), (.15, .1, .16)),              # Brustkorb
          ell(G, (0, .008, 1.425), (.168, .082, .058)),       # Schultergürtel
          ell(G, (0, .01, 1.13), (.125, .085, .12)),          # Bauch (eingefallen)
          ell(G, (0, .012, .985), (.16, .105, .095)),         # Becken
          cone(G, (0, .07, 1.42), (0, .075, 1.0), .028),      # Wirbelsäule
          k=.05)
    for sx in (1, -1):
        d = U(d, ell(G, (sx * .072, -.062, 1.37), (.07, .03, .052), _rotx(.2)),          # Brustmuskel
              ell(G, (sx * .085, .072, 1.36), (.065, .028, .085)),                     # Schulterblatt
              ell(G, (sx * .075, .055, .935), (.078, .058, .085)),                     # Gesäß
              cone(G, (sx * .025, -.05, 1.465), (sx * .165, -.005, 1.465), .017),       # Schlüsselbein
              ell(G, (sx * .188, .012, 1.425), (.046, .05, .07)),                      # Deltamuskel
              ell(G, (sx * .125, .04, 1.25), (.04, .06, .12)),                         # Latissimus
              k=.025)
        for i, z in enumerate((1.29, 1.235, 1.18)):                                  # Rippen unter der Haut
            d = smin(d, cone(G, (sx * .03, -.092 + i * .004, z + .02), (sx * .13, -.045, z - .03), .009), .012)
        d = cut(d, ell(G, (sx * .1, -.05, 1.1), (.04, .04, .06)), .03)                # eingefallene Flanke
    d = U(d, ell(G, (0, -.07, 1.06), (.07, .03, .05)), k=.03)                         # Unterbauch
    return d


def neck(G, shrink=0.0):
    d = cone(G, (0, .018, 1.44), (0, .012, 1.62), .056 - shrink, .047 - shrink)
    for sx in (1, -1):
        d = smin(d, cone(G, (sx * .03, -.045, 1.465), (sx * .035, .0, 1.6), .015 - shrink), .015)      # Kopfnicker
        d = smin(d, cone(G, (sx * .04, .045, 1.47), (sx * .02, .045, 1.62), .02 - shrink), .02)      # Nacken
    return d


def head(G):
    d = U(ell(G, (0, .025, 1.712), (.077, .097, .098)),       # Schädel
          ell(G, (0, -.03, 1.672), (.066, .062, .074)),       # Gesicht
          ell(G, (0, -.035, 1.605), (.052, .052, .033)),      # Unterkiefer
          ell(G, (0, -.073, 1.588), (.022, .017, .019)),      # Kinn
          ell(G, (0, -.073, 1.703), (.06, .02, .014)),        # Augenbrauenwulst
          k=.025)
    for sx in (1, -1):
        d = U(d, ell(G, (sx * .053, -.048, 1.664), (.021, .024, .013)),       # Wangenknochen
              cone(G, (sx * .056, .0, 1.625), (sx * .042, -.05, 1.59), .007),   # Kieferast
              ell(G, (sx * .079, .018, 1.668), (.011, .022, .029)),           # Ohr
              k=.016)
        d = cut(d, ell(G, (sx * .032, -.083, 1.682), (.019, .022, .015)), .008)   # Augenhöhle
        d = cut(d, ell(G, (sx * .05, -.07, 1.635), (.013, .025, .016)), .025)     # eingefallene Wange
        d = cut(d, ell(G, (sx * .085, .012, 1.668), (.004, .008, .012)), .003)   # Gehörgang
    d = U(d, cone(G, (0, -.083, 1.695), (0, -.1, 1.662), .008, .011), k=.01)      # Nasenrücken
    d = U(d, ell(G, (0, -.098, 1.661), (.016, .012, .01)), k=.008)                 # Nasenflügel (angefressen)
    d = U(d, ell(G, (0, -.089, 1.633), (.022, .008, .004)), k=.004)                 # Oberlippe (Unterlippe weggefault)  # Lippen (rechts weggefault)
    d = cut(d, ell(G, (0, -.108, 1.656), (.01, .012, .006)), .004)                 # Nasenloch
    d = cut(d, ell(G, (0, -.09, 1.618), (.022, .03, .011)), .005)                  # offener Mund
    d = cut(d, ell(G, (-.022, -.09, 1.612), (.014, .02, .016)), .006)              # weggefaulte Wange am Mund
    d = U(d, neck(G, .002), k=.02)
    d = smax(d, plane(G, (0, 0, -1), -1.56), .01)                                  # unten offen (sitzt im Hals)
    return d


def _arm_pts(s):
    return J[f'shoulder{s}'], J[f'elbow{s}'], J[f'wrist{s}']


def upper_arm(G, s):
    sh, el, wr = _arm_pts(s)
    return U(cone(G, sh, el, .044, .035), ell(G, sh + (el - sh) * .45 + np.array([0, -.012, 0]), (.034, .037, .07)),
             ell(G, sh + (el - sh) * .5 + np.array([0, .018, 0]), (.03, .03, .08)), k=.02)


def fore_arm(G, s):
    sh, el, wr = _arm_pts(s)
    return U(cone(G, el, wr, .036, .025), ell(G, el + (wr - el) * .28, (.034, .034, .065)),
             ell(G, el + np.array([0, .03, 0]), (.022, .02, .02)), k=.02)


def arm(G, s):
    return smin(upper_arm(G, s), fore_arm(G, s), .02)


def hand(G, s):
    sx = 1 if s == 'L' else -1; w = J[f'wrist{s}']
    d = U(cone(G, w + (0, 0, .03), w, .026, .024),
          ell(G, w + np.array([sx * .002, -.004, -.05]), (.015, .04, .05)),
          ell(G, w + np.array([-sx * .006, -.025, -.04]), (.013, .018, .028)), k=.012)     # Daumenballen
    curl = (.35, .55, .45)
    for i, (oy, L) in enumerate(((-.027, 1.0), (-.009, 1.08), (.009, 1.0), (.026, .82))):
        p = w + np.array([0, oy, -.095 + abs(oy) * .3]); dirv = np.array([0, oy * .6, -1.0]); dirv /= np.linalg.norm(dirv)
        pts = [p]; ang = 0
        for seg, ln in enumerate((.042, .027, .021)):
            ang += curl[seg] + i * .04
            dv = _roty(-sx * ang) @ dirv; pts.append(pts[-1] + dv * ln * L)
        d = smin(d, chain(G, pts, (.0098, .0085, .0076, .0064)), .006)
        d = smin(d, ell(G, p, (.011, .011, .01)), .006)                                     # Knöchel
    tb = w + np.array([-sx * .006, -.028, -.03]); tdir = np.array([-sx * .35, -.55, -.75]); tdir /= np.linalg.norm(tdir)
    pts = [tb, tb + tdir * .038]; t2 = _roty(-sx * .4) @ tdir; pts += [pts[-1] + t2 * .03, pts[-1] + t2 * .056]
    d = smin(d, chain(G, pts, (.012, .011, .0095, .0078)), .008)
    return d


def thigh(G, s):
    hp, kn = J[f'upleg{s}'], J[f'knee{s}']
    return U(cone(G, hp, kn, .078, .05), ell(G, hp + (kn - hp) * .4 + np.array([0, -.02, 0]), (.058, .06, .15)),
             ell(G, hp + (kn - hp) * .45 + np.array([0, .03, 0]), (.05, .045, .14)), ell(G, kn + (0, -.012, 0), (.045, .042, .045)), k=.03)


def shin(G, s):
    kn, an = J[f'knee{s}'], J[f'ankle{s}']
    return U(cone(G, kn, an, .046, .03), ell(G, kn + np.array([0, .028, -.13]), (.042, .042, .1)),
             ell(G, an, (.03, .03, .028)), k=.025)


def foot(G, s):
    an, to = J[f'ankle{s}'], J[f'toe{s}']
    d = U(ell(G, an + np.array([0, .025, -.055]), (.034, .045, .04)), cone(G, an + (0, 0, -.05), to + (0, 0, .005), .036, .034),
          ell(G, to + np.array([0, -.02, .008]), (.044, .052, .03)), k=.025)
    return smax(d, plane(G, (0, 0, -1), 0.0), .004)


def leg(G, s):
    return U(thigh(G, s), shin(G, s), foot(G, s), k=.03)


# ---------- Wunde: aufgerissene Flanke mit Rippen ----------
WOUND_C = np.array([.07, -.07, 1.2], np.float32); WOUND_R = (.045, .045, .06)


def wound_cavity(G):
    return ell(G, WOUND_C, WOUND_R)


def ribs(G):
    d = None
    for i, z in enumerate((1.245, 1.2, 1.155)):
        pts = [np.array([.02, -.095 + i * .003, z + .015]), np.array([.07, -.088, z]), np.array([.112, -.055, z - .022])]
        s = chain(G, pts, (.0048, .0052, .0048))
        d = s if d is None else np.minimum(d, s)
    return d


def gore(G):
    d = ell(G, WOUND_C + np.array([0, .03, 0]), (.05, .04, .065))
    return d + fbm(G, 60, 7, 2) * .004


# ---------- Kleidung ----------
def shirt(G, body_t, armL_u, armR, nz):
    sh, el, _ = _arm_pts('L')
    # linker Ärmel abgerissen (kurz), rechter Ärmel bis über den Ellbogen
    left = smax(armL_u, plane(G, -(el - sh) / np.linalg.norm(el - sh), -float((sh + (el - sh) * .35) @ (-(el - sh) / np.linalg.norm(el - sh)))), .01)
    shR, elR, wrR = _arm_pts('R'); ax = (wrR - shR) / np.linalg.norm(wrR - shR)
    right = smax(armR, plane(G, ax, float((elR + (wrR - elR) * .25) @ ax)), .01)
    d = U(body_t, left, right, k=.03) - .011 + nz * .005
    d = smax(d, plane(G, (0, 0, 1), 1.515), .02)                             # Kragen
    hem = .955 + fbm(G, 25, 11, 2) * .03
    d = smax(d, hem - G.Z, .01)                                               # ausgefranster Saum
    holes = fbm(G, 18, 21, 3)
    d = cut(d, (.43 - holes) * .25, .004)                                     # Risse
    d = cut(d, ell(G, WOUND_C + (0, -.02, 0), (.075, .08, .09)) + fbm(G, 40, 31, 2) * .015, .004)   # aufgerissen an der Wunde
    return d


def pants(G, pelvis, legL, legR, nz):
    d = U(pelvis, legL, legR, k=.03) - .012 + nz * .005
    d = smax(d, plane(G, (0, 0, 1), 1.05), .01)
    tear = .3 + fbm(G, 20, 41, 2) * .05
    d = smax(d, np.where(G.X > 0, tear - G.Z, .19 - G.Z), .008)              # linkes Bein bis Mitte Schienbein zerrissen
    holes = fbm(G, 14, 51, 3)
    d = cut(d, (.47 - holes) * .25, .004)
    return d


def boots(G, footL, footR, shL, shR):
    d = U(footL, footR, smax(shL, plane(G, (0, 0, 1), .22), .01), smax(shR, plane(G, (0, 0, 1), .22), .01), k=.02) - .012
    d = smax(d, plane(G, (0, 0, 1), .225), .006)
    return smax(d, plane(G, (0, 0, -1), 0.0), .002)


def belt(G, pelvis):
    d = pelvis - .018
    return smax(smax(d, plane(G, (0, 0, 1), 1.04), .003), plane(G, (0, 0, -1), -1.0), .003)


def hair(G, headd):
    shell = smax(headd - .0035, -(headd - .0005), .001)               # dünne Schicht auf dem Schädel
    patch = fbm(G, 30, 61, 3)
    shell = smax(shell, (.05 - patch) * .2, .002)                       # nur noch Büschel
    region = smax(1.675 - G.Z, -.045 - G.Y, .01)                        # oben und hinten
    return smax(shell, region, .004)


def teeth(G):
    d = None
    for i in range(-4, 5):
        a = i * .15; x = np.sin(a) * .024; y = -.092 + (1 - np.cos(a)) * .03
        if i in (-2, 3): continue                                                     # fehlende Zähne
        for z, sgn in ((1.625, -1), (1.611, 1)):
            if sgn > 0 and i in (0, -3): continue
            t = ell(G, (x, y + .004, z), (.0033, .0028, .0052))
            d = t if d is None else np.minimum(d, t)
    return d


def eyes(G):
    return np.minimum(ell(G, (.032, -.069, 1.683), (.0118, .0118, .0118)), ell(G, (-.032, -.069, 1.683), (.0118, .0118, .0118)))


# ---------- Zusammenbau ----------
def build_all(h_body=.005, h_fine=.0022):
    out = {}
    G = Grid((-.36, -.2, -.01), (.36, .2, 1.62), h_body)
    nz = fbm(G, 22, 3, 3)
    t = torso(G); n = neck(G); aL_u, aR_u = upper_arm(G, 'L'), upper_arm(G, 'R')
    aL, aR = smin(aL_u, fore_arm(G, 'L'), .02), smin(aR_u, fore_arm(G, 'R'), .02)
    lL, lR = leg(G, 'L'), leg(G, 'R')
    body_t = U(t, n, k=.03)
    skin = U(body_t, smin(aL, t, .03), smin(aR, t, .03), smin(lL, t, .04), smin(lR, t, .04), k=.02)
    skin = smax(skin, plane(G, (0, 0, 1), 1.6), .01)
    skin = cut(skin, wound_cavity(G), .01)
    # Hautrelief: Falten, Dellen
    skin = skin + fbm(G, 45, 5, 3) * .0018
    out['skin'] = G.mesh(skin)
    out['gore'] = G.mesh(gore(G))
    pelvis = smax(t, plane(G, (0, 0, 1), 1.08), .02)
    out['shirt'] = G.mesh(shirt(G, body_t, aL_u, aR, nz))
    out['pants'] = G.mesh(pants(G, pelvis, lL, lR, nz))
    out['belt'] = G.mesh(belt(G, pelvis))
    out['boots'] = G.mesh(boots(G, foot(G, 'L'), foot(G, 'R'), shin(G, 'L'), shin(G, 'R')))
    del G, nz
    # Feines Gitter: Kopf
    G = Grid((-.1, -.115, 1.55), (.1, .135, 1.83), h_fine)
    hd = head(G) + fbm(G, 70, 9, 2) * .0012
    out['head'] = G.mesh(hd)
    out['hair'] = G.mesh(hair(G, hd))
    out['teeth'] = G.mesh(teeth(G))
    out['eyes'] = G.mesh(eyes(G))
    # Rippen in der Wunde
    G = Grid((.0, -.12, 1.1), (.14, -.02, 1.28), .002)
    out['ribs'] = G.mesh(ribs(G))
    # Hände
    for s, sx in (('L', 1), ('R', -1)):
        w = J[f'wrist{s}']
        G = Grid((w[0] - .07, -.08, w[2] - .2), (w[0] + .07, .06, w[2] + .045), .0018)
        hd = hand(G, s) + fbm(G, 80, 13, 2) * .0006
        out[f'hand{s}'] = G.mesh(hd)
    return out


if __name__ == '__main__':
    import sys, time
    t0 = time.time(); parts = build_all()
    np.savez_compressed(sys.argv[1], **{f'{k}_v': v[0] for k, v in parts.items()}, **{f'{k}_f': v[1] for k, v in parts.items()})
    for k, (v, f) in parts.items(): print(f'{k:8s} {len(v):7d} v {len(f):7d} f')
    print('Zeit', round(time.time() - t0, 1), 's')
