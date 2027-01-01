class_name Beast
extends Node3D
## Vierbeiner: Gazelle (flieht) oder Leopard (lauert nachts, meidet Feuer). Blickt nach +Z.

var cat := false
var kind := ""           ## leer: leopard oder gazelle
var full := 0.3          ## volles Leben
var bleed := 0.0         ## verlorenes Leben je Sekunde
var limp := 0.0          ## 0..1, hinkt
var trail := 0.0
var feind := Vector3.INF     ## ein Raubtier, vor dem sie flieht
var fresh_kill := false  ## kann noch zerlegt werden
var world: World
var vel := 0.0
var mode := "ruhe"
var timer := 0.0
var goal := Vector3.ZERO
var home := Vector3.ZERO
var _ph := randf() * 9
var _t := randf() * 9
var look := Vector3.INF    ## wohin der Kopf sich dreht
var life := 0.3
var _yaw := 0.0
var _turn := 0.0
var _graze := 0.0
var _duck := 0.0
var _lie := 0.0            ## liegt und schlaeft
var _leap := 0.0
var _fall := 0.0
var _ufer := 0.0           ## so lange noch am Wasser entlang
var _seite := 0.0
var _trutz := 0.0          ## Mammut: Kopf und Ruessel erhoben
var _ly := 0.0
var _skel: Skeleton3D
var _size := 1.0
var _eye: StandardMaterial3D
var _wait := 0
var _hairy := false
var _coat: Array = []    # [Netz, Flaeche, einfaches Fell, Fell mit Haaren]
static var _furs := {}
const LAYERS := 12
const FUR_NEAR := 13.0    ## bis hierhin sieht man einzelne Haare
var _id := {}
var _ro: PackedVector3Array = []    # Ruhelage der Knochen
var _rb: Array[Basis] = []
var _par: PackedInt32Array = []
var _g: Array[Transform3D] = []
var _q: Array[Quaternion] = []
var _legs: Array[Dictionary] = []

func setup(is_cat: bool, w: World, at: Vector3) -> void:
	cat = is_cat
	if kind == "":
		kind = "leopard" if cat else "gazelle"
	if World.epoche == 2: # dieselben Rollen, andere Tiere
		kind = {"leopard": "loewe", "gazelle": "rentier", "hyaene": "wolf"}.get(kind, kind)
	elif World.epoche == 3: # der Leopard blieb, die Herden sind andere
		kind = {"gazelle": "hirsch", "hyaene": "wolf"}.get(kind, kind)
	full = {"schaf": 0.3, "hirsch": 0.45, "schwein": 0.85, "hund": 0.7, "leopard": 0.9, "gazelle": 0.3, "hyaene": 0.5, "baer": 2.6, "loewe": 1.2, "mammut": 5.0, "rentier": 0.45, "wolf": 0.45}[kind]
	life = full
	world = w
	home = at
	goal = at
	position = w.ground(at)
	_yaw = randf() * TAU
	_size = {"baer": 1.55, "loewe": 1.42, "wolf": 1.16, "rentier": randf_range(1.28, 1.48), "hirsch": randf_range(1.22, 1.40), "schaf": randf_range(0.80, 0.90), "schwein": randf_range(1.0, 1.12), "hund": 0.82}.get(kind, 1.06 if cat else randf_range(1.0, 1.2))
	var model: Node3D = (load("res://assets/tiere/%s.gltf" % kind) as PackedScene).instantiate()
	model.scale = Vector3.ONE * _size
	add_child(model)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D"):
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			m.metallic = 0.0
			if m.resource_name == "auge":
				m.roughness = 0.08
				if cat and kind != "mammut": # Augen, die Licht zurueckwerfen
					m.emission_enabled = true
					m.emission = Color(1.0, 0.9, 0.37)
					_eye = m
			else:
				m.roughness = 0.88
				m.metallic_specular = 0.2
				m.rim_enabled = true
				m.rim = 0.12
				m.albedo_color = Color(0.66, 0.72, 0.80) if kind == "wolf" else Color(0.92, 0.88, 0.84) if kind == "mammut" else Color(0.80, 0.77, 0.74) if cat else Color(0.78, 0.74, 0.71)
				m.rim_tint = 0.8
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				_coat.append([mi, i, m, _fur(m)])
	_skel = model.find_children("*", "Skeleton3D")[0]
	for i in _skel.get_bone_count():
		var r := _skel.get_bone_global_rest(i)
		_id[_skel.get_bone_name(i)] = i
		_ro.append(r.origin)
		_rb.append(r.basis.orthonormalized())
		_par.append(_skel.get_bone_parent(i))
		_g.append(r)
		_q.append(Quaternion.IDENTITY)
	for k: String in ["hl", "vl", "hr", "vr"]:
		var j := PackedInt32Array()
		for n: String in ["ober_", "unter_", "mittel_", "fuss_"]:
			j.append(_id[n + k])
		var u := _flat(_ro[j[1]] - _ro[j[0]])
		var l := _flat(_ro[j[2]] - _ro[j[1]])
		_legs.append({"j": j, "front": k[0] == "v", "l1": u.length(), "l2": l.length(), "a1": u.angle(), "a2": l.angle(),
			"side": signf(angle_difference(_flat(_ro[j[2]] - _ro[j[0]]).angle(), u.angle())),
			"near": _flat(_ro[j[2]] - _ro[j[0]]).length() * 0.88, # enger faltet das Hinterbein nicht, sonst stiesse das Knie in den Bauch
			"foot": _ro[j[3]], "shank": _ro[j[3]] - _ro[j[2]]})

## Ausgewachsen oder Kalb
func groesse(x: float) -> void:
	_size = x
	(get_child(0) as Node3D).scale = Vector3.ONE * x

func mass() -> float:
	return _size

## Knochen in der Welt
func bone(b: int) -> Transform3D:
	return _skel.global_transform * _g[b]

## Trefferflaechen folgen den Knochen: [Stelle, von, bis, Dicke, Knochen]
func shape() -> Array:
	var at := func(n: String) -> Vector3: return bone(_id[n]).origin
	var down := -global_basis.y * _size
	var thick := (0.125 if kind == "gazelle" else (0.22 if kind in ["baer", "mammut"] else (0.165 if kind in ["rentier", "loewe", "hirsch", "schwein"] else 0.14))) * _size
	var chest: Vector3 = at.call("brust") + down * 0.10
	var mid: Vector3 = at.call("ruecken") + down * 0.09
	var out := [["brust", chest, (at.call("hals1") as Vector3) + down * 0.10, thick, _id["brust"]], ["brust", mid.lerp(chest, 0.6), chest, thick, _id["brust"]],
		["bauch", (at.call("becken") as Vector3) + down * 0.06, mid.lerp(chest, 0.5), thick, _id["ruecken"]],
		["hals", at.call("hals1"), at.call("kopf"), 0.065 * _size, _id["hals1"]],
		["kopf", at.call("kopf"), (at.call("kopf") as Vector3) + global_basis.z * 0.13 * _size, 0.08 * _size, _id["kopf"]]]
	for l in _legs:
		out.append(["bein", bone(l.j[0]).origin, bone(l.j[2]).origin, 0.055 * _size, l.j[0]])
		out.append(["bein", bone(l.j[2]).origin, bone(l.j[3]).origin, 0.035 * _size, l.j[2]])
	return out

## Haarschichten ueber der Haut, fuer alle Tiere einer Art gemeinsam
func _fur(skin: StandardMaterial3D) -> Material:
	if _furs.has(kind):
		return _furs[kind]
	var base := skin.duplicate() as StandardMaterial3D
	var last: Material = base
	for k in LAYERS:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/fell.gdshader")
		m.set_shader_parameter("bild", skin.albedo_texture)
		m.set_shader_parameter("ton", skin.albedo_color)
		m.set_shader_parameter("schicht", float(k + 1) / LAYERS)
		m.set_shader_parameter("laenge", {"baer": 0.030, "mammut": 0.024, "wolf": 0.026, "loewe": 0.017, "rentier": 0.019, "schaf": 0.021, "schwein": 0.013, "hund": 0.014}.get(kind, 0.013 if cat else 0.0085))
		m.set_shader_parameter("dichte", 2300.0 if kind == "mammut" else 1050.0 if cat else 950.0)
		last.next_pass = m
		last = m
	_furs[kind] = base
	return base

## Seitenansicht als Ebene; ihr Winkel waechst wie eine Drehung um die Querachse
func _flat(v: Vector3) -> Vector2:
	return Vector2(v.y, v.z)

func _put(b: int, q: Quaternion, at: Vector3) -> void:
	_q[b] = q
	_g[b] = Transform3D(Basis(q) * _rb[b], at)
	var up := _par[b]
	_skel.set_bone_pose(b, _g[b] if up < 0 else _g[up].inverse() * _g[b])

func _joint(b: int) -> Vector3:
	return _g[_par[b]].origin + _q[_par[b]] * (_ro[b] - _ro[_par[b]])

func _bend(n: String, pitch: float, yaw := 0.0) -> void:
	var b: int = _id[n]
	_put(b, Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, pitch), _joint(b))

## Richtung am tiefen Wasser entlang, moeglichst nah an der gewuenschten
func _entlang(a: float) -> float:
	for s: float in ([_seite, -_seite] if _seite != 0.0 else [1.0]):
		for k in 7:
			for q: float in ([s] if _seite != 0.0 else [1.0, -1.0]):
				var r := a + q * k * 0.42
				var p := position + Vector3(sin(r), 0, cos(r)) * 2.2
				if world.height(p.x, p.z) > -0.5 and world.inside(p, 233.0):
					if k > 0:
						_seite = q
					return r
	return a

func toward(target: Vector3, sp: float, dt: float) -> void:
	var d := Vector2(target.x - position.x, target.z - position.z)
	var want := sp * (1.0 - 0.75 * limp) if d.length() > 0.6 else 0.0
	vel = move_toward(vel, want, dt * (9.0 if sp > 3 else 3.0))
	if d.length() > 0.3:
		var hin := atan2(d.x, d.y)
		if _ufer > 0.0:
			_ufer -= dt
			hin = _entlang(hin)
		else:
			_seite = 0.0
		_yaw = lerp_angle(_yaw, hin, 1.0 - exp(-dt * (5.0 if sp > 3 else 2.0)))
	var p := position + Vector3(sin(_yaw), 0, cos(_yaw)) * vel * dt
	var br := 0.6 if kind == "baer" else (0.24 * _size if kind == "mammut" else 0.35)
	var frei: Vector3 = world.push_out(p, br)
	var weg := (frei - p) * Vector3(1, 0, 1)
	if weg.length() > vel * dt * 0.25: # Baum oder Fels im Weg: daran entlang statt davor stehen
		var quer := weg.normalized().cross(Vector3.UP)
		if quer.x * d.x + quer.z * d.y < 0.0:
			quer = -quer
		frei = world.push_out(frei + quer * vel * dt, br)
	p = frei
	if world.height(p.x, p.z) > -0.55 and world.inside(p, 235.0):
		position = world.ground(p)
	elif mode in ["angriff", "droht"]: # am tiefen Wasser stehen bleiben statt auf der Stelle zu rennen
		vel = 0.0
	else:
		_ufer = 3.0
		goal = home

## Von einem Baum oder Brocken getroffen
func hit(dmg: float) -> void:
	life -= dmg
	mode = "tot" if life <= 0 else "flucht"
	timer = 120.0 if life <= 0 else 6.0

func revive() -> void:
	life = full
	bleed = 0.0
	limp = 0.0
	_fall = 0.0
	fresh_kill = false
	feind = Vector3.INF
	visible = true
	mode = "ruhe"
	goal = home
	timer = 0.0

func tick(dt: float) -> void:
	if mode == "tot": # faellt auf die Seite und bleibt liegen
		_fall = move_toward(_fall, 1.0, dt * (0.9 if kind == "mammut" else 2.5))
		vel = 0.0
		rotation = Vector3(0, _yaw, _fall * PI * 0.5)
		position = world.ground(position) + Vector3.UP * (0.17 if kind == "mammut" else 0.11) * _size * _fall
		_pose(dt)
		return
	_t += dt
	var n := world.normal(position.x, position.z)
	var f := Vector3(sin(_yaw), 0, cos(_yaw))
	_turn = lerpf(_turn, clampf(angle_difference(rotation.y, _yaw) / maxf(dt, 0.001), -2.5, 2.5), 1.0 - exp(-dt * 6.0))
	rotation = Vector3(asin(clampf(n.dot(f), -0.6, 0.6)), _yaw, 0)
	var ease := 1.0 - exp(-dt * 2.5)
	var see := look.is_finite() and position.distance_to(look) < 32.0
	_graze = lerpf(_graze, 1.0 if mode == "frisst" and vel < 0.3 or not cat and not see and mode == "ruhe" and vel < 0.1 and sin(_t * 0.23 + home.x) > -0.2 else 0.0, ease)
	_duck = lerpf(_duck, 1.0 if cat and mode == "lauern" else 0.0, ease)
	_lie = lerpf(_lie, 1.0 if mode == "schlaf" else 0.0, 1.0 - exp(-dt * 3.0))
	_leap = lerpf(_leap, 1.0 if cat and kind != "mammut" and mode == "angriff" and see and position.distance_to(look) < 3.4 else 0.0, 1.0 - exp(-dt * 9.0))
	var want := 0.0
	if see:
		want = clampf(angle_difference(_yaw, atan2(look.x - position.x, look.z - position.z)), -1.3, 1.3)
	_ly = lerpf(_ly, want, 1.0 - exp(-dt * 4.0))
	_pose(dt)

## Ein Fuss am Boden wandert genau so schnell nach hinten, wie der Koerper vorankommt: nichts rutscht.
func _pose(dt: float) -> void:
	var v := vel / _size
	var run := smoothstep(2.2, 5.5, v)
	var duty := lerpf(0.62, 0.17 if cat else 0.16, run)
	var reach := lerpf(0.44 if cat else 0.40, 0.52, run) # Weg des Fusses, solange er steht
	var min_ := 0.16 if kind == "mammut" else 0.5 # grosse Tiere setzen die Fuesse langsam
	_ph = fposmod(_ph + dt * maxf(v, min_ if v > 0.02 else 0.0) * duty / reach, 1.0)
	reach *= clampf(v / min_, 0.0, 1.0)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var far := cam.global_position.distance_to(position) if cam else 0.0
	if _hairy != (far < FUR_NEAR):
		_hairy = not _hairy
		for c: Array in _coat:
			(c[0] as MeshInstance3D).set_surface_override_material(c[1], c[3] if _hairy else null)
	_wait -= 1
	if far > 35.0 and _wait > 0: # weit weg reicht jedes zweite bis vierte Bild
		return
	_wait = clampi(int(far / 35.0) + 1, 1, 4)
	if _eye:
		_eye.emission_energy_multiplier = world.night * 3.0
	var w := TAU * _ph
	var amt := clampf(v / min_, 0.0, 1.0)
	var alive := 1.0 - _fall
	var breath := sin(_t * (1.6 + run * 4.0)) * alive
	var flex := cos(w - TAU * 0.97) * (0.30 if cat else 0.17) * run
	var pitch := cos(w - TAU * 0.60) * 0.07 * run + _graze * 0.10 - _leap * 0.35 + _duck * 0.03
	var up := cos(w - TAU * 0.87) * 0.045 * run + sin(w * 2.0) * 0.006 * amt * (1.0 - run) + breath * 0.0025
	up -= _lie * (0.255 - breath * 0.012) + _duck * 0.115 + run * 0.035 + _graze * 0.012
	# Rumpf: dreht sich um seine Mitte
	var mid := Vector3(0, 0.5, 0)
	var hip: int = _id["becken"]
	var bow := _turn * 0.07
	_put(hip, Quaternion(Vector3.UP, -bow) * Quaternion(Vector3.RIGHT, pitch - flex), mid + Vector3(0, up, 0) + Quaternion(Vector3.RIGHT, pitch) * (_ro[hip] - mid))
	_bend("ruecken", pitch, 0.0)
	_bend("brust", pitch + flex * 0.8, bow)
	# Hals und Kopf
	var nod := sin(w * 2.0 + 0.6) * 0.035 * amt * (1.0 - run) - flex * 0.5 + breath * 0.008
	var chew := sin(_t * 7.0) * 0.03 * _graze
	var s := _graze * _graze * (3.0 - 2.0 * _graze)
	if kind == "mammut": # schwerer Kopf wiegt langsam, der Ruessel arbeitet
		var wieg := sin(w) * 0.03 * amt + sin(_t * 0.7) * 0.02
		var hoch := 1.0 if mode == "droht" else 0.0
		_trutz = lerpf(_trutz, hoch, 0.06)
		_bend("hals1", wieg + s * 0.10 - _trutz * 0.16 + _fall * 0.1, bow + _ly * 0.15)
		_bend("hals2", wieg + s * 0.14 - _trutz * 0.26, bow + _ly * 0.30)
		_bend("kopf", wieg + s * 0.18 - _trutz * 0.36, bow + _ly * 0.45)
		var kopf := s * 0.18 - _trutz * 0.36
		var greif := maxf(0.0, sin(_t * 0.9)) * s # greift ins Gras und fuehrt zum Maul
		for i in 3:
			_bend("ruessel%d" % (i + 1), kopf + sin(_t * 1.3 - i * 0.8) * (0.05 + 0.05 * i) + greif * [0.15, 0.55, 1.25][i] - _trutz * [0.5, 1.1, 1.7][i], bow + _ly * 0.45 + sin(_t * 0.8 - i * 0.7) * (0.06 + 0.07 * i))
	elif cat:
		_bend("hals1", nod + s * 0.75 + _lie * 0.62 + _duck * 0.42 + run * 0.12 - _leap * 0.2 + _fall * 0.2, bow + _ly * 0.25)
		_bend("hals2", nod + s * 0.55 + _lie * 0.42 + _duck * 0.22 + run * 0.05 - _leap * 0.1, bow + _ly * 0.55)
		_bend("kopf", nod * 0.3 + s * 0.25 + chew * 2.0 + _lie * 0.12 - _duck * 0.06 - _leap * 0.1, bow + _ly * 0.95)
	else:
		if kind == "schwein": # kurzer Hals, die Schnauze ist schon fast am Boden
			s *= 0.22
		_bend("hals1", nod + s * 1.33 + run * 0.32 + _fall * 0.5, bow + _ly * 0.2 + sin(_t * 0.4) * 0.25 * s)
		_bend("hals2", nod + s * 2.12 + run * 0.30 + _fall * 0.3, bow + _ly * 0.5 + sin(_t * 0.4) * 0.25 * s)
		_bend("kopf", nod * 0.4 + s * 1.05 + chew + run * 0.05, bow + _ly * 0.95 + sin(_t * 0.4) * 0.25 * s)
	# Ohren zucken einzeln
	for i in 2:
		var b: int = _id["ohr_l" if i == 0 else "ohr_r"]
		var tw := pow(maxf(0.0, sin(_t * (0.9 + i * 0.23) + i * 2.0)), 40.0) * sin(_t * 34.0) * 0.5 * alive
		_put(b, _q[_id["kopf"]] * Quaternion(Vector3.UP, tw + (0.3 if i == 0 else -0.3) * (run * -1.0 + _duck * -0.8)), _joint(b))
	# Schwanz
	for i in 3:
		var side := 0.0
		var lift := 0.0
		if cat:
			side = sin(_t * 1.7 - i * 0.9) * (0.16 + 0.16 * i) - _turn * 0.12
			lift = run * (0.55 - 0.25 * i) - _duck * 0.12 + sin(_t * 1.1 - i) * 0.06
		else:
			side = sin(_t * 13.0) * 0.6 * smoothstep(0.35, 0.8, sin(_t * 0.8 + home.z))
			lift = run * 0.9
		_bend("schwanz%d" % (i + 1), lift * alive + pitch, side * alive)
	# Beine: Schrittfolge hinten links, vorn links, hinten rechts, vorn rechts; im Galopp hinten, dann vorn
	for i in 4:
		var leg := _legs[i]
		var front: bool = leg.front
		var p := fposmod(_ph - lerpf([0.0, 0.25, 0.5, 0.75][i], [0.0, 0.46, 0.10, 0.57][i], run), 1.0)
		var z := 0.0
		var high := 0.0
		var fold := 0.0
		if p < duty:
			z = reach * (0.5 - p / duty)
		else:
			var q := (p - duty) / (1.0 - duty)
			z = reach * (smoothstep(0.0, 1.0, q) - 0.5)
			fold = sin(PI * q) * amt
			high = fold * lerpf(0.055, 0.17 if front else 0.09, run)
		if front:
			z += _leap * 0.30
			high += _leap * 0.26
		z += _lie * (0.20 if front else 0.12)
		if _fall > 0.0:
			z += _fall * (0.10 if front else -0.06) * (1.0 if i < 2 else 0.4)
			high += _fall * 0.05
		_step(leg, z, high, fold, far < 25.0 and _fall == 0.0, run)

func _step(leg: Dictionary, z: float, high: float, fold: float, feel: bool, run: float) -> void:
	var j: PackedInt32Array = leg.j
	var front: bool = leg.front
	var top := _joint(j[0])
	top.z += z * (0.22 if front else 0.10) # Schulterblatt wandert mit
	if front:
		top.y += _duck * 0.03
	var foot: Vector3 = leg.foot
	foot.z += z
	if feel:
		var at := global_transform * (foot * Vector3(_size, 0, _size))
		foot.y += clampf((world.height(at.x, at.z) - at.y) / _size, -0.16, 0.16)
	foot.y += high
	var tilt := -z * 1.1 + fold * lerpf(0.75 if front else -0.05, 1.25 if front else -0.30, run)
	var ankle := foot - Quaternion(Vector3.RIGHT, tilt) * (leg.shank as Vector3)
	var l1: float = leg.l1
	var l2: float = leg.l2
	var d := _flat(ankle - top)
	var n := clampf(d.length(), absf(l1 - l2) + 0.01 if front else float(leg.near), (l1 + l2) * 0.997)
	var a := d.angle()
	var a1 := a + float(leg.side) * acos(clampf((l1 * l1 + n * n - l2 * l2) / (2.0 * l1 * n), -1.0, 1.0))
	var a2 := (Vector2.from_angle(a) * n - Vector2.from_angle(a1) * l1).angle()
	_put(j[0], Quaternion(Vector3.RIGHT, a1 - float(leg.a1)), top)
	_put(j[1], Quaternion(Vector3.RIGHT, a2 - float(leg.a2)), _joint(j[1]))
	_put(j[2], Quaternion(Vector3.RIGHT, tilt), _joint(j[2]))
	_put(j[3], Quaternion(Vector3.RIGHT, tilt * 0.25 + fold * 0.7), _joint(j[3]))

## Gazelle: grast, wandert, flieht vor dem Menschen
func graze(dt: float, player: Vector3, loud: float) -> void:
	timer -= dt
	if feind.is_finite() and mode != "tot" and position.distance_to(feind) < position.distance_to(player): # der naechste Feind zaehlt
		player = feind
		loud = 1.0
	var d := position.distance_to(player)
	look = player if d < 24.0 + loud * 8.0 and mode == "ruhe" else Vector3.INF # aufmerksam, bevor sie flieht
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
