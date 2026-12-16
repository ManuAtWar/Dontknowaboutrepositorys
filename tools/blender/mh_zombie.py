"""Totenwacht – realistischer Zombie aus dem MakeHuman-Grundmodell (CC0), gebaut in Blender.

Aufruf:
    python tools/blender/mh_zombie.py -- <mpfb-data-ordner> <makehuman targets.npz> <ausgabe.glb> [texturgröße]

Quellen (alle CC0):
  * Grundmodell hm08 + Mixamo-Skelett + Gewichtung: github.com/makehumancommunity/mpfb2 (src/mpfb/data)
  * Körperformen (Targets): PyPI-Paket "makehuman" (data/targets.npz)

Schritte:
  1. Körperformen: alter, abgemagerter Mann, eingefallene Wangen, Augenringe, Fletsch-Mund
  2. Zombie-Skulptur direkt am Mesh: Rippen, aufgerissene Flanke mit Rippenknochen, Bisswunde, Hautdellen
  3. Kleidung aus den Körperflächen (Hemd, Hose, Stiefel, Haarbüschel), zerrissen; verdeckte Haut wird entfernt
  4. Prozedurale Materialien -> gebackene Texturen (Farbe + Umgebungsverdeckung, Normal-Map, Rauheit)
  5. Mixamo-Skelett (52 Knochen) mit MakeHuman-Gewichtung, 7 Animationen
  6. Export GLB
"""
import bpy, bmesh, json, math, os, sys, time
import numpy as np
from mathutils import Vector, Quaternion

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bmat import NT

argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
DATA, TNPZ, OUT = argv[0], argv[1], argv[2]
TEX = int(argv[3]) if len(argv) > 3 else 2048
T0 = time.time()
log = lambda *a: print(f'[{time.time() - T0:6.1f}s]', *a, flush=True)
rng = np.random.default_rng(13)

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene

# ============================================================ 1. Grundmodell + Körperformen
V, VT, FACES = [], [], {}
g = None
for ln in open(os.path.join(DATA, '3dobjs', 'base.obj')):
    if ln.startswith('v '): V.append([float(x) for x in ln.split()[1:4]])
    elif ln.startswith('vt '): VT.append([float(x) for x in ln.split()[1:3]])
    elif ln.startswith('g '): g = ln.split()[1]
    elif ln.startswith('f '):
        FACES.setdefault(g, []).append([(int(a.split('/')[0]) - 1, int(a.split('/')[1]) - 1) for a in ln.split()[1:]])
V = np.array(V, np.float64); VT = np.array(VT, np.float64)

TG = np.load(TNPZ)
missing = []


def tgt(name, w):
    k = f'targets/{name}'
    if k + '.index' not in TG: missing.append(name); return
    V[TG[k + '.index'].astype(np.int64)] += TG[k + '.vector'].astype(np.float64) * 1e-3 * w


for age, wa in (('young', .4), ('old', .6)):
    for mus, wm in (('minmuscle', .55), ('averagemuscle', .45)):
        for wt, ww in (('minweight', .8), ('averageweight', .2)):
            tgt(f'macrodetails/universal-male-{age}-{mus}-{wt}', wa * wm * ww)
    tgt(f'macrodetails/caucasian-male-{age}', wa)
tgt('macrodetails/height/male-old-minmuscle-minweight-maxheight', .25)
for s in 'lr':
    tgt(f'cheek/{s}-cheek-volume-decr', 1.0); tgt(f'cheek/{s}-cheek-bones-incr', .8); tgt(f'cheek/{s}-cheek-inner-decr', .7)
    tgt(f'eyes/{s}-eye-bag-incr', 1.0); tgt(f'eyes/{s}-eye-push1-in', .6); tgt(f'eyes/{s}-eye-push2-in', .6)
for n, w in (('stomach/stomach-pregnant-decr', 1.0), ('torso/torso-muscle-pectoral-decr', .7), ('neck/neck-scale-horiz-decr', .5),
             ('measure/measure-upperarm-circ-decr', .5), ('measure/measure-thigh-circ-decr', .35), ('measure/measure-calf-circ-decr', .4),
             ('measure/measure-waist-circ-decr', .6), ('expression/units/caucasian/mouth-open', .55),
             ('expression/units/caucasian/mouth-upward-retraction', .6), ('expression/units/caucasian/eyebrows-left-down', .7),
             ('expression/units/caucasian/eyebrows-right-down', .7), ('expression/units/caucasian/nose-left-dilatation', .5),
             ('expression/units/caucasian/nose-right-dilatation', .5), ('expression/units/caucasian/neck-platysma', .6)):
    tgt(n, w)
if missing: log('fehlende Targets:', missing)

# MakeHuman (Y oben, Dezimeter) -> Blender (Z oben, Meter, Blick nach -Y)
B = np.stack([V[:, 0], -V[:, 2], V[:, 1]], 1) * .1
B[:, 2] -= B[np.array(sorted({i for f in FACES['body'] for i, _ in f})), 2].min()   # Füße auf den Boden
GROUPVERTS = {k: np.array(sorted({i for f in fs for i, _ in f})) for k, fs in FACES.items()}
gmean = lambda k: B[GROUPVERTS[k]].mean(0)

# ============================================================ Skelett-Positionen
RIG = json.load(open(os.path.join(DATA, 'rigs', 'standard', 'rig.mixamo.json')))['bones']
WTS = json.load(open(os.path.join(DATA, 'rigs', 'standard', 'weights.mixamo.json')))['weights']


def jpos(spec):
    if spec['strategy'] == 'CUBE': return gmean(spec['cube_name'])
    return B[np.array(spec['vertex_indices'])].mean(0)


BONES = {}
for n, b in RIG.items():
    nm = n.split(':')[-1]
    BONES[nm] = dict(head=jpos(b['head']), tail=jpos(b['tail']), parent=b['parent'].split(':')[-1] if b['parent'] else None)
J = {k: v['head'] for k, v in BONES.items()}

# Gewichte pro Vertex (Original-Index)
NV = len(B)
WB = {}
for n, lst in WTS.items():
    arr = np.zeros(NV); idx = np.array([i for i, _ in lst]); arr[idx] = [w for _, w in lst]; WB[n.split(':')[-1]] = arr
_tot = sum(WB.values()) + 1e-9
WB = {k: v / _tot for k, v in WB.items()}                          # je Vertex auf 1 normieren
wsum = lambda *names: sum(WB[n] for n in names)

BODY = FACES['body']; NB = 13380                      # Körper-Vertices 0..13379
BV = B[:NB].copy()


# ============================================================ Hilfen
def vnormals(verts, faces):
    n = np.zeros_like(verts)
    for f in faces:
        a, b, c, d = (verts[i] for i, _ in f)
        fn = np.cross(c - a, d - b); n[[i for i, _ in f]] += fn
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)


def vnoise(p, freq, seed):
    """Glattes 3D-Wertrauschen an beliebigen Punkten (-1..1)."""
    q = p * freq; i0 = np.floor(q).astype(np.int64); f = q - i0; f = f * f * (3 - 2 * f)
    def h(ix, iy, iz):
        x = (ix * 73856093) ^ (iy * 19349663) ^ (iz * 83492791) ^ (seed * 2654435761)
        x = (x ^ (x >> 13)) * 1274126177; x = x ^ (x >> 16)
        return (x & 0xffff) / 32767.5 - 1
    r = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                r = r + w * h(i0[:, 0] + dx, i0[:, 1] + dy, i0[:, 2] + dz)
    return r


def fbm(p, freq, seed, oct=3):
    s, a, t = 0, 1, 0
    for o in range(oct): s = s + vnoise(p, freq * 2 ** o, seed + o) * a; t += a; a *= .5
    return s / t


def seg_t(p, a, b):
    ab = b - a; return np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)


N0 = vnormals(BV, BODY)

# ============================================================ 2. Zombie-Skulptur
spine1, spine2 = J['Spine1'], J['Spine2']
torsoW = wsum('Spine', 'Spine1', 'Spine2')[:NB]
mask_wound = np.zeros(NB); mask_bite = np.zeros(NB); mask_rib = np.zeros(NB)
disp = np.zeros(NB)
# Rippen unter der Haut (Brustkorb vorne/seitlich)
z0, z1 = J['Spine1'][2] - .02, J['Spine2'][2] + .1
inrib = (BV[:, 2] > z0) & (BV[:, 2] < z1) & (torsoW > .5) & (BV[:, 1] < .04)
ph = (BV[:, 2] - z0) / .026 + np.abs(BV[:, 0]) * 4.0       # Rippen fallen zur Seite hin ab
ridge = .5 + .5 * np.cos(ph * 2 * np.pi)
fade = np.clip((np.abs(BV[:, 0]) - .03) / .05, 0, 1) * np.clip((z1 - BV[:, 2]) / .05, 0, 1) * np.clip((BV[:, 2] - z0) / .04, 0, 1)
mask_rib = np.where(inrib, ridge * fade, 0)
disp += np.where(inrib, (ridge - .6) * .0045 * fade, 0)
# Aufgerissene Flanke links (Wunde mit freiliegenden Rippen)
cand = np.where((torsoW > .8) & (BV[:, 0] > .04) & (np.abs(BV[:, 2] - (J['Spine1'][2] + .02)) < .03) & (BV[:, 1] < 0))[0]
WC = BV[cand[np.argmax(BV[cand, 0] * .6 - BV[cand, 1])]]
d = np.linalg.norm((BV - WC) * [1, 1, .8], axis=1) + fbm(BV, 25, 3) * .018
mask_wound = np.clip((.075 - d) / .025, 0, 1)
disp += -.03 * mask_wound + .013 * mask_wound * np.clip((ridge - .55) * 3, 0, 1)
# Bisswunde rechts am Hals/Trapez
PB = (J['Neck'] * .55 + J['RightArm'] * .45); cand = np.where((N0[:, 2] > .4) & (wsum('Neck', 'RightShoulder', 'Spine2')[:NB] > .5))[0]
BC = BV[cand[np.argmin(np.linalg.norm(BV[cand] - PB, axis=1))]]
d = np.linalg.norm(BV - BC, axis=1) + fbm(BV, 40, 5) * .01
mask_bite = np.clip((.04 - d) / .015, 0, 1)
disp += -.012 * mask_bite
# allgemeine Hautdellen + Hautfalten
disp += fbm(BV, 30, 9) * .0018
BV = BV + N0 * disp[:, None]
N = vnormals(BV, BODY)
log('Skulptur fertig: Wunde bei', np.round(WC, 3), 'Biss bei', np.round(BC, 3))

# ============================================================ 3. Kleidung
FC = np.array([BV[[i for i, _ in f]].mean(0) for f in BODY])            # Flächenmitten
FV = [[i for i, _ in f] for f in BODY]
fw = lambda *names: np.array([wsum(*names)[f].mean() for f in FV])
hipsTop = J['Hips'][2] + .075
W_torso = fw('Spine', 'Spine1', 'Spine2', 'LeftShoulder', 'RightShoulder', 'Hips')
W_neck = fw('Neck', 'Head'); W_hand = fw(*[n for n in WB if 'Hand' in n])
W_armL, W_foreL = fw('LeftArm'), fw('LeftForeArm'); W_armR, W_foreR = fw('RightArm'), fw('RightForeArm')
W_leg = fw('LeftUpLeg', 'LeftLeg', 'RightUpLeg', 'RightLeg'); W_foot = fw('LeftFoot', 'LeftToeBase', 'RightFoot', 'RightToeBase')
W_head = fw('Head')
tL = seg_t(FC, J['LeftArm'], J['LeftForeArm']); tR = seg_t(FC, J['RightForeArm'], J['RightHand'])
tLegL = seg_t(FC, J['LeftLeg'], J['LeftFoot']); tLegR = seg_t(FC, J['RightLeg'], J['RightFoot'])
rag = fbm(FC, 18, 21, 3)
# Hemd: Rumpf, linker Ärmel abgerissen (kurz), rechter Ärmel bis über den Ellbogen
shirt = (W_neck < .35) & (W_hand < .1) & (FC[:, 2] > hipsTop + rag * .02) & (
    (W_torso > .3) | ((W_armL > .3) & (tL < .38 + rag * .12)) | (W_armR > .3) | ((W_foreR > .3) & (tR < .3 + rag * .1)))
# Stiefel
boots = (W_foot > .3) | ((fw('LeftLeg', 'RightLeg') > .5) & (np.where(FC[:, 0] > 0, tLegL, tLegR) > .72))
# Hose: Becken + Beine, linkes Bein zerrissen bis Mitte Schienbein
pants = ~shirt & ~boots & (FC[:, 2] <= hipsTop + rag * .02) & (W_hand < .1) & (
    (W_leg > .2) | (fw('Hips') > .2)) & ~((FC[:, 0] > 0) & (tLegL > .45 + rag * .1) & (fw('LeftLeg') > .4)) & (np.where(FC[:, 0] > 0, tLegL, tLegR) < .7)
# Risse
holes = fbm(FC, 14, 31, 3)
shirt_tear = holes > .42
shirt_tear |= np.linalg.norm(FC - WC, axis=1) < .1 + rag * .02         # Hemd an der Wunde aufgerissen
shirt_tear |= np.linalg.norm(FC - BC, axis=1) < .06
pants_tear = fbm(FC, 12, 41, 3) > .36
CL_SHIRT = shirt & ~shirt_tear; CL_PANTS = pants & ~pants_tear; CL_BOOT = boots
# Haarbüschel (Hinterkopf/Scheitel)
eyeZ = gmean('helper-l-eye')[2]
hn = fbm(FC, 22, 61, 3)
scalp = (W_head > .5) & (FC[:, 2] > eyeZ + .035 - np.clip(FC[:, 1] + .02, 0, 1) * 1.2) & (hn > -.12)      # schütteres Haar, hinten tiefer
cloth_kind = np.full(len(BODY), -1)
cloth_kind[CL_SHIRT] = 0; cloth_kind[CL_PANTS] = 1; cloth_kind[CL_BOOT] = 2; cloth_kind[scalp & (cloth_kind < 0)] = 3
# Haut unter intakter Kleidung entfernen (mit 1 Ring Abstand zu Rissen)
v2f = {}
for fi, f in enumerate(FV):
    for v in f: v2f.setdefault(v, []).append(fi)
covered = (cloth_kind >= 0) & (cloth_kind <= 2)
keep_body = np.ones(len(BODY), bool)
for fi in np.where(covered)[0]:
    if all(covered[n] for v in FV[fi] for n in v2f[v]): keep_body[fi] = False
log('Kleidung: Hemd', CL_SHIRT.sum(), 'Hose', CL_PANTS.sum(), 'Stiefel', CL_BOOT.sum(), 'Haar', (cloth_kind == 3).sum(), '| Haut entfernt', (~keep_body).sum())

OFFSET = {0: .009, 1: .011, 2: .015, 3: .0025}


# ============================================================ Mesh-Objekte
def build_obj(name, faces, pos_of, uv=True, attrs=None):
    used = sorted({i for f in faces for i, _ in f}); remap = {o: n for n, o in enumerate(used)}
    verts = [tuple(pos_of(o)) for o in used]
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], [[remap[i] for i, _ in f] for f in faces]); me.update()
    if uv:
        ul = me.uv_layers.new(name='UVMap'); k = 0
        for f in faces:
            for _, t in f: ul.data[k].uv = VT[t]; k += 1
    if attrs:
        for an, arr in attrs.items():
            ca = me.color_attributes.new(an, 'FLOAT_COLOR', 'POINT')
            for n, o in enumerate(used): ca.data[n].color = (*arr(o), 1)
    me.shade_smooth()
    ob = bpy.data.objects.new(name, me); sc.collection.objects.link(ob)
    return ob, used


body_faces = [f for f, k in zip(BODY, keep_body) if k]
BODYOB, body_used = build_obj('Zombie', body_faces, lambda o: BV[o],
                              attrs={'zmask': lambda o: (mask_wound[o], mask_bite[o], mask_rib[o])})
# Kleidung: Flächen kopieren und entlang der Normalen nach außen schieben (je Teil eigene Verts)
cloth_faces, cloth_pos, cloth_src, cloth_mat = [], [], [], []
for kind in (0, 1, 2, 3):
    sel = [fi for fi in np.where(cloth_kind == kind)[0]]
    vmap = {}
    for fi in sel:
        nf = []
        for (vi, ti) in BODY[fi]:
            if vi not in vmap:
                vmap[vi] = len(cloth_pos); p = BV[vi] + N[vi] * OFFSET[kind]
                cloth_pos.append(p); cloth_src.append(vi)
            nf.append((vmap[vi], ti))
        cloth_faces.append(nf); cloth_mat.append(kind)
cloth_pos = np.array(cloth_pos); cloth_src = np.array(cloth_src)
wr = fbm(cloth_pos, 22, 71, 3) * .004 + fbm(cloth_pos * [1, 1, .3], 40, 81, 2) * .002     # Stofffalten
cn = N[cloth_src]
cloth_pos = cloth_pos + cn * np.where(np.isin(np.arange(len(cloth_pos)), []), 0, wr)[:, None]
# Stiefel glätten: Zehen verschwinden, eine geschlossene Stiefelform entsteht
bootv = np.zeros(len(cloth_pos), bool); nbr = [set() for _ in cloth_pos]
for f, kd in zip(cloth_faces, cloth_mat):
    ids = [i for i, _ in f]
    for a in range(len(ids)):
        nbr[ids[a]].update((ids[a - 1], ids[(a + 1) % len(ids)]))
        if kd == 2: bootv[ids[a]] = True
bidx = np.where(bootv)[0]; bn = [np.array(sorted(nbr[i])) for i in bidx]
for it in range(30):                                                # Taubin-Glättung (schrumpft nicht)
    for lam in (.55, -.58):
        newp = np.array([cloth_pos[n].mean(0) for n in bn]); cloth_pos[bidx] += lam * (newp - cloth_pos[bidx])
cloth_pos[bidx] += cn[bidx] * .005
me = bpy.data.meshes.new('Cloth'); me.from_pydata([tuple(p) for p in cloth_pos], [], [[i for i, _ in f] for f in cloth_faces]); me.update()
ul = me.uv_layers.new(name='UVMap'); k = 0
for f in cloth_faces:
    for _, t in f: ul.data[k].uv = VT[t]; k += 1
for p, m in zip(me.polygons, cloth_mat): p.material_index = m
me.shade_smooth(); CLOTHOB = bpy.data.objects.new('Cloth', me); sc.collection.objects.link(CLOTHOB)
# Augen, Zähne, Zunge
EYEOB, eye_used = build_obj('Eyes', FACES['helper-l-eye'] + FACES['helper-r-eye'], lambda o: B[o], uv=False)
MOUTHOB, mouth_used = build_obj('Mouth', FACES['helper-upper-teeth'] + FACES['helper-lower-teeth'] + FACES['helper-tongue'], lambda o: B[o], uv=False)
log('Meshes: Körper', len(body_faces), 'Kleidung', len(cloth_faces), 'Vierecke')

# ============================================================ 4. Materialien
BLOOD = (.07, .004, .004)
MOUTH = tuple(gmean('helper-upper-teeth') + [0, -.012, -.01])
EYEL, EYER = tuple(gmean('helper-l-eye')), tuple(gmean('helper-r-eye'))
WCt, BCt = tuple(WC), tuple(BC)


def attr(t, name):
    nd = t.node('ShaderNodeAttribute'); nd.attribute_name = name
    sep = t.node('ShaderNodeSeparateColor'); t.l.new(nd.outputs['Color'], sep.inputs[0]); return sep.outputs


def blood_mask(t, thr=.68, spots=.83):
    m1 = t.maprange(t.math('ADD', t.dist(MOUTH), t.math('MULTIPLY', t.noise(40, 3), .03)), .02, .05, 1, 0)
    chin = t.maprange(t.math('ADD', t.dist((MOUTH[0], MOUTH[1], MOUTH[2] - .12)), t.math('MULTIPLY', t.noise(9, 4, vec=t.mapping((20, 20, 3))), .08)), .05, .12, 1, 0)
    m2 = t.maprange(t.math('ADD', t.dist(WCt), t.math('MULTIPLY', t.noise(30, 3), .05)), .07, .17, 1, 0)
    m2b = t.maprange(t.math('ADD', t.dist(BCt), t.math('MULTIPLY', t.noise(30, 3), .04)), .04, .12, 1, 0)
    streak = t.maprange(t.noise(6, 4, vec=t.mapping((14, 14, 2.2))), thr, thr + .05)
    sp = t.math('MULTIPLY', t.maprange(t.noise(7, 5), spots, spots + .04), .5)
    m = t.math('MAXIMUM', t.math('MAXIMUM', m1, chin), t.math('MAXIMUM', m2, m2b))
    return t.math('MINIMUM', t.math('MAXIMUM', m, t.math('MAXIMUM', streak, sp)), 1.0)


def mat_skin(mat):
    t = NT(mat); A = attr(t, 'zmask')
    base = t.ramp(t.noise(5, 6), [(.3, (.11, .105, .085)), (.5, (.17, .16, .13)), (.72, (.23, .21, .17))])     # fahles Grau
    yel = t.maprange(t.noise(1.6, 2), .45, .65)
    col = t.mix(t.math('MULTIPLY', yel, .45), base, (.18, .16, .08))                                    # gelbliche Fäulnis
    grn = t.maprange(t.noise(2.4, 3), .5, .7)
    col = t.mix(t.math('MULTIPLY', grn, .4), col, (.09, .11, .07))                                       # grünliche Leichenflecken
    bruise = t.maprange(t.noise(2.2, 3), .56, .68)
    col = t.mix(t.math('MULTIPLY', bruise, .75), col, (.07, .035, .055))
    veins = t.maprange(t.math('ABSOLUTE', t.math('SUBTRACT', t.noise(9, 3, dist=1.2), .5)), 0, .012, 1, 0)   # feine Adern
    vmask = t.maprange(t.noise(2.5, 2), .5, .62)
    col = t.mix(t.math('MULTIPLY', veins, t.math('MULTIPLY', vmask, .55)), col, (.05, .06, .09))
    rot = t.maprange(t.noise(9, 5, dist=.4), .64, .7)
    col = t.mix(t.math('MULTIPLY', rot, .85), col, (.09, .07, .03))
    # Augenringe
    eye = t.math('MINIMUM', t.dist(EYEL), t.dist(EYER))
    col = t.mix(t.maprange(eye, .012, .035, .85, 0), col, (.04, .018, .025))
    dirt = t.maprange(t.sepz('Z'), .45, .1)
    col = t.mix(t.math('MULTIPLY', dirt, .7), col, (.06, .05, .035))
    bl = blood_mask(t)
    col = t.mix(bl, col, BLOOD)
    # Wunde: rohes Fleisch, gelbes Fett am Rand, Rippenknochen
    w = t.math('MULTIPLY', A['Red'], t.maprange(t.noise(25, 4), .3, .5, .6, 1.2)); fat = t.math('MULTIPLY', t.maprange(w, .05, .25), t.maprange(w, .25, .45, 1, 0))
    flesh = t.ramp(t.noise(60, 4), [(.35, (.12, .01, .012)), (.7, (.3, .03, .03))])
    col = t.mix(w, col, flesh)
    col = t.mix(t.math('MULTIPLY', fat, t.maprange(t.noise(40, 3), .4, .6, 0, .45)), col, (.25, .17, .06))
    bone = t.math('MULTIPLY', t.maprange(w, .5, .8), t.maprange(A['Blue'], .7, .9))
    col = t.mix(t.math('MULTIPLY', bone, .8), col, (.3, .23, .15))
    col = t.mix(A['Green'], col, (.09, .005, .006))
    rough = t.math('ADD', .72, t.math('MULTIPLY', t.math('MAXIMUM', bl, t.math('MAXIMUM', w, A['Green'])), -.42))
    h = t.math('ADD', t.math('MULTIPLY', t.noise(420, 3), .22), t.math('MULTIPLY', t.math('MULTIPLY', veins, vmask), .25))
    h = t.math('ADD', h, t.math('MULTIPLY', t.noise(55, 4), .35))
    h = t.math('ADD', h, t.math('MULTIPLY', t.noise(140, 4, dist=.8), t.math('MULTIPLY', w, 1.5)))      # Fleischstruktur
    t.finish(col, rough, t.bump(h, .3))


def mat_cloth(mat, c0, c1, weave, mud=.45, stain=(.2, .15, .08)):
    t = NT(mat)
    base = t.ramp(t.noise(5, 5), [(.35, c0), (.7, c1)])
    col = t.mix(t.math('MULTIPLY', t.maprange(t.noise(3.5, 4, dist=.3), .57, .65), .8), base, stain)
    col = t.mix(t.math('MULTIPLY', t.maprange(t.sepz('Z'), mud, .05), .8), col, (.07, .055, .04))
    bl = blood_mask(t, .62, .7)
    col = t.mix(t.math('MULTIPLY', bl, .92), col, BLOOD)
    wv = t.node('ShaderNodeTexWave'); wv.wave_type = 'BANDS'; wv.bands_direction = 'DIAGONAL'; wv.inputs['Scale'].default_value = weave; t.l.new(t.co, wv.inputs['Vector'])
    h = t.math('ADD', t.math('MULTIPLY', wv.outputs['Fac'], .1), t.math('MULTIPLY', t.noise(26, 4), .7))
    h = t.math('ADD', h, t.math('MULTIPLY', t.noise(9, 3, vec=t.mapping((1, 1, 4))), .9))                # senkrechte Falten
    t.finish(col, t.math('ADD', .88, t.math('MULTIPLY', bl, -.4)), t.bump(h, .45))


def mat_boot(mat):
    t = NT(mat)
    col = t.ramp(t.noise(14, 6), [(.4, (.025, .02, .016)), (.75, (.07, .055, .04))])
    col = t.mix(t.math('MULTIPLY', t.maprange(t.noise(25, 3), .6, .7), .6), col, (.15, .12, .08))
    col = t.mix(t.math('MULTIPLY', t.maprange(t.sepz('Z'), .1, .0), .5), col, (.05, .04, .028))
    h = t.math('ADD', t.noise(120, 5), t.math('MULTIPLY', t.noise(30, 3), .5))
    t.finish(col, .6, t.bump(h, .3))


def mat_hair(mat):
    t = NT(mat)
    st = t.noise(8, 4, vec=t.mapping((70, 70, 8)))
    t.finish(t.ramp(st, [(.3, (.012, .01, .008)), (.7, (.045, .038, .03))]), .55, t.bump(st, .7))


MS = {}
for name, fn in (('skin', mat_skin), ('shirt', lambda m: mat_cloth(m, (.035, .04, .028), (.075, .08, .055), 300, stain=(.1, .08, .04))),
                 ('pants', lambda m: mat_cloth(m, (.035, .045, .07), (.08, .1, .15), 420, .6)), ('boots', mat_boot), ('hair', mat_hair)):
    m = bpy.data.materials.new(name); m.use_nodes = True; fn(m); MS[name] = m
BODYOB.data.materials.append(MS['skin'])
for n in ('shirt', 'pants', 'boots', 'hair'): CLOTHOB.data.materials.append(MS[n])
log('Materialien fertig')

# ============================================================ Backen (Körper-UV, eigene Bilder für Haut und Kleidung)
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'
bk = sc.render.bake; bk.use_selected_to_active = False; bk.margin = 16


def new_img(name, size, data=False):
    im = bpy.data.images.new(name, size, size, alpha=False); im.colorspace_settings.name = 'Non-Color' if data else 'sRGB'; return im


def select(obs, active):
    bpy.context.view_layer.update()
    for o in sc.objects: o.select_set(False)
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = active


def bake_set(ob, size, tag):
    imgs = {k: new_img(f'{tag}_{k}', size if k in ('col', 'nor') else size // 2, k != 'col') for k in ('col', 'nor', 'rgh', 'ao')}
    def target(img):
        for m in ob.data.materials:
            nd = m.node_tree.nodes.get('BAKE') or m.node_tree.nodes.new('ShaderNodeTexImage'); nd.name = 'BAKE'; nd.image = img; m.node_tree.nodes.active = nd
    for k, typ, smp, kw in (('col', 'DIFFUSE', 2, {'pass_filter': {'COLOR'}}), ('nor', 'NORMAL', 2, {}), ('rgh', 'ROUGHNESS', 1, {}), ('ao', 'AO', 32, {})):
        target(imgs[k]); sc.cycles.samples = smp; select([ob], ob); bpy.ops.object.bake(type=typ, **kw); log('gebacken', tag, typ)
    col = np.array(imgs['col'].pixels[:], np.float32).reshape(size, size, 4)
    ao = np.array(imgs['ao'].pixels[:], np.float32).reshape(size // 2, size // 2, 4)[..., 0]
    col[..., :3] *= (.3 + .7 * np.kron(ao, np.ones((2, 2), np.float32))[..., None]); imgs['col'].pixels[:] = col.ravel(); imgs['col'].update()
    return imgs


# Augen/Mund beim AO-Backen ausblenden ist nicht nötig; sie sind klein
SK = bake_set(BODYOB, TEX, 'skin')
CK = bake_set(CLOTHOB, TEX, 'cloth')


def final_mat(name, imgs, double):
    m = bpy.data.materials.new(name); m.use_nodes = True; t = m.node_tree; n = t.nodes; bs = n['Principled BSDF']
    a = n.new('ShaderNodeTexImage'); a.image = imgs['col']; t.links.new(a.outputs['Color'], bs.inputs['Base Color'])
    r = n.new('ShaderNodeTexImage'); r.image = imgs['rgh']; t.links.new(r.outputs['Color'], bs.inputs['Roughness'])
    nn = n.new('ShaderNodeTexImage'); nn.image = imgs['nor']; nm = n.new('ShaderNodeNormalMap'); t.links.new(nn.outputs['Color'], nm.inputs['Color']); t.links.new(nm.outputs['Normal'], bs.inputs['Normal'])
    bs.inputs['Metallic'].default_value = 0; m.use_backface_culling = not double
    return m


BODYOB.data.materials.clear(); BODYOB.data.materials.append(final_mat('ZombieSkin', SK, False))
CLOTHOB.data.materials.clear(); CLOTHOB.data.materials.append(final_mat('ZombieCloth', CK, True))
for p in CLOTHOB.data.polygons: p.material_index = 0
em = bpy.data.materials.new('ZombieEyes'); em.use_nodes = True; bs = em.node_tree.nodes['Principled BSDF']
bs.inputs['Base Color'].default_value = (.2, .2, .17, 1); bs.inputs['Roughness'].default_value = .15
bs.inputs['Emission Color'].default_value = (1, .55, .15, 1); bs.inputs['Emission Strength'].default_value = .03; em.use_backface_culling = True
EYEOB.data.materials.append(em)
mm = bpy.data.materials.new('ZombieMouth'); mm.use_nodes = True; bs = mm.node_tree.nodes['Principled BSDF']
bs.inputs['Base Color'].default_value = (.32, .24, .13, 1); bs.inputs['Roughness'].default_value = .35
MOUTHOB.data.materials.append(mm)
outdir = os.path.dirname(os.path.abspath(OUT))
for tag, S in (('skin', SK), ('cloth', CK)):
    for k in ('col', 'nor'):
        S[k].filepath_raw = os.path.join(outdir, f'zombie_{tag}_{k}.png'); S[k].file_format = 'PNG'; S[k].save()
log('Texturen fertig')

# ============================================================ 5. Skelett + Gewichtung
arm_d = bpy.data.armatures.new('ZombieRig'); RIGOB = bpy.data.objects.new('ZombieRig', arm_d); sc.collection.objects.link(RIGOB)
select([RIGOB], RIGOB); bpy.ops.object.mode_set(mode='EDIT')
order = sorted(BONES, key=lambda n: 0 if BONES[n]['parent'] is None else 1)
done = set()
while len(done) < len(BONES):
    for n in BONES:
        if n in done or (BONES[n]['parent'] and BONES[n]['parent'] not in done): continue
        eb = arm_d.edit_bones.new(n); eb.head = Vector(BONES[n]['head']); eb.tail = Vector(BONES[n]['tail'])
        if (eb.tail - eb.head).length < 1e-4: eb.tail = eb.head + Vector((0, 0, .02))
        if BONES[n]['parent']: eb.parent = arm_d.edit_bones[BONES[n]['parent']]
        done.add(n)
bpy.ops.object.mode_set(mode='OBJECT')


def skin(ob, src_of_vertex):
    for n in BONES: ob.vertex_groups.new(name=n)
    names = list(WB)
    W = np.stack([WB[n] for n in names], 1)
    for vi in range(len(ob.data.vertices)):
        o = src_of_vertex(vi); w = W[o]; top = np.argsort(-w)[:4]; tot = w[top].sum()
        if tot <= 0: ob.vertex_groups['Head'].add([vi], 1, 'REPLACE'); continue
        for j in top:
            if w[j] > 0: ob.vertex_groups[names[j]].add([vi], float(w[j] / tot), 'REPLACE')
    mod = ob.modifiers.new('Armature', 'ARMATURE'); mod.object = RIGOB; ob.parent = RIGOB


skin(BODYOB, lambda vi: body_used[vi]); skin(CLOTHOB, lambda vi: cloth_src[vi])
skin(EYEOB, lambda vi: eye_used[vi]); skin(MOUTHOB, lambda vi: mouth_used[vi])
log('Skelett', len(BONES), 'Knochen, Gewichtung übernommen')

# ============================================================ 6. Animationen
FPS = 30; sc.render.fps = FPS
REST = {pb.name: pb.bone.matrix_local.to_quaternion() for pb in RIGOB.pose.bones}
for pb in RIGOB.pose.bones: pb.rotation_mode = 'QUATERNION'
FING = [f'{f}{i}' for f in ('Index', 'Middle', 'Ring', 'Pinky') for i in (1, 2, 3)]


def qarm(rx=0, ry=0, rz=0):
    """Drehung im Rig-Raum (Grad): rx+ nach vorn kippen / Arm nach hinten, ry+ zur eigenen linken Seite, rz+ nach links drehen."""
    return Quaternion((1, 0, 0), math.radians(rx)) @ Quaternion((0, 1, 0), math.radians(ry)) @ Quaternion((0, 0, 1), math.radians(rz))


def expand(pose):
    out = {}
    for k, v in pose.items():
        if k.endswith('HandFingers'):
            side = k[:-len('HandFingers')]; c = v[0]; sg = 1 if side == 'Left' else -1
            for f in FING: out[f'{side}Hand{f}'] = (0, sg * c * (1.1 if f.endswith('1') else .9), 0)
            out[f'{side}HandThumb2'] = (0, sg * c * .4, 0)
        else: out[k] = v
    return out


def set_pose(pose, frame, dz=0., dy=0.):
    pose = expand(pose)
    for pb in RIGOB.pose.bones:
        q = qarm(*pose.get(pb.name, (0, 0, 0))); R = REST[pb.name]
        pb.rotation_quaternion = R.inverted() @ q @ R; pb.keyframe_insert('rotation_quaternion', frame=frame)
    hb = RIGOB.pose.bones['Hips']; hb.location = REST['Hips'].inverted() @ Vector((0, dy, dz)); hb.keyframe_insert('location', frame=frame)


def M(*ds):
    out = {}
    for d in ds:
        for k, v in d.items(): o = out.get(k, (0, 0, 0)); out[k] = (o[0] + v[0], o[1] + v[1], o[2] + v[2])
    return out


# A-Pose -> Arme hängen lassen
def down_angle(b):
    d = BONES[b]['tail'] - BONES[b]['head']; return math.degrees(math.atan2(abs(d[0]), -d[2]))


aL = down_angle('LeftArm') - 9; aR = down_angle('RightArm') - 9
fL = down_angle('LeftForeArm') - down_angle('LeftArm'); fR = down_angle('RightForeArm') - down_angle('RightArm')
BASE = {'LeftArm': (0, aL, 0), 'RightArm': (0, -aR, 0), 'LeftForeArm': (0, max(0, fL), 0), 'RightForeArm': (0, -max(0, fR), 0),
        'LeftHandFingers': (25, 0, 0), 'RightHandFingers': (25, 0, 0)}
HUNCH = M(BASE, {'Spine': (10, 0, 0), 'Spine1': (8, 0, 0), 'Spine2': (6, 3, 0), 'Neck': (-4, -6, 0), 'Head': (-8, -10, 4),
                 'LeftShoulder': (0, -4, 0), 'RightShoulder': (0, 6, 0), 'LeftForeArm': (-15, 0, 0), 'RightForeArm': (-25, 0, 0)})


def clip(name, length_s, keys, loop=True):
    act = bpy.data.actions.new(name); RIGOB.animation_data_create(); RIGOB.animation_data.action = act
    n = int(round(length_s * FPS))
    for (tt, pose, dz, dy) in keys: set_pose(pose, 1 + round(tt * n), dz, dy)
    if loop: set_pose(keys[0][1], 1 + n, keys[0][2], keys[0][3])
    tr = RIGOB.animation_data.nla_tracks.new(); tr.name = name; st = tr.strips.new(name, 1, act); st.name = name
    RIGOB.animation_data.action = None
    for pb in RIGOB.pose.bones: pb.rotation_quaternion = (1, 0, 0, 0); pb.location = (0, 0, 0)
    log('Animation', name)


def walk_pose(ph, big=1.0, lean=0, arms='reach'):
    s, c = math.sin(ph), math.cos(ph)
    L = {'LeftUpLeg': (-24 * s * big, 0, 0), 'LeftLeg': (max(0, 35 * c * big) + 8, 0, 0), 'LeftFoot': (-8 * s, 0, 0),
         'RightUpLeg': (20 * s * big, -4, 0), 'RightLeg': (max(0, -28 * c * big) + 6, 0, 0), 'RightFoot': (6 * s, 0, 0)}
    body = {'Hips': (0, 4 * s, 6 * s), 'Spine': (lean, -2 * s, -4 * s), 'Spine1': (lean * .6, 0, -2 * s), 'Head': (4 * abs(s), 6 * s, -3 * s)}
    if arms == 'reach':
        ar = {'LeftArm': (-70 + 8 * s, 0, 0), 'LeftForeArm': (-12 - 6 * c, 0, 0), 'LeftHandFingers': (15, 0, 0), 'RightArm': (-12 * s - 5, 0, 0), 'RightForeArm': (-20, 0, 0)}
    else:
        ar = {'LeftArm': (30 * s - 50, -8, 0), 'LeftForeArm': (-50, 0, 0), 'RightArm': (-30 * s - 50, 8, 0), 'RightForeArm': (-50, 0, 0),
              'LeftHandFingers': (20, 0, 0), 'RightHandFingers': (20, 0, 0)}
    return M(HUNCH, L, body, ar)


clip('idle', 2.4, [(0, M(HUNCH, {'Spine': (2, 2, 0), 'Head': (0, 4, 0)}), 0, 0), (.3, M(HUNCH, {'Spine': (4, -2, 2), 'Head': (6, -8, 6)}), -.01, 0),
                   (.55, M(HUNCH, {'Spine': (3, -3, 0), 'Head': (-4, 10, -4), 'LeftArm': (-6, 0, 0)}), 0, 0), (.8, M(HUNCH, {'Spine': (1, 1, -2), 'Head': (2, 0, 8)}), -.008, 0)])
clip('walk', 1.3, [(i / 8, walk_pose(i / 8 * 2 * math.pi), -.02 * abs(math.sin(i / 8 * 2 * math.pi)) - .015, 0) for i in range(8)])
clip('run', .72, [(i / 8, walk_pose(i / 8 * 2 * math.pi, 1.7, 22, 'run'), -.05 * abs(math.cos(i / 8 * 2 * math.pi)) - .03, 0) for i in range(8)])
A0 = M(HUNCH, {'Spine': (-8, 0, 10), 'LeftArm': (-150, -10, 0), 'RightArm': (-130, 15, 0), 'LeftForeArm': (-50, 0, 0), 'RightForeArm': (-40, 0, 0), 'Head': (-15, 0, 0)})
A1 = M(HUNCH, {'Spine': (25, 0, -12), 'Spine1': (10, 0, 0), 'LeftArm': (-50, 5, 0), 'RightArm': (-65, -5, 0), 'LeftForeArm': (-10, 0, 0), 'RightForeArm': (-15, 0, 0),
               'Head': (20, 0, 0), 'LeftHandFingers': (30, 0, 0), 'RightHandFingers': (30, 0, 0), 'LeftUpLeg': (-20, 0, 0), 'LeftLeg': (25, 0, 0), 'RightLeg': (10, 0, 0)})
clip('attack', 1.0, [(0, HUNCH, 0, 0), (.35, A0, 0, .03), (.55, A1, -.06, -.06), (.75, M(A1, {'Head': (10, 0, 0)}), -.06, -.06)])
S1 = M(HUNCH, {'Spine': (-12, 0, 0), 'Spine1': (-10, 0, 0), 'Spine2': (-8, 0, 0), 'Neck': (-10, 0, 0), 'Head': (-25, 0, 0),
               'LeftArm': (-20, -45, 0), 'RightArm': (-20, 45, 0), 'LeftForeArm': (-30, 0, 0), 'RightForeArm': (-30, 0, 0), 'LeftHandFingers': (-25, 0, 0), 'RightHandFingers': (-25, 0, 0)})
clip('scream', 1.6, [(0, HUNCH, 0, 0), (.25, S1, .01, 0), (.5, M(S1, {'Head': (-5, 6, 0)}), .01, 0), (.75, M(S1, {'Head': (5, -6, 0)}), .01, 0)])
D1 = M(HUNCH, {'LeftUpLeg': (-40, 0, 0), 'RightUpLeg': (-30, 0, 0), 'LeftLeg': (70, 0, 0), 'RightLeg': (60, 0, 0), 'Spine': (25, 0, 8), 'Head': (25, 10, 0), 'LeftArm': (-20, -10, 0)})
D2 = M(BASE, {'Hips': (-80, 0, 10), 'Spine': (-8, 0, 0), 'Head': (-15, 25, 20), 'LeftUpLeg': (-22, 4, -10), 'RightUpLeg': (4, -6, 0), 'LeftLeg': (45, 0, 0), 'RightLeg': (6, 0, 0),
              'LeftFoot': (-20, 0, 0), 'LeftArm': (-20, -50, 0), 'RightArm': (-90, 30, 0), 'LeftForeArm': (-30, 0, 0), 'RightForeArm': (-50, 0, 0), 'LeftHandFingers': (10, 0, 0), 'RightHandFingers': (10, 0, 0)})
D3 = M(D2, {'Hips': (-10, 0, 0), 'Head': (0, 8, 0)})
clip('death', 1.6, [(0, HUNCH, 0, 0), (.2, D1, -.22, -.05), (.55, D2, -.72, .25), (.68, M(D3, {'Spine': (-6, 0, 0)}), -.84, .32), (.8, D3, -.82, .32), (1.0, D3, -.84, .32)], loop=False)
R0 = M(BASE, {'Hips': (70, 0, 0), 'Spine': (15, 0, 0), 'LeftUpLeg': (-120, 10, 0), 'RightUpLeg': (-110, -10, 0), 'LeftLeg': (140, 0, 0), 'RightLeg': (135, 0, 0),
              'LeftFoot': (-40, 0, 0), 'RightFoot': (-40, 0, 0), 'LeftArm': (-165, 0, 0), 'RightArm': (-120, 5, 0), 'LeftForeArm': (-10, 0, 0), 'Head': (-30, 0, 0)})
R1 = M(HUNCH, {'Hips': (40, 0, 0), 'Spine': (20, 0, 0), 'LeftUpLeg': (-90, 5, 0), 'RightUpLeg': (-70, -5, 0), 'LeftLeg': (100, 0, 0), 'RightLeg': (80, 0, 0),
               'LeftArm': (-90, 0, 0), 'RightArm': (-60, 10, 0), 'Head': (-20, 0, 0)})
clip('rise', 2.0, [(0, R0, -.62, -.05), (.35, M(R0, {'LeftArm': (40, 0, 0), 'RightArm': (-30, 0, 0)}), -.6, -.05), (.65, R1, -.35, -.02), (1.0, HUNCH, 0, 0)], loop=False)

# ============================================================ 7. Export
select([BODYOB, CLOTHOB, EYEOB, MOUTHOB, RIGOB], RIGOB)
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=True, export_animation_mode='NLA_TRACKS',
                          export_image_format='JPEG', export_jpeg_quality=86, export_yup=True, export_skins=True,
                          export_all_influences=False, export_def_bones=False, export_anim_single_armature=True)
log('Export:', OUT, round(os.path.getsize(OUT) / 1e6, 2), 'MB')
bpy.ops.wm.save_as_mainfile(filepath=os.path.splitext(OUT)[0] + '.blend')
log('fertig')
