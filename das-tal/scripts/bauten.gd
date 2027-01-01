class_name Bauten
## Formen fuer Werkzeuge und Bauwerke der ersten Epoche.

const HOLZ := Color(0.38, 0.29, 0.21)
const HELL := Color(0.66, 0.53, 0.36)
const HALM := Color(0.72, 0.58, 0.33)

static func _node(mesh: Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	return m

## Kuppel aus zusammengenaehten Fellen: Haut und darueber die Haare in Schalen
static func _fellkuppel(bogen: Callable, haut: Color) -> Array:
	const SP := 84
	const RE := 26
	var vs := PackedVector3Array(); var ns := PackedVector3Array(); var cs := PackedColorArray()
	var u1 := PackedVector2Array(); var u2 := PackedVector2Array(); var idx := PackedInt32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var toene := []
	for i in 40:
		toene.append(haut.lightened(0.16).lerp(Color(0.52, 0.38, 0.25), rng.randf()) * rng.randf_range(0.62, 0.95))
	for k in RE + 1:
		for i in SP + 1:
			var a := PI / 2 + 0.47 + (TAU - 0.94) * i / SP
			var u := lerpf(0.11, 1.0, float(k) / RE)
			var p: Vector3 = bogen.call(a, u, 0.165)
			var bahn := u * 4.0 # vier Reihen Felle, versetzt wie Schindeln
			var reihe := mini(int(bahn), 3)
			var platz := float(i) / SP * (9.0 - 2.0 * reihe) + 0.5 * reihe
			var naht := minf(minf(bahn - reihe, 1.0) * 1.0, minf(fposmod(platz, 1.0), 1.0 - fposmod(platz, 1.0)) * 2.2)
			var wulst := sin(clampf(naht * 2.2, 0.0, 1.0) * PI * 0.5) * 0.035 + (1.0 - fposmod(bahn, 1.0)) * 0.030
			var da: Vector3 = (bogen.call(a + 0.01, u, 0.165) as Vector3) - p
			var du: Vector3 = (bogen.call(a, minf(u + 0.01, 1.0), 0.165) as Vector3) - (bogen.call(a, maxf(u - 0.01, 0.0), 0.165) as Vector3)
			var nn := du.cross(da).normalized() if u < 0.98 else Vector3.UP
			vs.append(p + nn * wulst)
			ns.append(nn)
			var c: Color = toene[(int(platz) * 7 + reihe * 11) % 40] * lerpf(0.72, 1.0, clampf(naht * 3.0, 0.0, 1.0))
			c.a = 0.75 + 0.25 * sin(platz * 5.0 + reihe)
			if i == 0 or i == SP or k == 0:
				c.a *= 0.6
			cs.append(c)
			u1.append(Vector2(p.x * 0.25 + 0.5, p.y * 0.25 + 0.5))
			u2.append(Vector2(p.z * 0.5, 0))
	for k in RE:
		for i in SP:
			var q := k * (SP + 1) + i
			idx.append_array([q, q + 1, q + SP + 1, q + 1, q + SP + 2, q + SP + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs; arr[Mesh.ARRAY_NORMAL] = ns; arr[Mesh.ARRAY_COLOR] = cs; arr[Mesh.ARRAY_TEX_UV] = u1; arr[Mesh.ARRAY_TEX_UV2] = u2; arr[Mesh.ARRAY_INDEX] = idx
	var out := []
	for i in 2:
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.surface_set_material(0, Human.fell_lage(0.0, Color.WHITE, 2.6, 3.4, 0.0) if i == 0 else Human.lagen(Color.WHITE, 2.6, 3.4, 0.0))
		out.append(_node(m))
	out[1].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out

static func _spike(st: SurfaceTool, a: Vector3, b: Vector3, r: float, seed_: int) -> void:
	var c := a.lerp(b, 0.82)
	MeshTools.branch(st, [a, a.lerp(c, 0.5), c], [r, r * 0.95, r * 0.8], HOLZ, 7, seed_)
	MeshTools.tube(st, c, b, r * 0.8, 0.003, HELL, 7)

## Werkzeuge liegen entlang +z, der Griff im Ursprung
static func tool_(kind: String, w: World) -> Node3D:
	var n := Node3D.new()
	var st := MeshTools.begin()
	match kind:
		"speer":
			_spike(st, Vector3(0, 0, -0.85), Vector3(0, 0, 1.05), 0.016, 3)
			n.add_child(_node(MeshTools.done(st, w.rinde)))
		"pfeil": # Nocke im Ursprung, Steinspitze, drei Federn
			MeshTools.branch(st, [Vector3.ZERO, Vector3(0.0015, 0, 0.3), Vector3(0, 0, 0.585)], [0.0042, 0.0045, 0.0042], HELL * 0.8, 6, 7)
			for k in 3:
				MeshTools.ball(st, Vector3(0, 0, 0.560 + k * 0.008), Vector3(0.0062, 0.0062, 0.0045), HALM * 0.7, 6, 4)
			n.add_child(_node(MeshTools.done(st, w.rinde)))
			st = MeshTools.begin()
			st.set_smooth_group(0)
			for f in 3:
				var o := Vector3(cos(TAU * f / 3.0), sin(TAU * f / 3.0), 0)
				var c := Color(0.62, 0.56, 0.48) if f else Color(0.86, 0.82, 0.74)
				for t: Array in [[o * 0.004 + Vector3(0, 0, 0.018), o * 0.021 + Vector3(0, 0, 0.012), o * 0.017 + Vector3(0, 0, 0.075)], [o * 0.004 + Vector3(0, 0, 0.018), o * 0.017 + Vector3(0, 0, 0.075), o * 0.004 + Vector3(0, 0, 0.115)]]:
					for q: Vector3 in t:
						st.set_color(c)
						st.set_uv(Vector2.ZERO)
						st.add_vertex(q)
			var two := w.vcol.duplicate() as StandardMaterial3D
			two.cull_mode = BaseMaterial3D.CULL_DISABLED
			n.add_child(_node(MeshTools.done(st, two)))
			var tip := _node(MeshTools.rock(3, Color(0.30, 0.29, 0.28), w.fels, 1.3))
			tip.scale = Vector3(0.0035, 0.0095, 0.024)
			tip.position = Vector3(0, 0, 0.600)
			n.add_child(tip)
		"axt":
			MeshTools.branch(st, [Vector3(0, 0, -0.10), Vector3(0.004, 0, 0.18), Vector3(0, 0, 0.46)], [0.016, 0.015, 0.019], HOLZ, 8, 5)
			for k in 5:
				MeshTools.ball(st, Vector3(0, 0, 0.365 + k * 0.014), Vector3(0.026, 0.026, 0.007), HALM, 10, 5)
			n.add_child(_node(MeshTools.done(st, w.rinde)))
			var head := _node(MeshTools.rock(5, Color(0.36, 0.35, 0.34), w.fels, 1.5))
			head.scale = Vector3(0.024, 0.085, 0.045)
			head.position = Vector3(0, -0.045, 0.395)
			n.add_child(head)
		"fackel":
			MeshTools.branch(st, [Vector3(0, 0, -0.10), Vector3(0, 0.004, 0.2), Vector3(0, 0, 0.45)], [0.015, 0.016, 0.018], HOLZ, 8, 6)
			MeshTools.ball(st, Vector3(0, 0, 0.47), Vector3(0.036, 0.036, 0.075), Color(0.16, 0.10, 0.06), 10, 7)
			n.add_child(_node(MeshTools.done(st, w.rinde)))
	return n

## Vorschau und fertiges Bauwerk; vorn ist +z
static func build(kind: String, w: World) -> Node3D:
	if kind in Survival.STUECKE:
		return Survival.Bauern.Stueck.vorschau(kind, w)
	if kind == "acker":
		return Survival.Bauern.acker_vorschau()
	var n := Node3D.new()
	if kind == "mahlstein":
		var unten := _node(MeshTools.rock(41, Color(0.47, 0.44, 0.40), w.fels, 0.35))
		unten.scale = Vector3(0.44, 0.17, 0.30)
		unten.position.y = 0.12
		n.add_child(unten)
		var oben := _node(MeshTools.rock(43, Color(0.40, 0.38, 0.36), w.fels, 0.25))
		oben.scale = Vector3(0.10, 0.065, 0.17)
		oben.position = Vector3(0.05, 0.325, 0)
		n.add_child(oben)
		var ms := MeshTools.begin()
		MeshTools.ball(ms, Vector3(-0.17, 0.27, 0.02), Vector3(0.11, 0.022, 0.12), Color(0.85, 0.78, 0.62), 12, 4)
		n.add_child(_node(MeshTools.done(ms, w.vcol)))
		return n
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var st := MeshTools.begin()
	match kind:
		"huette": # Stangen im Kreis, darueber Lagen aus Gras, vorn offen
			var top := Vector3(0, 2.25, -0.1)
			for i in 11:
				var a := PI / 2 + 0.52 + (TAU - 1.04) * i / 10.0
				var f := Vector3(cos(a) * 1.55, -0.15, sin(a) * 1.55)
				MeshTools.branch(st, [f, f.lerp(top, 0.5) + Vector3(cos(a), 0, sin(a)) * 0.16, top + (top - f).normalized() * rng.randf_range(0.15, 0.4)], [0.045, 0.036, 0.018], HOLZ, 7, i)
			for y: float in [0.5, 1.05, 1.6]:
				var pts := []
				for i in 13:
					var a := PI / 2 + 0.52 + (TAU - 1.04) * i / 12.0
					var r := lerpf(1.62, 0.2, y / 2.25) + 0.05
					pts.append(Vector3(cos(a) * r, y, sin(a) * r - 0.1 * y / 2.25))
				var rad := []
				rad.resize(13)
				rad.fill(0.018)
				MeshTools.branch(st, pts, rad, HOLZ, 5, int(y * 10))
			n.add_child(_node(MeshTools.done(st, w.rinde)))
			st = MeshTools.begin()
			st.set_smooth_group(0)
			for row in 9:
				var u0 := row / 9.0
				for i in 120 - row * 9:
					var a := PI / 2 + 0.50 + (TAU - 1.0) * rng.randf()
					var o := Vector3(cos(a), 0, sin(a))
					var u := clampf(u0 + rng.randf_range(0.0, 0.10), 0, 0.98)
					var at := func(q: float, lift: float) -> Vector3: return (o * 1.6).lerp(top, q) + o * (0.09 + lift + 0.16 * sin(q * PI))
					var hi: Vector3 = at.call(minf(u + 0.2, 1.03), 0.0)
					var lo: Vector3 = at.call(u - 0.05, rng.randf_range(0.03, 0.09)) + Vector3(rng.randfn(), 0, rng.randfn()) * 0.03
					lo.y = maxf(lo.y, 0.0)
					var side := Vector3(-o.z, 0, o.x) * rng.randf_range(0.022, 0.05)
					var c := HALM * rng.randf_range(0.55, 1.05)
					for v: Vector3 in [hi - side * 0.6, lo - side, lo + side * 0.4, hi - side * 0.6, lo + side * 0.4, hi + side]:
						st.set_color(c)
						st.set_uv(Vector2.ZERO)
						st.add_vertex(v)
			var straw := w.vcol.duplicate() as StandardMaterial3D
			straw.cull_mode = BaseMaterial3D.CULL_DISABLED
			n.add_child(_node(MeshTools.done(st, straw)))
			st = MeshTools.begin()
			MeshTools.ball(st, Vector3(0, -0.02, -0.25), Vector3(0.62, 0.07, 0.95), HALM * 0.7, 14, 5)
			n.add_child(_node(MeshTools.done(st, w.holz)))
		"grube": # Loch, aufgeworfener Rand, Decke aus Zweigen und Schnee
			var loch := StandardMaterial3D.new()
			loch.vertex_color_use_as_albedo = true
			loch.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			loch.cull_mode = BaseMaterial3D.CULL_DISABLED
			for i in 40:
				var a := TAU * i / 40.0
				var b := TAU * (i + 1) / 40.0
				var ra := 1.9 + 0.12 * sin(i * 2.4)
				var rb := 1.9 + 0.12 * sin((i + 1) % 40 * 2.4)
				for q: Array in [[Vector3(0, 0.07, 0), 0.0], [Vector3(cos(b) * rb, 0.10, sin(b) * rb), 0.03], [Vector3(cos(a) * ra, 0.10, sin(a) * ra), 0.03]]:
					st.set_color(Color(q[1] * 1.1, q[1] * 0.9, q[1] * 0.8))
					st.add_vertex(q[0])
			n.add_child(_node(MeshTools.done(st, loch)))
			st = MeshTools.begin()
			for i in 46:
				var a := TAU * i / 46.0 + rng.randf_range(-0.05, 0.05)
				var r := rng.randf_range(1.92, 2.35)
				MeshTools.ball(st, Vector3(cos(a) * r, 0.0, sin(a) * r), Vector3(rng.randf_range(0.16, 0.34), rng.randf_range(0.08, 0.19), rng.randf_range(0.16, 0.30)), Color(0.20, 0.145, 0.10) * rng.randf_range(0.7, 1.3), 8, 5, Basis(Vector3.UP, a))
			n.add_child(_node(MeshTools.done(st, w.vcol)))
			st = MeshTools.begin()
			for i in 30:
				var a := rng.randf() * PI
				var o := Vector3(-sin(a), 0, cos(a)) * rng.randf_range(-1.4, 1.4)
				var d := Vector3(cos(a), 0, sin(a)) * sqrt(maxf(0.3, 4.2 - o.length_squared()))
				MeshTools.branch(st, [o - d + Vector3(0, 0.13, 0), o + Vector3(rng.randfn() * 0.06, 0.17 + rng.randf() * 0.05, 0), o + d + Vector3(0, 0.13, 0)], [0.030, 0.026, 0.010], HOLZ * rng.randf_range(0.7, 1.1), 5, i)
			for i in 420:
				var a := rng.randf() * TAU
				var r := sqrt(rng.randf()) * 1.95
				var o := Vector3(cos(a) * r, 0.20 + rng.randf() * 0.05, sin(a) * r)
				var d := Vector3(rng.randfn(), rng.randf_range(-0.1, 0.25), rng.randfn()).normalized() * rng.randf_range(0.18, 0.42)
				MeshTools.tube(st, o - d, o + d, 0.007, 0.002, HALM * rng.randf_range(0.6, 1.0), 3)
			var decke := _node(MeshTools.done(st, w.vcol))
			decke.name = "decke"
			n.add_child(decke)
		"mammuthuette": # Rippen und Stosszaehne als Geruest, Felle darueber, Schaedel und Kiefer am Rand
			var bein := Color(0.80, 0.74, 0.62)
			var haut := Color(0.23, 0.145, 0.085)
			var weit := 2.0
			var hoch := 2.35
			var bogen := func(a: float, u: float, plus: float) -> Vector3:
				var r := weit * cos(u * PI * 0.5) ** 0.62 + plus
				return Vector3(cos(a) * r, hoch * sin(u * PI * 0.5) ** 0.9 + plus * u, sin(a) * r)
			for i in 14: # Rippen
				var a := PI / 2 + 0.50 + (TAU - 1.0) * i / 13.0
				var pts := []
				var rad := []
				for k in 9:
					pts.append(bogen.call(a, k / 8.0 * 0.97, 0.10))
					rad.append(lerpf(0.062, 0.030, k / 8.0))
				pts[0].y = -0.2
				MeshTools.branch(st, pts, rad, bein * rng.randf_range(0.82, 1.05), 8, i)
			for x: float in [-1.0, 1.0]: # zwei Stosszaehne bilden den Eingang
				var pts := []
				var rad := []
				for k in 12:
					var u := k / 11.0
					pts.append(Vector3(x * (0.86 * cos(u * 1.75) ** 1.0 + 0.10 * sin(u * PI)), -0.15 + 2.05 * sin(u * 1.62), 1.78 + 0.42 * sin(u * PI) - 0.25 * u))
					rad.append(lerpf(0.105, 0.022, u))
				MeshTools.branch(st, pts, rad, bein * 1.1, 12, 40 + int(x))
			for i in 34: # Kiefer und Gelenke als Mauer unten
				var a := PI / 2 + 0.48 + (TAU - 0.96) * i / 33.0
				var o := Vector3(cos(a) * 2.18, 0.10 + 0.20 * (i % 2), sin(a) * 2.18)
				var t := Vector3(-sin(a), 0.1, cos(a)) * 0.24
				MeshTools.branch(st, [o - t, o + Vector3(0, 0.03, 0), o + t], [0.085, 0.052, 0.080], bein * rng.randf_range(0.70, 1.0), 8, i)
				MeshTools.ball(st, o + t, Vector3(0.10, 0.085, 0.10), bein * rng.randf_range(0.75, 1.0), 9, 6)
			var knochen := w.vcol.duplicate() as StandardMaterial3D
			knochen.roughness = 0.75
			n.add_child(_node(MeshTools.done(st, knochen)))
			for x: Node3D in _fellkuppel(bogen, haut): # zottige Mammutfelle, dicht an dicht
				n.add_child(x)
			st = MeshTools.begin()
			for i in 48: # Lederhaut darunter, damit kein Licht durchscheint
				for k in 12:
					var a := PI / 2 + 0.47 + (TAU - 0.94) * i / 48.0
					var b := PI / 2 + 0.47 + (TAU - 0.94) * (i + 1) / 48.0
					for q: Array in [[a, k], [b, k], [b, k + 1], [a, k], [b, k + 1], [a, k + 1]]:
						st.set_color(haut * 0.6)
						st.add_vertex(bogen.call(q[0], minf(q[1] / 12.0, 1.0), 0.15))
			var fell := w.vcol.duplicate() as StandardMaterial3D
			fell.cull_mode = BaseMaterial3D.CULL_DISABLED
			n.add_child(_node(MeshTools.done(st, fell)))
			st = MeshTools.begin()
			MeshTools.ball(st, Vector3(0, -0.02, -0.35), Vector3(1.05, 0.09, 0.95), Color(0.66, 0.54, 0.40), 18, 5)
			n.add_child(_node(MeshTools.done(st, w.vcol)))
		"dornenwand":
			for i in 22:
				var a := Vector3(rng.randf_range(-1.2, 0.7), rng.randf_range(-0.1, 0.5), rng.randf_range(-0.3, 0.3))
				var b := a + Vector3(rng.randf_range(0.4, 1.1), rng.randf_range(0.1, 0.8), rng.randf_range(-0.3, 0.3))
				MeshTools.branch(st, [a, a.lerp(b, 0.5) + Vector3(0, rng.randf_range(0.0, 0.2), 0), b], [0.026, 0.020, 0.007], HOLZ * rng.randf_range(0.7, 1.1), 5, i)
				for k in 7:
					var p := a.lerp(b, rng.randf()) + Vector3(0, 0.07, 0)
					MeshTools.tube(st, p, p + Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized() * 0.11, 0.006, 0.001, HELL, 4)
			n.add_child(_node(MeshTools.done(st, w.rinde)))
		"spiesse":
			for i in 8:
				var x := -0.95 + i * 0.27
				_spike(st, Vector3(x, -0.25, -0.32), Vector3(x + rng.randf_range(-0.1, 0.1), rng.randf_range(0.75, 1.05), 0.55), 0.032, i)
			MeshTools.branch(st, [Vector3(-1.15, 0.22, -0.02), Vector3(0, 0.25, 0.0), Vector3(1.15, 0.21, -0.02)], [0.036, 0.034, 0.028], HOLZ, 7, 9)
			n.add_child(_node(MeshTools.done(st, w.rinde)))
	return n

## Kleines Kraut mit hellen Blueten; dunkle Beeren als Strauch sehen verlockend aus
static func herb(w: World) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var st := MeshTools.begin()
	for i in 13:
		var a := TAU * i / 13.0 + rng.randf()
		var o := Vector3(cos(a), 0, sin(a))
		var tip := o * rng.randf_range(0.07, 0.17) + Vector3(0, rng.randf_range(0.14, 0.32), 0)
		MeshTools.tube(st, o * 0.02, tip, 0.004, 0.002, Color(0.30, 0.42, 0.16), 4)
		MeshTools.ball(st, o * 0.09 + Vector3(0, 0.07, 0), Vector3(0.030, 0.006, 0.030), Color(0.28, 0.44, 0.17), 7, 4)
		if i % 2 == 0:
			for k in 6:
				var q := TAU * k / 6.0
				MeshTools.ball(st, tip + Vector3(cos(q) * 0.013, 0, sin(q) * 0.013), Vector3(0.009, 0.004, 0.009), Color(0.93, 0.90, 0.80), 5, 3)
			MeshTools.ball(st, tip + Vector3(0, 0.003, 0), Vector3.ONE * 0.008, Color(0.90, 0.66, 0.15), 6, 4)
	return MeshTools.done(st, w.vcol)

static func dark_berries(w: World) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	var st := MeshTools.begin()
	for i in 40:
		var d := Vector3(rng.randfn(), rng.randfn() * 0.7 + 0.3, rng.randfn()).normalized()
		var o := Vector3(0, 0.74, 0) + d * Vector3(0.86, 0.50, 0.86) * rng.randf_range(0.88, 1.02)
		for k in 4:
			MeshTools.ball(st, o + Vector3(rng.randf_range(-0.026, 0.026), -0.02 * k, rng.randf_range(-0.026, 0.026)), Vector3.ONE * rng.randf_range(0.015, 0.02), Color(0.13, 0.07, 0.24), 7, 5)
	var gloss: StandardMaterial3D = w.vcol.duplicate()
	gloss.roughness = 0.2
	gloss.metallic_specular = 0.5
	return MeshTools.done(st, gloss)

static func _part(size: Vector3, off: Vector3, col: Color, w: World, bone := false) -> Mesh:
	var st := MeshTools.begin()
	if bone:
		MeshTools.tube(st, Vector3(-0.12, 0.02, 0), Vector3(0.12, 0.02, 0), 0.011, 0.011, col, 7)
		for s: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				MeshTools.ball(st, Vector3(s * 0.125, 0.02, z * 0.012), Vector3.ONE * 0.016, col, 7, 5)
	else:
		MeshTools.ball(st, off, size, col, 12, 7)
	return MeshTools.done(st, w.vcol)
