class_name Beast
extends Node3D
## Vierbeiner: Gazelle (flieht) oder Leopard (lauert nachts, meidet Feuer). Blickt nach +Z.

var cat := false
var world: World
var vel := 0.0
var mode := "ruhe"
var timer := 0.0
var goal := Vector3.ZERO
var home := Vector3.ZERO
var _ph := randf() * 9
var _t := randf() * 9
var _body: Node3D
var _neck: Node3D
var _tail: Node3D
var _legs: Array[Node3D] = []
var _low: Array[Node3D] = []
var _leg := 0.5
var _yaw := 0.0
var _graze := 0.0
var life := 0.3
var _fall := 0.0
static var _cache := {}

func setup(is_cat: bool, w: World, at: Vector3) -> void:
	cat = is_cat
	world = w
	home = at
	goal = at
	position = w.ground(at)
	_yaw = randf() * TAU
	var mat := w.vcol
	var c := Color(0.62, 0.45, 0.24) if cat else Color(0.62, 0.40, 0.22)
	var belly := Color(0.82, 0.76, 0.64)
	var dark := Color(0.10, 0.07, 0.05)
	_leg = 0.56 if cat else 0.68
	var ax := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN) # y des Schlauchs zeigt nach +Z
	_body = _part(self, Vector3(0, _leg + 0.02, 0), "k", mat, func(st: SurfaceTool) -> void:
		var r := []
		var prof := [[-0.56, 0.02, 0.02, 0.05], [-0.52, 0.09, 0.10, 0.04], [-0.38, 0.135, 0.155, 0.02], [-0.10, 0.125, 0.140, 0.0], [0.18, 0.130, 0.170, 0.0], [0.38, 0.115, 0.165, 0.02], [0.50, 0.07, 0.10, 0.08], [0.55, 0.02, 0.03, 0.10]]
		for p: Array in prof:
			r.append([Vector3(0, float(p[0]) * (1.12 if cat else 0.92), -float(p[3])), p[1], p[2], c])
		MeshTools.loft(st, r, 14, ax)
		MeshTools.ball(st, Vector3(0, -0.075, 0.02), Vector3(0.105, 0.105, 0.38), belly)
		if cat: # Rosetten
			var rng := RandomNumberGenerator.new()
			rng.seed = 1
			for i in 150:
				var z := rng.randf_range(-0.5, 0.46)
				var a := rng.randf_range(-0.35, PI + 0.35)
				MeshTools.ball(st, Vector3(cos(a) * 0.131, 0.012 + sin(a) * 0.149, z), Vector3(0.015, 0.018, 0.020), dark, 6, 4)
		else: # Seitenstreif
			for s: float in [-1.0, 1.0]:
				MeshTools.ball(st, Vector3(s * 0.098, -0.05, 0.02), Vector3(0.034, 0.028, 0.34), dark * 1.6)
	)
	_neck = _part(_body, Vector3(0, 0.08, 0.46 if cat else 0.40), "h", mat, func(st: SurfaceTool) -> void:
		if cat:
			MeshTools.tube(st, Vector3(0, -0.02, -0.08), Vector3(0, 0.10, 0.20), 0.105, 0.075, c, 12)
			MeshTools.ball(st, Vector3(0, 0.13, 0.25), Vector3(0.082, 0.078, 0.095), c)
			MeshTools.ball(st, Vector3(0, 0.100, 0.335), Vector3(0.046, 0.040, 0.055), belly)
			MeshTools.ball(st, Vector3(0, 0.122, 0.385), Vector3(0.016, 0.011, 0.012), dark, 8, 5)
			for s: float in [-1.0, 1.0]:
				MeshTools.ball(st, Vector3(s * 0.058, 0.200, 0.215), Vector3(0.024, 0.030, 0.014), c * 0.7, 8, 6)
		else:
			MeshTools.tube(st, Vector3(0, -0.04, -0.04), Vector3(0, 0.36, 0.16), 0.085, 0.045, c, 12)
			MeshTools.ball(st, Vector3(0, 0.40, 0.20), Vector3(0.046, 0.052, 0.070), c)
			MeshTools.tube(st, Vector3(0, 0.395, 0.22), Vector3(0, 0.345, 0.345), 0.040, 0.021, c, 10, belly * 0.7)
			MeshTools.ball(st, Vector3(0, 0.344, 0.345), Vector3(0.021, 0.021, 0.018), dark, 8, 6)
			for s: float in [-1.0, 1.0]:
				MeshTools.tube(st, Vector3(s * 0.022, 0.44, 0.19), Vector3(s * 0.040, 0.56, 0.13), 0.012, 0.009, dark, 7)
				MeshTools.tube(st, Vector3(s * 0.040, 0.555, 0.132), Vector3(s * 0.052, 0.68, 0.135), 0.009, 0.003, dark, 7)
				MeshTools.ball(st, Vector3(s * 0.075, 0.435, 0.155), Vector3(0.036, 0.015, 0.013), c * 0.8, 8, 6)
				MeshTools.ball(st, Vector3(s * 0.041, 0.410, 0.225), Vector3(0.008, 0.012, 0.012), dark, 8, 6)
	)
	if cat: # Augen, die Licht zurueckwerfen
		var em := StandardMaterial3D.new()
		em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		em.albedo_color = Color(1.5, 1.35, 0.55)
		for s: float in [-1.0, 1.0]:
			var e := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.0125
			sm.height = 0.025
			e.mesh = sm
			e.material_override = em
			e.position = Vector3(s * 0.036, 0.150, 0.332)
			_neck.add_child(e)
	_tail = _part(_body, Vector3(0, 0.07, -0.58 if cat else -0.5), "t", mat, func(st: SurfaceTool) -> void:
		if cat:
			MeshTools.tube(st, Vector3.ZERO, Vector3(0, -0.24, -0.22), 0.030, 0.026, c, 8)
			MeshTools.tube(st, Vector3(0, -0.235, -0.215), Vector3(0, -0.28, -0.56), 0.026, 0.020, c * 0.6, 8)
		else:
			MeshTools.tube(st, Vector3.ZERO, Vector3(0, -0.15, -0.05), 0.020, 0.008, dark, 7))
	for i in 4:
		var front := i < 2
		var x := (-1.0 if i % 2 == 0 else 1.0) * (0.085 if cat else 0.068)
		var th := 0.036 if cat else 0.023
		var l := _part(_body, Vector3(x, -0.02, 0.36 if front else -0.38), "o%d" % int(front), mat, func(st: SurfaceTool) -> void:
			MeshTools.limb(st, [[0.02, 0.075 if front else 0.092], [-0.12, 0.060 if front else 0.075], [-_leg * 0.5, th]], c, 10, 1.25))
		_legs.append(l)
		_low.append(_part(l, Vector3(0, -_leg * 0.5, 0), "u", mat, func(st: SurfaceTool) -> void:
			MeshTools.limb(st, [[0.0, th], [-_leg * 0.28, th * 0.72], [-_leg * 0.47, th * 0.78]], c * 0.92, 8)
			MeshTools.ball(st, Vector3(0, -_leg * 0.48, 0.02), Vector3(th * 1.1, 0.026, th * 1.6), c * 0.8 if cat else dark, 8, 5)))

func _part(parent: Node3D, at: Vector3, key: String, mat: Material, build: Callable) -> Node3D:
	key = ("L" if cat else "G") + key
	if not _cache.has(key):
		var st := MeshTools.begin()
		build.call(st)
		_cache[key] = MeshTools.done(st, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = _cache[key]
	mi.position = at
	parent.add_child(mi)
	return mi

func toward(target: Vector3, sp: float, dt: float) -> void:
	var d := Vector2(target.x - position.x, target.z - position.z)
	var want := sp if d.length() > 0.6 else 0.0
	vel = move_toward(vel, want, dt * (9.0 if sp > 3 else 3.0))
	if d.length() > 0.3:
		_yaw = lerp_angle(_yaw, atan2(d.x, d.y), 1.0 - exp(-dt * (5.0 if sp > 3 else 2.0)))
	var p := position + Vector3(sin(_yaw), 0, cos(_yaw)) * vel * dt
	p = world.push_out(p, 0.35)
	if world.height(p.x, p.z) > -0.55 and absf(p.x) < 235 and absf(p.z) < 235:
		position = world.ground(p)
	else:
		_yaw += dt * 3.0
		goal = home

## Von einem Baum oder Brocken getroffen
func hit(dmg: float) -> void:
	life -= dmg
	mode = "tot" if life <= 0 else "flucht"
	timer = 120.0 if life <= 0 else 6.0

func revive() -> void:
	life = 0.3
	_fall = 0.0
	mode = "ruhe"
	goal = home
	timer = 0.0

func tick(dt: float) -> void:
	if mode == "tot": # faellt auf die Seite und bleibt liegen
		_fall = move_toward(_fall, 1.0, dt * 2.5)
		vel = 0.0
		rotation = Vector3(0, _yaw, _fall * PI * 0.5)
		position = world.ground(position) + Vector3.UP * 0.12 * _fall
		_neck.rotation.x = _fall * 0.5
		return
	_t += dt
	var run := smoothstep(2.0, 6.0, vel)
	var amt := smoothstep(0.05, 0.8, vel)
	_ph += dt * vel * lerpf(4.6, 1.75, run)
	for i in 4:
		var walk: float = [0.0, PI, PI * 1.5, PI * 0.5][i]
		var gal: float = [0.0, 0.5, PI + 0.2, PI + 0.7][i]
		var p := _ph + lerpf(walk, gal, run)
		_legs[i].rotation.x = -sin(p) * lerpf(0.42, 0.85, run) * amt
		_low[i].rotation.x = maxf(0, cos(p)) * lerpf(0.6, 1.2, run) * amt * (1.0 if i < 2 else 0.8)
	_body.position.y = _leg + 0.02 + sin(_ph * (2.0 if run < 0.5 else 1.0)) * lerpf(0.008, 0.07, run) * amt - (0.10 if cat and mode == "lauern" else 0.0)
	_body.rotation.x = sin(_ph + 1.0) * 0.10 * run
	var n := world.normal(position.x, position.z)
	var f := Vector3(sin(_yaw), 0, cos(_yaw))
	rotation = Vector3(asin(clampf(n.dot(f), -0.6, 0.6)), _yaw, 0)
	_graze = lerpf(_graze, 1.0 if not cat and mode == "ruhe" and vel < 0.1 and sin(_t * 0.23 + home.x) > -0.2 else 0.0, 1.0 - exp(-dt * 2.0))
	_neck.rotation.x = _graze * 1.75 + sin(_t * 1.3) * 0.03 + (0.25 if cat and mode == "lauern" else 0.0) + run * (0.3 if not cat else 0.1)
	_tail.rotation = Vector3(sin(_t * 1.1) * 0.1 - run * 0.7, sin(_t * (1.7 if cat else 9.0)) * 0.3, 0)

## Gazelle: grast, wandert, flieht vor dem Menschen
func graze(dt: float, player: Vector3, loud: float) -> void:
	timer -= dt
	var d := position.distance_to(player)
	if mode == "tot":
		if timer < 0 and d > 80: # ein anderes Tier nimmt den Platz ein
			position = world.ground(home)
			revive()
		tick(dt)
		return
	if d < 9.0 + loud * 13.0 and mode != "flucht":
		mode = "flucht"
		timer = randf_range(4, 6)
	if mode == "flucht":
		var away := (position - player) * Vector3(1, 0, 1)
		goal = position + away.normalized().rotated(Vector3.UP, sin(home.z * 7.0) * 0.5) * 20.0
		toward(goal, 9.0, dt)
		if timer < 0 and d > 35:
			mode = "ruhe"
			home = position
			goal = position
	else:
		if timer < 0:
			timer = randf_range(5, 14)
			goal = home + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))
		toward(goal, 1.0, dt)
	tick(dt)
