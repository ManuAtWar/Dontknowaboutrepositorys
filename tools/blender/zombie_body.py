"""Totenwacht – Zombie-Grundkörper aus Metabällen (Blender, bpy).
Koordinaten: Blender Z oben, Figur schaut nach -Y. Größe ca. 1,8 m.
"""
import bpy, math
from mathutils import Vector, Quaternion

# Gelenke (Ruhepose, Arme leicht abgespreizt hängend)
J = {
    'hips': (0, 0, 1.00), 'spine': (0, .005, 1.12), 'spine1': (0, .01, 1.26), 'spine2': (0, .01, 1.40),
    'neck': (0, .025, 1.53), 'head': (0, .02, 1.62), 'headtop': (0, .02, 1.82),
}
for s, sx in (('L', 1), ('R', -1)):
    J.update({
        f'clav{s}': (sx * .03, .0, 1.47), f'shoulder{s}': (sx * .19, .02, 1.46), f'elbow{s}': (sx * .25, .04, 1.19),
        f'wrist{s}': (sx * .28, .0, .95), f'hand{s}': (sx * .29, -.01, .86),
        f'upleg{s}': (sx * .095, 0, .96), f'knee{s}': (sx * .105, -.015, .53), f'ankle{s}': (sx * .11, .025, .09), f'toe{s}': (sx * .115, -.115, .025),
    })
V = lambda k: Vector(J[k])


def capsule(mb, a, b, r, stiff=2.0, neg=False):
    a, b = Vector(a), Vector(b); d = b - a; e = mb.elements.new(type='CAPSULE')
    e.co = (a + b) / 2; e.radius = r; e.size_x = d.length / 2; e.stiffness = stiff; e.use_negative = neg
    e.rotation = Vector((1, 0, 0)).rotation_difference(d.normalized()); return e


ESCALE = 1.0
def ellip(mb, c, r, sx, sy, sz, stiff=2.0, neg=False, rot=None):
    # r = nur Gewichtung (wird ignoriert), sx/sy/sz = gewünschte Halbachsen in Metern
    e = mb.elements.new(type='ELLIPSOID'); e.co = c; e.radius = ESCALE; e.size_x, e.size_y, e.size_z = sx, sy, sz
    e.stiffness = stiff; e.use_negative = neg
    if rot: e.rotation = rot
    return e


def build_body(res=.012):
    mbd = bpy.data.metaballs.new('ZBodyMB'); mbd.resolution = res; mbd.render_resolution = res; mbd.threshold = .6
    ob = bpy.data.objects.new('ZBody', mbd); bpy.context.collection.objects.link(ob)
    m = mbd
    # Rumpf: Becken, Bauch (eingefallen), Brustkorb, Schultergürtel
    ellip(m, (0, .01, .98), .5, .17, .12, .11)
    ellip(m, (0, .0, 1.10), .45, .13, .095, .1)
    ellip(m, (0, .0, 1.30), .5, .17, .11, .13)
    ellip(m, (0, .005, 1.42), .45, .19, .1, .07)
    for sx in (1, -1):
        ellip(m, (sx * .07, -.06, 1.36), .3, .075, .04, .06)          # Brustmuskel (abgemagert)
        ellip(m, (sx * .085, .07, 1.36), .3, .07, .04, .1)            # Schulterblatt
        ellip(m, (sx * .09, .06, .93), .35, .08, .065, .07)           # Gesäß
        capsule(m, (sx * .03, -.02, 1.48), (sx * .17, .0, 1.47), .03)  # Schlüsselbein
        ellip(m, (sx * .19, .02, 1.44), .3, .06, .06, .07)            # Deltamuskel
        ellip(m, (sx * .055, -.07, 1.25), .18, .03, .02, .015)         # Rippen-Andeutung
        ellip(m, (sx * .065, -.07, 1.19), .18, .03, .02, .015)
    capsule(m, (0, .0, 1.36), (0, .02, 1.07), .045)                   # Wirbelsäule
    # Hals und Kopf
    capsule(m, V('neck'), V('head'), .05)
    for sx in (1, -1): capsule(m, (sx * .03, .01, 1.48), (sx * .02, -.005, 1.6), .022)  # Halssehnen
    ellip(m, (0, .03, 1.71), .5, .085, .1, .1)                         # Schädel
    ellip(m, (0, -.035, 1.69), .35, .07, .05, .06)                     # Stirn/Gesicht
    ellip(m, (0, -.06, 1.705), .2, .065, .02, .015)                    # Augenbrauenwulst
    for sx in (1, -1):
        ellip(m, (sx * .05, -.055, 1.655), .16, .02, .02, .015)        # Wangenknochen
        ellip(m, (sx * .033, -.073, 1.685), .14, .018, .02, .016, neg=True)  # Augenhöhlen (negativ)
    ellip(m, (0, -.045, 1.605), .3, .05, .045, .035)                   # Kiefer
    ellip(m, (0, -.08, 1.6), .16, .025, .015, .02)                     # Kinn
    ellip(m, (0, -.09, 1.64), .12, .03, .02, .01, neg=True)            # Mund offen (negativ)
    ellip(m, (0, -.085, 1.665), .12, .01, .015, .014, neg=True)        # Nasenloch (verwest)
    # Arme
    for s in 'LR':
        capsule(m, V(f'shoulder{s}'), V(f'elbow{s}'), .042)
        ellip(m, V(f'shoulder{s}').lerp(V(f'elbow{s}'), .4), .22, .03, .035, .06)   # Bizeps
        capsule(m, V(f'elbow{s}'), V(f'wrist{s}'), .034)
        ellip(m, V(f'elbow{s}').lerp(V(f'wrist{s}'), .3), .2, .03, .03, .05)       # Unterarmmuskel
        capsule(m, V(f'wrist{s}'), V(f'hand{s}'), .025)
        # Finger (gekrümmt)
        w, h = V(f'wrist{s}'), V(f'hand{s}'); sx = 1 if s == 'L' else -1
        for i, off in enumerate((-.018, -.006, .006, .018)):
            base = h + Vector((0, off, .0)); tip = base + Vector((sx * .005, off * .3 - .01, -.075 + abs(off)))
            capsule(m, base, tip, .0085, stiff=3)
        capsule(m, w + Vector((0, -.02, -.03)), w + Vector((sx * -.005, -.05, -.08)), .009, stiff=3)  # Daumen
    # Beine
    for s in 'LR':
        capsule(m, V(f'upleg{s}'), V(f'knee{s}'), .062)
        ellip(m, V(f'upleg{s}').lerp(V(f'knee{s}'), .35), .3, .05, .055, .12)      # Oberschenkel
        capsule(m, V(f'knee{s}'), V(f'ankle{s}'), .042)
        ellip(m, V(f'knee{s}').lerp(V(f'ankle{s}'), .3) + Vector((0, .025, 0)), .25, .035, .04, .08)  # Wade
        capsule(m, V(f'ankle{s}') + Vector((0, .03, -.04)), V(f'toe{s}'), .035)      # Fuß
    return ob


def to_mesh(ob):
    bpy.ops.object.select_all(action='DESELECT'); bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    bpy.ops.object.convert(target='MESH'); me = bpy.context.view_layer.objects.active; return me
