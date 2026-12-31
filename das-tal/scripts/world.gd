class_name World
extends Node3D
## Das Tal: Gelaende, Fluss, Pflanzen, Himmel und Tageslauf.
## Laufen geht ohne Physik-Engine: height() liefert ueberall die Bodenhoehe, blockers sind Kreise.
## Nur Bruchstuecke fallen mit echter Physik, siehe breaker.gd.

const HALF := 256.0
const N := 257
const PLAY := 218.0
const DAY_SECONDS := 840.0   ## Dauer eines ganzen Tages
const FORD_Z := 26.0             ## flache Stelle im Fluss
const KOPJE := Vector2(46, -58)  ## Felsgruppe mit Ueberhang, ein guter Lagerplatz

var hour := 6.4
var day := 1
var sun_h := 0.0
var night := 0.0
var blockers := {}
var grass_mat: ShaderMaterial
var water_mat: ShaderMaterial
var sky_mat: ShaderMaterial
var leaf_mats: Array[ShaderMaterial] = []
var env: Environment
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var moon_shadow := false
var _quality := 1
var grass: MultiMeshInstance3D
var hmap: ImageTexture
var noise_tex: Texture2D = preload("res://assets/textures/rauschen.png")
var vcol: StandardMaterial3D
var web := OS.has_feature("web") or RenderingServer.get_current_rendering_method() == "gl_compatibility"
var _n1 := FastNoiseLite.new()
var _n2 := FastNoiseLite.new()
var _nr := FastNoiseLite.new()
var _h := PackedFloat32Array()
var mood: Node3D
var breaks: Node3D

func _init() -> void:
	_n1.seed = 11; _n1.frequency = 0.011; _n1.fractal_octaves = 3
	_n2.seed = 12; _n2.frequency = 0.05; _n2.fractal_octaves = 2
	_nr.seed = 13; _nr.frequency = 0.0075; _nr.fractal_type = FastNoiseLite.FRACTAL_RIDGED; _nr.fractal_octaves = 4

func build(quality: int) -> void:
	vcol = StandardMaterial3D.new()
	vcol.vertex_color_use_as_albedo = true
	vcol.vertex_color_is_srgb = true
	vcol.roughness = 0.95
	vcol.metallic_specular = 0.2
	_make_terrain()
	_make_sky()
	_make_water()
	breaks = preload("res://scripts/breaker.gd").new()
	add_child(breaks)
	breaks.setup(self)
	_make_trees()
	_make_rocks()
	_make_reeds()
	mood = preload("res://scripts/mood.gd").new()
	add_child(mood)
	mood.setup(self)
	set_quality(quality)
	update_light()

# ---------------------------------------------------------------- Gelaende
static func river_x(z: float) -> float:
	return 30.0 * sin(z * 0.0185) + 13.0 * sin(z * 0.043 + 1.0)

static func river_w(z: float) -> float:
	return 6.5 + 2.0 * sin(z * 0.031) + 13.0 * exp(-pow((z + 24.0) / 26.0, 2.0))

func river_dist(x: float, z: float) -> float:
	return absf(x - river_x(z)) - river_w(z)

func _raw(x: float, z: float) -> float:
	var rd := river_dist(x, z)
	var base := 2.1 + _n1.get_noise_2d(x, z) * 3.4 + _n2.get_noise_2d(x, z) * 0.55 + smoothstep(18, 150, rd) * 7.0
	base = maxf(base, 0.75)
	var h := lerpf(lerpf(-2.3, -0.42, exp(-pow((z - FORD_Z) / 9.0, 2.0))), base, smoothstep(-6.0, 9.0, rd))
	var off := absf(x - river_x(z) * 0.35)
	var wall := smoothstep(135, 250, off)
	h += wall * (30.0 + (_nr.get_noise_2d(x, z) + 1.0) * 24.0)
	var k := Vector2(x, z).distance_to(KOPJE)
	h += smoothstep(26, 4, k) * 2.2
	if off > 260 or absf(z) > 300:
		h += (_nr.get_noise_2d(x * 0.35, z * 0.35) + 1.0) * 60.0 * smoothstep(260, 900, off)
	# Schneeberg im Norden
	var m := Vector2(x, z).distance_to(Vector2(-420, -2050))
	h += 640.0 * pow(maxf(0.0, 1.0 - m / 1150.0), 1.75) * (1.0 + 0.12 * _nr.get_noise_2d(x * 0.5, z * 0.5))
	return h

func height(x: float, z: float) -> float:
	var fx := (x + HALF) / 2.0
	var fz := (z + HALF) / 2.0
	if fx < 0 or fz < 0 or fx >= N - 1 or fz >= N - 1:
		return _raw(x, z)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	return lerpf(lerpf(_h[j * N + i], _h[j * N + i + 1], u), lerpf(_h[(j + 1) * N + i], _h[(j + 1) * N + i + 1], u), v)

func normal(x: float, z: float) -> Vector3:
	return Vector3(height(x - 1, z) - height(x + 1, z), 2.0, height(x, z - 1) - height(x, z + 1)).normalized()

func ground(p: Vector3) -> Vector3:
	return Vector3(p.x, height(p.x, p.z), p.z)

func _make_terrain() -> void:
	_h.resize(N * N)
	for j in N:
		for i in N:
			_h[j * N + i] = _raw(i * 2.0 - HALF, j * 2.0 - HALF)
	var img := Image.create(N, N, false, Image.FORMAT_RGBAH)
	var vs := PackedVector3Array(); var ns := PackedVector3Array(); var uv2 := PackedVector2Array(); var idx := PackedInt32Array()
	vs.resize(N * N); ns.resize(N * N); uv2.resize(N * N)
	for j in N:
		for i in N:
			var x := i * 2.0 - HALF
			var z := j * 2.0 - HALF
			var y := _h[j * N + i]
			var nn := normal(x, z)
			var rd := river_dist(x, z)
			vs[j * N + i] = Vector3(x, y, z); ns[j * N + i] = nn; uv2[j * N + i] = Vector2(rd, 0)
			var dens := smoothstep(-0.35, 0.12, _n1.get_noise_2d(x * 2.3 + 300, z * 2.3)) * smoothstep(0.75, 1.5, y) * smoothstep(0.80, 0.93, nn.y)
			dens *= smoothstep(4.0, 9.0, Vector2(x, z).distance_to(KOPJE))
			var dry := clampf(smoothstep(6, 46, rd) * 0.9 + _n1.get_noise_2d(x - 900, z) * 0.5, 0, 1)
			img.set_pixel(i, j, Color(y, dens, dry, 1))
	for j in N - 1:
		for i in N - 1:
			var a := j * N + i
			idx.append_array([a, a + 1, a + N, a + 1, a + N + 1, a + N])
	hmap = ImageTexture.create_from_image(img)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/terrain.gdshader")
	mat.set_shader_parameter("noise", noise_tex)
	mat.set_shader_parameter("pebble", _cells(FastNoiseLite.RETURN_DISTANCE, 5))
	mat.set_shader_parameter("crack", _cells(FastNoiseLite.RETURN_DISTANCE2_SUB, 6))
	_add_mesh(vs, ns, uv2, idx, mat, true)
	# Fernes Land: grobes Gitter in Ringen bis zum Horizont
	vs = PackedVector3Array(); ns = PackedVector3Array(); uv2 = PackedVector2Array(); idx = PackedInt32Array()
	var seg := 160
	var rings := 46
	for r in rings:
		var rad := 238.0 * pow(3300.0 / 238.0, float(r) / (rings - 1))
		for s in seg:
			var a := TAU * s / seg
			var x := cos(a) * rad
			var z := sin(a) * rad
			var y := _raw(x, z) - (4.5 if maxf(absf(x), absf(z)) < 262 else 0.0)
			var e := rad * 0.03
			var nn := Vector3(_raw(x - e, z) - _raw(x + e, z), 2 * e, _raw(x, z - e) - _raw(x, z + e)).normalized()
			vs.append(Vector3(x, y, z)); ns.append(nn); uv2.append(Vector2(maxf(river_dist(x, z), 0), 0))
	for r in rings - 1:
		for s in seg:
			var a := r * seg + s
			var b := r * seg + (s + 1) % seg
			idx.append_array([a, b, a + seg, b, b + seg, a + seg])
	_add_mesh(vs, ns, uv2, idx, mat, false)

## Kachelbares Zellmuster fuer Kiesel und Risse
func _cells(ret: FastNoiseLite.CellularReturnType, seed_: int) -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	n.cellular_return_type = ret
	n.fractal_type = FastNoiseLite.FRACTAL_NONE
	n.frequency = 0.03
	n.domain_warp_enabled = true
	n.domain_warp_amplitude = 9.0
	n.domain_warp_frequency = 0.02
	var im := n.get_seamless_image(512, 512)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func _add_mesh(vs: PackedVector3Array, ns: PackedVector3Array, uv2: PackedVector2Array, idx: PackedInt32Array, mat: Material, shadow: bool) -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs; arr[Mesh.ARRAY_NORMAL] = ns; arr[Mesh.ARRAY_TEX_UV2] = uv2; arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _make_water() -> void:
	water_mat = ShaderMaterial.new()
	water_mat.shader = preload("res://shaders/water.gdshader")
	water_mat.set_shader_parameter("noise", noise_tex)
	water_mat.set_shader_parameter("hmap", hmap)
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 1100)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = water_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

# ---------------------------------------------------------------- Pflanzen und Steine
func _leaf_mat(tex: Texture2D, flex: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/leaves.gdshader")
	m.set_shader_parameter("tex", tex)
	m.set_shader_parameter("flex", flex)
	leaf_mats.append(m)
	return m

## Kleine Dinge in Feldern von 64 m verteilen: Die Sichtweite zaehlt ab der Feldmitte, nicht ab der Mitte des Tals
func scatter_near(mesh: Mesh, xf: Array[Transform3D], shadow: bool, dist: float, breakable := false) -> void:
	var cells := {}
	for t in xf:
		var k := Vector2i(int(floor(t.origin.x / 64.0)), int(floor(t.origin.z / 64.0)))
		if not cells.has(k):
			cells[k] = [] as Array[Transform3D]
		cells[k].append(t)
	for k: Vector2i in cells:
		var mi := scatter(mesh, cells[k], shadow, dist + 45.0)
		if breakable:
			breaks.register(mesh, mi.multimesh, cells[k], func(_t: Transform3D) -> float: return 0.0)

func scatter(mesh: Mesh, xf: Array[Transform3D], shadow := true, dist := 0.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.visibility_range_end = dist
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func block(p: Vector2, r: float) -> void:
	for i in range(int(floor((p.x - r) / 16)), int(floor((p.x + r) / 16)) + 1):
		for j in range(int(floor((p.y - r) / 16)), int(floor((p.y + r) / 16)) + 1):
			var k := Vector2i(i, j)
			if not blockers.has(k):
				blockers[k] = []
			blockers[k].append(Vector3(p.x, p.y, r))

func unblock(p: Vector2, r: float) -> void:
	for l: Array in blockers.values():
		l.erase(Vector3(p.x, p.y, r))

func push_out(p: Vector3, r: float) -> Vector3:
	for b: Vector3 in blockers.get(Vector2i(int(floor(p.x / 16)), int(floor(p.z / 16))), []):
		var d := Vector2(p.x - b.x, p.z - b.y)
		var l := d.length()
		if l < b.z + r and l > 0.001:
			d *= (b.z + r) / l
			p.x = b.x + d.x
			p.z = b.y + d.y
	return breaks.push(p, r) if breaks else p

func _acacia(seed_: int, bark: Material, leaf: Material) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var st := MeshTools.begin()
	var bc := Color(0.33, 0.24, 0.17)
	var blobs := []
	var fork := Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(1.5, 2.3), rng.randf_range(-0.5, 0.5))
	var tubes := [[Vector3(0, -0.4, 0), Vector3(fork.x * 0.4, 0.5, fork.z * 0.3), 0.40, 0.25], [Vector3(fork.x * 0.4, 0.45, fork.z * 0.3), fork, 0.25, 0.20]]
	MeshTools.tube(st, Vector3(0, -0.5, 0), Vector3(fork.x * 0.4, 0.5, fork.z * 0.3), 0.40, 0.25, bc * 0.8, 9)
	MeshTools.tube(st, Vector3(fork.x * 0.4, 0.45, fork.z * 0.3), fork, 0.25, 0.20, bc * 0.8, 9, bc)
	var cnt := rng.randi_range(4, 5)
	for i in cnt:
		var a := TAU * i / cnt + rng.randf_range(-0.4, 0.4)
		var out := Vector3(cos(a), 0, sin(a))
		var mid := fork + out * rng.randf_range(0.9, 1.4) + Vector3.UP * rng.randf_range(1.3, 1.9)
		MeshTools.tube(st, fork - Vector3(0, 0.08, 0), mid, 0.16, 0.10, bc, 7)
		tubes.append([fork, mid, 0.16, 0.10])
		for k in 2:
			var a2 := a + (k - 0.5) * rng.randf_range(0.7, 1.1)
			var tip := mid + Vector3(cos(a2), 0, sin(a2)) * rng.randf_range(1.0, 1.9) + Vector3.UP * rng.randf_range(0.8, 1.3)
			MeshTools.tube(st, mid - Vector3(0, 0.04, 0), tip, 0.09, 0.03, bc, 5)
			tubes.append([mid, tip, 0.09, 0.03])
			blobs.append([Vector3(tip.x, 5.0 + rng.randf_range(-0.25, 0.3), tip.z), Vector3(rng.randf_range(1.35, 1.9), 0.42, rng.randf_range(1.35, 1.9))])
	blobs.append([Vector3(fork.x, 5.35, fork.z), Vector3(2.1, 0.45, 2.1)])
	var m := MeshTools.done(st, bark)
	st = MeshTools.begin()
	MeshTools.leaf_cloud(st, blobs, 30, 0.62, Color(0.19, 0.21, 0.08), Color(0.47, 0.47, 0.17), rng, 0.8)
	m = st.commit(m)
	m.surface_set_material(1, leaf)
	breaks.add_plant(m, "holz", 0.09, tubes, blobs, 30)
	return m

func _bush(seed_: int, bark: Material, leaf: Material, c0: Color, c1: Color) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var st := MeshTools.begin()
	var blobs := []
	var tubes := []
	for i in 5:
		var a := TAU * i / 5 + rng.randf()
		var t := Vector3(cos(a) * 0.55, rng.randf_range(0.55, 0.95), sin(a) * 0.55)
		MeshTools.tube(st, Vector3.ZERO, t, 0.035, 0.012, Color(0.3, 0.22, 0.15), 5)
		tubes.append([Vector3(0, 0.0, 0), t, 0.035, 0.012])
		blobs.append([t, Vector3(0.46, 0.38, 0.46)])
	var m := MeshTools.done(st, bark)
	st = MeshTools.begin()
	MeshTools.leaf_cloud(st, blobs, 17, 0.27, c0, c1, rng, 0.2)
	m = st.commit(m)
	m.surface_set_material(1, leaf)
	breaks.add_plant(m, "busch", 0.07, tubes, blobs, 17)
	return m

func bush_mesh(berry: bool) -> ArrayMesh:
	var leaf := _leaf_mat(preload("res://assets/textures/laub.png"), 0.03)
	if berry:
		return _bush(77, vcol, leaf, Color(0.12, 0.20, 0.07), Color(0.36, 0.47, 0.16))
	return _bush(5, vcol, leaf, Color(0.24, 0.23, 0.10), Color(0.52, 0.47, 0.22))

func _spot(rng: RandomNumberGenerator, lim: float) -> Vector2:
	return Vector2(rng.randf_range(-lim, lim), rng.randf_range(-lim, lim))

func _make_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var leaf := _leaf_mat(preload("res://assets/textures/akazie.png"), 0.07)
	for v in 4:
		var mesh := _acacia(20 + v, vcol, leaf)
		var xf: Array[Transform3D] = []
		if v == 0: # unter diesem Baum beginnt die Geschichte
			xf.append(Transform3D(Basis().scaled(Vector3.ONE * 1.25), ground(Vector3(-52, 0, 62))))
			block(Vector2(-52, 62), 0.6)
		var tries := 0
		while xf.size() < 42 and tries < 900:
			tries += 1
			var p := _spot(rng, 250)
			var rd := river_dist(p.x, p.y)
			if rd < 7 or normal(p.x, p.y).y < 0.88 or p.distance_to(KOPJE) < 17 or p.distance_to(Vector2(-52, 62)) < 16:
				continue
			if _n1.get_noise_2d(p.x * 1.7, p.y * 1.7 + 500) < rng.randf_range(-0.25, 0.35):
				continue
			var s := rng.randf_range(0.75, 1.45)
			xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.15), s)), ground(Vector3(p.x, 0, p.y))))
			block(p, 0.42 * s)
		var mi := scatter(mesh, xf)
		breaks.register(mesh, mi.multimesh, xf, func(t: Transform3D) -> float: return 0.6 if t.origin.distance_to(ground(Vector3(-52, 0, 62))) < 0.1 else 0.42 * t.basis.x.length())
	var bm := bush_mesh(false)
	var bx: Array[Transform3D] = []
	while bx.size() < 260:
		var p := _spot(rng, 250)
		if river_dist(p.x, p.y) < 5 or p.distance_to(KOPJE) < 9 or normal(p.x, p.y).y < 0.8:
			continue
		var s := rng.randf_range(0.7, 1.7)
		bx.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * 0.9, s)), ground(Vector3(p.x, 0, p.y))))
	scatter_near(bm, bx, true, 170, true)

func _make_rocks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var col := Color(0.50, 0.41, 0.34)
	var big: Array[Array] = [[], [], []]
	# Felsgruppe: im Halbkreis, nach Sueden offen, mit flachem Dachstein
	for q: Array in [[-5.2, -1.0, 3.0, 2.9], [-3.2, -4.6, 3.3, 4.2], [1.2, -5.6, 3.7, 4.8], [5.0, -3.4, 3.2, 4.0], [6.3, 0.8, 2.5, 2.6], [8.8, -5.5, 2.3, 1.8], [-8.0, -4.2, 2.2, 1.7]]:
		var p := KOPJE + Vector2(q[0], q[1])
		big[rng.randi() % 3].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(q[2], q[3], q[2])), ground(Vector3(p.x, 0, p.y)) + Vector3(0, float(q[3]) * 0.25, 0)))
		block(p, float(q[2]) * 0.92)
	big[1].append(Transform3D(Basis(Vector3(1, 0, 0.2).normalized(), 0.16) * Basis.from_scale(Vector3(5.6, 1.25, 3.9)), ground(Vector3(KOPJE.x, 0, KOPJE.y - 3.4)) + Vector3(0.4, 3.7, 0)))
	for i in 150:
		var p := _spot(rng, 250)
		var s := rng.randf_range(0.25, 0.9) * (2.4 if rng.randf() < 0.12 else 1.0)
		if river_dist(p.x, p.y) < -1 or p.distance_to(KOPJE) < 10:
			continue
		big[i % 3].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.6, 1.0), s * rng.randf_range(0.8, 1.2))), ground(Vector3(p.x, 0, p.y)) + Vector3(0, s * 0.1, 0)))
		if s > 0.5:
			block(p, s * 0.9)
	# Ufersteine
	for i in 170:
		var z := rng.randf_range(-250, 250)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var x := river_x(z) + side * (river_w(z) + rng.randf_range(-3.5, 2.0))
		var s := rng.randf_range(0.12, 0.55)
		big[i % 3].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * 0.6, s)), ground(Vector3(x, 0, z))))
	for i in 3:
		var t: Array[Transform3D] = []
		t.assign(big[i])
		var rm := MeshTools.rock(31 + i, col, vcol)
		breaks.add_rock(rm, col)
		breaks.register(rm, scatter(rm, t).multimesh, t, func(x: Transform3D) -> float: return _blocker_at(Vector2(x.origin.x, x.origin.z)))
	# Kleine lose Steine, damit der Boden nicht leer wirkt
	for v in 2:
		var small: Array[Transform3D] = []
		while small.size() < 4500:
			var p := _spot(rng, 235)
			if _n2.get_noise_2d(p.x, p.y + 90) < rng.randf_range(-0.1, 0.4) or river_dist(p.x, p.y) < -1:
				continue
			var s := rng.randf_range(0.02, 0.07) * (2.0 if rng.randf() < 0.08 else 1.0)
			small.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * 0.7, s)), ground(Vector3(p.x, 0, p.y))))
		scatter_near(MeshTools.rock(41 + v, Color(0.46, 0.39, 0.33), vcol, 0.7, 7, 5), small, false, 30)

func _blocker_at(p: Vector2) -> float:
	for b: Vector3 in blockers.get(Vector2i(int(floor(p.x / 16)), int(floor(p.y / 16))), []):
		if Vector2(b.x, b.y).distance_to(p) < 0.01:
			return b.z
	return 0.0

func _make_reeds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 15
	var st := MeshTools.begin()
	st.set_smooth_group(0)
	for i in 11:
		var a := rng.randf() * TAU
		var b := Vector3(cos(a), 0, sin(a)) * rng.randf() * 0.32
		var h := rng.randf_range(1.0, 2.1)
		var lean := Vector3(rng.randfn(), 0, rng.randfn()) * 0.13 * h
		var w := Vector3(cos(a + 1.5), 0, sin(a + 1.5)) * 0.022
		for t in 3:
			var u0 := t / 3.0
			var u1 := (t + 1) / 3.0
			var p0 := b + Vector3(0, h * u0, 0) + lean * u0 * u0
			var p1 := b + Vector3(0, h * u1, 0) + lean * u1 * u1
			var q := [[p0 - w * (1 - u0), u0], [p0 + w * (1 - u0), u0], [p1 + w * (1.02 - u1), u1], [p1 - w * (1.02 - u1), u1]]
			for k: int in [0, 1, 2, 0, 2, 3]:
				var c := Color(0.17, 0.23, 0.08).lerp(Color(0.60, 0.60, 0.28), q[k][1])
				c.a = float(q[k][1]) ** 2
				st.set_color(c); st.set_normal(Vector3(0, 1, 0.2).normalized()); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(q[k][0])
	var m := st.commit()
	var im := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	im.fill(Color.WHITE)
	m.surface_set_material(0, _leaf_mat(ImageTexture.create_from_image(im), 0.16))
	var xf: Array[Transform3D] = []
	while xf.size() < 950:
		var z := rng.randf_range(-250, 250)
		if _n2.get_noise_2d(z * 0.8, 40) < -0.05:
			continue
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var x := river_x(z) + side * (river_w(z) + rng.randf_range(-3.4, 0.7))
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.15)), ground(Vector3(x, 0, z))))
	scatter_near(m, xf, false, 150)

func _make_grass(count: int, tile: float) -> void:
	if grass:
		grass.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var st := MeshTools.begin()
	st.set_smooth_group(0)
	for b in 5:
		var a := rng.randf() * TAU
		var o := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.03, 0.17)
		var h := rng.randf_range(0.42, 0.88)
		var lean := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.05, 0.30)
		var w := Vector3(-sin(a + 0.6), 0, cos(a + 0.6)) * 0.020
		var pts := []
		for t in 3:
			var u := t / 2.0
			var c := o + Vector3(0, h * u, 0) + lean * u * u
			var ww := w * (1.0 - u * 0.95)
			pts.append([c - ww, c + ww, u])
		for t in 2:
			var q := [[pts[t][0], pts[t][2]], [pts[t][1], pts[t][2]], [pts[t + 1][1], pts[t + 1][2]], [pts[t + 1][0], pts[t + 1][2]]]
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_uv(Vector2(0, q[k][1])); st.set_normal(Vector3.UP); st.add_vertex(q[k][0])
	st.index()
	grass_mat = ShaderMaterial.new()
	grass_mat.shader = preload("res://shaders/grass.gdshader")
	grass_mat.set_shader_parameter("hmap", hmap)
	grass_mat.set_shader_parameter("noise", noise_tex)
	grass_mat.set_shader_parameter("tile", tile)
	var m := st.commit()
	m.surface_set_material(0, grass_mat)
	var xf: Array[Transform3D] = []
	for i in count:
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1, 1, 1) * rng.randf_range(0.7, 1.2)), Vector3(rng.randf_range(0, tile), 0, rng.randf_range(0, tile))))
	grass = scatter(m, xf, false)
	grass.custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 200, 800))

# ---------------------------------------------------------------- Himmel, Licht, Qualitaet
func _make_sky() -> void:
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = preload("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("noise", noise_tex)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if web else Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.35
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_density = 0.0011
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.18
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.05
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.10
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.shadow_blur = 1.3
	sun.shadow_bias = 0.08
	sun.shadow_normal_bias = 2.2
	sun.directional_shadow_blend_splits = true
	sun.light_angular_distance = 0.6
	add_child(sun)
	moon = DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.68, 1.0)
	moon.shadow_blur = 1.6
	moon.shadow_normal_bias = 1.6
	add_child(moon)

func set_quality(q: int) -> void:
	_make_grass([7000, 24000, 62000][q], [34.0, 52.0, 76.0][q])
	sun.directional_shadow_max_distance = [45.0, 80.0, 130.0][q]
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if q == 0 else (DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q == 1 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)
	moon.directional_shadow_max_distance = sun.directional_shadow_max_distance * 0.7
	moon.directional_shadow_mode = sun.directional_shadow_mode
	moon_shadow = q > 0
	env.ssao_enabled = q > 0 and not web
	env.ssao_intensity = 2.0
	env.ssil_enabled = q == 2 and not web
	env.ssil_intensity = 0.5
	env.ssil_radius = 4.0
	env.ssao_radius = 1.2
	env.volumetric_fog_enabled = q == 2 and not web
	env.volumetric_fog_length = 110.0
	env.volumetric_fog_anisotropy = 0.6
	env.volumetric_fog_ambient_inject = 0.25
	env.glow_enabled = q > 0
	if is_inside_tree():
		get_viewport().msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
		_quality = q
		_fit_scale()
		if not get_viewport().size_changed.is_connected(_fit_scale):
			get_viewport().size_changed.connect(_fit_scale)

## Auf 4K-Bildschirmen rechnet die Welt kleiner und wird scharf hochgezogen, die Schrift bleibt voll aufgeloest
func _fit_scale() -> void:
	var v := get_viewport()
	var lines := float(DisplayServer.window_get_size().y)
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if web else Viewport.SCALING_3D_MODE_FSR
	v.scaling_3d_scale = clampf([810.0, 1300.0, 1440.0][_quality] / maxf(lines, 1.0), 0.5, 0.75 if _quality == 0 else 1.0)

## Farben nach Sonnenhoehe: [Hoehe, Zenit, Horizont, Sonne, Umgebung, Glut, Sonnenstaerke, Umgebungsstaerke]
const KEYS := [
	[-0.30, Color(0.012, 0.020, 0.052), Color(0.040, 0.058, 0.110), Color(1.0, 0.5, 0.3), Color(0.20, 0.28, 0.50), Color(0.05, 0.04, 0.05), 0.0, 0.34],
	[-0.10, Color(0.045, 0.070, 0.165), Color(0.34, 0.235, 0.27), Color(1.0, 0.45, 0.25), Color(0.32, 0.34, 0.52), Color(0.60, 0.26, 0.14), 0.0, 0.42],
	[0.02, Color(0.155, 0.225, 0.40), Color(0.93, 0.56, 0.35), Color(1.0, 0.56, 0.30), Color(0.52, 0.45, 0.50), Color(1.0, 0.46, 0.18), 0.75, 0.55],
	[0.18, Color(0.205, 0.36, 0.60), Color(0.93, 0.74, 0.55), Color(1.0, 0.76, 0.50), Color(0.58, 0.58, 0.64), Color(1.0, 0.62, 0.32), 1.25, 0.55],
	[0.55, Color(0.18, 0.39, 0.70), Color(0.74, 0.80, 0.83), Color(1.0, 0.93, 0.80), Color(0.62, 0.70, 0.82), Color(0.9, 0.75, 0.5), 1.32, 0.52],
	[1.00, Color(0.16, 0.37, 0.71), Color(0.70, 0.79, 0.86), Color(1.0, 0.96, 0.88), Color(0.64, 0.73, 0.86), Color(0.8, 0.7, 0.55), 1.38, 0.52]]

func update_light() -> void:
	var a := (hour - 6.0) / 24.0 * TAU
	var dir := Vector3(cos(a), sin(a) * 0.92, 0.42).normalized()   # Richtung zur Sonne
	sun_h = dir.y
	night = smoothstep(0.02, -0.20, sun_h)
	var i := 0
	while i < KEYS.size() - 2 and sun_h > float(KEYS[i + 1][0]):
		i += 1
	var k0: Array = KEYS[i]
	var k1: Array = KEYS[i + 1]
	var t := clampf((sun_h - float(k0[0])) / (float(k1[0]) - float(k0[0])), 0, 1)
	var c := func(n: int) -> Color: return (k0[n] as Color).lerp(k1[n], t)
	var hor: Color = c.call(2)
	sky_mat.set_shader_parameter("top_col", c.call(1))
	sky_mat.set_shader_parameter("hor_col", hor)
	sky_mat.set_shader_parameter("glow_col", c.call(5))
	var sc: Color = c.call(3)
	sky_mat.set_shader_parameter("cloud_lit", hor.lerp(sc, 0.65).lerp(Color.WHITE, 0.25 * (1 - night)) * (1.0 - night * 0.86))
	sky_mat.set_shader_parameter("cloud_dark", hor.lerp(c.call(1), 0.45))
	sky_mat.set_shader_parameter("sun_dir", dir)
	var md := Vector3(-dir.x, maxf(-dir.y, 0.05), -0.55).normalized()
	sky_mat.set_shader_parameter("moon_dir", md)
	sky_mat.set_shader_parameter("night", night)
	if dir.y > -0.12:
		sun.look_at_from_position(Vector3.ZERO, -dir)
	sun.light_color = sc
	sun.light_energy = lerpf(k0[6], k1[6], t)
	sun.visible = sun.light_energy > 0.01
	moon.look_at_from_position(Vector3.ZERO, -md)
	moon.light_energy = 0.46 * night
	moon.visible = night > 0.05
	# Mondschatten erst, wenn die Sonne ganz weg ist, dann weich einblenden
	moon.shadow_opacity = smoothstep(-0.11, -0.22, sun_h) * 0.85
	moon.shadow_enabled = moon_shadow and not sun.visible and moon.shadow_opacity > 0.01
	sky_mat.set_shader_parameter("bounce", (sc * Color(0.42, 0.32, 0.20) * clampf(sun.light_energy, 0.0, 1.0)).lerp(Color(0.02, 0.03, 0.05), night))
	# Morgens und abends dichterer Dunst: Dann werden Sonnenstrahlen sichtbar
	env.volumetric_fog_density = 0.003 + 0.005 * smoothstep(-0.05, 0.08, sun_h) * (1.0 - smoothstep(0.22, 0.50, sun_h))
	env.ambient_light_color = c.call(4)
	env.ambient_light_energy = lerpf(k0[7], k1[7], t) * lerpf(1.0, 1.7, night)
	env.ambient_light_sky_contribution = lerpf(0.7, 0.25, night)
	env.fog_light_color = hor.lerp(c.call(1), 0.25)
	env.fog_light_energy = 1.0
	water_mat.set_shader_parameter("sky_col", hor.lerp(c.call(1), 0.45) * lerpf(1.0, 1.7, night))

func advance(dt: float, focus: Vector3, player: Vector3) -> void:
	hour += dt * 24.0 / DAY_SECONDS
	if hour >= 24.0:
		hour -= 24.0
		day += 1
	update_light()
	grass_mat.set_shader_parameter("center", focus)
	grass_mat.set_shader_parameter("player", player)
	mood.tick(dt, focus, player)
	breaks.tick(minf(dt, 0.05), player)
