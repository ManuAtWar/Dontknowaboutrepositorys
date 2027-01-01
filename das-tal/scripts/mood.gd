extends Node3D
## Stimmung: Vogelschwaerme, Staub beim Rennen, Mücken im Gegenlicht, Gluehwuermchen, Nebel ueber dem Fluss.

const SOFT: Texture2D = preload("res://assets/textures/weich.png")
var run := 0.0          ## Tempo des Menschen, setzt main.gd
var mist := 0.0         ## 0..1, Morgennebel
var _w: World
var _t := 0.0
var _flocks: Array[Node3D] = []
var _bird_mat: ShaderMaterial
var _mist_node: MultiMeshInstance3D
var _mist_mat: StandardMaterial3D
var _dust: CPUParticles3D
var _motes: CPUParticles3D
var _flies: CPUParticles3D
const FISCHE := 26
var _fisch: MultiMeshInstance3D
var _still := 0.0       ## so lange steht der Mensch ruhig im Wasser
var _fische: Array[Dictionary] = []   ## Ort, Richtung, Tempo, Ziel, Schreck

func setup(w: World) -> void:
	_w = w
	_make_birds()
	_make_mist()
	if World.epoche != 2: # in der Eiszeit liegt Eis darueber
		_make_fische()
	_dust = _cloud(34, 1.7, 0.75, false, [[0.0, 0.0], [0.15, 0.50], [1.0, 0.0]])
	_dust.emission_box_extents = Vector3(0.14, 0.02, 0.14)
	_dust.direction = Vector3.UP
	_dust.spread = 60
	_dust.initial_velocity_min = 0.2
	_dust.initial_velocity_max = 0.7
	_dust.scale_amount_min = 0.6
	_dust.scale_amount_max = 1.5
	_dust.emitting = false
	_motes = _cloud(90, 7.0, 0.030, true, [[0.0, 0.0], [0.2, 1.0], [0.8, 1.0], [1.0, 0.0]])
	_motes.emission_box_extents = Vector3(11, 2.0, 11)
	_motes.spread = 180
	_motes.initial_velocity_min = 0.1
	_motes.initial_velocity_max = 0.45
	_motes.preprocess = 7.0
	_flies = _cloud(60, 5.0, 0.055, true, [[0.0, 0.0], [0.15, 1.0], [0.3, 0.1], [0.5, 1.0], [0.65, 0.05], [0.85, 0.9], [1.0, 0.0]])
	_flies.emission_box_extents = Vector3(16, 0.7, 16)
	_flies.spread = 180
	_flies.initial_velocity_min = 0.1
	_flies.initial_velocity_max = 0.4
	_flies.preprocess = 5.0
	for p: CPUParticles3D in [_motes, _flies]: # nicht direkt vor der Linse
		var m := (p.mesh as QuadMesh).material as StandardMaterial3D
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		m.distance_fade_min_distance = 1.0
		m.distance_fade_max_distance = 4.0

func _soft_mat(add: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = SOFT
	m.disable_fog = add
	return m

func _cloud(n: int, life: float, size: float, add: bool, fade: Array) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.gravity = Vector3.ZERO
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(fade.map(func(x: Array) -> float: return x[0]))
	g.colors = PackedColorArray(fade.map(func(x: Array) -> Color: return Color(1, 1, 1, x[1])))
	p.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := _soft_mat(add)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true # sonst stehen ruhende Teilchen als schwarze Scheiben da
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p

func _tint(p: CPUParticles3D, c: Color) -> void:
	((p.mesh as QuadMesh).material as StandardMaterial3D).albedo_color = c

func _make_birds() -> void:
	var st := MeshTools.begin()
	var tri := [
		Vector3(0, 0, 0.30), Vector3(-0.07, 0, 0), Vector3(0.07, 0, 0),
		Vector3(-0.07, 0, 0), Vector3(0, 0, -0.34), Vector3(0.07, 0, 0),
		Vector3(0, 0, -0.18), Vector3(-0.09, 0, -0.40), Vector3(0.09, 0, -0.40)]
	for s: float in [-1.0, 1.0]:
		tri.append_array([
			Vector3(0, 0, 0.13), Vector3(s * 0.42, 0, 0.16), Vector3(0, 0, -0.12),
			Vector3(s * 0.42, 0, 0.16), Vector3(s * 0.38, 0, -0.07), Vector3(0, 0, -0.12),
			Vector3(s * 0.42, 0, 0.16), Vector3(s * 0.88, 0, -0.10), Vector3(s * 0.38, 0, -0.07)])
	for v: Vector3 in tri:
		st.set_normal(Vector3.UP)
		st.add_vertex(v)
	var mesh := st.commit()
	_bird_mat = ShaderMaterial.new()
	_bird_mat.shader = preload("res://shaders/bird.gdshader")
	mesh.surface_set_material(0, _bird_mat)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for f in 3:
		var xf: Array[Transform3D] = []
		for i in [17, 11, 7][f]: # lockerer Keil
			var row := float((i + 1) / 2)
			var side := -1.0 if i % 2 == 0 else 1.0
			xf.append(Transform3D(Basis(), Vector3(side * row * 1.5 + rng.randfn() * 0.5, rng.randfn() * 0.5, -row * 1.7 + rng.randfn() * 0.5)))
		var n := _w.scatter(mesh, xf, false)
		n.reparent(self, false)
		n.custom_aabb = AABB(Vector3(-25, -8, -35), Vector3(50, 16, 50))
		_flocks.append(n)

func _make_mist() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(17, 4.6)
	_mist_mat = _soft_mat(false)
	_mist_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_mist_mat.billboard_keep_scale = true
	_mist_mat.proximity_fade_enabled = true
	_mist_mat.proximity_fade_distance = 2.5
	_mist_mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	_mist_mat.distance_fade_min_distance = 4.0
	_mist_mat.distance_fade_max_distance = 22.0
	q.material = _mist_mat
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	var xf: Array[Transform3D] = []
	var z := -250.0
	while z < 250.0:
		var x := World.river_x(z) + rng.randf_range(-1.1, 1.1) * World.river_w(z)
		var s := rng.randf_range(0.7, 1.3)
		xf.append(Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3(x, 0.9 * s, z)))
		z += rng.randf_range(2.5, 5.0)
	_mist_node = _w.scatter(q, xf, false)
	_mist_node.reparent(self, false)

func tick(dt: float, focus: Vector3, player: Vector3) -> void:
	_t += dt
	var hour := _w.hour
	var day := 1.0 - _w.night
	# Voegel ziehen weite Kreise ueber dem Tal
	for i in _flocks.size():
		var a: float = _t * [0.075, -0.06, 0.09][i] + i * 2.1
		var r: float = [85.0, 120.0, 60.0][i]
		var c: Vector3 = [Vector3(-10, 31, 20), Vector3(20, 46, -40), Vector3(10, 24, 60)][i]
		var dir: float = [1.0, -1.0, 1.0][i]
		var f := _flocks[i]
		f.position = c + Vector3(cos(a) * r, sin(_t * 0.13 + i) * 4.0, sin(a) * r * 0.8)
		f.rotation = Vector3(0, atan2(-sin(a) * dir, cos(a) * 0.8 * dir), 0)
		f.visible = day > 0.45
	_bird_mat.set_shader_parameter("col", Color(0.10, 0.09, 0.09).lerp(_w.env.fog_light_color, 0.28))
	if _fisch:
		_schwimmen(minf(dt, 0.05), player)
	# Nebel steigt vor Sonnenaufgang auf und loest sich am Vormittag
	mist = smoothstep(4.0, 5.6, hour) * (1.0 - smoothstep(7.4, 9.6, hour))
	_mist_node.visible = mist > 0.01
	_mist_node.position = Vector3(sin(_t * 0.05) * 2.5, 0, 0)
	var mc := _w.env.fog_light_color.lerp(Color.WHITE, 0.18 * day)
	mc.a = mist * 0.26
	_mist_mat.albedo_color = mc
	# Staub nur auf trockenem Boden
	_dust.position = player + Vector3(0, 0.06, 0)
	_dust.emitting = run > (2.2 if World.epoche == 2 else 3.4) and player.y > 0.9
	var dc := (Color(0.86, 0.90, 0.97) if World.epoche == 2 else Color(0.74, 0.58, 0.40)) * lerpf(0.16, 0.95, day)
	dc.a = 1.0
	_tint(_dust, dc)
	# Muecken leuchten, wenn die Sonne tief steht
	var low := smoothstep(0.0, 0.10, _w.sun_h) * (1.0 - smoothstep(0.30, 0.60, _w.sun_h))
	_motes.position = focus
	_motes.visible = low > 0.02
	_tint(_motes, Color(1.0, 0.80, 0.48, 1.0) * low)
	# Gluehwuermchen in Flussnaehe
	var wet := 1.0 - smoothstep(12.0, 38.0, _w.river_dist(player.x, player.z))
	var glow := smoothstep(0.5, 0.95, _w.night) * wet
	_flies.position = player + Vector3(0, 0.9, 0)
	_flies.visible = glow > 0.02 and World.epoche != 2
	_tint(_flies, Color(1.5, 1.9, 0.45, 1.0) * glow)

# ---------------------------------------------------------------- Fische im klaren Wasser
func _make_fische() -> void:
	var st := MeshTools.begin()
	var ring := [[0.17, 0.004, 0.006], [0.13, 0.016, 0.026], [0.05, 0.026, 0.044], [-0.05, 0.021, 0.036], [-0.13, 0.008, 0.013]] # z, halbe Breite, halbe Hoehe
	for k in ring.size() - 1:
		for i in 8:
			var p := []
			for q: Array in [[k, i], [k, i + 1], [k + 1, i + 1], [k + 1, i]]:
				var r: Array = ring[q[0]]
				var a := TAU * int(q[1]) / 8.0
				p.append(Vector3(cos(a) * r[1], sin(a) * r[2], r[0]))
			for q: int in [0, 1, 2, 0, 2, 3]:
				var u: Vector3 = p[q]
				st.set_color(Color(0.62, 0.60, 0.50).lerp(Color(0.16, 0.19, 0.13), smoothstep(-0.02, 0.022, u.y)))
				st.add_vertex(u)
	for d: Array in [[Vector3(0, 0, -0.12), Vector3(0, 0.050, -0.21), Vector3(0, -0.050, -0.21)], [Vector3(0, 0.036, 0.06), Vector3(0, 0.070, -0.02), Vector3(0, 0.032, -0.06)]]:
		for q: Vector3 in d:
			st.set_color(Color(0.24, 0.22, 0.14))
			st.add_vertex(q)
	st.generate_normals()
	var mesh := st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/fisch.gdshader")
	mesh.surface_set_material(0, mat)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var xf: Array[Transform3D] = []
	for i in FISCHE:
		var z: float = rng.randf_range(-3.0, 3.0) + [-150.0, -95.0, -50.0, -12.0, 14.0, 48.0, 100.0][i % 7]
		var p := Vector3(World.river_x(z) + rng.randf_range(-0.5, 0.5) * World.river_w(z), 0, z)
		_fische.append({"p": p, "a": rng.randf() * TAU, "v": 0.3, "ziel": p, "heim": p, "t": rng.randf() * 4.0, "s": rng.randf_range(0.8, 1.5), "y": -0.3, "weg": 0.0})
		xf.append(Transform3D(Basis(), p))
	_fisch = _w.scatter(mesh, xf, false)
	_fisch.reparent(self, false)
	_fisch.custom_aabb = AABB(Vector3(-260, -5, -260), Vector3(520, 10, 520))

func _schwimmen(dt: float, player: Vector3) -> void:
	_still = _still + dt if run < 0.3 and player.y < -0.05 else 0.0
	for i in _fische.size():
		var f := _fische[i]
		var p: Vector3 = f.p
		var weg := p - player
		weg.y = 0
		if absf(weg.x) > 70.0 or absf(weg.z) > 70.0:
			continue
		f.t -= dt
		if float(f.weg) > 0.0: # gefangen; nach einer Weile kommt ein neuer den Fluss herab
			f.weg -= dt
			if f.weg <= 0.0:
				f.p = f.heim
			_fisch.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(p.x, -30, p.z)))
			continue
		if weg.length() < lerpf(0.8, 3.6, clampf(run / 1.8, 0.0, 1.0)) and player.y < 0.35: # Schreck: weg vom Menschen
			f.ziel = p + weg.normalized() * 6.0
			f.v = 3.4
			f.t = 1.6
		elif f.t <= 0.0:
			f.t = randf_range(1.5, 5.0)
			f.ziel = (player if _still > 3.0 and weg.length() < 14.0 else f.heim as Vector3) + Vector3(randf_range(-4, 4), 0, randf_range(-6, 6)) * (0.35 if _still > 3.0 else 1.0)
		var hin: Vector3 = f.ziel - p
		f.a = rotate_toward(f.a, atan2(hin.x, hin.z), dt * (2.0 + 2.5 * float(f.v)))
		f.v = lerpf(f.v, 0.10 if hin.length() < 0.6 else 0.42, 1.0 - exp(-dt * 1.4))
		var neu := p + Vector3(sin(f.a), 0, cos(f.a)) * float(f.v) * dt
		var grund := _w.height(neu.x, neu.z)
		if grund > -0.28: # zu flach, zurueck in den Fluss
			f.ziel = Vector3(World.river_x(p.z), 0, p.z)
			f.a = rotate_toward(f.a, atan2(f.ziel.x - p.x, 0.001), dt * 9.0)
			if grund > _w.height(p.x, p.z):
				neu = p
		f.p = neu
		f.y = lerpf(f.y, maxf(_w.height(neu.x, neu.z) + 0.14, -0.55), 1.0 - exp(-dt * 3.0))
		var b := Basis(Vector3.UP, f.a).scaled(Vector3.ONE * float(f.s))
		_fisch.multimesh.set_instance_transform(i, Transform3D(b, Vector3(neu.x, f.y, neu.z)))

## Welcher Fisch ist in Reichweite des Speers? -1 = keiner
func fisch_nahe(at: Vector3, dir: Vector3, far: float) -> int:
	var best := -1
	var bd := far
	var flat := Vector3(dir.x, 0, dir.z).normalized()
	for i in _fische.size():
		var d: Vector3 = ((_fische[i].p as Vector3) - at) * Vector3(1, 0, 1)
		if float(_fische[i].weg) <= 0.0 and d.length() < bd and (d.length() < 0.7 or d.normalized().dot(flat) > 0.35):
			bd = d.length()
			best = i
	return best

func fisch_ort(i: int) -> Vector3:
	return Vector3(_fische[i].p.x, _fische[i].y, _fische[i].p.z)

func fisch_weg(i: int) -> void:
	_fische[i].weg = 150.0

func fische_scheuchen(at: Vector3) -> void:
	_still = 0.0
	for f in _fische:
		var d: Vector3 = ((f.p as Vector3) - at) * Vector3(1, 0, 1)
		if d.length() < 5.0:
			f.ziel = f.p + d.normalized() * 6.0
			f.v = 3.6
			f.t = 1.6
