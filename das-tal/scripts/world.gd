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

static var epoche := 1            ## 1 Erste Menschen, 2 Eiszeit, 3 Erste Bauern; steht vor dem Aufbau fest
static var wunsch := 0            ## fuer den naechsten Aufbau, 0 = nach Spielstand
static var auto := ""             ## was nach dem Aufbau von selbst geschieht: laden, neu
var eis := false                  ## Fluss traegt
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
var rinde: ShaderMaterial
var fels: ShaderMaterial
var holz: ShaderMaterial
var web := OS.has_feature("web") or RenderingServer.get_current_rendering_method() == "gl_compatibility"
var _n1 := FastNoiseLite.new()
var _n2 := FastNoiseLite.new()
var _nr := FastNoiseLite.new()
var _h := PackedFloat32Array()
var mood: Node3D
var rain := 0.0     ## 0..1, setzt survival.gd
var flash := 0.0    ## Blitz
var red := 0.0      ## Blutmond
var ground_mat: ShaderMaterial
var _wet := 0.0
var breaks: Node3D
var kahl: Array = []  ## Aecker und Hausboeden, dort waechst kein Gras: [x, z, halbe Breite, halbe Tiefe, Drehung]
var hoehle: Node3D   ## alles mit x > 2000 liegt in der Hoehle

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
	rinde = _surface(1)
	fels = _surface(2)
	holz = _surface(3)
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
	eis = epoche == 2
	update_light()

func _surface(art: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/natur.gdshader")
	oberflaeche(m, art)
	return m

func oberflaeche(m: ShaderMaterial, art: int) -> void:
	m.set_shader_parameter("rinde", preload("res://assets/textures/rinde.png"))
	m.set_shader_parameter("stein", preload("res://assets/textures/stein.png"))
	m.set_shader_parameter("art", art)
	if epoche == 2 and m.shader.resource_path.ends_with("natur.gdshader"):
		m.set_shader_parameter("schnee", 1.0)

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

## Grund ohne Eis
func tief(x: float, z: float) -> float:
	var e := eis
	eis = false
	var y := height(x, z)
	eis = e
	return y

func height(x: float, z: float) -> float:
	if x > 2000.0 and hoehle:
		return hoehle.boden(x, z)
	var fx := (x + HALF) / 2.0
	var fz := (z + HALF) / 2.0
	if fx < 0 or fz < 0 or fx >= N - 1 or fz >= N - 1:
		return _raw(x, z)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	var y := lerpf(lerpf(_h[j * N + i], _h[j * N + i + 1], u), lerpf(_h[(j + 1) * N + i], _h[(j + 1) * N + i + 1], u), v)
	return maxf(y, 0.01) if eis else y

func normal(x: float, z: float) -> Vector3:
	if x > 2000.0:
		return Vector3(height(x - 0.5, z) - height(x + 0.5, z), 1.6, height(x, z - 0.5) - height(x, z + 0.5)).normalized()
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
	ground_mat = mat
	if epoche == 3:
		mat.set_shader_parameter("grass_col", Color(0.43, 0.45, 0.19))
		mat.set_shader_parameter("green_col", Color(0.28, 0.37, 0.13))
		mat.set_shader_parameter("earth_col", Color(0.37, 0.26, 0.16))
	mat.set_shader_parameter("schnee", 1.0 if epoche == 2 else 0.0)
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
	water_mat.set_shader_parameter("eis", 1.0 if epoche == 2 else 0.0)
	water_mat.set_shader_parameter("einfach", web)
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
	m.set_shader_parameter("schnee", 1.0 if epoche == 2 else 0.0)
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

## Darf man hier ueberhaupt hin?
func inside(p: Vector3, rand := PLAY) -> bool:
	return p.x > 2000.0 or maxf(absf(p.x), absf(p.z)) < rand

func push_out(p: Vector3, r: float) -> Vector3:
	if p.x > 2000.0 and hoehle:
		return hoehle.push(p, r)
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
	MeshTools.branch(st, [Vector3(0, -0.5, 0), Vector3(fork.x * 0.4, 0.5, fork.z * 0.3), fork, fork + Vector3(0, 0.12, 0)], [0.36, 0.25, 0.215, 0.10], bc, 18, seed_, 0.34)
	var cnt := rng.randi_range(4, 5)
	for i in cnt:
		var a := TAU * i / cnt + rng.randf_range(-0.4, 0.4)
		var out := Vector3(cos(a), 0, sin(a))
		var mid := fork + out * rng.randf_range(0.9, 1.4) + Vector3.UP * rng.randf_range(1.3, 1.9)
		var knee := fork.lerp(mid, 0.5) + out * 0.07
		MeshTools.branch(st, [fork - Vector3(0, 0.14, 0) - out * 0.03, knee, mid], [0.165, 0.13, 0.10], bc, 11, seed_ + i)
		tubes.append([fork, mid, 0.16, 0.10])
		for k in 2:
			var a2 := a + (k - 0.5) * rng.randf_range(0.7, 1.1)
			var tip := mid + Vector3(cos(a2), 0, sin(a2)) * rng.randf_range(1.0, 1.9) + Vector3.UP * rng.randf_range(0.8, 1.3)
			MeshTools.branch(st, [mid - (mid - knee).normalized() * 0.06, mid.lerp(tip, 0.5) + Vector3(0, -0.05, 0), tip], [0.094, 0.06, 0.03], bc, 8, seed_ + i * 7 + k)
			for j in 4: # feine Zweige tragen das Laub
				var from := mid.lerp(tip, rng.randf_range(0.5, 0.95))
				var w := rng.randf() * TAU
				var to := from + Vector3(cos(w), 0, sin(w)) * rng.randf_range(0.6, 1.2) + Vector3.UP * rng.randf_range(0.35, 0.75)
				MeshTools.branch(st, [from, from.lerp(to, 0.5) + Vector3(0, -0.06, 0), to], [0.028, 0.018, 0.007], bc, 5, j)
			tubes.append([mid, tip, 0.09, 0.03])
			blobs.append([Vector3(tip.x, 5.0 + rng.randf_range(-0.25, 0.3), tip.z), Vector3(rng.randf_range(1.35, 1.9), 0.42, rng.randf_range(1.35, 1.9))])
	blobs.append([Vector3(fork.x, 5.35, fork.z), Vector3(2.1, 0.45, 2.1)])
	var m := MeshTools.done(st, bark)
	st = MeshTools.begin()
	MeshTools.leaf_cloud(st, blobs, 38, 0.62, Color(0.19, 0.21, 0.08), Color(0.47, 0.47, 0.17), rng, 0.8)
	m = st.commit(m)
	m.surface_set_material(1, leaf)
	breaks.add_plant(m, "holz", 0.09, tubes, blobs, 38)
	return m

## Tanne: gerader Stamm, Kraenze aus haengenden Zweigen, unten breit und oben schmal
func _tanne(seed_: int, bark: Material, leaf: Material) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var st := MeshTools.begin()
	var bc := Color(0.27, 0.20, 0.155)
	var top := rng.randf_range(7.4, 9.2)
	var lean := Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12))
	var stem := func(y: float) -> Vector3: return Vector3(lean.x * y / top, y, lean.z * y / top)
	MeshTools.branch(st, [Vector3(0, -0.4, 0), stem.call(1.6), stem.call(top * 0.6), stem.call(top)], [0.27, 0.20, 0.11, 0.015], bc, 14, seed_, 0.22)
	var tubes := [[Vector3(0, -0.4, 0), stem.call(1.6), 0.28, 0.20], [stem.call(1.6), stem.call(top * 0.62), 0.20, 0.10], [stem.call(top * 0.62), stem.call(top), 0.10, 0.02]]
	var blobs := []
	var y := rng.randf_range(0.75, 1.2)
	var arms := []
	while y < top - 0.25:
		var u := (y - 0.7) / (top - 0.7)
		var n := 6 if u < 0.55 else (5 if u < 0.85 else 4)
		var r := lerpf(2.05, 0.28, pow(u, 0.85))
		var a0 := rng.randf() * TAU
		for i in n:
			var a := a0 + TAU * (i + rng.randf_range(-0.22, 0.22)) / n
			var out := Vector3(cos(a), 0, sin(a))
			var l := r * rng.randf_range(0.82, 1.12)
			var from: Vector3 = stem.call(y + rng.randf_range(-0.10, 0.10))
			var tip := from + out * l + Vector3.UP * l * lerpf(-0.42, 0.25, u)
			MeshTools.branch(st, [from, from.lerp(tip, 0.55) + Vector3(0, l * 0.05, 0), from.lerp(tip, 0.92)], [0.032 * (1.15 - u), 0.02 * (1.15 - u), 0.005], bc * 0.9, 5, i)
			tubes.append([from, from.lerp(tip, 0.8), 0.03, 0.012])
			blobs.append([from.lerp(tip, 0.6), Vector3(l * 0.5, 0.25, l * 0.5)])
			arms.append([from, tip, out, l])
		y += lerpf(0.52, 0.27, u)
	var m := MeshTools.done(st, bark)
	st = MeshTools.begin()
	st.set_smooth_group(0)
	for q: Array in arms: # je Zweig drei Karten: eine liegend, zwei schraeg nach unten
		var d := ((q[1] as Vector3) - (q[0] as Vector3)).normalized()
		var side := d.cross(Vector3.UP).normalized()
		var nrm := side.cross(d).normalized()
		var l: float = q[3]
		for k in 3:
			var x := side.rotated(d, [0.0, 0.75, -0.75][k])
			var wd: float = l * [0.52, 0.40, 0.40][k]
			var p0 := (q[0] as Vector3) - d * 0.05 - nrm * 0.02 * k
			var p1: Vector3 = (q[1] as Vector3) + d * l * 0.10 - nrm * l * [0.0, 0.05, 0.05][k]
			var c := Color(0.20, 0.27, 0.17).lerp(Color(0.33, 0.41, 0.27), rng.randf()) * (0.82 if k else 1.0)
			c.a = 0.7
			var pts := [p0 - x * wd, p0 + x * wd, p1 + x * wd, p1 - x * wd]
			var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
			for j: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(c)
				st.set_uv(uv[j])
				st.set_normal((nrm * (1.0 if k == 0 else 0.45) + (q[2] as Vector3) * 0.45).normalized())
				st.add_vertex(pts[j])
	m = st.commit(m)
	m.surface_set_material(1, leaf)
	breaks.add_plant(m, "holz", 0.09, tubes, blobs, 3)
	return m

## Eiche: kurzer starker Stamm, breite runde Krone in mehreren Kissen
func _eiche(seed_: int, bark: Material, leaf: Material) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var st := MeshTools.begin()
	var bc := Color(0.29, 0.235, 0.18)
	var fork := Vector3(rng.randf_range(-0.25, 0.25), rng.randf_range(1.9, 2.5), rng.randf_range(-0.25, 0.25))
	var half := Vector3(fork.x * 0.3, fork.y * 0.5, fork.z * 0.3)
	MeshTools.branch(st, [Vector3(0, -0.5, 0), half, fork, fork + Vector3(0, 0.5, 0)], [0.38, 0.27, 0.235, 0.13], bc, 18, seed_, 0.42)
	var tubes := [[Vector3(0, -0.4, 0), half, 0.42, 0.27], [half, fork, 0.27, 0.22]]
	var blobs := [[fork + Vector3(0, 3.3, 0), Vector3(1.55, 1.10, 1.55)]]
	MeshTools.branch(st, [fork, fork + Vector3(0.12, 1.3, -0.08), fork + Vector3(-0.05, 2.9, 0.1)], [0.15, 0.10, 0.03], bc, 9, seed_ + 90)
	tubes.append([fork, fork + Vector3(0, 2.8, 0), 0.14, 0.04])
	var cnt := rng.randi_range(5, 6)
	for i in cnt:
		var a := TAU * i / cnt + rng.randf_range(-0.3, 0.3)
		var out := Vector3(cos(a), 0, sin(a))
		var low := rng.randf_range(0.0, 1.0)
		var mid := fork + out * rng.randf_range(0.9, 1.3) + Vector3.UP * lerpf(0.5, 1.3, low)
		var tip := mid + out.rotated(Vector3.UP, rng.randf_range(-0.5, 0.5)) * rng.randf_range(0.7, 1.2) + Vector3.UP * lerpf(0.4, 1.2, low)
		MeshTools.branch(st, [fork - Vector3(0, 0.16, 0), fork.lerp(mid, 0.5) + out * 0.08, mid, tip], [0.15, 0.12, 0.085, 0.022], bc, 9, seed_ + i)
		tubes.append([fork, mid, 0.14, 0.085])
		tubes.append([mid, tip, 0.08, 0.025])
		blobs.append([tip + Vector3(0, 0.15, 0), Vector3(rng.randf_range(1.15, 1.45), rng.randf_range(0.75, 0.95), rng.randf_range(1.15, 1.45))])
		if i % 2 == 0:
			blobs.append([mid + out * 0.35 + Vector3(0, 1.25, 0), Vector3(1.15, 0.85, 1.15)])
	var m := MeshTools.done(st, bark)
	st = MeshTools.begin()
	MeshTools.leaf_cloud(st, blobs, 46, 0.50, Color(0.20, 0.27, 0.10), Color(0.42, 0.52, 0.19), rng, 0.25)
	m = st.commit(m)
	m.surface_set_material(1, leaf)
	breaks.add_plant(m, "holz", 0.09, tubes, blobs, 46)
	return m

func _bush(seed_: int, bark: Material, leaf: Material, c0: Color, c1: Color) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var st := MeshTools.begin()
	var blobs := []
	var tubes := []
	for i in 6:
		var a := TAU * i / 6 + rng.randf()
		var t := Vector3(cos(a) * 0.55, rng.randf_range(0.55, 0.95), sin(a) * 0.55)
		MeshTools.branch(st, [Vector3(cos(a) * 0.03, -0.08, sin(a) * 0.03), t * 0.5 + Vector3(0, 0.07, 0), t], [0.034, 0.024, 0.012], Color(0.3, 0.22, 0.15), 6, i)
		for j in 3:
			var from := t * rng.randf_range(0.45, 0.9)
			var to := from + Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(0.12, 0.35), rng.randf_range(-0.35, 0.35))
			MeshTools.branch(st, [from, to], [0.012, 0.004], Color(0.3, 0.22, 0.15), 4, j)
		tubes.append([Vector3(0, 0.0, 0), t, 0.035, 0.012])
		blobs.append([t, Vector3(0.46, 0.38, 0.46)])
	var m := MeshTools.done(st, bark)
	st = MeshTools.begin()
	MeshTools.leaf_cloud(st, blobs, 30, 0.25, c0, c1, rng, 0.2)
	m = st.commit(m)
	m.surface_set_material(1, leaf)
	breaks.add_plant(m, "busch", 0.07, tubes, blobs, 30)
	return m

func bush_mesh(berry: bool) -> ArrayMesh:
	var leaf := _leaf_mat(preload("res://assets/textures/zweig_busch.png"), 0.03)
	if berry:
		return _bush(77, rinde, leaf, Color(0.12, 0.20, 0.07), Color(0.36, 0.47, 0.16))
	if epoche == 2:
		return _bush(5, rinde, leaf, Color(0.17, 0.13, 0.09), Color(0.36, 0.28, 0.19))
	if epoche == 3:
		return _bush(5, rinde, leaf, Color(0.16, 0.22, 0.08), Color(0.40, 0.49, 0.18))
	return _bush(5, rinde, leaf, Color(0.24, 0.23, 0.10), Color(0.52, 0.47, 0.22))

func _spot(rng: RandomNumberGenerator, lim: float) -> Vector2:
	return Vector2(rng.randf_range(-lim, lim), rng.randf_range(-lim, lim))

func _make_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var kalt := epoche == 2
	var leaf := _leaf_mat(load("res://assets/textures/zweig_tanne.png"), 0.035) if kalt else _leaf_mat(preload("res://assets/textures/zweig_akazie.png"), 0.07)
	var gruen := epoche == 3
	if gruen:
		leaf = _leaf_mat(preload("res://assets/textures/zweig_busch.png"), 0.05)
	for v in 4:
		var mesh: ArrayMesh
		if gruen: # Laubwald, dazwischen ein paar Tannen
			mesh = _eiche(80 + v, rinde, leaf) if v < 3 else _tanne(62, rinde, _leaf_mat(load("res://assets/textures/zweig_tanne.png"), 0.035))
		else:
			mesh = _tanne(60 + v, rinde, leaf) if kalt else _acacia(20 + v, rinde, leaf)
		var xf: Array[Transform3D] = []
		if v == 0: # unter diesem Baum beginnt die Geschichte
			var erster := Vector2(-60, 69) if kalt else Vector2(-52, 62)
			xf.append(Transform3D(Basis().scaled(Vector3.ONE * 1.25), ground(Vector3(erster.x, 0, erster.y))))
			block(erster, 0.6)
		var tries := 0
		while xf.size() < (75 if kalt else ((66 if v < 3 else 26) if gruen else 42)) and tries < (900 if epoche == 1 else 2400):
			tries += 1
			var p := _spot(rng, 250)
			var rd := river_dist(p.x, p.y)
			if rd < 7 or normal(p.x, p.y).y < 0.88 or p.distance_to(KOPJE) < 17 or p.distance_to(Vector2(-52, 62)) < 16:
				continue
			if _n1.get_noise_2d(p.x * 1.7, p.y * 1.7 + 500) < rng.randf_range(-0.25, 0.35):
				continue
			if epoche > 1 and (push_out(Vector3(p.x, 0, p.y), 1.2) - Vector3(p.x, 0, p.y)).length() > 0.01:
				continue
			var s := rng.randf_range(0.55, 1.35) if kalt else rng.randf_range(0.75, 1.45)
			xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.15), s)), ground(Vector3(p.x, 0, p.y))))
			block(p, 0.42 * s)
		var mi := scatter(mesh, xf)
		breaks.register(mesh, mi.multimesh, xf, func(t: Transform3D) -> float: return 0.6 if t.origin.distance_to(ground(Vector3(-52, 0, 62))) < 0.1 else 0.42 * t.basis.x.length())
	var bm := bush_mesh(false)
	var bx: Array[Transform3D] = []
	while bx.size() < 260:
		var p := _spot(rng, 250)
		if river_dist(p.x, p.y) < 5 or p.distance_to(KOPJE) < 9 or normal(p.x, p.y).y < 0.8 or kalt and p.distance_to(Vector2(-49, 59)) < 9:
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
		var rm := MeshTools.rock(31 + i, col, fels)
		breaks.add_rock(rm, col)
		breaks.register(rm, scatter(rm, t).multimesh, t, func(x: Transform3D) -> float: return _blocker_at(Vector2(x.origin.x, x.origin.z)))
	# Kleine lose Steine, damit der Boden nicht leer wirkt
	for v in 2:
		var small: Array[Transform3D] = []
		while small.size() < (500 if epoche == 2 else 4500):
			var p := _spot(rng, 235)
			if _n2.get_noise_2d(p.x, p.y + 90) < rng.randf_range(-0.1, 0.4) or river_dist(p.x, p.y) < -1:
				continue
			var s := rng.randf_range(0.02, 0.07) * (2.0 if rng.randf() < 0.08 else 1.0)
			small.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * 0.7, s)), ground(Vector3(p.x, 0, p.y))))
		scatter_near(MeshTools.rock(41 + v, Color(0.46, 0.39, 0.33), fels, 0.7, 8, 6), small, false, 30)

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
				if epoche == 2: # erfrorenes Schilf
					c = Color(0.30, 0.25, 0.17).lerp(Color(0.68, 0.66, 0.62), q[k][1])
				c.a = float(q[k][1]) ** 2
				st.set_color(c); st.set_normal(Vector3(0, 1, 0.2).normalized()); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(q[k][0])
	var m := st.commit()
	var im := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	im.fill(Color.WHITE)
	m.surface_set_material(0, _leaf_mat(ImageTexture.create_from_image(im), 0.16))
	var xf: Array[Transform3D] = []
	while xf.size() < (420 if epoche == 2 else 950):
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
	for b in 7:
		var a := rng.randf() * TAU
		var o := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.03, 0.17)
		var h := rng.randf_range(0.42, 0.88)
		var lean := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.05, 0.30)
		var w := Vector3(-sin(a + 0.6), 0, cos(a + 0.6))
		var pts := []
		for t in 3:
			var u := t / 2.0
			var c := o + Vector3(0, h * u, 0) + lean * u * u
			pts.append([c, 0.0062 * (1.0 - u * 0.5), u])
		var add := func(p: Array, side: float) -> void: # die Breite setzt der Shader, damit ferne Halme nicht flimmern
			st.set_uv(Vector2(side * float(p[1]), p[2])); st.set_normal(w); st.add_vertex(p[0])
		for k: Array in [[0, -1], [0, 1], [1, 1], [0, -1], [1, 1], [1, -1]]:
			add.call(pts[k[0]], k[1])
		var ear := b < 2 # zwei Halme tragen eine Aehre
		if ear:
			for k: Array in [[1, -1], [1, 1], [2, 0.45], [1, -1], [2, 0.45], [2, -0.45]]:
				add.call(pts[k[0]], k[1])
			var top: Vector3 = pts[2][0]
			var d := (top - (pts[1][0] as Vector3)).normalized()
			var e := [[top - d * 0.02, 0.0, 1.05], [top + d * 0.03, 0.0052, 1.2], [top + d * 0.03, -0.0052, 1.2], [top + d * 0.11, 0.0, 1.3]]
			for k: int in [0, 1, 2, 2, 1, 3]:
				add.call(e[k], 1.0)
		else:
			for k: Array in [[1, -1], [1, 1], [2, 0]]:
				add.call(pts[k[0]], k[1])
	st.index()
	grass_mat = ShaderMaterial.new()
	grass_mat.shader = preload("res://shaders/grass.gdshader")
	grass_mat.set_shader_parameter("hmap", hmap)
	grass_mat.set_shader_parameter("noise", noise_tex)
	grass_mat.set_shader_parameter("tile", tile)
	grass_mat.set_shader_parameter("schnee", 1.0 if epoche == 2 else 0.0)
	if epoche == 3: # nach der Eiszeit ist das Tal gruen
		grass_mat.set_shader_parameter("dry_tip", Color(0.66, 0.67, 0.33))
		grass_mat.set_shader_parameter("dry_root", Color(0.27, 0.28, 0.11))
		grass_mat.set_shader_parameter("green_tip", Color(0.47, 0.57, 0.20))
		grass_mat.set_shader_parameter("green_root", Color(0.16, 0.24, 0.07))
	kahl_zeigen()
	var m := st.commit()
	m.surface_set_material(0, grass_mat)
	var xf: Array[Transform3D] = []
	for i in count:
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1, 1, 1) * rng.randf_range(0.7, 1.2)), Vector3(rng.randf_range(0, tile), 0, rng.randf_range(0, tile))))
	grass = scatter(m, xf, false)
	grass.custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 200, 800))

## Gras von Aeckern und aus Haeusern nehmen
func kahl_zeigen() -> void:
	var a := PackedVector4Array()
	var d := PackedFloat32Array()
	for q: Array in kahl.slice(0, 16):
		a.append(Vector4(q[0], q[1], q[2], q[3]))
		d.append(q[4])
	a.resize(16)
	d.resize(16)
	grass_mat.set_shader_parameter("kahl", a)
	grass_mat.set_shader_parameter("kahl_dreh", d)
	grass_mat.set_shader_parameter("kahl_zahl", mini(kahl.size(), 16))

# ---------------------------------------------------------------- Himmel, Licht, Qualitaet
func _make_sky() -> void:
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = preload("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("noise", noise_tex)
	sky_mat.set_shader_parameter("nordlicht", 1.0 if epoche == 2 else 0.0)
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
	moon.light_specular = 0.16 # sonst blendet der Glitzerpfad auf dem Wasser
	moon.shadow_blur = 1.6
	moon.shadow_normal_bias = 1.6
	add_child(moon)

func set_quality(q: int) -> void:
	Human.pelz_lagen = [7, 11, 15][q]
	water_mat.set_shader_parameter("schritte", [0, 18, 30][q])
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
	var dir := Vector3(cos(a), sin(a) * ([0.92, 0.50, 0.80][epoche - 1] as float), [0.42, 0.70, 0.52][epoche - 1]).normalized()   # Richtung zur Sonne
	sun_h = dir.y
	night = smoothstep(0.02, -0.20, sun_h)
	var i := 0
	while i < KEYS.size() - 2 and sun_h > float(KEYS[i + 1][0]):
		i += 1
	var k0: Array = KEYS[i]
	var k1: Array = KEYS[i + 1]
	var t := clampf((sun_h - float(k0[0])) / (float(k1[0]) - float(k0[0])), 0, 1)
	var c := func(n: int) -> Color: return (k0[n] as Color).lerp(k1[n], t)
	var grey := Color(0.42, 0.45, 0.49).lerp(Color(0.02, 0.03, 0.05), night) * lerpf(0.55, 1.0, smoothstep(0.0, 0.3, sun_h))
	var hor: Color = (c.call(2) as Color).lerp(grey, rain * 0.75).lerp(Color(0.20, 0.035, 0.03), red * night * 0.75) + Color(0.5, 0.55, 0.7) * flash
	sky_mat.set_shader_parameter("top_col", (c.call(1) as Color).lerp(grey * 0.8, rain * 0.8).lerp(Color(0.05, 0.008, 0.012), red * night * 0.7) + Color(0.4, 0.45, 0.6) * flash)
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
	sun.light_energy = lerpf(k0[6], k1[6], t) * (1.0 - 0.72 * rain)
	sun.visible = sun.light_energy > 0.01
	moon.look_at_from_position(Vector3.ZERO, -md)
	moon.light_energy = 0.46 * night * (1.0 - 0.5 * rain) + flash * 1.6
	moon.light_color = Color(0.62, 0.72, 1.0).lerp(Color(1.0, 0.30, 0.22), red)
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
	water_mat.set_shader_parameter("hor_col", hor)
	water_mat.set_shader_parameter("top_col", (c.call(1) as Color).lerp(grey * 0.8, rain * 0.8))
	water_mat.set_shader_parameter("nacht", night)
	water_mat.set_shader_parameter("regen", rain)
	if epoche == 2: # Winterlicht: tief stehende Sonne, blaue Schatten, dichter Dunst im Schneesturm
		var tag := 1.0 - night
		env.tonemap_exposure = lerpf(1.5, 1.16, tag)
		env.fog_density = 0.0017 + 0.020 * rain * rain
		env.fog_light_color = env.fog_light_color.lerp(Color(0.62, 0.70, 0.80), 0.35 * tag)
		env.fog_sky_affect = rain * 0.85
		env.ambient_light_color = env.ambient_light_color.lerp(Color(0.52, 0.66, 0.92), 0.45)
		sky_mat.set_shader_parameter("bounce", Color(0.62, 0.68, 0.78) * clampf(sun.light_energy, 0.05, 0.8))
		sky_mat.set_shader_parameter("nordlicht", (1.0 - rain) * (0.55 + 0.45 * sin(day * 2.4)))
		ground_mat.set_shader_parameter("glanz", (1.5 * tag + 0.12) * (1.0 - rain))
	ground_mat.set_shader_parameter("dunst", env.fog_light_color)
	ground_mat.set_shader_parameter("dunst_dichte", env.fog_density)
	var licht := sun if sun.visible else moon
	ground_mat.set_shader_parameter("dunst_sonne", licht.light_color * licht.light_energy)
	ground_mat.set_shader_parameter("sonne", licht.global_basis.z)
	if hoehle:
		hoehle.light(env)

func advance(dt: float, focus: Vector3, player: Vector3) -> void:
	_wet = 0.0 if epoche == 2 else move_toward(_wet, rain, dt * (0.05 if rain > _wet else 0.012))
	ground_mat.set_shader_parameter("nass", _wet)
	hour += dt * 24.0 / DAY_SECONDS
	if hour >= 24.0:
		hour -= 24.0
		day += 1
	update_light()
	grass_mat.set_shader_parameter("center", focus)
	grass_mat.set_shader_parameter("player", player)
	var im := 1.0 if player.y < -0.05 and player.x < 1000.0 else 0.0
	water_mat.set_shader_parameter("mensch", Vector4(player.x, player.z, clampf(mood.run / 3.0, 0.0, 1.0), im))
	mood.tick(dt, focus, player)
	breaks.tick(minf(dt, 0.05), player)
