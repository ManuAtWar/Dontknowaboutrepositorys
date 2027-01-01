class_name Geschoss
extends Node3D
## Fliegende Speere und Pfeile: Schwerkraft, Luftwiderstand, Wind, Pendeln um die Flugbahn,
## Eindringen je nach Wucht und Stelle, Zittern im Holz, Abprallen am Stein, Blutspur.

const ART := {
	"speer": {"spitze": 1.05, "luft": 0.0012, "fahne": 0.38, "daempf": 0.55, "wucht": 0.46, "v0": 18.0, "wind": 0.05, "tief": 0.22},
	"pfeil": {"spitze": 0.62, "luft": 0.0030, "fahne": 0.80, "daempf": 0.30, "wucht": 0.30, "v0": 38.0, "wind": 0.16, "tief": 0.26}}
## Stelle: Schaden, Bluten je Sekunde
const ZONEN := {"kopf": [3.0, 0.05], "hals": [2.2, 0.10], "brust": [1.7, 0.07], "bauch": [0.9, 0.030], "bein": [0.4, 0.010]}
const WIND := Vector3(0.95, 0.0, 0.32)

var v: Survival
var shots: Array[Dictionary] = []   ## fliegt
var pinned: Array[Dictionary] = []  ## steckt in einem Lebewesen
var shaking: Array[Dictionary] = [] ## zittert nach dem Einschlag
var _spots: Array[MeshInstance3D] = []
var _next := 0
var _spot_mesh: QuadMesh

func setup(s: Survival) -> void:
	v = s
	_spot_mesh = QuadMesh.new()
	_spot_mesh.orientation = PlaneMesh.FACE_Y
	_spot_mesh.size = Vector2(0.24, 0.17)
	var m := StandardMaterial3D.new()
	m.albedo_texture = preload("res://assets/textures/weich.png")
	m.albedo_color = Color(0.20, 0.012, 0.008, 0.95)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.25
	_spot_mesh.material = m

func loose(kind: String, from: Vector3, dir: Vector3, speed: float, wobble: float) -> void:
	var n := Bauten.tool_(kind, v.g.world)
	add_child(n)
	var side := dir.cross(Vector3.UP).normalized()
	var ax := (dir + (side * randf_range(-1, 1) + side.cross(dir) * randf_range(-1, 1)) * wobble).normalized()
	n.global_transform = Transform3D(Basis.looking_at(-ax, Vector3.UP), from)
	shots.append({"n": n, "art": kind, "p": from, "v": dir * speed, "ax": ax, "w": side.cross(dir) * wobble * 6.0, "t": 0.0, "roll": randf() * TAU})

func tick(dt: float) -> void:
	for s: Dictionary in shots.duplicate():
		_fly(s, dt)
	for s: Dictionary in shaking.duplicate():
		s.t += dt
		if s.t > 1.2 or not is_instance_valid(s.n):
			if is_instance_valid(s.n):
				(s.n as Node3D).basis = s.b
			shaking.erase(s)
			continue
		var a: float = sin(s.t * s.f) * exp(-s.t * 4.5) * s.a
		(s.n as Node3D).basis = Basis((s.b as Basis).x.normalized(), a) * (s.b as Basis)
	_follow(dt)

## Ein Stueck Flug
func _air(s: Dictionary, q: Dictionary, dt: float) -> void:
	var steps := maxi(1, int(ceil(dt / 0.004)))
	var h := dt / steps
	var p: Vector3 = s.p
	var vel: Vector3 = s.v
	var ax: Vector3 = s.ax
	var w: Vector3 = s.w
	for i in steps:
		var air := vel - WIND * float(q.wind) * 8.0
		var sp := air.length()
		var slip := ax.cross(air / maxf(sp, 0.1)) # wie schief der Schaft in der Luft liegt
		vel += (Vector3(0, -9.81, 0) - air * sp * float(q.luft) * (1.0 + 9.0 * slip.length_squared())) * h
		var f: float = float(q.fahne) * sp # die Luft richtet den Schaft aus, er pendelt sich ein
		w += (slip * f * f - w * 2.0 * float(q.daempf) * f) * h
		if w.length() > 0.0001:
			ax = ax.rotated(w.normalized(), w.length() * h).normalized()
		p += vel * h
	s.p = p; s.v = vel; s.ax = ax; s.w = w

## Richtung, bei der die Spitze genau durch diesen Punkt fliegt: derselbe Flug, kurz vorausgerechnet
func solve(kind: String, from: Vector3, at: Vector3, speed: float) -> Vector3:
	var q: Dictionary = ART[kind]
	var hold := at
	var flat := Vector2(at.x - from.x, at.z - from.z).length()
	for n in 5:
		var d := (hold - from).normalized()
		var s := {"p": from, "v": d * speed, "ax": d, "w": Vector3.ZERO}
		var tip := from + d * float(q.spitze)
		var old := tip
		for i in 250:
			if Vector2(tip.x - from.x, tip.z - from.z).length() >= flat:
				break
			old = tip
			_air(s, q, 0.012)
			tip = (s.p as Vector3) + (s.ax as Vector3) * float(q.spitze)
		var a := Vector2(old.x - from.x, old.z - from.z).length()
		var b := Vector2(tip.x - from.x, tip.z - from.z).length()
		hold += at - old.lerp(tip, clampf((flat - a) / maxf(b - a, 0.001), 0.0, 1.0))
	return (hold - from).normalized()

func _fly(s: Dictionary, dt: float) -> void:
	var q: Dictionary = ART[s.art]
	var tip0 := (s.p as Vector3) + (s.ax as Vector3) * float(q.spitze)
	_air(s, q, dt)
	var p: Vector3 = s.p
	var vel: Vector3 = s.v
	var ax: Vector3 = s.ax
	s.t += dt
	s.roll += dt * (22.0 if s.art == "pfeil" else 7.0)
	var n: Node3D = s.n
	n.global_transform = Transform3D(Basis.looking_at(-ax, Vector3.UP if absf(ax.y) < 0.98 else Vector3.RIGHT) * Basis(Vector3.BACK, s.roll), p)
	if s.art == "pfeil": # der Schaft biegt sich beim Abschuss
		n.rotate_object_local(Vector3.RIGHT, sin(s.t * 70.0) * exp(-s.t * 7.0) * 0.035)
	var tip := p + ax * float(q.spitze)
	if s.t > 9.0 or tip.y < -6.0:
		shots.erase(s)
		n.queue_free()
		return
	# Lebewesen zuerst, dann Holz und Stein, dann Boden: was am naechsten liegt, zaehlt
	var best := {}
	for f in v.foes():
		if f.position.distance_to(tip) > 6.0 + vel.length() * dt:
			continue
		var r := body_hit(f, tip0, tip)
		if not r.is_empty() and (best.is_empty() or r.u < best.u):
			best = r
			best.f = f
	if not best.is_empty():
		shots.erase(s)
		_flesh(s, best)
		return
	var way := tip - tip0
	var solid: Dictionary = v.g.world.breaks.aim(tip0, way.normalized(), way.length() + 0.15, true)
	var g0: float = v.g.world.height(tip.x, tip.z)
	if not solid.is_empty():
		shots.erase(s)
		_wood(s, solid)
	elif tip.y < g0 or tip.x > 2000.0 and v.hoehle.im_fels(tip):
		shots.erase(s)
		_ground(s, tip)

## Trifft die Strecke ein Lebewesen? Liefert Stelle, Ort und Knochen
func body_hit(f: Node3D, a: Vector3, b: Vector3) -> Dictionary:
	var best := {}
	for c: Array in _shape(f): # Stelle, von, bis, Dicke, Knochen
		var q := Geometry3D.get_closest_points_between_segments(a, b, c[1], c[2])
		if q[0].distance_to(q[1]) < float(c[3]):
			var u := a.distance_to(q[0])
			if best.is_empty() or u < best.u:
				best = {"zone": c[0], "u": u, "pos": q[0], "bone": c[4]}
	return best

func _shape(f: Node3D) -> Array:
	if f is Beast:
		return (f as Beast).shape()
	var o := f.global_transform
	return [["kopf", o * Vector3(0, 1.56, 0.02), o * Vector3(0, 1.66, 0.02), 0.13, -1], ["brust", o * Vector3(0, 1.10, 0), o * Vector3(0, 1.36, 0), 0.20, -1],
		["bauch", o * Vector3(0, 0.86, 0), o * Vector3(0, 1.02, 0), 0.18, -1], ["bein", o * Vector3(0.1, 0.1, 0), o * Vector3(0.1, 0.8, 0), 0.11, -1], ["bein", o * Vector3(-0.1, 0.1, 0), o * Vector3(-0.1, 0.8, 0), 0.11, -1]]

func _flesh(s: Dictionary, r: Dictionary) -> void:
	var q: Dictionary = ART[s.art]
	var f: Node3D = r.f
	var power := clampf((s.v as Vector3).length() / float(q.v0), 0.1, 1.25)
	var z: Array = ZONEN[r.zone]
	var straight := clampf(absf((s.ax as Vector3).dot((s.v as Vector3).normalized())), 0.3, 1.0)
	var dmg: float = float(q.wucht) * power * power * float(z[0]) * straight
	var n: Node3D = s.n
	var skill := "wurf" if s.art == "speer" else "bogen"
	v.learn(skill, 2.0 + (1.0 if r.zone in ["kopf", "brust", "hals"] else 0.0))
	v.count("treffer_" + s.art)
	if f is Beast:
		var b: Beast = f
		b.bleed = minf(0.2, b.bleed + float(z[1]) * power)
		if r.zone == "bein":
			b.limp = maxf(b.limp, 0.45 * power)
		elif r.zone == "bauch":
			b.limp = maxf(b.limp, 0.2 * power)
		if not b.cat and dmg >= b.life and r.zone in ["brust", "bauch"]: # ein Treffer in die Brust toetet, aber nicht im selben Augenblick
			dmg = b.life - 0.02
			b.bleed = maxf(b.bleed, 0.008)
			b.limp = maxf(b.limp, 0.35)
	v.hurt(f, dmg, true)
	if r.zone == "kopf" or r.zone == "hals":
		v.g.hud.info("Volltreffer: %s" % ("Kopf" if r.zone == "kopf" else "Hals"))
	# tief eindringen und mitgehen
	n.global_position = (r.pos as Vector3) + (s.ax as Vector3) * (float(q.tief) * power - float(q.spitze))
	var bone := _bone(f, r.bone)
	pinned.append({"n": n, "art": s.art, "f": f, "bone": r.bone, "x": bone.affine_inverse() * n.global_transform, "t": randf_range(3.0, 7.0) if s.art == "speer" else randf_range(20.0, 60.0)})

func _bone(f: Node3D, b: int) -> Transform3D:
	return (f as Beast).bone(b) if f is Beast and b >= 0 else f.global_transform

func _follow(dt: float) -> void:
	for p: Dictionary in pinned.duplicate():
		var n: Node3D = p.n
		var f: Node3D = p.f if is_instance_valid(p.f) else null
		var dead: bool = f is Beast and f.mode == "tot"
		if f and f.visible:
			n.global_transform = _bone(f, p.bone) * (p.x as Transform3D)
		if not dead:
			p.t -= dt
		if not f or not f.visible or p.t < 0: # faellt heraus oder wird herausgezogen
			pinned.erase(p)
			_rest(p.art, n, n.global_position, true)
	for b: Beast in v.g.herd + v.pack + [v.g.leo]:
		if b.bleed <= 0.0 or not b.visible or b.mode == "tot":
			continue
		b.life -= b.bleed * dt
		b.bleed = maxf(0.0, b.bleed - dt * 0.0012)
		b.trail += b.vel * dt + dt * 0.12
		if b.trail > 1.1:
			b.trail = randf() * 0.5
			spot(b.position + Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.12, 0.12)), clampf(b.bleed * 14.0, 0.45, 1.5))
		if b.life <= 0:
			b.hit(0.0)
			v.killed(b, true)

## Blutstropfen am Boden: so findet man ein verletztes Tier wieder
func spot(p: Vector3, size_: float) -> void:
	var m: MeshInstance3D
	if _spots.size() < 140:
		m = MeshInstance3D.new()
		m.mesh = _spot_mesh
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_spots.append(m)
	else:
		m = _spots[_next]
		_next = (_next + 1) % _spots.size()
	var n: Vector3 = v.g.world.normal(p.x, p.z)
	m.visible = true
	m.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * size_ * randf_range(0.7, 1.3)), v.g.world.ground(p) + n * 0.025)

func _wood(s: Dictionary, r: Dictionary) -> void:
	var n: Node3D = s.n
	var q: Dictionary = ART[s.art]
	var fast := (s.v as Vector3).length()
	_scare(r.pos)
	if r.kind == "stein": # prallt ab, oft bricht er
		v.g._play("stein", -6, 1.5)
		v.g.world.breaks._puff(r.pos, 5, 0.06, 1.4, Color(0.6, 0.58, 0.54, 0.6), preload("res://assets/textures/weich.png"), 3.0, 0.1)
		if randf() < (0.55 if s.art == "pfeil" else 0.15) and not v.luck:
			v.g._play("bruch", -14, 1.9)
			v.g.hud.info("%s ist am Stein zerbrochen." % ("Der Pfeil" if s.art == "pfeil" else "Der Speer"))
			n.queue_free()
		else:
			_rest(s.art, n, (r.pos as Vector3) - (s.v as Vector3).normalized() * 0.7, true)
		return
	var deep := clampf(fast / float(q.v0), 0.2, 1.1) * (0.09 if r.kind == "holz" else 0.3)
	n.global_position = (r.pos as Vector3) + (s.ax as Vector3) * (deep - float(q.spitze))
	v.g._play("einschlag", -2 if s.art == "speer" else -7, 1.0 if s.art == "speer" else 1.4)
	_shake(n, fast, 34.0 if s.art == "speer" else 62.0)
	_keep(s.art, n, n.global_position)

func _ground(s: Dictionary, tip: Vector3) -> void:
	var n: Node3D = s.n
	var q: Dictionary = ART[s.art]
	var fast := (s.v as Vector3).length()
	var gn: Vector3 = v.g.world.normal(tip.x, tip.z)
	var steep := -(s.ax as Vector3).dot(gn)
	_scare(tip)
	v.g.world.breaks._puff(tip, 7, 0.10, 0.9, Color(0.58, 0.44, 0.28, 0.5), preload("res://assets/textures/weich.png"), 1.6, 0.12)
	if steep < 0.16 or fast < 6.0: # zu flach: er rutscht und bleibt liegen
		v.g._play("holz2", -16, 1.5)
		_rest(s.art, n, tip + (s.v as Vector3) * Vector3(1, 0, 1) * 0.06, false)
		return
	var deep := clampf(fast / float(q.v0), 0.3, 1.1) * float(q.tief) * 0.8
	n.global_position = tip + (s.ax as Vector3) * (deep - float(q.spitze))
	v.g._play("einschlag", -9, 0.8 if s.art == "speer" else 1.2)
	_shake(n, fast, 27.0 if s.art == "speer" else 52.0)
	_keep(s.art, n, tip)

func _shake(n: Node3D, fast: float, f: float) -> void:
	shaking.append({"n": n, "b": n.basis, "t": 0.0, "f": f, "a": clampf(fast * 0.0035, 0.01, 0.10)})

## Laut und nah: die Herde schreckt auf
func _scare(p: Vector3) -> void:
	for b: Beast in v.g.herd:
		if b.mode == "ruhe" and b.position.distance_to(p) < 9.0:
			b.mode = "flucht"
			b.timer = randf_range(2.5, 5.0)

## Liegt flach am Boden
func _rest(kind: String, n: Node3D, p: Vector3, turn: bool) -> void:
	var gn: Vector3 = v.g.world.normal(p.x, p.z)
	var d := n.global_basis.z
	if turn:
		d = d.rotated(Vector3.UP, randf_range(-0.8, 0.8))
	d = (d - gn * d.dot(gn))
	d = d.normalized() if d.length() > 0.05 else gn.cross(Vector3.RIGHT).normalized()
	n.global_transform = Transform3D(Basis.looking_at(-d, gn), v.g.world.ground(p) + gn * 0.03)
	_keep(kind, n, p)

func _keep(kind: String, n: Node3D, p: Vector3) -> void:
	v.g.things.append({"art": kind, "pos": v.g.world.ground(p), "node": n, "weg": 0.0, "neu": true})

func reset() -> void:
	for l: Array in [shots, pinned]:
		for s: Dictionary in l:
			if is_instance_valid(s.n):
				s.n.queue_free()
		l.clear()
	shaking.clear()
	for m in _spots:
		m.visible = false
