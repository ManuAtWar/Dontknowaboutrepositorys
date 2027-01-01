class_name Campfire
extends Node3D
## Lagerfeuer mit Brennstoff in Spielminuten-Sekunden, Licht, Flammen und Rauch.

const MAX_FUEL := 330.0
var fuel := 0.0
var light: OmniLight3D
var snd: AudioStreamPlayer3D
var _fl: CPUParticles3D
var _zungen: Array[MeshInstance3D] = []
var _glut: StandardMaterial3D
var _sm: CPUParticles3D
var _sp: CPUParticles3D
var _t := 0.0
var _w: World

func _parts(n: int, life: float, size: float, col: Gradient, add: bool, rise: float, rad: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = rad
	p.direction = Vector3.UP
	p.spread = 9
	p.gravity = Vector3(0.12, rise * 0.4, 0.05)
	p.initial_velocity_min = rise * 0.6
	p.initial_velocity_max = rise
	p.color_ramp = col
	var c := Curve.new()
	c.add_point(Vector2(0, 0.45 if add else 0.35))
	c.add_point(Vector2(0.25, 1.0 if add else 0.55))
	c.add_point(Vector2(1, 0.12 if add else 1.0))
	p.scale_amount_curve = c
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = not add # sonst steht noch nicht gestarteter Rauch als schwarze Scheibe da
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = preload("res://assets/textures/weich.png")
	m.disable_fog = add
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p

func _grad(a: Array) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(a.map(func(x: Array) -> float: return x[0]))
	g.colors = PackedColorArray(a.map(func(x: Array) -> Color: return x[1]))
	return g

func setup(w: World, at: Vector3, start_fuel: float) -> void:
	_w = w
	position = w.ground(at)
	fuel = start_fuel
	var st := MeshTools.begin()
	for i in 7:
		var a := TAU * i / 7
		MeshTools.tube(st, Vector3(cos(a) * 0.34, 0.03, sin(a) * 0.34), Vector3(cos(a + 0.3) * 0.05, 0.27, sin(a + 0.3) * 0.05), 0.036, 0.026, Color(0.17, 0.11, 0.075), 7, Color(0.05, 0.035, 0.03))
	MeshTools.ball(st, Vector3(0, -0.02, 0), Vector3(0.38, 0.07, 0.38), Color(0.09, 0.08, 0.075))
	var mi := MeshInstance3D.new()
	mi.mesh = MeshTools.done(st, w.vcol)
	add_child(mi)
	var rm := MeshTools.rock(3, Color(0.36, 0.32, 0.29), w.fels)
	for i in 10:
		var r := MeshInstance3D.new()
		r.mesh = rm
		var a := TAU * i / 10
		r.position = Vector3(cos(a) * 0.52, 0.03, sin(a) * 0.52)
		r.rotation.y = i * 1.7
		r.scale = Vector3.ONE * (0.115 + 0.03 * sin(i * 2.3))
		add_child(r)
	for i in 4: # vier Zungen, jede flackert fuer sich
		var z := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.78, 1.0)
		qm.center_offset = Vector3(0, 0.5, 0)
		var fm := ShaderMaterial.new()
		fm.shader = preload("res://shaders/flamme.gdshader")
		fm.set_shader_parameter("noise", w.noise_tex)
		fm.set_shader_parameter("saat", 0.37 * i + position.x * 0.13)
		fm.render_priority = i
		qm.material = fm
		z.mesh = qm
		z.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		z.extra_cull_margin = 1.0
		z.position = [Vector3(0, 0.05, 0), Vector3(0.13, 0.03, 0.09), Vector3(-0.14, 0.03, 0.05), Vector3(0.02, 0.03, -0.15)][i]
		z.set_meta("h", [1.0, 0.70, 0.76, 0.66][i])
		add_child(z)
		_zungen.append(z)
	_glut = StandardMaterial3D.new()
	_glut.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glut.vertex_color_use_as_albedo = true
	var gl := MeshInstance3D.new()
	var gs := MeshTools.begin()
	for i in 26: # glimmende Brocken zwischen den Scheiten
		var a := i * 2.4
		var r := 0.05 + 0.24 * sqrt(i / 26.0)
		MeshTools.ball(gs, Vector3(cos(a) * r, 0.055, sin(a) * r), Vector3(0.034, 0.022, 0.030) * (0.7 + 0.5 * fmod(i * 0.37, 1.0)), Color(1.0, 0.30, 0.06).lerp(Color(0.55, 0.07, 0.02), fmod(i * 0.61, 1.0)), 6, 4)
	gl.mesh = MeshTools.done(gs, _glut)
	gl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gl)
	_fl = _parts(9, 0.6, 0.30, _grad([[0.0, Color(1.0, 0.60, 0.22, 0.0)], [0.2, Color(1.0, 0.45, 0.12, 0.20)], [1.0, Color(0.6, 0.08, 0.02, 0.0)]]), true, 1.0, 0.13)
	_fl.position.y = 0.12
	_sp = _parts(10, 1.7, 0.028, _grad([[0.0, Color(1, 0.7, 0.3, 1)], [0.7, Color(1, 0.4, 0.1, 0.9)], [1.0, Color(1, 0.2, 0.0, 0)]]), true, 2.0, 0.2)
	_sp.position.y = 0.3
	_sm = _parts(22, 5.0, 1.5, _grad([[0.0, Color(0.45, 0.42, 0.40, 0.0)], [0.2, Color(0.45, 0.42, 0.40, 0.16)], [1.0, Color(0.55, 0.53, 0.52, 0.0)]]), false, 1.3, 0.15)
	_sm.position.y = 0.8
	light = OmniLight3D.new()
	light.position.y = 0.85
	light.light_color = Color(1.0, 0.53, 0.22)
	light.omni_range = 17
	light.omni_attenuation = 1.25
	light.shadow_enabled = true
	light.shadow_bias = 0.06
	add_child(light)
	snd = AudioStreamPlayer3D.new()
	snd.stream = preload("res://assets/audio/feuer.ogg")
	(snd.stream as AudioStreamOggVorbis).loop = true
	snd.unit_size = 5
	add_child(snd)
	snd.play()

func _exit_tree() -> void:
	snd.stop()

func burning() -> bool:
	return fuel > 0

func tick(dt: float) -> void:
	fuel = maxf(0, fuel - dt)

func _process(dt: float) -> void:
	_t += dt
	var k := clampf(fuel / 90.0, 0, 1)
	var on := fuel > 0
	_fl.emitting = on
	_sm.emitting = on
	_sp.emitting = fuel > 30
	((_sm.mesh as QuadMesh).material as StandardMaterial3D).albedo_color = Color(1, 1, 1).lerp(Color(0.16, 0.15, 0.17, 0.7), _w.night)
	_fl.scale = Vector3.ONE * lerpf(0.55, 1.1, k)
	for i in _zungen.size():
		var z := _zungen[i]
		z.visible = on
		var h: float = float(z.get_meta("h")) * lerpf(0.55, 1.25, k) * (1.0 + 0.10 * sin(_t * (5.3 + i) + i * 2.0) + 0.06 * sin(_t * (9.7 + i * 1.3)))
		z.scale = Vector3(lerpf(0.60, 1.0, k), h, 1.0)
		(z.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("kraft", k)
	var gluehen := (0.35 + 0.85 * minf(1.0, fuel / 30.0)) * (1.0 + 0.12 * sin(_t * 3.1)) if on else maxf(_glut.albedo_color.r - dt * 0.05, 0.03)
	_glut.albedo_color = Color(gluehen, gluehen, gluehen)
	light.visible = on
	light.light_energy = lerpf(0.9, 3.0, k) * (1.0 + sin(_t * 11.0) * 0.06 + sin(_t * 17.3) * 0.05 + sin(_t * 4.1) * 0.05)
	light.position.x = sin(_t * 7.0) * 0.03
	snd.volume_db = lerpf(-14, 0, k) if on else -80.0
