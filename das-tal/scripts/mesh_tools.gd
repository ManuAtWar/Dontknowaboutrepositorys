class_name MeshTools
## Baut weiche, einfache Formen: Schlaeuche aus Ringen, Felsen, Blattwolken.

## rings: Array aus [Mittelpunkt, Radius x, Radius z, Farbe]
static func loft(st: SurfaceTool, rings: Array, seg := 10, basis := Basis(), at := Vector3.ZERO, group := 0) -> void:
	st.set_smooth_group(group)
	var r0 := 0.001
	for q: Array in rings:
		r0 = maxf(r0, float(q[1]))
	var turns := maxf(1.0, roundf(TAU * r0 / 0.55)) # so oft laeuft die Rinde herum
	var v := 0.0
	for i in rings.size() - 1:
		var v0 := v
		v += (rings[i][0] as Vector3).distance_to(rings[i + 1][0]) * turns / (TAU * r0) * 0.7
		var a: Array = rings[i]
		var b: Array = rings[i + 1]
		for s in seg:
			var p: Array[Vector3] = []
			for q: Array in [[a, s], [b, s], [b, s + 1], [a, s + 1]]:
				var r: Array = q[0]
				var w: float = TAU * float(int(q[1]) % seg) / seg
				p.append(at + basis * ((r[0] as Vector3) + Vector3(cos(w) * float(r[1]), 0, sin(w) * float(r[2]))))
			var cs := [a[3], b[3], b[3], a[3]]
			var uv := [Vector2(float(s) / seg * turns, v0), Vector2(float(s) / seg * turns, v), Vector2(float(s + 1) / seg * turns, v), Vector2(float(s + 1) / seg * turns, v0)]
			for k: int in [0, 2, 1, 0, 3, 2]:
				st.set_color(cs[k])
				st.set_uv(uv[k])
				st.add_vertex(p[k])

## Gewachsener Ast: durchgehender Schlauch durch alle Punkte, leicht knorrig. root: Wurzelansatz am ersten Ende
static func branch(st: SurfaceTool, pts: Array, radii: Array, col: Color, seg: int, seed_: int, root := 0.0) -> void:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = 1.0
	st.set_smooth_group(0)
	# weiche Kurve durch die Punkte
	var ps: Array[Vector3] = []
	var rs: Array[float] = []
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var pre: Vector3 = pts[i - 1] if i > 0 else a * 2.0 - b
		var post: Vector3 = pts[i + 2] if i + 2 < pts.size() else b * 2.0 - a
		var cnt := clampi(int(a.distance_to(b) / 0.16), 2, 12)
		for k in cnt:
			ps.append(a.cubic_interpolate(b, pre, post, float(k) / cnt))
			rs.append(lerpf(radii[i], radii[i + 1], float(k) / cnt))
	ps.append(pts[-1])
	rs.append(radii[-1])
	var big: float = radii[0]
	var turns := maxf(1.0, roundf(TAU * big / 0.55))
	var rings: Array[PackedVector3Array] = []
	var vs := PackedFloat32Array()
	var len_ := 0.0
	var x := Vector3.RIGHT
	for i in ps.size():
		var y := (ps[mini(i + 1, ps.size() - 1)] - ps[maxi(i - 1, 0)]).normalized()
		x = (x - y * x.dot(y)).normalized()
		var z := x.cross(y)
		if i:
			len_ += ps[i].distance_to(ps[i - 1])
		vs.append(len_ * turns / (TAU * big) * 0.7)
		var ring := PackedVector3Array()
		var flare := root * exp(-maxf(len_ - 0.45, 0.0) * 5.0)
		for s in seg:
			var w := TAU * s / seg
			var o := x * cos(w) + z * sin(w)
			var r := rs[i] * (1.0 + n.get_noise_3dv(ps[i] * 1.1 + o * 1.3) * 0.16 + flare * (0.25 + 0.75 * maxf(0.0, cos(w * 5.0 + seed_))))
			ring.append(ps[i] + o * r)
		rings.append(ring)
	for i in ps.size() - 1:
		for s in seg:
			var s1 := (s + 1) % seg
			var q := [rings[i][s], rings[i + 1][s], rings[i + 1][s1], rings[i][s1]]
			var uv := [Vector2(float(s) / seg * turns, vs[i]), Vector2(float(s) / seg * turns, vs[i + 1]), Vector2(float(s + 1) / seg * turns, vs[i + 1]), Vector2(float(s + 1) / seg * turns, vs[i])]
			for k: int in [0, 2, 1, 0, 3, 2]:
				st.set_color(col)
				st.set_uv(uv[k])
				st.add_vertex(q[k])

static func tube(st: SurfaceTool, from: Vector3, to: Vector3, r0: float, r1: float, col: Color, seg := 7, col2 := Color(-1, 0, 0)) -> void:
	var y := (to - from).normalized()
	var x := y.cross(Vector3(0.13, 0.05, 1)).normalized()
	var l := from.distance_to(to)
	var c2 := col if col2.r < 0 else col2
	loft(st, [[Vector3.ZERO, r0, r0, col], [Vector3(0, l, 0), r1, r1, c2]], seg, Basis(x, y, x.cross(y)), from)

## Glied mit runden Enden entlang -y
static func limb(st: SurfaceTool, prof: Array, col: Color, seg := 10, squash := 1.0) -> void:
	var r := []
	var f: Array = prof[0]
	var l: Array = prof[-1]
	for k in 4:
		var a := PI / 2 * (1.0 - k / 3.0)
		r.append([Vector3(0, float(f[0]) + sin(a) * float(f[1]), 0), maxf(cos(a) * float(f[1]), 0.001), maxf(cos(a) * float(f[1]) * squash, 0.001), col])
	for p: Array in prof.slice(1, -1):
		r.append([Vector3(0, p[0], p[2] if p.size() > 2 else 0.0), p[1], float(p[1]) * squash, col])
	for k in 4:
		var a := PI / 2 * k / 3.0
		r.append([Vector3(0, float(l[0]) - sin(a) * float(l[1]), 0), maxf(cos(a) * float(l[1]), 0.001), maxf(cos(a) * float(l[1]) * squash, 0.001), col])
	r.reverse()
	loft(st, r, seg)

static func ball(st: SurfaceTool, c: Vector3, r: Vector3, col: Color, seg := 12, rows := 8, basis := Basis()) -> void:
	var rg := []
	for i in rows + 1:
		var a := -PI / 2 + PI * i / rows
		rg.append([Vector3(0, sin(a) * r.y, 0), maxf(cos(a) * r.x, 0.0005), maxf(cos(a) * r.z, 0.0005), col])
	loft(st, rg, seg, basis, c)

static func begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

static func done(st: SurfaceTool, mat: Material, into: ArrayMesh = null) -> ArrayMesh:
	st.index()
	st.generate_normals()
	var m := st.commit(into) if into else st.commit()
	m.surface_set_material(m.get_surface_count() - 1, mat)
	return m

static func rock(seed_: int, col: Color, mat: Material, flat := 0.7, seg := 24, rows := 16) -> ArrayMesh:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = 0.55
	var c := FastNoiseLite.new()
	c.seed = seed_ + 9
	c.noise_type = FastNoiseLite.TYPE_CELLULAR
	c.frequency = 0.7
	var st := begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var planes: Array[Vector3] = []
	for i in 11:
		planes.append(Vector3(rng.randfn(), rng.randfn() * 0.7, rng.randfn()).normalized())
	var pt := func(i: int, s: int) -> Vector3:
		var a := -PI / 2 + PI * i / rows
		var w := TAU * (s % seg) / seg
		var d := Vector3(cos(a) * cos(w), sin(a), cos(a) * sin(w))
		var q := 1.0 + n.get_noise_3dv(d * 1.6) * 0.75 + c.get_noise_3dv(d * 1.5) * 0.28
		var v := Vector3(d.x, d.y * flat, d.z) * q
		for pl: Vector3 in planes: # Bruchflaechen
			var over := v.dot(pl) - 0.66
			if over > 0:
				v -= pl * over * 0.9
		return v
	st.set_smooth_group(-1) # kantig
	for i in rows:
		for s in seg:
			var p := [pt.call(i, s), pt.call(i + 1, s), pt.call(i + 1, s + 1), pt.call(i, s + 1)]
			for k: int in [0, 2, 1, 0, 3, 2]:
				var v: Vector3 = p[k]
				st.set_color(col * (0.78 + 0.3 * clampf(v.y + 0.4, 0, 1) + n.get_noise_3dv(v * 4.0) * 0.22))
				st.add_vertex(v)
	return done(st, mat)

## Blattkarten in einer Wolke aus Ellipsoiden, Normalen zeigen vom Zentrum weg
static func leaf_cloud(st: SurfaceTool, blobs: Array, cards: int, size: float, c0: Color, c1: Color, rng: RandomNumberGenerator, flat := 0.35) -> void:
	st.set_smooth_group(0)
	for b: Array in blobs:
		var o: Vector3 = b[0]
		var r: Vector3 = b[1]
		for i in cards:
			var d := Vector3(rng.randfn(), rng.randfn() * 0.8 + 0.15, rng.randfn()).normalized()
			var p := o + d * r * (0.55 + 0.45 * sqrt(rng.randf()))
			var nrm := (d * Vector3(1.0 / r.x, 1.0 / r.y, 1.0 / r.z)).normalized().lerp(Vector3.UP, 0.35).normalized()
			var face := nrm.lerp(Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized(), 0.55 - flat * 0.5).normalized()
			var x := face.cross(Vector3(0.1, 0.3, 1).rotated(Vector3.UP, rng.randf() * TAU)).normalized()
			var y := x.cross(face).normalized()
			var s := size * rng.randf_range(0.75, 1.25)
			var h := clampf((p.y - o.y) / r.y * 0.5 + 0.5, 0, 1)
			var col := c0.lerp(c1, h * 0.8 + rng.randf() * 0.2)
			col.a = 1.0
			var q := [p - x * s - y * s, p + x * s - y * s, p + x * s + y * s, p - x * s + y * s]
			var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(col)
				st.set_uv(uv[k])
				st.set_normal(nrm)
				st.add_vertex(q[k])
