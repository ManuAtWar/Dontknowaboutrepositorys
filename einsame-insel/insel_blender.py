# Einsame Insel – 3D-Nachbau für Blender
# -----------------------------------------------------------
# Baut genau die Insel aus der Simulation (gleiche Form, gleiche
# Palmen, Quellen, Höhle, Flaschenpost …) und den kleinen Roboter.
#
# So benutzt du es:
#   1. Blender öffnen
#   2. Oben auf den Reiter "Scripting" klicken
#   3. "+ New" klicken, dieses ganze Skript hineinkopieren
#   4. Auf ▶ (Run Script) klicken
#   5. Zurück in den Reiter "Layout", mit der Maus über die 3D-Ansicht
#      und Taste 0 auf dem Ziffernblock = Blick durch die Kamera
#      (oder F12 = Bild rendern)
#
# Das Skript kann mehrmals ausgeführt werden – es räumt vorher auf.
# Getestet mit Blender 4.x und 5.x.
#
# Film: Strg+F12 rendert die Animation als Video (MP4).
# Vorher die .blend-Datei speichern – das Video landet daneben.
# Leertaste in der 3D-Ansicht spielt die Animation ab.

import heapq
import math
import random

# True = der Roboter läuft zur Quelle und trinkt (Film mit eigener Kamera)
# False = nur die Insel als Standbild
ANIMATION = True

try:
    import bpy
    import bmesh
    from mathutils import Matrix, Vector
except ImportError:  # erlaubt Tests ohne Blender
    bpy = None

W, H = 72, 44
DEEP, SHAL, SAND, GRAS, WALD, FELS = range(6)
M32 = 0xFFFFFFFF


# ---------- exakt dieselbe Zufallszahlen-Logik wie in der Simulation ----------
def mulberry(seed):
    state = [seed & M32]

    def imul(a, b):
        return (a * b) & M32

    def rnd():
        a = (state[0] + 0x6D2B79F5) & M32
        state[0] = a
        t = imul(a ^ (a >> 15), 1 | a)
        t = ((t + imul(t ^ (t >> 7), 61 | t)) & M32) ^ t
        return ((t ^ (t >> 14)) & M32) / 4294967296

    return rnd


def generate_map():
    r = mulberry(7341)

    def grid(s):
        gw = math.ceil(W / s) + 2
        gh = math.ceil(H / s) + 2
        g = [r() for _ in range(gw * gh)]

        def f(x, y):
            fx, fy = x / s, y / s
            ix, iy = math.floor(fx), math.floor(fy)
            tx, ty = fx - ix, fy - iy
            sm = lambda t: t * t * (3 - 2 * t)
            a = g[iy * gw + ix]
            b = g[iy * gw + ix + 1]
            c = g[(iy + 1) * gw + ix]
            d = g[(iy + 1) * gw + ix + 1]
            u, v = sm(tx), sm(ty)
            return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v

        return f

    n1, n2, nf, nr = grid(9), grid(4), grid(6), grid(5)
    tiles = [0] * (W * H)
    tint = [0.0] * (W * H)
    for y in range(H):
        for x in range(W):
            dx = (x - W / 2) / (W * .43)
            dy = (y - H / 2) / (H * .43)
            d = math.hypot(dx, dy)
            e = (1 - d) + (n1(x, y) - .5) * .55 + (n2(x, y) - .5) * .25
            t = DEEP if e < .02 else SHAL if e < .13 else SAND if e < .24 else GRAS
            if t == GRAS and nf(x, y) > .52 and e > .3:
                t = WALD
            if t >= GRAS and nr(x, y) > .68 and e > .42:
                t = FELS
            tiles[y * W + x] = t
            tint[y * W + x] = r()
    return tiles, tint


TILES, TINT = generate_map()


def tile(x, y):
    if x < 0 or y < 0 or x >= W or y >= H:
        return DEEP
    return TILES[y * W + x]


def place_objects():
    r = mulberry(99)
    used, out = set(), []

    def near(x, y, t):
        return any(tile(x + i, y + j) == t for j in (-1, 0, 1) for i in (-1, 0, 1))

    def put(kind, n, cond, extra=None):
        tries = c = 0
        while c < n and tries < 6000:
            tries += 1
            x = math.floor(r() * W)
            y = math.floor(r() * H)
            if not cond(x, y) or (x, y) in used:
                continue
            used.add((x, y))
            o = {"kind": kind, "x": x, "y": y}
            if extra:
                o.update(extra(c))
            out.append(o)
            c += 1

    put("quelle", 2, lambda x, y: tile(x, y) == GRAS and not near(x, y, SAND))
    put("hoehle", 1, lambda x, y: tile(x, y) == FELS and near(x, y, GRAS))
    put("palme", 14, lambda x, y: tile(x, y) in (SAND, GRAS) and near(x, y, SAND))
    put("busch", 8, lambda x, y: tile(x, y) == GRAS, lambda c: {"gift": c % 2 == 1})
    put("stock", 22, lambda x, y: tile(x, y) in (WALD, GRAS))
    put("stein", 16, lambda x, y: tile(x, y) in (FELS, SAND))
    put("liane", 12, lambda x, y: tile(x, y) == WALD)
    put("muschel", 12, lambda x, y: tile(x, y) == SAND and near(x, y, SHAL))
    put("flasche", 1, lambda x, y: tile(x, y) == SAND and near(x, y, SHAL) and y > H / 2)
    put("fisch", 7, lambda x, y: tile(x, y) == SHAL and near(x, y, SAND))
    return out


OBJECTS = place_objects()

START = (W // 2, H - 2)
for _y in range(H - 1, 0, -1):
    if tile(W // 2, _y) == SAND:
        START = (W // 2, _y)
        break


# ---------- Höhen ----------
def height(x, y):
    t = tile(x, y)
    k = TINT[y * W + x] if 0 <= x < W and 0 <= y < H else 0
    return {
        DEEP: -1.3,
        SHAL: -0.45,
        SAND: 0.15,
        GRAS: 0.4 + k * 0.06,
        WALD: 0.5 + k * 0.08,
        FELS: 0.95 + k * 0.9,
    }[t]


def world_xy(tx, ty):
    """Mitte einer Kachel in Blender-Koordinaten (Norden = +Y)."""
    return tx - W / 2 + .5, H / 2 - ty - .5


# ---------- Wegfindung (A*, wie in der Simulation) ----------
def walkable(x, y):
    return tile(x, y) >= SHAL


def find_path(start, goal):
    sx, sy = start
    gx, gy = goal
    g = {start: 0.0}
    came = {}
    heap = [(math.hypot(sx - gx, sy - gy), start)]
    done = set()
    while heap:
        _, cur = heapq.heappop(heap)
        if cur == goal:
            path = [cur]
            while cur in came:
                cur = came[cur]
                path.append(cur)
            return path[::-1], g[goal]
        if cur in done:
            continue
        done.add(cur)
        cx, cy = cur
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if not dx and not dy:
                    continue
                nx, ny = cx + dx, cy + dy
                if not walkable(nx, ny):
                    continue
                if dx and dy and (not walkable(cx + dx, cy) or not walkable(cx, cy + dy)):
                    continue
                t = tile(nx, ny)
                cost = g[cur] + (1.414 if dx and dy else 1) * (1.6 if t == SHAL else 1.3 if t == WALD else 1)
                if cost < g.get((nx, ny), 1e9):
                    g[(nx, ny)] = cost
                    came[(nx, ny)] = cur
                    heapq.heappush(heap, (cost + math.hypot(nx - gx, ny - gy), (nx, ny)))
    return None, 1e9


def route_to_spring():
    best = None
    for o in OBJECTS:
        if o["kind"] == "quelle":
            p, c = find_path(START, (o["x"], o["y"]))
            if p and (best is None or c < best[1]):
                best = (p, c, o)
    return best


def ground_z(x, y):
    tx, ty = math.floor(x + W / 2), math.floor(H / 2 - y)
    return max(height(tx, ty), -.25)


def wrap(a):
    return (a + math.pi) % (2 * math.pi) - math.pi


def animate(sc, rob, torso, legs, arms, sun, coll):
    path, _, spring = route_to_spring()
    pts = [world_xy(x, y) for x, y in path]
    # Weg glätten (Chaikin), Endpunkte bleiben
    for _ in range(3):
        n = [pts[0]]
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            n += [(ax * .75 + bx * .25, ay * .75 + by * .25), (ax * .25 + bx * .75, ay * .25 + by * .75)]
        n.append(pts[-1])
        pts = n
    seg = [math.hypot(bx - ax, by - ay) for (ax, ay), (bx, by) in zip(pts, pts[1:])]
    total = sum(seg) - .85  # kurz vor der Quelle stehen bleiben

    def at(d):
        d = max(0.0, min(d, total))
        for (ax, ay), (bx, by), l in zip(pts, pts[1:], seg):
            if d <= l:
                k = d / l if l else 0
                return ax + (bx - ax) * k, ay + (by - ay) * k
            d -= l
        return pts[-1]

    FPS, SPEED = 24, 1.9
    LOOK = 72                                   # sich umschauen
    WALK = int(total / SPEED * FPS)             # laufen
    DRINK = 110                                 # trinken
    HAPPY = 60                                  # freuen
    END = LOOK + WALK + DRINK + HAPPY + 30
    sc.render.fps = FPS
    sc.frame_start, sc.frame_end = 1, END

    # Film-Kamera
    cam_d = bpy.data.cameras.new("Kamera Film")
    cam_d.lens = 32
    cam_d.clip_end = 1000
    fcam = bpy.data.objects.new("Kamera Film", cam_d)
    coll.objects.link(fcam)
    aim = bpy.data.objects.new("Film-Ziel", None)
    coll.objects.link(aim)
    tr = fcam.constraints.new('TRACK_TO')
    tr.target = aim
    tr.track_axis = 'TRACK_NEGATIVE_Z'
    tr.up_axis = 'UP_Y'
    sc.camera = fcam

    def key(ob, path_, f):
        ob.keyframe_insert(path_, frame=f)

    ease = lambda k: k * k * (3 - 2 * k)
    sx, sy = pts[0]
    heading = 0.0               # 0 = schaut nach Süden aufs Meer
    z = ground_z(sx, sy)
    cam_pos = None
    aim_pos = None
    dist = 0.0
    fx, fy = sx, sy
    sun_start = sun.rotation_euler.copy()

    for f in range(1, END + 1):
        lean = 0.0
        arm_fwd = 0.0
        swing = 0.0
        hop = 0.0
        t = f - 1
        if t < LOOK:                                    # Umschauen
            k = t / LOOK
            heading = math.sin(k * math.pi * 2) * .9 * (1 - k * .3)
        elif t < LOOK + WALK:                           # Laufen
            dist = (t - LOOK) / FPS * SPEED
            fx, fy = at(dist)
            ax, ay = at(dist + .8)
            if (ax, ay) != (fx, fy):
                want = math.atan2(ax - fx, -(ay - fy))
                heading += wrap(want - heading) * .18
            swing = math.sin(dist / .5 * math.pi)
            warm = min(1, (t - LOOK) / 12, (LOOK + WALK - t) / 12)
            swing *= warm
        else:
            fx, fy = at(total)
            sxp, syp = world_xy(spring["x"], spring["y"])
            heading += wrap(math.atan2(sxp - fx, -(syp - fy)) - heading) * .2
            d = t - LOOK - WALK
            if d < DRINK:                               # Trinken
                k = ease(min(1, d / 22)) * ease(min(1, (DRINK - d) / 22))
                lean = .62 * k + math.sin(d * .35) * .05 * k
                arm_fwd = -1.0 * k
            elif d < DRINK + HAPPY:                     # Freude: zwei Hüpfer
                h = (d - DRINK) / HAPPY
                hop = abs(math.sin(h * 2 * math.pi)) * .35
                arm_fwd = -2.6 * math.sin(h * math.pi)
        z += (ground_z(fx, fy) - z) * .3
        bob = abs(swing) * .05
        rob.location = (fx, fy, z + bob + hop)
        rob.rotation_euler = (0, 0, heading)
        key(rob, "location", f)
        key(rob, "rotation_euler", f)
        torso.rotation_euler = (lean, 0, 0)
        key(torso, "rotation_euler", f)
        for i, s in enumerate((1, -1)):
            legs[i].rotation_euler = (s * swing * .55, 0, 0)
            arms[i].rotation_euler = (-s * swing * .6 + arm_fwd, 0, 0)
            key(legs[i], "rotation_euler", f)
            key(arms[i], "rotation_euler", f)

        # Kamera: von weit oben heranfahren, dann folgen, am Ende seitlich nah dran
        k_in = ease(min(1, t / 110))
        far, near = Vector((-9, -24, 17)), Vector((-3.5, -6.5, 3.6))
        off = far.lerp(near, k_in)
        if t >= LOOK + WALK:
            k_end = ease(min(1, (t - LOOK - WALK) / 70))
            side = Vector((4.6, -4.2, 2.1))
            side.rotate(Matrix.Rotation(heading, 3, 'Z'))
            off = off.lerp(side, k_end)
            flat = math.hypot(off.x, off.y)
            if flat < 6.0:  # beim Schwenk nicht über den Roboter fliegen
                off.x, off.y = off.x * 6.0 / flat, off.y * 6.0 / flat
        want_c = Vector((fx, fy, z)) + off
        want_a = Vector((fx, fy, z + .75))
        cam_pos = want_c if cam_pos is None else cam_pos.lerp(want_c, .08)
        aim_pos = want_a if aim_pos is None else aim_pos.lerp(want_a, .15)
        fcam.location = cam_pos
        aim.location = aim_pos
        key(fcam, "location", f)
        key(aim, "location", f)

        # Sonne steigt langsam (Morgen -> Vormittag)
        sun.rotation_euler = (sun_start[0] + math.radians(22) * (1 - f / END), sun_start[1], sun_start[2])
        key(sun, "rotation_euler", f)

    # Video-Ausgabe vorbereiten (Strg+F12 rendert den Film)
    r = sc.render
    try:
        r.image_settings.media_type = 'VIDEO'  # Blender 5
    except Exception:
        pass
    try:
        r.image_settings.file_format = 'FFMPEG'
        r.ffmpeg.format = 'MPEG4'
        r.ffmpeg.codec = 'H264'
        r.ffmpeg.constant_rate_factor = 'MEDIUM'
    except Exception:
        pass
    r.filepath = "//insel_film_"
    sc.frame_set(1)


# ======================================================================
#                         Ab hier: nur Blender
# ======================================================================
def build():
    COLL = "Einsame Insel"

    # --- Aufräumen (vorherige Läufe + Standardwürfel) ---
    old = bpy.data.collections.get(COLL)
    if old:
        for ob in list(old.all_objects):
            bpy.data.objects.remove(ob, do_unlink=True)
        bpy.data.collections.remove(old)
    cube = bpy.data.objects.get("Cube")
    if cube and cube.type == 'MESH' and len(cube.data.vertices) == 8:
        bpy.data.objects.remove(cube, do_unlink=True)
    for m in list(bpy.data.meshes):
        if m.users == 0:
            bpy.data.meshes.remove(m)

    coll = bpy.data.collections.new(COLL)
    bpy.context.scene.collection.children.link(coll)
    rng = random.Random(42)

    # --- Materialien ---
    def set_in(node, names, value):
        for n in names:
            if n in node.inputs:
                node.inputs[n].default_value = value
                return

    def mat(name, rgb, rough=.8, emit=0.0, alpha=1.0, metal=0.0):
        m = bpy.data.materials.get("Insel_" + name) or bpy.data.materials.new("Insel_" + name)
        m.use_nodes = True
        p = m.node_tree.nodes.get("Principled BSDF")
        col = (*rgb, 1)
        p.inputs["Base Color"].default_value = col
        p.inputs["Roughness"].default_value = rough
        set_in(p, ["Metallic"], metal)
        if emit:
            set_in(p, ["Emission Color", "Emission"], col)
            set_in(p, ["Emission Strength"], emit)
        if alpha < 1:
            p.inputs["Alpha"].default_value = alpha
            if hasattr(m, "surface_render_method"):
                m.surface_render_method = 'BLENDED'
            if hasattr(m, "blend_method"):
                try:
                    m.blend_method = 'BLEND'
                except Exception:
                    pass
        m.diffuse_color = (*rgb, alpha)
        return m

    def hexc(h):
        h = h.lstrip('#')
        # sRGB -> linear, damit die Farben wie in der Simulation aussehen
        def lin(c):
            c /= 255
            return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4
        return tuple(lin(int(h[i:i + 2], 16)) for i in (0, 2, 4))

    M = {
        "meeresgrund": mat("Meeresgrund", hexc('#1d5560'), .9),
        "flach": mat("Flachwasserboden", hexc('#c9b98a'), .9),
        "sand": mat("Sand", hexc('#f0d59c'), .95),
        "gras": mat("Gras", hexc('#7cbf5a'), .9),
        "gras2": mat("Gras dunkel", hexc('#6fb04f'), .9),
        "wald": mat("Waldboden", hexc('#3f8a45'), .9),
        "fels": mat("Fels", hexc('#9a948a'), .85),
        "erde": mat("Erde", hexc('#7a5a3a'), .95),
        "wasser": mat("Wasser", hexc('#1f8fa0'), .05, alpha=.55),
        "stamm": mat("Palmenstamm", hexc('#8b5a2b'), .9),
        "blatt": mat("Palmblatt", hexc('#2f8f3a'), .7),
        "nuss": mat("Kokosnuss", hexc('#6b4423'), .8),
        "busch": mat("Busch", hexc('#2e7a3a'), .8),
        "rot": mat("Rote Beere", hexc('#e03b4a'), .4),
        "blau": mat("Blaue Beere", hexc('#5160d6'), .4),
        "holz": mat("Holz", hexc('#7a5230'), .9),
        "stein": mat("Stein", hexc('#bdb7ad'), .8),
        "liane": mat("Liane", hexc('#5fbf4a'), .7),
        "muschel": mat("Muschel", hexc('#ffd7c2'), .4),
        "quelle": mat("Quellwasser", hexc('#7fd8f2'), .05, emit=.4),
        "hoehle": mat("Höhle", hexc('#1a1613'), 1),
        "glas": mat("Flaschenglas", hexc('#96dcbe'), .1, alpha=.7),
        "kork": mat("Korken", hexc('#c9a46b'), .9),
        "fisch": mat("Fisch", hexc('#ffb36b'), .5),
        "baum": mat("Laub", hexc('#2a6e34'), .8),
        "robo": mat("Roboter weiß", hexc('#eef3f4'), .35),
        "robo2": mat("Roboter dunkel", hexc('#33464b'), .5, metal=.3),
        "auge": mat("Roboter-Auge", hexc('#3ee6ff'), .2, emit=8),
        "koralle": mat("Antenne", hexc('#ff6b4a'), .4, emit=2),
    }

    # --- kleine Mesh-Werkzeuge ---
    def new_mesh(name, mats, build_fn):
        me = bpy.data.meshes.new(name)
        bm = bmesh.new()
        build_fn(bm)
        bm.to_mesh(me)
        bm.free()
        for m in mats:
            me.materials.append(m)
        return me

    def add(bm, kind, mi, scale=(1, 1, 1), loc=(0, 0, 0), rot=None, **kw):
        if kind == "cube":
            res = bmesh.ops.create_cube(bm, size=1)
        elif kind == "sphere":
            res = bmesh.ops.create_uvsphere(bm, u_segments=kw.get("seg", 16), v_segments=kw.get("rings", 8), radius=.5)
        elif kind == "ico":
            res = bmesh.ops.create_icosphere(bm, subdivisions=kw.get("sub", 2), radius=.5)
        elif kind == "cone":
            res = bmesh.ops.create_cone(bm, cap_ends=True, segments=kw.get("seg", 12),
                                        radius1=kw.get("r1", .5), radius2=kw.get("r2", .5), depth=1)
        verts = res["verts"]
        faces = {f for v in verts for f in v.link_faces}
        for f in faces:
            f.material_index = mi
            f.smooth = kind in ("sphere", "ico") and kw.get("smooth", True)
        bmesh.ops.scale(bm, vec=Vector(scale), verts=verts)
        if rot:
            for axis, ang in rot:
                bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(ang, 3, axis), verts=verts)
        bmesh.ops.translate(bm, vec=Vector(loc), verts=verts)
        return verts

    def inst(me, name, loc, rot_z=0.0, scale=1.0):
        ob = bpy.data.objects.new(name, me)
        ob.location = loc
        ob.rotation_euler[2] = rot_z
        ob.scale = (scale, scale, scale)
        coll.objects.link(ob)
        return ob

    # --- Gelände: Kachel für Kachel, wie in der Simulation ---
    top_mat = {DEEP: 0, SHAL: 1, SAND: 2, GRAS: 3, WALD: 5, FELS: 6}
    side_mat = {DEEP: 0, SHAL: 1, SAND: 2, GRAS: 7, WALD: 7, FELS: 6}

    def terrain(bm):
        for ty in range(H):
            for tx in range(W):
                t = tile(tx, ty)
                h = height(tx, ty)
                x0, y1 = tx - W / 2, H / 2 - ty
                x1, y0 = x0 + 1, y1 - 1
                vs = [bm.verts.new(p) for p in ((x0, y0, h), (x1, y0, h), (x1, y1, h), (x0, y1, h))]
                f = bm.faces.new(vs)
                mi = top_mat[t]
                if t == GRAS and TINT[ty * W + tx] > .5:
                    mi = 4
                f.material_index = mi
                # Seitenwände zu tieferen Nachbarn
                for nx, ny, a, b in ((tx, ty + 1, (x0, y0), (x1, y0)), (tx + 1, ty, (x1, y0), (x1, y1)),
                                     (tx, ty - 1, (x1, y1), (x0, y1)), (tx - 1, ty, (x0, y1), (x0, y0))):
                    nh = height(nx, ny) if 0 <= nx < W and 0 <= ny < H else -1.3
                    if nh < h - 1e-4:
                        sv = [bm.verts.new((a[0], a[1], nh)), bm.verts.new((b[0], b[1], nh)),
                              bm.verts.new((b[0], b[1], h)), bm.verts.new((a[0], a[1], h))]
                        bm.faces.new(sv).material_index = side_mat[t]
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)

    land = new_mesh("Inselgelände", [M["meeresgrund"], M["flach"], M["sand"], M["gras"], M["gras2"],
                                       M["wald"], M["fels"], M["erde"]], terrain)
    inst(land, "Insel", (0, 0, 0))

    # Meer
    def sea(bm):
        add(bm, "cube", 0, scale=(400, 400, .02), loc=(0, 0, -.06))
    inst(new_mesh("Meer", [M["wasser"]], sea), "Meer", (0, 0, 0))

    def seabed(bm):
        add(bm, "cube", 0, scale=(400, 400, .02), loc=(0, 0, -1.32))
    inst(new_mesh("Meeresboden", [M["meeresgrund"]], seabed), "Meeresboden", (0, 0, 0))

    # --- Formen für die Objekte ---
    def palm(bm):
        x = z = 0.0
        for i in range(8):
            dx = .025 * (i + 1) ** 1.3
            add(bm, "cone", 0, scale=(1, 1, .36), loc=(x + dx / 2, 0, z + .17), r1=.1 - i * .006, r2=.095 - i * .006, seg=10)
            x += dx
            z += .3
        top = (x, 0, z)
        for i in range(7):
            ang = i * 2 * math.pi / 7
            v = add(bm, "sphere", 1, scale=(1.5, .38, .07), loc=(.7, 0, 0), seg=12, rings=6)
            bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(.45, 3, 'Y'), verts=v)
            bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(ang, 3, 'Z'), verts=v)
            bmesh.ops.translate(bm, vec=Vector(top), verts=v)
        for i in range(3):
            a = i * 2.1
            add(bm, "sphere", 2, scale=(.2, .2, .22), loc=(top[0] + math.cos(a) * .14, math.sin(a) * .14, top[2] - .14), seg=10, rings=6)

    palm_me = new_mesh("Palme", [M["stamm"], M["blatt"], M["nuss"]], palm)

    def bush(berry_mi):
        def f(bm):
            add(bm, "ico", 0, scale=(.85, .85, .6), loc=(0, 0, .25), sub=2)
            for i in range(6):
                a = i * 1.7
                add(bm, "sphere", 1, scale=(.12, .12, .12), loc=(math.cos(a) * .36, math.sin(a) * .36, .3 + (i % 2) * .12), seg=8, rings=5)
        return f

    bush_safe = new_mesh("Busch rot", [M["busch"], M["rot"]], bush(1))
    bush_bad = new_mesh("Busch blau", [M["busch"], M["blau"]], bush(1))

    stick_me = new_mesh("Stock", [M["holz"]], lambda bm: add(bm, "cone", 0, scale=(1, 1, .9), r1=.05, r2=.04,
                                                             rot=[('Y', math.pi / 2)], loc=(0, 0, .05), seg=6))
    stone_me = new_mesh("Stein", [M["stein"]], lambda bm: add(bm, "ico", 0, scale=(.5, .38, .26), loc=(0, 0, .08), sub=1, smooth=False))
    liane_me = new_mesh("Liane", [M["liane"]], lambda bm: [add(bm, "cone", 0, scale=(1, 1, .7), r1=.025, r2=.025,
                                                               rot=[('Y', math.pi / 2), ('Z', i * .7)], loc=(0, 0, .04), seg=5) for i in range(3)])
    shell_me = new_mesh("Muschel", [M["muschel"]], lambda bm: add(bm, "sphere", 0, scale=(.3, .26, .12), loc=(0, 0, .02), seg=10, rings=6))

    def spring(bm):
        add(bm, "cone", 0, scale=(1, 1, .04), r1=.55, r2=.55, loc=(0, 0, .02), seg=24)
        for i in range(10):
            a = i * 2 * math.pi / 10
            add(bm, "ico", 1, scale=(.22, .18, .16), loc=(math.cos(a) * .62, math.sin(a) * .5, .05), sub=1, smooth=False)

    spring_me = new_mesh("Quelle", [M["quelle"], M["stein"]], spring)

    def cave(bm):
        add(bm, "sphere", 0, scale=(1.1, .5, 1.1), loc=(0, -.45, 0), seg=16, rings=8)

    cave_me = new_mesh("Höhle", [M["hoehle"]], cave)

    def bottle(bm):
        add(bm, "cone", 0, scale=(1, 1, .5), r1=.12, r2=.12, rot=[('Y', math.pi / 2)], loc=(0, 0, .12), seg=12)
        add(bm, "cone", 0, scale=(1, 1, .18), r1=.12, r2=.05, rot=[('Y', math.pi / 2)], loc=(.33, 0, .12), seg=12)
        add(bm, "cone", 1, scale=(1, 1, .08), r1=.05, r2=.05, rot=[('Y', math.pi / 2)], loc=(.45, 0, .12), seg=8)

    bottle_me = new_mesh("Flaschenpost", [M["glas"], M["kork"]], bottle)

    def fish(bm):
        add(bm, "sphere", 0, scale=(.4, .14, .14), seg=10, rings=6)
        add(bm, "cone", 0, scale=(1, 1, .14), r1=.12, r2=.0, rot=[('Y', -math.pi / 2)], loc=(-.25, 0, 0), seg=4)

    fish_me = new_mesh("Fisch", [M["fisch"]], fish)

    def tree(bm):
        add(bm, "cone", 0, scale=(1, 1, .7), r1=.1, r2=.08, loc=(0, 0, .35), seg=8)
        add(bm, "ico", 1, scale=(1.1, 1.1, 1.0), loc=(0, 0, 1.05), sub=2)
        add(bm, "ico", 1, scale=(.7, .7, .65), loc=(.25, .15, 1.45), sub=1)

    tree_me = new_mesh("Laubbaum", [M["stamm"], M["baum"]], tree)

    # --- Objekte aus der Simulation aufstellen ---
    for o in OBJECTS:
        x, y = world_xy(o["x"], o["y"])
        z = height(o["x"], o["y"])
        rz = rng.uniform(0, 2 * math.pi)
        k = o["kind"]
        if k == "palme":
            inst(palm_me, "Palme", (x, y, z), rz, rng.uniform(.9, 1.15))
        elif k == "busch":
            inst(bush_bad if o.get("gift") else bush_safe, "Beerenbusch (giftig)" if o.get("gift") else "Beerenbusch", (x, y, z), rz)
        elif k == "stock":
            inst(stick_me, "Stock", (x + rng.uniform(-.2, .2), y + rng.uniform(-.2, .2), z), rz)
        elif k == "stein":
            inst(stone_me, "Stein", (x, y, z), rz, rng.uniform(.8, 1.3))
        elif k == "liane":
            inst(liane_me, "Liane", (x, y, z), rz)
        elif k == "muschel":
            inst(shell_me, "Muschel", (x, y, z), rz)
        elif k == "quelle":
            inst(spring_me, "Quelle", (x, y, z), 0)
        elif k == "hoehle":
            inst(cave_me, "Höhle", (x, y, z - .3), 0)
        elif k == "flasche":
            inst(bottle_me, "Flaschenpost", (x, y, z), rz)
        elif k == "fisch":
            for i in range(3):
                inst(fish_me, "Fisch", (x + rng.uniform(-.4, .4), y + rng.uniform(-.4, .4), -.28), rng.uniform(0, 6.3), .8)

    # Wald: ein paar Laubbäume auf Waldkacheln
    taken = {(o["x"], o["y"]) for o in OBJECTS}
    for ty in range(H):
        for tx in range(W):
            if tile(tx, ty) == WALD and (tx, ty) not in taken and rng.random() < .3:
                x, y = world_xy(tx, ty)
                inst(tree_me, "Laubbaum", (x + rng.uniform(-.25, .25), y + rng.uniform(-.25, .25), height(tx, ty)),
                     rng.uniform(0, 6.3), rng.uniform(.8, 1.25))

    # --- Der Roboter (mit beweglichen Beinen und Armen) ---
    def part(name, mats, fn, parent, loc):
        ob = bpy.data.objects.new(name, new_mesh(name, mats, fn))
        ob.parent = parent
        ob.location = loc
        coll.objects.link(ob)
        bev = ob.modifiers.new("Abrunden", 'BEVEL')
        bev.width = .035
        bev.segments = 3
        bev.limit_method = 'ANGLE'
        return ob

    def torso_fn(bm):  # Ursprung in der Hüfte (z = 0.22)
        add(bm, "cube", 0, scale=(.5, .4, .45), loc=(0, 0, .23))          # Körper
        add(bm, "cube", 0, scale=(.62, .5, .42), loc=(0, 0, .73))         # Kopf
        add(bm, "cube", 2, scale=(.4, .04, .12), loc=(0, -.26, .78))      # Auge (vorne = -Y)
        add(bm, "cone", 1, scale=(1, 1, .25), r1=.025, r2=.025, loc=(0, 0, 1.06), seg=6)  # Antenne
        add(bm, "sphere", 3, scale=(.12, .12, .12), loc=(0, 0, 1.2), seg=10, rings=6)

    sx, sy = world_xy(*START)
    rob = bpy.data.objects.new("KI-Roboter", None)
    rob.empty_display_size = .4
    rob.location = (sx, sy, height(*START))
    coll.objects.link(rob)
    robo_mats = [M["robo"], M["robo2"], M["auge"], M["koralle"]]
    torso = part("Roboter Körper", robo_mats, torso_fn, rob, (0, 0, .22))
    legs, arms = [], []
    for s, side in ((-1, "links"), (1, "rechts")):
        legs.append(part("Bein " + side, [M["robo2"]], lambda bm: add(bm, "cube", 0, scale=(.14, .16, .22), loc=(0, 0, -.11)), rob, (s * .14, 0, .22)))
        arms.append(part("Arm " + side, [M["robo2"]], lambda bm: add(bm, "cube", 0, scale=(.1, .12, .36), loc=(0, 0, -.18)), torso, (s * .32, 0, .46)))

    # kleines Licht im Auge
    ld = bpy.data.lights.new("Augenlicht", 'POINT')
    ld.energy = 15
    ld.color = (.25, .9, 1)
    lo = bpy.data.objects.new("Augenlicht", ld)
    lo.parent = torso
    lo.location = (0, -.6, .78)
    coll.objects.link(lo)

    # --- Licht, Himmel, Kamera ---
    sun_d = bpy.data.lights.new("Sonne", 'SUN')
    sun_d.energy = 3.5
    sun_d.angle = math.radians(3)
    sun = bpy.data.objects.new("Sonne", sun_d)
    sun.rotation_euler = (math.radians(48), 0, math.radians(35))
    coll.objects.link(sun)

    world = bpy.context.scene.world or bpy.data.worlds.new("Welt")
    bpy.context.scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (*hexc('#9fd3e6'), 1)
        bg.inputs[1].default_value = .8

    target = bpy.data.objects.new("Kamera-Ziel", None)
    target.location = (0, 2, 0)
    coll.objects.link(target)
    cam_d = bpy.data.cameras.new("Kamera")
    cam_d.lens = 32
    cam_d.clip_end = 1000
    cam = bpy.data.objects.new("Kamera", cam_d)
    cam.location = (0, -50, 38)
    coll.objects.link(cam)
    tr = cam.constraints.new('TRACK_TO')
    tr.target = target
    tr.track_axis = 'TRACK_NEGATIVE_Z'
    tr.up_axis = 'UP_Y'

    # Nahaufnahme-Kamera am Roboter
    cam2_d = bpy.data.cameras.new("Kamera Roboter")
    cam2_d.lens = 30
    cam2 = bpy.data.objects.new("Kamera Roboter", cam2_d)
    cam2.location = (sx - 2.4, sy - 6.5, height(*START) + 2.4)
    coll.objects.link(cam2)
    tr2 = cam2.constraints.new('TRACK_TO')
    tr2.target = rob
    tr2.track_axis = 'TRACK_NEGATIVE_Z'
    tr2.up_axis = 'UP_Y'

    sc = bpy.context.scene
    sc.camera = cam
    if ANIMATION:
        animate(sc, rob, torso, legs, arms, sun, coll)
    sc.render.resolution_x, sc.render.resolution_y = 1920, 1080
    for eng in ('BLENDER_EEVEE_NEXT', 'BLENDER_EEVEE'):
        try:
            sc.render.engine = eng
            break
        except TypeError:
            pass
    try:
        sc.view_settings.view_transform = 'AgX'
    except TypeError:
        pass

    print("Insel fertig: %d Objekte" % len(coll.objects))
    if ANIMATION:
        print("Animation: %d Bilder (%.1f Sekunden)" % (sc.frame_end, sc.frame_end / sc.render.fps))


if bpy is not None:
    build()
