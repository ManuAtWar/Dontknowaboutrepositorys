extends Node3D
## Die Hoehle im Berg: ein eigener Ort weit weg vom Tal, mit eigenem Boden, Waenden, Licht und Klang.
## Drinnen gilt x > FERN. Karten und Fels kommen aus assets/hoehle/hoehle.bin (tools/hoehle_bauen.py).

const FERN := 2000.0
const AB := Vector3(3000, 0, 3000)          ## Verschiebung der Hoehle
const NEST := Vector3(40.0, 0, -55.4)
const TEICH := Vector3(17, 0, -68)
const WAND := Vector3(18, 0, -94.2)
const SCHACHT := Vector3(20.5, 0, -61)
const TEICH_Y := 4.74
## Name, ab wann man es erlebt hat, Zeile beim Malen; Reihenfolge = Reihenfolge des Lebens
const BILDER := [
	["hand", "Deine Hand. Du legst sie auf den Stein und pustest rote Erde darüber. Ich war hier."],
	["feuer", "Das erste Feuer. Der Abend, an dem die Angst kleiner wurde."],
	["jagd", "Die erste Jagd. Sie war schneller als du. Der Speer war schneller als sie."],
	["huette", "Die Hütte. Schief. Aber deine."],
	["rudel", "Die Nacht, in der sie lachten."],
	["bruder", "Oru. Zwei Hände, die sich nicht mehr loslassen."],
	["baer", "Der, der hier wohnte."],
	["blutnacht", "Der rote Mond. Ihr standet Rücken an Rücken."],
	["narbe", "Narbe, der alte Leopard. So groß war er wirklich. Fast."],
	["tal", "Das Tal. Damit die, die nach dir kommen, nach Hause finden."]]
## Platz an der Wand: x, y, Groesse
const PLATZ := {"hand": [-0.10, 1.42, 0.62], "feuer": [-0.98, 1.36, 1.05], "jagd": [0.86, 1.42, 1.35], "huette": [-1.92, 1.45, 1.05], "rudel": [1.95, 1.45, 1.1],
	"bruder": [-1.25, 2.32, 1.0], "baer": [-0.22, 2.36, 1.25], "blutnacht": [0.88, 2.42, 1.15], "narbe": [1.90, 2.40, 1.1], "tal": [-2.15, 2.36, 1.0]}

## Epoche 2: neue Bilder zwischen und unter den verblassten alten
const BILDER2 := [
	["hand2", "Deine Hand neben der alten. Vierzigtausend Winter, und sie passen aufeinander."],
	["eisjagd", "Rentiere. Der Schnee trug ihre Spuren, und die Spuren trugen dich."],
	["woelfe", "Die Nacht, in der das Rudel kam. Einer von ihnen stand auf deiner Seite."],
	["mammut", "Der Berg, der ging. Drei Speere, eine Grube, ein ganzer Winter Leben."],
	["baer", "Der, der hier wohnte. Er war schon immer hier."]]
const PLATZ2 := {"hand2": [0.42, 1.02, 0.62], "eisjagd": [-1.10, 0.74, 1.15], "woelfe": [1.45, 0.76, 1.10], "baer": [0.35, 1.98, 0.95], "mammut": [-1.30, 2.02, 1.40]}
const DATEI := {"hand2": "hand"}

var v: Survival
var g: Node
var w: World
var drin := false
var tor := Vector3.ZERO           ## Eingang im Tal
var tor_dir := Vector3.FORWARD    ## zeigt vom Berg ins Tal
var baer: Beast
var _nx := 0
var _nz := 0
var _x0 := 0.0
var _z0 := 0.0
var _st := 0.25
var _fl := PackedFloat32Array()
var _ce := PackedFloat32Array()
var _d := PackedFloat32Array()
var _stone := PackedFloat32Array()
var _innen: Node3D
var _schein: OmniLight3D          ## weicher Widerschein, damit man sich selbst sieht
var _sky: SpotLight3D
var _shaft: MeshInstance3D
var _mats: Array[Decal] = []
var _pics := {}
var _t := 0.0
var _wege := PackedInt32Array()   ## Abstand zum Ziel in Schritten, Raster 0,5 m
var _wege_t := 0.0
var _gang := PackedByteArray()
var _gw := 0
var _gh := 0
var _bats: MultiMeshInstance3D
var _bat_t := -1.0
var _bat0: Array[Vector3] = []
var _snd := {}
var _echo := -1
var _wechsel := 0.0
var _brumm := 0.0
var _hint := {}

func setup(s: Survival) -> void:
	v = s
	g = s.g
	w = g.world
	_load()
	w.hoehle = self
	_portal()
	_dinge()
	_licht()
	_fleder()
	baer = Beast.new()
	add_child(baer)
	baer.kind = "baer"
	baer.setup(true, w, NEST + AB)
	baer.mode = "schlaf"
	for n: String in ["tropfen", "baer_schnarch"]:
		var p: Node = AudioStreamPlayer3D.new() if n == "baer_schnarch" else AudioStreamPlayer.new()
		var st: AudioStreamWAV = load("res://assets/audio/%s.wav" % n)
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_end = int(st.get_length() * st.mix_rate)
		p.stream = st
		add_child(p)
		_snd[n] = p
	(_snd.baer_schnarch as AudioStreamPlayer3D).unit_size = 7.0
	(_snd.baer_schnarch as AudioStreamPlayer3D).max_distance = 45.0
	(_snd.baer_schnarch as AudioStreamPlayer3D).position = w.ground(NEST + AB)
	var r := AudioEffectReverb.new()
	r.room_size = 0.85
	r.wet = 0.22
	r.damping = 0.35
	AudioServer.add_bus_effect(0, r)
	_echo = AudioServer.get_bus_effect_count(0) - 1
	AudioServer.set_bus_effect_enabled(0, _echo, false)
	_innen.visible = false

func _exit_tree() -> void:
	for p in _snd.values():
		p.stop()
	if _echo >= 0:
		AudioServer.remove_bus_effect(0, _echo)

# ---------------------------------------------------------------- Fels und Karten
func _load() -> void:
	var b := FileAccess.get_file_as_bytes("res://assets/hoehle/hoehle.bin")
	var nv := b.decode_s32(0)
	var ni := b.decode_s32(4)
	_nx = b.decode_s32(8)
	_nz = b.decode_s32(12)
	var ns := b.decode_s32(16)
	_x0 = b.decode_float(20)
	_z0 = b.decode_float(24)
	_st = b.decode_float(28)
	var o := 36
	var vb := b.slice(o, o + nv * 12).to_float32_array()
	o += nv * 12
	var nb := b.slice(o, o + nv * 12).to_float32_array()
	o += nv * 12
	var idx := b.slice(o, o + ni * 4).to_int32_array()
	o += ni * 4
	var c := _nx * _nz * 4
	_fl = b.slice(o, o + c).to_float32_array()
	_ce = b.slice(o + c, o + c * 2).to_float32_array()
	_d = b.slice(o + c * 2, o + c * 3).to_float32_array()
	_stone = b.slice(o + c * 3, o + c * 3 + ns * 12).to_float32_array()
	var vs := PackedVector3Array()
	var no := PackedVector3Array()
	var co := PackedColorArray()
	vs.resize(nv)
	no.resize(nv)
	co.resize(nv)
	for i in nv:
		var p := Vector3(vb[i * 3], vb[i * 3 + 1], vb[i * 3 + 2])
		vs[i] = p
		no[i] = Vector3(nb[i * 3], nb[i * 3 + 1], nb[i * 3 + 2])
		var k := 0.5 + 0.5 * sin(p.y * 2.3 + sin(p.x * 0.31) * 2.0 + sin(p.z * 0.23) * 2.0) # Schichten im Kalk
		var tone := Color(0.50, 0.42, 0.33).lerp(Color(0.38, 0.33, 0.29), k)
		if no[i].y > 0.6: # Lehmboden
			tone = tone.lerp(Color(0.33, 0.25, 0.18), 0.75)
		if absf(p.z - WAND.z) < 0.8 and absf(p.x - WAND.x) < 3.1 and p.y > 5.9: # helle, glatte Malwand
			tone = Color(0.64, 0.56, 0.44)
		co[i] = tone
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = vs
	ar[Mesh.ARRAY_NORMAL] = no
	ar[Mesh.ARRAY_COLOR] = co
	ar[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	var kalk := w.fels.duplicate() as ShaderMaterial
	kalk.set_shader_parameter("flechte", 0.0)
	m.surface_set_material(0, kalk)
	_innen = Node3D.new()
	_innen.position = AB
	add_child(_innen)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_innen.add_child(mi)

func _map(a: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf((x - AB.x - _x0) / _st, 0.0, _nx - 1.001)
	var fz := clampf((z - AB.z - _z0) / _st, 0.0, _nz - 1.001)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var k := fz - j
	return lerpf(lerpf(a[j * _nx + i], a[j * _nx + i + 1], u), lerpf(a[(j + 1) * _nx + i], a[(j + 1) * _nx + i + 1], u), k)

func boden(x: float, z: float) -> float:
	return _map(_fl, x, z)

func decke(x: float, z: float) -> float:
	return _map(_ce, x, z)

## Abstand zur Wand, negativ im Fels
func frei(x: float, z: float) -> float:
	return _map(_d, x, z)

func im_fels(p: Vector3) -> bool:
	return frei(p.x, p.z) < 0.0 or p.y > decke(p.x, p.z) or p.y < boden(p.x, p.z)

func push(p: Vector3, r: float) -> Vector3:
	for i in range(0, _stone.size(), 3):
		var d := Vector2(p.x - AB.x - _stone[i], p.z - AB.z - _stone[i + 1])
		var l := d.length()
		if l < _stone[i + 2] + r and l > 0.001:
			d *= (_stone[i + 2] + r) / l
			p.x = AB.x + _stone[i] + d.x
			p.z = AB.z + _stone[i + 1] + d.y
	for k in 4:
		var f := frei(p.x, p.z)
		if f >= r:
			break
		var e := 0.3
		var n := Vector2(frei(p.x + e, p.z) - frei(p.x - e, p.z), frei(p.x, p.z + e) - frei(p.x, p.z - e))
		if n.length() < 0.0001:
			break
		n = n.normalized() * minf(r - f, 0.5)
		p.x += n.x
		p.z += n.y
	return p

## Die Kamera bleibt im Hohlraum: vom Menschen aus so weit wie frei
func blick(von: Vector3, bis: Vector3) -> Vector3:
	var n := 16
	var last := von
	for i in range(1, n + 1):
		var p := von.lerp(bis, float(i) / n)
		if frei(p.x, p.z) < 0.22:
			break
		p.y = clampf(p.y, boden(p.x, p.z) + 0.25, maxf(boden(p.x, p.z) + 0.3, decke(p.x, p.z) - 0.25))
		last = p
	return last

# ---------------------------------------------------------------- Eingang im Tal
func _portal() -> void:
	var best := 1e9
	for side: float in [1.0, -1.0]: # am Fuss der Bergflanke, wo es dahinter steil und davor flach ist
		for zi in range(-90, 60, 3):
			var z := float(zi)
			for xi in range(130, 196, 2):
				var x := side * xi
				var h := w.height(x, z)
				var up := w.height(x + side * 5.0, z) - h
				var down := h - w.height(x - side * 7.0, z)
				if up < 2.2 or up > 4.4 or absf(down) > 2.6 or w.push_out(Vector3(x - side * 3.0, 0, z), 4.0) != Vector3(x - side * 3.0, 0, z):
					continue
				var c := absf(z + 20.0) * 0.05 + absf(down) + absf(up - 3.0) + absf(w.height(x, z + 4) - w.height(x, z - 4)) * 0.8 + (0.0 if side > 0 else 4.0)
				if c < best:
					best = c
					tor = Vector3(x, h, z)
					tor_dir = Vector3(-side, 0, 0)
	var r := Vector3(-tor_dir.z, 0, tor_dir.x)
	var root := Node3D.new()
	add_child(root)
	var y := tor.y - 0.3
	var put := func(i: int, q: Vector3, s: Vector3, rot: Vector3) -> void:
		var m := MeshInstance3D.new()
		m.mesh = MeshTools.rock(80 + i, Color(0.47, 0.43, 0.38) * (0.92 + 0.04 * (i % 4)), w.fels, 0.8, 18, 12)
		m.position = tor + r * q.x + Vector3(0, y - tor.y + q.y, 0) - tor_dir * q.z
		m.rotation = rot
		m.scale = s if absf(tor_dir.x) < 0.5 else Vector3(s.z, s.y, s.x)
		root.add_child(m)
	# zwei Pfeiler, ein Sturz, Bloecke drum herum
	var i := 0
	for q: Array in [[Vector3(-2.7, 1.2, 0.6), Vector3(1.35, 2.7, 2.2)], [Vector3(2.8, 1.3, 0.9), Vector3(1.45, 2.9, 2.5)], [Vector3(0.1, 4.4, 1.4), Vector3(4.0, 1.35, 2.7)], [Vector3(-3.9, 1.6, 2.6), Vector3(2.0, 3.1, 2.4)], [Vector3(4.2, 1.9, 2.9), Vector3(2.2, 3.4, 2.5)],
			[Vector3(-1.2, 5.6, 3.2), Vector3(3.0, 1.7, 2.4)], [Vector3(2.4, 5.8, 3.6), Vector3(2.6, 1.6, 2.2)], [Vector3(-4.7, 0.3, -1.2), Vector3(1.1, 0.9, 1.0)], [Vector3(4.6, 0.3, -1.5), Vector3(0.9, 0.7, 1.1)], [Vector3(3.2, 0.1, -3.0), Vector3(0.5, 0.4, 0.5)]]:
		put.call(i, q[0], q[1], Vector3(0.04 * (i % 3), 0.25 * (i % 4) - 0.3, 0.05 * (i % 2)))
		i += 1
	# drinnen sieht man nichts als Schwarz
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color(0.004, 0.004, 0.005)
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	var q := QuadMesh.new()
	q.size = Vector2(5.4, 6.0)
	q.material = dark
	var hole := MeshInstance3D.new()
	hole.mesh = q
	hole.position = tor - tor_dir * 2.2 + Vector3(0, 1.6, 0)
	hole.rotation.y = atan2(tor_dir.x, tor_dir.z)
	hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(hole)
	for s: float in [-1.0, 1.0]:
		for k in 5:
			var p := tor + r * s * (2.7 + 0.15 * k) - tor_dir * (k * 0.9 - 0.6)
			w.block(Vector2(p.x, p.z), 1.15)

# ---------------------------------------------------------------- Einrichtung
func _innen_ort(x: float, z: float) -> Vector3:
	return Vector3(x, boden(x + AB.x, z + AB.z), z)

func _add(m: Mesh, p: Vector3, s := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.position = p
	n.scale = s
	n.rotation = rot
	_innen.add_child(n)
	return n

func _dinge() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var bone := Color(0.80, 0.74, 0.62)
	# Knochen: vorn wenige, beim Nest viele
	var st := MeshTools.begin()
	MeshTools.tube(st, Vector3(-0.17, 0.02, 0), Vector3(0.17, 0.025, 0), 0.013, 0.013, bone, 8)
	for x: float in [-0.18, 0.18]:
		for z: float in [-0.012, 0.012]:
			MeshTools.ball(st, Vector3(x, 0.022, z), Vector3(0.022, 0.018, 0.018), bone, 8, 6)
	var lang := MeshTools.done(st, w.vcol)
	st = MeshTools.begin()
	for i in 6:
		var pts: Array = []
		for k in 7:
			var a := PI * k / 6.0
			pts.append(Vector3(cos(a) * 0.15, sin(a) * 0.19 * (1.0 - 0.06 * i), i * 0.075 + sin(a) * 0.03))
		for k in 6:
			MeshTools.tube(st, pts[k], pts[k + 1], 0.0085, 0.0075, bone, 6)
	MeshTools.tube(st, Vector3(0, 0.185, -0.05), Vector3(0, 0.14, 0.46), 0.02, 0.016, bone, 7)
	var rippen := MeshTools.done(st, w.vcol)
	st = MeshTools.begin()
	MeshTools.ball(st, Vector3(0, 0.10, 0), Vector3(0.095, 0.080, 0.115), bone, 16, 10)
	MeshTools.ball(st, Vector3(0, 0.065, 0.15), Vector3(0.050, 0.044, 0.11), bone, 14, 8)
	for s: float in [-1.0, 1.0]:
		MeshTools.ball(st, Vector3(s * 0.052, 0.112, 0.082), Vector3(0.024, 0.024, 0.022), Color(0.07, 0.05, 0.04), 10, 7)
		MeshTools.tube(st, Vector3(s * 0.026, 0.045, 0.235), Vector3(s * 0.028, -0.002, 0.245), 0.008, 0.001, Color(0.9, 0.86, 0.76), 6)
		MeshTools.ball(st, Vector3(s * 0.085, 0.075, 0.03), Vector3(0.016, 0.018, 0.075), bone, 8, 6)
	MeshTools.ball(st, Vector3(0, 0.088, 0.248), Vector3(0.018, 0.018, 0.018), Color(0.09, 0.06, 0.05), 8, 6)
	var schaedel := MeshTools.done(st, w.vcol)
	for q: Array in [[-6.5, -28.5, 5, 2.0], [22.0, -66.0, 10, 6.0], [39.0, -55.0, 26, 2.1], [-23.0, -35.0, 4, 1.5], [6.0, -43.5, 2, 0.7]]:
		for i in int(q[2]):
			var a := rng.randf() * TAU
			var d := sqrt(rng.randf()) * float(q[3])
			var p := _innen_ort(q[0] + cos(a) * d, q[1] + sin(a) * d)
			if frei(p.x + AB.x, p.z + AB.z) < 0.35 or p.y < TEICH_Y + 0.05:
				continue
			var m: Mesh = rippen if i % 7 == 3 else (schaedel if i % 9 == 4 else lang)
			_add(m, p, Vector3.ONE * rng.randf_range(0.8, 1.5), Vector3(rng.randf_range(-0.1, 0.1), rng.randf() * TAU, 0))
	# Lager des Baeren: Mulde aus Gras und Laub
	st = MeshTools.begin()
	for i in 260:
		var a := rng.randf() * TAU
		var d := 0.55 + rng.randf() * 0.85
		var p := Vector3(cos(a) * d, 0.02 + rng.randf() * 0.12, sin(a) * d)
		var dir := Vector3(-sin(a), rng.randf_range(-0.1, 0.25), cos(a)).rotated(Vector3.UP, rng.randf_range(-0.7, 0.7)) * rng.randf_range(0.14, 0.34)
		MeshTools.tube(st, p, p + dir, 0.006, 0.003, Color(0.46, 0.36, 0.20) * rng.randf_range(0.6, 1.1), 4)
	_add(MeshTools.done(st, w.vcol), _innen_ort(NEST.x, NEST.z), Vector3(1.15, 1, 1.15))
	# Bergkristall: glimmt, sobald Licht darauf faellt
	var kr := StandardMaterial3D.new()
	kr.vertex_color_use_as_albedo = true
	kr.roughness = 0.06
	kr.metallic_specular = 1.0
	kr.metallic = 0.15
	kr.emission_enabled = true
	kr.emission = Color(0.34, 0.45, 0.62)
	kr.emission_energy_multiplier = 0.10
	for k in 3:
		st = MeshTools.begin()
		for i in 9:
			var a := rng.randf() * TAU
			var lean := rng.randf_range(0.1, 0.75)
			var dir := Vector3(cos(a) * lean, 1.0, sin(a) * lean).normalized()
			var len_ := rng.randf_range(0.16, 0.52) * (1.2 - lean * 0.6)
			var b := Vector3(cos(a), 0, sin(a)) * lean * 0.12
			var r := len_ * 0.13
			var tone := Color(0.78, 0.84, 0.95) if k < 2 else Color(0.70, 0.55, 0.88)
			MeshTools.tube(st, b - dir * 0.05, b + dir * len_, r, r * 0.92, tone, 6)
			MeshTools.tube(st, b + dir * len_, b + dir * (len_ + r * 1.7), r * 0.92, 0.001, tone, 6)
		var m := MeshTools.done(st, kr)
		for i in 13:
			var c: Array = [[20.0, -62.0, 8.5], [-24.0, -34.0, 3.0], [27.0, -62.0, 6.0], [10.0, -49.0, 3.0]][i % 4]
			var a := rng.randf() * TAU
			var p := _innen_ort(c[0] + cos(a) * c[2], c[1] + sin(a) * c[2])
			for q in 40: # nah an die Wand ruecken
				if frei(p.x + AB.x, p.z + AB.z) > 0.30:
					break
				p = _innen_ort(lerpf(p.x, c[0], 0.04), lerpf(p.z, c[1], 0.04))
			if frei(p.x + AB.x, p.z + AB.z) < 0.9:
				_add(m, p, Vector3.ONE * rng.randf_range(0.6, 1.3), Vector3(0, rng.randf() * TAU, 0))
	# Teich: still, dunkel, klar
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.02, 0.045, 0.05, 0.72)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.roughness = 0.03
	wm.metallic_specular = 0.9
	wm.normal_enabled = true
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 1.2
	var fn := FastNoiseLite.new()
	fn.frequency = 0.012
	nt.noise = fn
	wm.normal_texture = nt
	wm.normal_scale = 0.22
	wm.uv1_scale = Vector3(3, 3, 3)
	var pm := PlaneMesh.new()
	pm.size = Vector2(9, 8)
	pm.material = wm
	_add(pm, Vector3(TEICH.x, TEICH_Y, TEICH.z)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Alte Feuerstelle vorn: hier war schon jemand
	var rm := MeshTools.rock(3, Color(0.30, 0.27, 0.25), w.fels)
	for i in 8:
		var a := TAU * i / 8
		_add(rm, _innen_ort(-3.0 + cos(a) * 0.5, -24.0 + sin(a) * 0.5) + Vector3(0, 0.03, 0), Vector3.ONE * (0.11 + 0.03 * sin(i * 2.3)), Vector3(0, i * 1.7, 0))

func _licht() -> void:
	_sky = SpotLight3D.new() # Tageslicht faellt durch den Schacht
	_sky.position = Vector3(SCHACHT.x, 21.0, SCHACHT.z)
	_sky.rotation.x = -PI / 2
	_sky.spot_range = 24.0
	_sky.spot_angle = 15.0
	_sky.spot_attenuation = 0.5
	_sky.shadow_enabled = true
	_sky.light_volumetric_fog_energy = 6.0
	_innen.add_child(_sky)
	var st := MeshTools.begin()
	MeshTools.tube(st, Vector3(0, 8, 0), Vector3(0, -8, 0), 1.0, 2.9, Color.WHITE, 24)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial;\nrender_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;\nuniform vec3 ton = vec3(0.0);\nvarying float h;\nvoid vertex(){ h = VERTEX.y; }\nvoid fragment(){ float f = pow(clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 2.2); ALBEDO = ton * f * smoothstep(-8.0, 3.0, h); }"
	_shaft = _add(MeshTools.done(st, m), Vector3(SCHACHT.x, 13.0, SCHACHT.z))
	_shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_schein = OmniLight3D.new()
	_schein.omni_range = 7.5
	_schein.light_color = Color(1.0, 0.80, 0.60)
	_schein.light_specular = 0.0
	_innen.add_child(_schein)
	var mund := OmniLight3D.new() # Schein vom Eingang
	mund.name = "Mund"
	mund.position = Vector3(0, 11.4, 0.5)
	mund.omni_range = 17.0
	mund.omni_attenuation = 1.1
	mund.shadow_enabled = true
	_innen.add_child(mund)
	var hell := StandardMaterial3D.new()
	hell.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hell.disable_fog = true
	var q := QuadMesh.new()
	q.size = Vector2(9, 9)
	q.material = hell
	var tag := _add(q, Vector3(0, 11.5, 3.6), Vector3.ONE, Vector3(0, PI, 0)) # der helle Tag draussen
	tag.name = "Tag"
	tag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Setzt drinnen Licht und Dunst, wird von world.update_light gerufen
func light(env: Environment) -> void:
	var day := 1.0 - w.night
	env.background_mode = Environment.BG_COLOR if drin else Environment.BG_SKY
	env.adjustment_saturation = 0.86 if drin else 1.10
	if not drin:
		return
	env.background_color = Color(0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.36, 0.44, 0.60)
	env.ambient_light_energy = 0.055
	env.fog_light_color = Color(0.0, 0.0, 0.0)
	env.volumetric_fog_density = 0.020
	_sky.light_color = Color(0.74, 0.84, 1.0).lerp(Color(0.35, 0.48, 0.9), w.night)
	_sky.light_energy = lerpf(0.7, 15.0, day) * (1.0 - 0.5 * w.rain)
	(_shaft.get_active_material(0) as ShaderMaterial).set_shader_parameter("ton", Vector3(0.62, 0.74, 0.95) * lerpf(0.012, 0.16, day))
	var mund: OmniLight3D = _innen.get_node("Mund")
	mund.light_color = Color(0.86, 0.90, 1.0).lerp(Color(0.30, 0.42, 0.85), w.night)
	mund.light_energy = lerpf(0.10, 2.6, day)
	var tag: MeshInstance3D = _innen.get_node("Tag")
	((tag.mesh as QuadMesh).material as StandardMaterial3D).albedo_color = Color(0.90, 0.92, 0.95).lerp(Color(0.03, 0.045, 0.09), w.night)

# ---------------------------------------------------------------- Fledermaeuse
func _fleder() -> void:
	var st := MeshTools.begin()
	var tri := [Vector3(0, 0, 0.07), Vector3(-0.02, 0, -0.05), Vector3(0.02, 0, -0.05)]
	for s: float in [-1.0, 1.0]:
		tri.append_array([Vector3(0, 0, 0.05), Vector3(s * 0.15, 0, 0.06), Vector3(0, 0, -0.05), Vector3(s * 0.15, 0, 0.06), Vector3(s * 0.10, 0, -0.07), Vector3(0, 0, -0.05), Vector3(s * 0.15, 0, 0.06), Vector3(s * 0.30, 0, -0.04), Vector3(s * 0.10, 0, -0.07)])
	for p: Vector3 in tri:
		st.set_normal(Vector3.UP)
		st.add_vertex(p)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.035, 0.028, 0.026)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = 46
	_bats = MultiMeshInstance3D.new()
	_bats.multimesh = mm
	_bats.custom_aabb = AABB(Vector3(-10, 0, -100), Vector3(60, 40, 110))
	_bats.visible = false
	_innen.add_child(_bats)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 46:
		_bat0.append(Vector3(rng.randf_range(0.6, 1.0), rng.randf(), rng.randf() * TAU))

func _fly(dt: float) -> void:
	if _bat_t < 0.0:
		return
	_bat_t += dt
	_bats.visible = _bat_t < 7.0
	if _bat_t > 7.0:
		_bat_t = -1.0
		return
	for i in _bat0.size():
		var b := _bat0[i]
		var t := maxf(0.0, _bat_t - b.y * 1.6)
		var a := b.z + t * (2.2 + b.x)
		var r := lerpf(6.0 * b.x, 0.7, smoothstep(0.5, 4.2, t))
		var y := lerpf(11.0 - b.y * 2.5 - sin(minf(t, 1.0) * PI) * 3.4 * b.x, 26.0, smoothstep(2.0, 5.4, t))
		var p := Vector3(SCHACHT.x + cos(a) * r, y + sin(t * 9.0 + b.z) * 0.18, SCHACHT.z + sin(a) * r)
		var flap := 0.75 + 0.45 * sin(t * 42.0 + b.z * 5.0)
		_bats.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI - a) * Basis(Vector3.BACK, sin(t * 6.0 + b.z) * 0.5) * Basis.from_scale(Vector3(flap, 1, 1)), p))

# ---------------------------------------------------------------- Hinein und hinaus
func hinein() -> void:
	if v.siege != "":
		g.hud.info("Nicht jetzt. Sie kämen dir nach, und dort gibt es keinen zweiten Ausgang.")
		return
	v.stop_build()
	_go(AB + Vector3(0, 0, -1.6), PI)
	if not _hint.has("rein"):
		_hint.rein = true
		g.hud.say(["Kühle Luft. Irgendwo tropft Wasser."] if licht() else ["Kühle Luft. Irgendwo tropft Wasser.", "Ohne Fackel siehst du hier bald die Hand vor Augen nicht."])
		if v.did("hoehle") == 0:
			v.count("hoehle")

func hinaus() -> void:
	_go(tor + tor_dir * 3.2, atan2(tor_dir.x, tor_dir.z))

func _go(p: Vector3, yaw: float) -> void:
	g.hud.black.color.a = 1.0
	g.pos = w.ground(p)
	g.vel = Vector3.ZERO
	g.yaw = yaw
	g.look = Vector2(yaw + PI, 0.12)
	g.cam.position = Vector3.ZERO
	g.leo.mode = "weg" if g.leo.mode != "tot" else "tot"
	g.leo_wait = maxf(g.leo_wait, 25.0)
	g.fear = 0.0
	for b in v.pack:
		if b.mode != "tot":
			b.mode = "weg"
			b.visible = false
	_wechsel = 1.2
	schalten()

## Tal oder Hoehle: das andere wird unsichtbar und kostet nichts
func schalten() -> void:
	var now: bool = g.pos.x > FERN
	if now == drin:
		return
	drin = now
	w.visible = not drin
	_innen.visible = drin
	AudioServer.set_bus_effect_enabled(0, _echo, drin)
	for f: Campfire in g.fires:
		f.visible = (f.position.x > FERN) == drin
	if not drin:
		w.env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if w.web else Environment.AMBIENT_SOURCE_SKY
	w.update_light()

func licht() -> bool:
	return v.s.waffe == "fackel" and v.s.glut > 0

func wasser(p: Vector3) -> bool:
	return Vector2(p.x - AB.x - TEICH.x, p.z - AB.z - TEICH.z).length() < 4.2

# ---------------------------------------------------------------- Malen
func erlebt() -> Array:
	var s: Dictionary = v.s
	var ok := {"hand": true, "feuer": s.feuer_gemacht > 0, "jagd": v.did("erlegt") > 0, "huette": v.did("bau_huette") > 0, "rudel": v.did("rudel") > 0, "bruder": bool(s.bruder), "baer": v.did("baer") > 0, "blutnacht": v.did("blutnacht") > 0, "narbe": v.did("narbe") > 0, "tal": s.kap >= 6}
	if v.eis:
		ok = {"hand2": v.did("ahnen") > 0, "eisjagd": v.did("erlegt") > 0, "woelfe": v.did("rudel") > 0, "mammut": v.did("mammut") > 0, "baer": v.did("baer") > 0}
	if World.epoche == 3: # an dieser Wand ist alles gesagt
		return []
	return (BILDER2 if v.eis else BILDER).filter(func(b: Array) -> bool: return ok[b[0]]).map(func(b: Array) -> String: return b[0])

func offen() -> String: ## das naechste Bild, das man malen kann
	for k: String in erlebt():
		if k not in v.s.bilder:
			return k
	return ""

func platz(k: String, alt := false) -> Vector3:
	var q: Array = PLATZ2[k] if not PLATZ.has(k) or v.eis and PLATZ2.has(k) and not alt else PLATZ[k]
	return Vector3(AB.x + WAND.x + q[0], boden(AB.x + WAND.x, AB.z + WAND.z + 1.5) + q[1], AB.z + WAND.z)

func an_wand() -> bool:
	return drin and absf(g.pos.x - AB.x - WAND.x) < 3.2 and g.pos.z - AB.z - WAND.z < 2.6

func bild(k: String, alt := false) -> void:
	var name_ := ("alt_" if alt else "") + k
	if _pics.has(name_):
		return
	var d := Decal.new()
	var gr: float = PLATZ2[k][2] if not PLATZ.has(k) or v.eis and PLATZ2.has(k) and not alt else PLATZ[k][2]
	d.size = Vector3(gr, 1.6, gr)
	d.texture_albedo = load("res://assets/malerei/%s.png" % DATEI.get(k, k))
	d.rotation.x = PI / 2 # wirft nach -z auf die Wand
	d.position = platz(k, alt)
	d.upper_fade = 0.05
	d.lower_fade = 0.05
	d.albedo_mix = 0.88 if alt else 1.0
	d.modulate = Color(1, 1, 1, 0.85 if alt else 1.0)
	add_child(d)
	_pics[name_] = d

func zeige_bilder() -> void:
	for k: String in _pics.keys():
		if k not in v.s.bilder and not (k.begins_with("alt_") and k.substr(4) in v.s.alt.get("bilder", [])):
			_pics[k].queue_free()
			_pics.erase(k)
	for k: String in v.s.alt.get("bilder", []):
		bild(k, true)
	for k: String in v.s.bilder:
		bild(k)

func fertig(k: String) -> void:
	bild(k)
	(_pics[k] as Decal).albedo_mix = 1.0
	(_pics[k] as Decal).modulate.a = 1.0
	if k not in v.s.bilder:
		v.s.bilder.append(k)
	v.count("gemalt")
	for b: Array in BILDER2 if v.eis else BILDER:
		if b[0] == k:
			g.hud.say([b[1]])
	if offen() == "":
		g.hud.info("Mehr hast du noch nicht erlebt. Komm wieder, wenn es etwas zu erzählen gibt.")
	g.save_game()

# ---------------------------------------------------------------- Der Baer
## Wege durch die Gaenge: von jedem halben Meter aus die Schritte bis zum Ziel
func _fluten(ziel: Vector3) -> void:
	_gw = int(_nx * _st * 2.0) + 1
	_gh = int(_nz * _st * 2.0) + 1
	if _gang.is_empty(): # wo ein Baer durchpasst, einmal ausgerechnet; der Rand bleibt zu
		_gang.resize(_gw * _gh)
		for y in range(1, _gh - 1):
			for x in range(1, _gw - 1):
				_gang[y * _gw + x] = int(frei(x * 0.5 + 0.25 + _x0 + AB.x, y * 0.5 + 0.25 + _z0 + AB.z) > 0.38)
		for i in range(0, _stone.size(), 3): # Tropfsteine stehen im Weg, also aussen herum
			var r := _stone[i + 2] + 0.35
			for y in range(maxi(1, int((_stone[i + 1] - r - _z0) * 2.0)), mini(_gh - 1, int((_stone[i + 1] + r - _z0) * 2.0) + 1)):
				for x in range(maxi(1, int((_stone[i] - r - _x0) * 2.0)), mini(_gw - 1, int((_stone[i] + r - _x0) * 2.0) + 1)):
					if Vector2(x * 0.5 + 0.25 + _x0 - _stone[i], y * 0.5 + 0.25 + _z0 - _stone[i + 1]).length() < r:
						_gang[y * _gw + x] = 0
	_wege.resize(_gw * _gh)
	_wege.fill(-1)
	var q := PackedInt32Array([_feld(ziel)])
	_wege[q[0]] = 0
	var i := 0
	while i < q.size():
		var c := q[i]
		var n := _wege[c] + 1
		i += 1
		for p: int in [c + 1, c - 1, c + _gw, c - _gw]:
			if p >= 0 and p < _wege.size() and _wege[p] < 0 and _gang[p] == 1:
				_wege[p] = n
				q.append(p)

func _feld(p: Vector3) -> int:
	return clampi(int((p.z - AB.z - _z0) * 2.0), 1, _gh - 2) * _gw + clampi(int((p.x - AB.x - _x0) * 2.0), 1, _gw - 2)

func _naechster(von: Vector3, ziel: Vector3) -> Vector3:
	if von.distance_to(ziel) < 2.0 or _wege.is_empty():
		return ziel
	var a := _feld(von)
	for k in 4: # vier Felder voraus, das glaettet den Weg
		var best := a
		var bd := 1 << 20
		for p: int in [a, a + 1, a - 1, a + _gw, a - _gw, a + _gw + 1, a + _gw - 1, a - _gw + 1, a - _gw - 1]:
			if p >= 0 and p < _wege.size() and _wege[p] >= 0 and _wege[p] < bd:
				bd = _wege[p]
				best = p
		a = best
	return w.ground(Vector3((a % _gw) * 0.5 + 0.25 + _x0 + AB.x, 0, (a / _gw) * 0.5 + 0.25 + _z0 + AB.z))

func reset() -> void:
	baer.revive()
	baer.position = w.ground(NEST + AB)
	baer.mode = "schlaf"
	baer.visible = true
	_bat_t = -1.0
	_hint.clear()
	zeige_bilder()

func _bear(dt: float) -> void:
	var s: Dictionary = v.s
	if v.did("baer") > 0 and baer.mode != "tot":
		baer.visible = false
		return
	var d := baer.position.distance_to(g.pos)
	var bed := w.ground(NEST + AB)
	baer.timer -= dt
	_brumm -= dt
	var fire: bool = licht() or g.near_fire(4.0) != null
	_wege_t -= dt
	match baer.mode:
		"schlaf":
			baer.life = minf(baer.full, baer.life + dt * 0.02)
			var ear: float = 2.3 if v.sneak else (12.0 if g.vel.length() > 3.4 else 6.0)
			if g.vel.length() < 0.2:
				ear = 1.8
			if d < 16.0 and not _hint.has("schnarch"):
				_hint.schnarch = true
				g.hud.say(["Da atmet etwas. Tief und langsam. Es schläft.", "Schleich. Oder geh."])
			if d < ear:
				_wecken()
		"wach": # richtet sich auf und bruellt
			g.fear = 1.0
			baer.toward(g.pos, 0.25, dt)
			if baer.timer < 0:
				baer.mode = "angriff"
				baer.timer = 9.0
		"angriff":
			g.fear = 1.0
			if _wege_t < 0:
				_wege_t = 0.45
				_fluten(g.pos)
			baer.toward(_naechster(baer.position, g.pos), 4.9 if not fire else 3.9, dt)
			if d < 1.75:
				var got := v.wound(0.34, baer.position)
				g._play("baer_brumm", 0, 0.9)
				if got > 0:
					g.vel = (g.pos - baer.position).normalized() * 6.0
				baer.mode = "drohen"
				baer.timer = randf_range(2.0, 3.2)
			elif baer.timer < 0 or fire and d < 5.0 and randf() < dt * 0.55:
				baer.mode = "drohen" # das Feuer haelt ihn auf Abstand
				baer.timer = randf_range(2.5, 4.5)
			if g.pos.z - AB.z > -24.0 or d > 38.0: # weiter hinaus folgt er nicht
				baer.mode = "heim"
		"drohen":
			g.fear = 0.8
			var to: Vector3 = (g.pos - baer.position) * Vector3(1, 0, 1)
			var ring := 4.6 if fire else 3.2
			if d < ring:
				baer.toward(baer.position - to.normalized() * 2.0, 1.6, dt)
			else:
				baer.toward(baer.position + to.normalized().rotated(Vector3.UP, 0.9) * 2.0, 1.2, dt)
			if _brumm < 0:
				_brumm = randf_range(1.6, 3.0)
				g._play("baer_brumm", -3)
			if baer.timer < 0:
				baer.mode = "angriff"
				baer.timer = 8.0
		"flucht": # verletzt oder verbrannt: kurz zurueck
			baer.toward(_naechster(baer.position, bed) if d > 6.0 else baer.position - (g.pos - baer.position) * Vector3(1, 0, 1), 4.5, dt)
			baer.timer = minf(baer.timer, 2.2)
			if baer.timer < 0:
				baer.mode = "drohen"
				baer.timer = 1.5
		"heim":
			g.fear = move_toward(g.fear, 0.0, dt * 0.3)
			if _wege_t < 0:
				_wege_t = 1.0
				_fluten(bed)
			baer.toward(_naechster(baer.position, bed), 2.2, dt)
			if baer.position.distance_to(bed) < 1.0:
				baer.mode = "schlaf"
			elif d < 7.0 and v.ruhe <= 0.0:
				baer.mode = "angriff"
				baer.timer = 6.0
		"tot":
			g.fear = move_toward(g.fear, 0.0, dt * 0.4)
	baer.look = g.pos if baer.mode in ["wach", "angriff", "drohen"] else Vector3.INF
	baer.tick(dt)
	if s.leben <= 0:
		baer.mode = "heim"

func _wecken() -> void:
	baer.mode = "wach"
	baer.timer = 1.7
	g._play("baer_bruell", 3)
	w.breaks.shake = maxf(w.breaks.shake, 0.9)
	if not _hint.has("wach"):
		_hint.wach = true
		g.hud.say(["Ein Höhlenbär!" if licht() else "Etwas Riesiges steht im Dunkeln auf.", "Halt die Fackel zwischen euch. Oder lauf zum Licht."])

## Floetenspiel: der Baer verliert die Lust
func lied() -> void:
	if drin and baer.mode in ["drohen", "angriff", "wach"]:
		baer.mode = "heim"
		g.hud.say(["Er legt den Kopf schief. Dann dreht er sich um und trottet zurück in sein Lager."])

func getoetet() -> void:
	v.count("baer")
	g.hud.banner("Der Berg gehört dir")
	g.hud.say(["Er fällt. Es wird sehr still.", "Größer als alles, was du je erlegt hast. Du dankst ihm."])

# ---------------------------------------------------------------- Ablauf
func tick(dt: float) -> void:
	_t += dt
	_wechsel -= dt
	schalten()
	if _pics.size() != v.s.bilder.size() + v.s.alt.get("bilder", []).size() and g.busy != "malen":
		zeige_bilder()
	for n: String in _snd:
		var want := -60.0
		if drin:
			want = -9.0 if n == "tropfen" else (0.0 if baer.mode == "schlaf" and baer.visible else -60.0)
		_snd[n].volume_db = lerpf(_snd[n].volume_db, want, 1.0 - exp(-dt * 3.0))
		if drin and not _snd[n].playing:
			_snd[n].play()
		elif not drin and _snd[n].playing and _snd[n].volume_db < -50.0:
			_snd[n].stop()
	if not drin:
		if _wechsel < 0 and g.busy == "" and not g.sleeping:
			var q: Vector3 = g.pos - tor
			var tief := -q.dot(tor_dir)
			var seit := absf(q.dot(Vector3(-tor_dir.z, 0, tor_dir.x)))
			if tief > 0.9 and tief < 5.0 and seit < 2.2:
				hinein()
				_wechsel = 1.2
		return
	if _wechsel < 0 and g.pos.z - AB.z > 0.4:
		hinaus()
		return
	_schein.visible = licht()
	_schein.light_energy = 0.55 * v._torch.light_energy / 3.2
	_schein.global_position = g.pos.lerp(g.cam.position, 0.45) + Vector3(0, 1.3, 0)
	_fly(dt)
	_bear(dt)
	var l: Vector3 = g.pos - AB
	if not _hint.has("fleder") and Vector2(l.x - SCHACHT.x, l.z - SCHACHT.z).length() < 9.0:
		_hint.fleder = true
		_bat_t = 0.0
		g._play("fleder", 0)
		g.hud.say(["Der Boden hebt sich. Nein, die Decke. Hunderte Flügel."])
	if an_wand() and not _hint.has("wand"):
		_hint.wand = true
		if v.s.bilder.is_empty():
			g.hud.say(["Eine Wand, glatt wie Haut. Hier regnet es nie.", "Was man hier hinterlässt, bleibt."] + ([] if "ocker" in v.s.funde else ["Dafür bräuchtest du Farbe. Rote Erde vielleicht."]))
	if not licht() and l.z < -12.0 and not g.near_fire(9.0) and not _hint.has("dunkel"):
		_hint.dunkel = true
		g.hud.say(["Du hörst nur noch dich selbst. Zünde eine Fackel an: Taste 4."])
	if g.busy == "malen":
		var k: String = g.target.bild
		bild(k)
		var u: float = clampf(g.busy_t / g.busy_len, 0.0, 1.0)
		(_pics[k] as Decal).modulate.a = smoothstep(0.08, 0.95, u)
