"""Totenwacht – baut den Zombie in Blender und exportiert ihn als glTF (GLB).

Aufruf (Blender als Python-Modul `bpy` oder `blender -b -P`):
    python tools/blender/build_zombie.py -- <zparts.npz> <ausgabe.glb> [texturgröße]

Schritte:
 1. Hochaufgelöste Teile (aus zsdf.py) laden
 2. Retopologie per Decimate (Spiel-Mesh)
 3. Prozedurale Materialien (Haut mit Adern/Blutergüssen, Blut, Stoff, Leder …)
 4. UVs + Backen: Farbe, Normal-Map (vom Hochpoly-Modell), Rauheit, Umgebungsverdeckung
 5. Skelett (Mixamo-ähnliche Knochennamen), automatische Gewichtung
 6. Animationen: idle, walk, run, attack, scream, death, rise
 7. Export GLB
"""
import bpy, bmesh, sys, math, os, time
import numpy as np
from mathutils import Vector, Quaternion, Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import zsdf

argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
NPZ, OUT = argv[0], argv[1]
TEX = int(argv[2]) if len(argv) > 2 else 2048
T0 = time.time()
log = lambda *a: print(f'[{time.time() - T0:6.1f}s]', *a, flush=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
D = np.load(NPZ)

# Ziel-Dreiecke pro Teil (Spiel-Mesh)
TARGET = {'skin': 7000, 'head': 3600, 'handL': 1100, 'handR': 1100, 'shirt': 4200, 'pants': 3600, 'belt': 500,
          'boots': 1300, 'hair': 1100, 'teeth': 260, 'ribs': 420, 'gore': 260, 'eyes': 160}
MATOF = {'skin': 'skin', 'head': 'skin', 'handL': 'skin', 'handR': 'skin', 'shirt': 'shirt', 'pants': 'pants', 'belt': 'leather',
         'boots': 'boots', 'hair': 'hair', 'teeth': 'teeth', 'ribs': 'bone', 'gore': 'gore', 'eyes': 'eyes'}


def link(ob):
    sc.collection.objects.link(ob); return ob


def select(obs, active):
    bpy.context.view_layer.update()
    for o in sc.objects:
        if o is not None: o.select_set(False)
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = active


# ---------------------------------------------------------------- Materialien
class NT:
    def __init__(self, mat):
        self.t = mat.node_tree; self.n = self.t.nodes; self.l = self.t.links
        for x in list(self.n): self.n.remove(x)
        self.out = self.n.new('ShaderNodeOutputMaterial'); self.bsdf = self.n.new('ShaderNodeBsdfPrincipled')
        self.l.new(self.bsdf.outputs[0], self.out.inputs[0])
        tc = self.n.new('ShaderNodeTexCoord'); self.co = tc.outputs['Object']

    def node(self, typ, **kw):
        nd = self.n.new(typ)
        for k, v in kw.items(): setattr(nd, k, v)
        return nd

    def inp(self, nd, key, val):
        s = nd.inputs[key]
        if isinstance(val, bpy.types.NodeSocket): self.l.new(val, s)
        elif isinstance(val, tuple) and len(val) == 3 and s.type == 'RGBA': s.default_value = (*val, 1)
        else: s.default_value = val

    def noise(self, scale, detail=4, rough=.55, vec=None, dist=0.0, w=None):
        nd = self.node('ShaderNodeTexNoise'); self.inp(nd, 'Vector', vec or self.co); nd.inputs['Scale'].default_value = scale
        nd.inputs['Detail'].default_value = detail; nd.inputs['Roughness'].default_value = rough; nd.inputs['Distortion'].default_value = dist
        return nd.outputs['Fac']

    def voronoi(self, scale, feature='DISTANCE_TO_EDGE', vec=None):
        nd = self.node('ShaderNodeTexVoronoi'); nd.feature = feature; self.inp(nd, 'Vector', vec or self.co); nd.inputs['Scale'].default_value = scale
        return nd.outputs['Distance']

    def ramp(self, fac, stops):
        nd = self.node('ShaderNodeValToRGB'); self.inp(nd, 'Fac', fac); el = nd.color_ramp.elements
        while len(el) > len(stops): el.remove(el[-1])
        while len(el) < len(stops): el.new(0)
        for e, (p, c) in zip(el, stops):
            e.position = p; e.color = (*c, 1) if len(c) == 3 else (c, c, c, 1) if not isinstance(c, tuple) else c
        return nd.outputs['Color']

    def mix(self, fac, a, b, blend='MIX'):
        nd = self.node('ShaderNodeMix'); nd.data_type = 'RGBA'; nd.blend_type = blend
        socks = [s for s in nd.inputs if s.type == 'RGBA']
        self.inp(nd, 'Factor', fac)
        for s, v in zip(socks, (a, b)):
            if isinstance(v, bpy.types.NodeSocket): self.l.new(v, s)
            else: s.default_value = (*v, 1)
        return [o for o in nd.outputs if o.type == 'RGBA'][0]

    def math(self, op, a, b=None, clamp=False):
        nd = self.node('ShaderNodeMath'); nd.operation = op; nd.use_clamp = clamp
        for i, v in enumerate((a, b)):
            if v is None: continue
            if isinstance(v, bpy.types.NodeSocket): self.l.new(v, nd.inputs[i])
            else: nd.inputs[i].default_value = v
        return nd.outputs[0]

    def maprange(self, v, a, b, c=0., d=1.):
        nd = self.node('ShaderNodeMapRange'); self.inp(nd, 'Value', v)
        for k, x in zip(('From Min', 'From Max', 'To Min', 'To Max'), (a, b, c, d)): nd.inputs[k].default_value = x
        return nd.outputs['Result']

    def dist(self, p):
        nd = self.node('ShaderNodeVectorMath'); nd.operation = 'DISTANCE'; self.l.new(self.co, nd.inputs[0]); nd.inputs[1].default_value = p
        return nd.outputs['Value']

    def sepz(self, axis='Z', vec=None):
        nd = self.node('ShaderNodeSeparateXYZ'); self.l.new(vec or self.co, nd.inputs[0]); return nd.outputs[axis]

    def mapping(self, scale):
        nd = self.node('ShaderNodeMapping'); self.l.new(self.co, nd.inputs['Vector']); nd.inputs['Scale'].default_value = scale; return nd.outputs[0]

    def bump(self, height, strength, dist=.002, normal=None):
        nd = self.node('ShaderNodeBump'); self.inp(nd, 'Height', height); nd.inputs['Strength'].default_value = strength; nd.inputs['Distance'].default_value = dist
        if normal is not None: self.l.new(normal, nd.inputs['Normal'])
        return nd.outputs['Normal']

    def finish(self, color, rough, normal=None, metal=0.0):
        self.inp(self.bsdf, 'Base Color', color); self.inp(self.bsdf, 'Roughness', rough); self.bsdf.inputs['Metallic'].default_value = metal
        if normal is not None: self.l.new(normal, self.bsdf.inputs['Normal'])


BLOOD = (.16, .008, .008)
MOUTH = (0, -.09, 1.612)
WOUND = tuple(float(x) for x in zsdf.WOUND_C)


def blood_mask(t, scale_spots=7, thr=.66):
    """Blut um Mund, Wunde + verlaufende Spritzer."""
    m1 = t.maprange(t.math('ADD', t.dist(MOUTH), t.math('MULTIPLY', t.noise(40, 3), .03)), .035, .085, 1, 0)
    m2 = t.maprange(t.math('ADD', t.dist(WOUND), t.math('MULTIPLY', t.noise(30, 3), .05)), .06, .14, 1, 0)
    streak = t.noise(6, 4, vec=t.mapping((14, 14, 2.2)))                       # senkrechte Laufspuren
    m3 = t.maprange(streak, thr, thr + .05)
    m4 = t.maprange(t.noise(scale_spots, 5), .7, .74)
    m = t.math('MAXIMUM', t.math('MAXIMUM', m1, m2), t.math('MAXIMUM', m3, m4))
    return t.math('MINIMUM', m, 1.0)


def mat_skin(mat):
    t = NT(mat)
    base = t.ramp(t.noise(6, 6), [(.3, (.075, .09, .055)), (.5, (.14, .16, .1)), (.72, (.21, .21, .15))])
    bruise = t.maprange(t.noise(2.5, 3), .55, .68)
    col = t.mix(t.math('MULTIPLY', bruise, .8), base, (.09, .045, .07))
    veins = t.maprange(t.voronoi(28), 0, .035, 1, 0)                           # Adern
    vmask = t.maprange(t.noise(3, 2), .45, .6)
    col = t.mix(t.math('MULTIPLY', veins, t.math('MULTIPLY', vmask, .55)), col, (.1, .14, .16))
    rot = t.maprange(t.noise(9, 5, dist=.4), .64, .72)                          # Fäulnisflecken
    col = t.mix(t.math('MULTIPLY', rot, .85), col, (.16, .14, .07))
    dirt = t.maprange(t.sepz('Z'), .5, .15)
    col = t.mix(t.math('MULTIPLY', dirt, .6), col, (.12, .1, .07))
    bl = blood_mask(t)
    col = t.mix(bl, col, BLOOD)
    rough = t.math('ADD', .62, t.math('MULTIPLY', bl, -.38))
    h = t.math('ADD', t.math('MULTIPLY', t.noise(380, 3), .25), t.math('MULTIPLY', veins, .5))
    h = t.math('ADD', h, t.math('MULTIPLY', t.noise(45, 4), .6))
    t.finish(col, rough, t.bump(h, .35))


def mat_cloth(mat, c0, c1, weave, mud=.45):
    t = NT(mat)
    base = t.ramp(t.noise(5, 5), [(.35, c0), (.7, c1)])
    stain = t.maprange(t.noise(3.5, 4, dist=.3), .58, .66)
    col = t.mix(t.math('MULTIPLY', stain, .75), base, (.26, .2, .12))
    grime = t.maprange(t.sepz('Z'), mud, .05)
    col = t.mix(t.math('MULTIPLY', grime, .75), col, (.11, .085, .06))
    bl = blood_mask(t, 6, .64)
    col = t.mix(t.math('MULTIPLY', bl, .95), col, BLOOD)
    wv = t.node('ShaderNodeTexWave'); wv.wave_type = 'BANDS'; wv.bands_direction = 'DIAGONAL'; wv.inputs['Scale'].default_value = weave; t.l.new(t.co, wv.inputs['Vector'])
    h = t.math('ADD', t.math('MULTIPLY', wv.outputs['Fac'], .12), t.math('MULTIPLY', t.noise(22, 4), .8))
    t.finish(col, t.math('ADD', .85, t.math('MULTIPLY', bl, -.45)), t.bump(h, .3))


def mat_leather(mat, c0, c1, mud=.12):
    t = NT(mat)
    col = t.ramp(t.noise(14, 6), [(.4, c0), (.75, c1)])
    scuff = t.maprange(t.noise(25, 3), .6, .7)
    col = t.mix(t.math('MULTIPLY', scuff, .6), col, (.22, .17, .12))
    m = t.maprange(t.sepz('Z'), mud, .0)
    col = t.mix(t.math('MULTIPLY', m, .8), col, (.13, .1, .065))
    h = t.math('ADD', t.noise(120, 5), t.math('MULTIPLY', t.noise(30, 3), .5))
    t.finish(col, t.maprange(scuff, 0, 1, .55, .75), t.bump(h, .25))


def mat_simple(mat, c, rough, bumpscale=60, strength=.3, blood=0.0):
    t = NT(mat)
    col = t.ramp(t.noise(bumpscale / 4, 4), [(.3, tuple(x * .75 for x in c)), (.75, c)])
    if blood:
        col = t.mix(t.math('MULTIPLY', t.maprange(t.noise(20, 4), .45, .6), blood), col, BLOOD)
    t.finish(col, rough, t.bump(t.noise(bumpscale, 4), strength))


def mat_hair(mat):
    t = NT(mat)
    streak = t.noise(8, 4, vec=t.mapping((60, 60, 8)))
    col = t.ramp(streak, [(.3, (.018, .015, .012)), (.7, (.06, .05, .04))])
    t.finish(col, .55, t.bump(streak, .6))


def mat_eyes(mat):
    t = NT(mat)
    t.finish((.78, .74, .55), .15)
    t.bsdf.inputs['Emission Color'].default_value = (1, .62, .2, 1); t.bsdf.inputs['Emission Strength'].default_value = .7


MATS = {}
for name, fn in {'skin': mat_skin, 'shirt': lambda m: mat_cloth(m, (.2, .07, .06), (.33, .13, .1), 320),
                 'pants': lambda m: mat_cloth(m, (.07, .09, .14), (.13, .16, .23), 420, .6),
                 'leather': lambda m: mat_leather(m, (.09, .055, .03), (.16, .1, .06), .0), 'boots': lambda m: mat_leather(m, (.04, .032, .026), (.1, .08, .06)),
                 'hair': mat_hair, 'teeth': lambda m: mat_simple(m, (.5, .42, .27), .35, 200, .2, .5),
                 'bone': lambda m: mat_simple(m, (.62, .55, .42), .4, 120, .3, .8), 'gore': lambda m: mat_simple(m, (.24, .015, .02), .22, 40, .8),
                 'eyes': mat_eyes}.items():
    m = bpy.data.materials.new(name); m.use_nodes = True; fn(m); MATS[name] = m
log('Materialien fertig')


# ---------------------------------------------------------------- Meshes
def mk(name, v, f):
    me = bpy.data.meshes.new(name); me.from_pydata(v.tolist(), [], f.tolist()); me.update()
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    me.shade_smooth(); return link(bpy.data.objects.new(name, me))


high, low = [], []
dg = bpy.context.evaluated_depsgraph_get()
for k in TARGET:
    hi = mk(k + '_hi', D[k + '_v'], D[k + '_f']); hi.data.materials.append(MATS[MATOF[k]]); high.append(hi)
    lo = mk(k, D[k + '_v'], D[k + '_f']); lo.data.materials.append(MATS[MATOF[k]])
    mod = lo.modifiers.new('dec', 'DECIMATE'); mod.ratio = min(1, TARGET[k] / len(lo.data.polygons))
    dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(lo.evaluated_get(dg))
    lo.modifiers.clear(); old = lo.data; lo.data = me; bpy.data.meshes.remove(old); me.shade_smooth()
    me.materials.clear(); me.materials.append(MATS[MATOF[k]]); low.append(lo)
    log(f'{k:6s} hoch {len(hi.data.polygons):7d}  spiel {len(me.polygons):6d}')

eyes = [o for o in low if o.name == 'eyes'][0]
body_parts = [o for o in low if o is not eyes]
eyes_hi = [o for o in high if o.name == 'eyes_hi'][0]
select(body_parts, body_parts[0]); bpy.ops.object.join(); Z = bpy.context.view_layer.objects.active; Z.name = 'Zombie'
hi_parts = [o for o in high if o is not eyes_hi]
select(hi_parts, hi_parts[0]); bpy.ops.object.join(); ZH = bpy.context.view_layer.objects.active; ZH.name = 'ZombieHigh'
log('Spiel-Mesh:', len(Z.data.polygons), 'Dreiecke(ca.)')

# ---------------------------------------------------------------- UVs
select([Z], Z); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=.0015, area_weight=0.0, scale_to_bounds=False)
bpy.ops.uv.pack_islands(margin=.0015, rotate=True)
bpy.ops.object.mode_set(mode='OBJECT')
log('UVs fertig')

# ---------------------------------------------------------------- Backen
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'
bk = sc.render.bake; bk.use_selected_to_active = True; bk.cage_extrusion = .006; bk.max_ray_distance = .02; bk.margin = 12


def new_img(name, size, data=False):
    im = bpy.data.images.new(name, size, size, alpha=False, float_buffer=False)
    im.colorspace_settings.name = 'Non-Color' if data else 'sRGB'; return im


def set_target(img):
    for m in Z.data.materials:
        nd = m.node_tree.nodes.get('BAKE') or m.node_tree.nodes.new('ShaderNodeTexImage'); nd.name = 'BAKE'; nd.image = img
        m.node_tree.nodes.active = nd


def bake(kind, img, samples, **kw):
    set_target(img); sc.cycles.samples = samples; select([ZH, Z], Z)
    bpy.ops.object.bake(type=kind, **kw); log('gebacken:', kind)


I_COL = new_img('z_albedo', TEX); I_NOR = new_img('z_normal', TEX, True); I_RGH = new_img('z_rough', TEX // 2, True); I_AO = new_img('z_ao', TEX // 2, True)
bake('DIFFUSE', I_COL, 4, pass_filter={'COLOR'})
bake('NORMAL', I_NOR, 4)
bake('ROUGHNESS', I_RGH, 2)
bake('AO', I_AO, 24)

# AO in die Farbe einrechnen (Kontaktschatten in Falten, Augenhöhlen, unter der Kleidung)
col = np.array(I_COL.pixels[:], np.float32).reshape(TEX, TEX, 4)
ao = np.array(I_AO.pixels[:], np.float32).reshape(TEX // 2, TEX // 2, 4)[..., 0]
ao = np.kron(ao, np.ones((2, 2), np.float32))
col[..., :3] *= (.35 + .65 * ao[..., None]); I_COL.pixels[:] = col.ravel()
I_COL.update()

# ---------------------------------------------------------------- Endmaterial
ZM = bpy.data.materials.new('ZombieMat'); ZM.use_nodes = True
t = ZM.node_tree; n = t.nodes; bsdf = n['Principled BSDF']
tc = n.new('ShaderNodeTexImage'); tc.image = I_COL; t.links.new(tc.outputs['Color'], bsdf.inputs['Base Color'])
tr = n.new('ShaderNodeTexImage'); tr.image = I_RGH; t.links.new(tr.outputs['Color'], bsdf.inputs['Roughness'])
tn = n.new('ShaderNodeTexImage'); tn.image = I_NOR; nm = n.new('ShaderNodeNormalMap'); t.links.new(tn.outputs['Color'], nm.inputs['Color']); t.links.new(nm.outputs['Normal'], bsdf.inputs['Normal'])
bsdf.inputs['Metallic'].default_value = 0
Z.data.materials.clear(); Z.data.materials.append(ZM)
bpy.data.objects.remove(ZH); bpy.data.objects.remove(eyes_hi)
for o in high:
    try: bpy.data.objects.remove(o)
    except ReferenceError: pass
for im, fn in ((I_COL, 'albedo'), (I_NOR, 'normal'), (I_RGH, 'rough')):
    im.filepath_raw = os.path.join(os.path.dirname(OUT), f'zombie_{fn}.png'); im.file_format = 'PNG'; im.save()
log('Texturen gespeichert')

# ---------------------------------------------------------------- Skelett
J = {k: Vector(v.tolist()) for k, v in zsdf.J.items()}
BONES = [('Hips', 'hips', 'spine', None), ('Spine', 'spine', 'spine1', 'Hips'), ('Spine1', 'spine1', 'spine2', 'Spine'),
         ('Spine2', 'spine2', 'neck', 'Spine1'), ('Neck', 'neck', 'head', 'Spine2'), ('Head', 'head', 'headtop', 'Neck')]
for s, side in (('L', 'Left'), ('R', 'Right')):
    BONES += [(f'{side}Shoulder', f'clav{s}', f'shoulder{s}', 'Spine2'), (f'{side}Arm', f'shoulder{s}', f'elbow{s}', f'{side}Shoulder'),
              (f'{side}ForeArm', f'elbow{s}', f'wrist{s}', f'{side}Arm'), (f'{side}Hand', f'wrist{s}', f'hand{s}', f'{side}ForeArm'),
              (f'{side}HandFingers', f'hand{s}', f'fing{s}', f'{side}Hand'),
              (f'{side}UpLeg', f'upleg{s}', f'knee{s}', 'Hips'), (f'{side}Leg', f'knee{s}', f'ankle{s}', f'{side}UpLeg'),
              (f'{side}Foot', f'ankle{s}', f'toe{s}', f'{side}Leg'), (f'{side}ToeBase', f'toe{s}', f'toeend{s}', f'{side}Foot')]
arm_d = bpy.data.armatures.new('ZombieRig'); RIG = link(bpy.data.objects.new('ZombieRig', arm_d))
select([RIG], RIG); bpy.ops.object.mode_set(mode='EDIT')
for name, a, b, par in BONES:
    eb = arm_d.edit_bones.new(name); eb.head = J[a]; eb.tail = J[b]
    eb.roll = 0
    if par: eb.parent = arm_d.edit_bones[par]; eb.use_connect = False
bpy.ops.object.mode_set(mode='OBJECT')
log('Skelett:', len(BONES), 'Knochen')

# ---------------------------------------------------------------- Gewichtung
SEG = {name: (J[a], J[b]) for name, a, b, _ in BONES}


def seg_dist(p, a, b):
    ab = b - a; h = max(0, min(1, (p - a).dot(ab) / ab.dot(ab))); return (p - (a + ab * h)).length


def weights_for(p, part):
    x, y, zz = p
    cand = []
    for name, (a, b) in SEG.items():
        side = 'L' if name.startswith('Left') else 'R' if name.startswith('Right') else 'C'
        if side == 'L' and x < -.02 or side == 'R' and x > .02: continue
        is_arm = any(k in name for k in ('Arm', 'Hand')); is_leg = any(k in name for k in ('Leg', 'Foot', 'Toe'))
        if part == 'head' and name not in ('Head', 'Neck'): continue
        if part == 'hand' and not is_arm: continue
        if part != 'hand' and 'Fingers' in name: continue
        if is_leg and zz > 1.06: continue
        if name in ('Spine', 'Spine1', 'Spine2', 'Neck', 'Head') and zz < .9: continue
        d = seg_dist(p, a, b)
        if is_arm and abs(x) < .16: d += (.16 - abs(x)) * 1.5           # Rumpf nicht an Arme hängen
        if 'Shoulder' in name: d += .02
        if name == 'Hips' and zz > 1.05: d += .03
        cand.append((d, name))
    cand.sort(); cand = cand[:3]
    w = [(1 / (d + .012) ** 5, nm) for d, nm in cand]; tot = sum(x for x, _ in w)
    return [(x / tot, nm) for x, nm in w if x / tot > .02]


def skin_object(ob, part_of):
    for nm in SEG: ob.vertex_groups.new(name=nm)
    for v in ob.data.vertices:
        p = v.co; part = part_of(p)
        ws = weights_for(p, part); tot = sum(x for x, _ in ws)
        for x, nm in ws: ob.vertex_groups[nm].add([v.index], x / tot, 'REPLACE')
    mod = ob.modifiers.new('Armature', 'ARMATURE'); mod.object = RIG; ob.parent = RIG


def part_of(p):
    if p.z > 1.585 and abs(p.x) < .12: return 'head'
    if abs(p.x) > .22 and p.z < 1.0: return 'hand'
    return 'body'


skin_object(Z, part_of); skin_object(eyes, lambda p: 'head')
eyes.data.materials.clear(); eyes.data.materials.append(MATS['eyes'])
log('Gewichtung fertig')

# ---------------------------------------------------------------- Animationen
FPS = 30; sc.render.fps = FPS
REST = {pb.name: pb.bone.matrix_local.to_quaternion() for pb in RIG.pose.bones}
for pb in RIG.pose.bones: pb.rotation_mode = 'QUATERNION'


def qarm(rx=0, ry=0, rz=0):
    """Drehung im Rig-Raum (Grad): rx + = nach vorn kippen, ry + = zur eigenen linken Seite neigen, rz + = nach links drehen."""
    return (Quaternion((0, 0, 1), math.radians(rz)) @ Quaternion((0, 1, 0), math.radians(ry)) @ Quaternion((1, 0, 0), math.radians(rx)))


def set_pose(pose, frame, hips_dz=0.0, hips_dy=0.0):
    for pb in RIG.pose.bones:
        r = pose.get(pb.name, (0, 0, 0)); q = qarm(*r); R = REST[pb.name]
        pb.rotation_quaternion = R.inverted() @ q @ R
        pb.keyframe_insert('rotation_quaternion', frame=frame)
    hb = RIG.pose.bones['Hips']; R = REST['Hips']
    hb.location = R.inverted() @ Vector((0, hips_dy, hips_dz)); hb.keyframe_insert('location', frame=frame)


def M(*dicts):
    out = {}
    for d in dicts:
        for k, v in d.items():
            o = out.get(k, (0, 0, 0)); out[k] = (o[0] + v[0], o[1] + v[1], o[2] + v[2])
    return out


def mirror(d):
    """Links/Rechts tauschen (Neigung und Drehung spiegeln)."""
    out = {}
    for k, (rx, ry, rz) in d.items():
        k2 = k.replace('Left', '§').replace('Right', 'Left').replace('§', 'Right'); out[k2] = (rx, -ry, -rz)
    return out


HUNCH = {'Spine': (10, 0, 0), 'Spine1': (8, 0, 0), 'Spine2': (6, 3, 0), 'Neck': (-4, -6, 0), 'Head': (-8, -10, 4),
         'LeftShoulder': (0, -4, 0), 'RightShoulder': (0, 6, 0), 'LeftArm': (0, -10, 0), 'RightArm': (0, 12, 0),
         'LeftForeArm': (-15, 0, 0), 'RightForeArm': (-25, 0, 0), 'LeftHandFingers': (0, 0, 0), 'RightHandFingers': (0, 0, 0)}


def clip(name, length_s, keys, loop=True):
    """keys: Liste (zeit 0..1, pose, hips_dz, hips_dy)."""
    act = bpy.data.actions.new(name); RIG.animation_data_create(); RIG.animation_data.action = act
    n = int(round(length_s * FPS))
    for (tt, pose, dz, dy) in keys: set_pose(pose, 1 + round(tt * n), dz, dy)
    if loop: set_pose(keys[0][1], 1 + n, keys[0][2], keys[0][3])
    tr = RIG.animation_data.nla_tracks.new(); tr.name = name
    st = tr.strips.new(name, 1, act); st.name = name
    RIG.animation_data.action = None
    for pb in RIG.pose.bones: pb.rotation_quaternion = (1, 0, 0, 0); pb.location = (0, 0, 0)
    log('Animation', name, f'{length_s}s')


def walk_pose(ph, big=1.0, lean=0, arms='reach'):
    s = math.sin(ph); c = math.cos(ph)
    L = {'LeftUpLeg': (-24 * s * big, 0, 0), 'LeftLeg': (max(0, 35 * c * big) + 8, 0, 0), 'LeftFoot': (-8 * s, 0, 0),
         'RightUpLeg': (20 * s * big, 4, 0), 'RightLeg': (max(0, -28 * c * big) + 6, 0, 0), 'RightFoot': (6 * s, 0, 0)}  # rechtes Bein schleift
    body = {'Hips': (0, 4 * s, 6 * s), 'Spine': (lean, -2 * s, -4 * s), 'Spine1': (lean * .6, 0, -2 * s), 'Head': (4 * abs(s), 6 * s, -3 * s)}
    if arms == 'reach':
        ar = {'LeftArm': (-70 + 8 * s, -6, 0), 'LeftForeArm': (-12 - 6 * c, 0, 0), 'LeftHandFingers': (25, 0, 0),
              'RightArm': (-12 * s - 5, 8, 0), 'RightForeArm': (-20, 0, 0)}
    else:
        ar = {'LeftArm': (30 * s - 50, -12, 0), 'LeftForeArm': (-50, 0, 0), 'RightArm': (-30 * s - 50, 12, 0), 'RightForeArm': (-50, 0, 0),
              'LeftHandFingers': (30, 0, 0), 'RightHandFingers': (30, 0, 0)}
    return M(HUNCH, L, body, ar)


# idle – schwankt, atmet, Kopf zuckt
clip('idle', 2.4, [(0, M(HUNCH, {'Spine': (2, 2, 0), 'Head': (0, 4, 0)}), 0, 0), (.3, M(HUNCH, {'Spine': (4, -2, 2), 'Head': (6, -8, 6)}), -.01, 0),
                   (.55, M(HUNCH, {'Spine': (3, -3, 0), 'Head': (-4, 10, -4), 'LeftArm': (-6, 0, 0)}), 0, 0), (.8, M(HUNCH, {'Spine': (1, 1, -2), 'Head': (2, 0, 8)}), -.008, 0)])
# walk – schlurfen, ein Arm greift nach vorn, rechtes Bein zieht nach
clip('walk', 1.3, [(i / 8, walk_pose(i / 8 * 2 * math.pi), -.02 * abs(math.sin(i / 8 * 2 * math.pi)) - .015, 0) for i in range(8)])
# run – vorgebeugt, große Schritte, Arme rudern
clip('run', .72, [(i / 8, walk_pose(i / 8 * 2 * math.pi, 1.7, 22, 'run'), -.05 * abs(math.cos(i / 8 * 2 * math.pi)) - .03, 0) for i in range(8)])
# attack – ausholen, zuschlagen, zubeißen
A0 = M(HUNCH, {'Spine': (-8, 0, 10), 'LeftArm': (-150, -20, 0), 'RightArm': (-130, 25, 0), 'LeftForeArm': (-50, 0, 0), 'RightForeArm': (-40, 0, 0), 'Head': (-15, 0, 0)})
A1 = M(HUNCH, {'Spine': (25, 0, -12), 'Spine1': (10, 0, 0), 'LeftArm': (-50, 10, 0), 'RightArm': (-65, -15, 0), 'LeftForeArm': (-10, 0, 0), 'RightForeArm': (-15, 0, 0),
               'Head': (20, 0, 0), 'LeftHandFingers': (40, 0, 0), 'RightHandFingers': (40, 0, 0), 'LeftUpLeg': (-20, 0, 0), 'LeftLeg': (25, 0, 0), 'RightLeg': (10, 0, 0)})
clip('attack', 1.0, [(0, HUNCH, 0, 0), (.35, A0, 0, .03), (.55, A1, -.06, -.06), (.75, M(A1, {'Head': (10, 0, 0)}), -.06, -.06)])
# scream – Kopf zurück, Brust raus, Arme auseinander
S1 = M(HUNCH, {'Spine': (-12, 0, 0), 'Spine1': (-10, 0, 0), 'Spine2': (-8, 0, 0), 'Neck': (-10, 0, 0), 'Head': (-25, 0, 0),
               'LeftArm': (-20, -55, 0), 'RightArm': (-20, 55, 0), 'LeftForeArm': (-30, 0, 0), 'RightForeArm': (-30, 0, 0), 'LeftHandFingers': (-15, 0, 0), 'RightHandFingers': (-15, 0, 0)})
clip('scream', 1.6, [(0, HUNCH, 0, 0), (.25, S1, .01, 0), (.5, M(S1, {'Head': (-5, 6, 0)}), .01, 0), (.75, M(S1, {'Head': (5, -6, 0)}), .01, 0)])
# death – Knie knicken ein, Sturz nach hinten (bleibt liegen)
D1 = M(HUNCH, {'LeftUpLeg': (-40, 0, 0), 'RightUpLeg': (-30, 0, 0), 'LeftLeg': (70, 0, 0), 'RightLeg': (60, 0, 0), 'Spine': (25, 0, 8), 'Head': (25, 10, 0), 'LeftArm': (-20, -10, 0)})
D2 = {'Hips': (-80, 0, 10), 'Spine': (-8, 0, 0), 'Head': (-15, 25, 20), 'LeftUpLeg': (-22, 4, -10), 'RightUpLeg': (4, -6, 0), 'LeftLeg': (45, 0, 0), 'RightLeg': (6, 0, 0), 'LeftFoot': (-20, 0, 0),
      'LeftArm': (-20, -70, 0), 'RightArm': (-90, 40, 0), 'LeftForeArm': (-30, 0, 0), 'RightForeArm': (-50, 0, 0), 'LeftHandFingers': (35, 0, 0), 'RightHandFingers': (35, 0, 0)}
D3 = M(D2, {'Hips': (-10, 0, 0), 'Head': (0, 8, 0)})
clip('death', 1.6, [(0, HUNCH, 0, 0), (.2, D1, -.22, -.05), (.55, D2, -.72, .25), (.68, M(D3, {'Spine': (-6, 0, 0)}), -.84, .32), (.8, D3, -.82, .32), (1.0, D3, -.84, .32)], loop=False)
# rise – aus dem Boden ziehen, aufrichten
R0 = {'Hips': (70, 0, 0), 'Spine': (15, 0, 0), 'LeftUpLeg': (-120, 10, 0), 'RightUpLeg': (-110, -10, 0), 'LeftLeg': (140, 0, 0), 'RightLeg': (135, 0, 0),
      'LeftFoot': (-40, 0, 0), 'RightFoot': (-40, 0, 0), 'LeftArm': (-165, -10, 0), 'RightArm': (-120, 15, 0), 'LeftForeArm': (-10, 0, 0), 'Head': (-30, 0, 0), 'LeftHandFingers': (40, 0, 0)}
R1 = M(HUNCH, {'Hips': (40, 0, 0), 'Spine': (20, 0, 0), 'LeftUpLeg': (-90, 5, 0), 'RightUpLeg': (-70, -5, 0), 'LeftLeg': (100, 0, 0), 'RightLeg': (80, 0, 0),
               'LeftArm': (-90, -10, 0), 'RightArm': (-60, 20, 0), 'Head': (-20, 0, 0)})
clip('rise', 2.0, [(0, R0, -.62, -.05), (.35, M(R0, {'LeftArm': (40, 0, 0), 'RightArm': (-30, 0, 0)}), -.6, -.05), (.65, R1, -.35, -.02), (1.0, HUNCH, 0, 0)], loop=False)

# ---------------------------------------------------------------- Export
for o in list(sc.objects):
    if o not in (Z, eyes, RIG): bpy.data.objects.remove(o)
select([Z, eyes, RIG], RIG)
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=True, export_animation_mode='NLA_TRACKS',
                          export_image_format='JPEG', export_jpeg_quality=86, export_yup=True, export_apply=False,
                          export_skins=True, export_all_influences=False, export_def_bones=False, export_anim_single_armature=True)
log('Export:', OUT, round(os.path.getsize(OUT) / 1e6, 2), 'MB')
bpy.ops.wm.save_as_mainfile(filepath=os.path.splitext(OUT)[0] + '.blend')
log('fertig')
