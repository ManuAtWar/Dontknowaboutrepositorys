class_name Human
extends Node3D
## Der Mensch, komplett per Code bewegt. Blickt nach +Z.
## Gelenke (Node3D) rechnen die Haltung aus; das Modell mit Skelett folgt ihnen.
## Fehlt die Modelldatei, wird die einfache Figur aus weichen Formen gebaut.
const MODEL := "res://assets/figur/mensch.gltf"

static var simple := false    ## true: alte Figur aus weichen Formen
var THIGH := 0.39
var SHIN := 0.37
var _ankle := 0.09            ## Huefte ueber Knoechel bei gestreckten Beinen, ohne Beinlaenge
var _upper := 0.265
var _fore := 0.33             ## Ellbogen bis Klinge
var _hip_x := 0.078
var _stance := 0.03
var _skel: Skeleton3D
var _chain: Array[Node3D] = []   ## Huefte bis Brust
var _neck: Node3D
var _map := []                ## [Gelenk, Elternzeile, Knochen, Drehung]
var _fingers := []            ## [Knochen, Ruhe, Achse, Seite, Daumen]
var _grip := [0.35, 0.35]
var speed := 0.0         ## aktuelle Geschwindigkeit in m/s
var pose := ""           ## "", sammeln, trinken, reiben, schlagen, sitzen, liegen
var tired := 0.0         ## 0..1, laesst Schultern und Kopf sinken
var cold := 0.0          ## 0..1, zittern
var hand_axe: MeshInstance3D
var step_cb := Callable()
var ground_cb := Callable()   ## (x, z) -> Bodenhoehe, fuer die Fuesse am Hang
var swing_u := 0.0            ## 0..1, Fortschritt eines Schlags
var swing_at := Vector3.ZERO  ## Ziel des Schlags in der Welt
var stuck := false            ## Klinge sitzt kurz im Holz
var gaze := Vector3.INF       ## wohin der Kopf schaut, INF = nirgends
var _pant := 0.0
var _breath := 0.0
var _stag := 0.0
var _stag_dir := Vector3.ZERO
var _look := Vector2.ZERO
var _twist := 0.0
var _out := 0.0
var _last_speed := 0.0
var _last_yaw := 0.0
var _push := 0.0
var _bank := 0.0
var _drop := 0.0
var _legs := 13.0             ## wie schnell die Beine folgen
var _lift := [0.0, 0.0]
var _ph := 0.0
var _t := 0.0
var _lie := 0.0
var _hips: Node3D
var _spine: Node3D
var _head: Node3D
var _th: Array[Node3D] = []
var _kn: Array[Node3D] = []
var _ft: Array[Node3D] = []
var _sh: Array[Node3D] = []
var _el: Array[Node3D] = []
# Winkel: Ruecken, Kopf, Oberschenkel L/R, Knie L/R, Schulter L/R, Ellbogen L/R, Arm nach innen
var _a := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])

func _joint(parent: Node3D, at: Vector3, build: Callable) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	if build.is_valid():
		var st := MeshTools.begin()
		build.call(st)
		var mi := MeshInstance3D.new()
		mi.mesh = MeshTools.done(st, _mat)
		n.add_child(mi)
	return n

var _mat: StandardMaterial3D

func _init() -> void:
	if not simple and ResourceLoader.exists(MODEL):
		_build_model()
	else:
		_build_simple()

func _build_model() -> void:
	var model: Node3D = (load(MODEL) as PackedScene).instantiate()
	add_child(model)
	_skel = model.find_children("*", "Skeleton3D")[0]
	var at := func(b: String) -> Vector3: return _skel.get_bone_global_rest(_skel.find_bone(b)).origin
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D"):
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if m == null:
				continue
			m.metallic = 0.0
			match m.resource_name:
				"haut":
					m.roughness = 0.62
					m.metallic_specular = 0.35
					m.subsurf_scatter_enabled = true
					m.subsurf_scatter_strength = 0.12
					m.subsurf_scatter_skin_mode = true
				"fell", "haar": # Haarbueschel: harte Kante, von beiden Seiten sichtbar
					m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					m.alpha_scissor_threshold = 0.35
					m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
					m.cull_mode = BaseMaterial3D.CULL_DISABLED
					m.metallic_specular = 0.15
				"braue", "wimper":
					m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				"leder":
					m.cull_mode = BaseMaterial3D.CULL_DISABLED
					m.metallic_specular = 0.15
	var pelvis: Vector3 = at.call("pelvis")
	THIGH = (at.call("thigh_l") as Vector3).distance_to(at.call("calf_l"))
	SHIN = (at.call("calf_l") as Vector3).distance_to(at.call("foot_l"))
	_ankle = (at.call("foot_l") as Vector3).y + pelvis.y - (at.call("thigh_l") as Vector3).y
	_hip_x = absf((at.call("thigh_l") as Vector3).x)
	_stance = -0.05
	_upper = (at.call("upperarm_l") as Vector3).distance_to(at.call("lowerarm_l"))
	_fore = (at.call("lowerarm_l") as Vector3).distance_to(at.call("hand_l")) + 0.13
	# from/to: Knochenrichtung in Ruhe; Glieder haengen im Gelenkbau gerade nach unten
	var bind := func(n: Node3D, parent: int, bone: String, to := "") -> int:
		var b := _skel.find_bone(bone)
		var r := _skel.get_bone_global_rest(b)
		var q := Quaternion.IDENTITY
		if to != "":
			q = Quaternion(((at.call(to) as Vector3) - r.origin).normalized(), Vector3.DOWN)
		_map.append([n, parent, b, Basis(q) * r.basis])
		return _map.size() - 1
	_hips = _joint(self, pelvis, Callable())
	var ih: int = bind.call(_hips, -1, "pelvis")
	var last := _hips
	var from := pelvis
	var il := ih
	for b: String in ["spine_01", "spine_02", "spine_03"]:
		var p: Vector3 = at.call(b)
		last = _joint(last, p - from, Callable())
		il = bind.call(last, il, b)
		_chain.append(last)
		from = p
	_spine = _chain[0]
	_neck = _joint(last, (at.call("neck_01") as Vector3) - from, Callable())
	var inn: int = bind.call(_neck, il, "neck_01")
	_head = _joint(_neck, (at.call("head") as Vector3) - (at.call("neck_01") as Vector3), Callable())
	bind.call(_head, inn, "head")
	for s: String in ["_r", "_l"]:
		_sh.append(_joint(last, (at.call("upperarm" + s) as Vector3) - from, Callable()))
		var iu: int = bind.call(_sh[-1], il, "upperarm" + s, "lowerarm" + s)
		_el.append(_joint(_sh[-1], Vector3(0, -_upper, 0), Callable()))
		var ie: int = bind.call(_el[-1], iu, "lowerarm" + s, "hand" + s)
		# Der Unterarm dreht sich ein, damit die Handflaeche zum Koerper zeigt
		var side := -1.0 if s == "_r" else 1.0
		_map[-1][3] = Basis(Vector3.UP, side * 0.45) * (_map[-1][3] as Basis)
		var hand := _joint(_el[-1], Vector3(0, -(at.call("lowerarm" + s) as Vector3).distance_to(at.call("hand" + s)), 0), Callable())
		hand.rotation.y = side * 1.05
		bind.call(hand, ie, "hand" + s, "middle_01" + s)
		_th.append(_joint(_hips, (at.call("thigh" + s) as Vector3) - pelvis, Callable()))
		var it: int = bind.call(_th[-1], ih, "thigh" + s, "calf" + s)
		_kn.append(_joint(_th[-1], Vector3(0, -THIGH, 0), Callable()))
		var ik: int = bind.call(_kn[-1], it, "calf" + s, "foot" + s)
		_ft.append(_joint(_kn[-1], Vector3(0, -SHIN, 0), Callable()))
		bind.call(_ft[-1], ik, "foot" + s)
		# Finger beugen sich um die Querachse der Hand
		var across := ((at.call("index_01" + s) as Vector3) - (at.call("pinky_01" + s) as Vector3)).normalized()
		for f: String in ["index", "middle", "ring", "pinky", "thumb"]:
			for k: String in ["_01", "_02", "_03"]:
				var b := _skel.find_bone(f + k + s)
				var ax := across * (1.0 if s == "_l" else -1.0)
				_fingers.append([b, _skel.get_bone_rest(b).basis.get_rotation_quaternion(), (_skel.get_bone_global_rest(b).basis.inverse() * ax).normalized(), 0 if s == "_r" else 1, f == "thumb"])
	_mat = StandardMaterial3D.new()
	_mat.vertex_color_use_as_albedo = true
	_mat.vertex_color_is_srgb = true
	_mat.roughness = 0.78
	_axe(Vector3(0.030, -_fore + 0.045, 0.015))

## Haltung der Gelenke auf die Knochen uebertragen
func _drive(dt: float) -> void:
	var done: Array[Transform3D] = []
	for m: Array in _map:
		var x: Transform3D = (m[0] as Node3D).transform
		if m[1] >= 0:
			x = done[m[1]] * x
		done.append(x)
		_skel.set_bone_global_pose(m[2], Transform3D(x.basis * (m[3] as Basis), x.origin))
	var hold := hand_axe.visible
	for i in 2:
		var want := 0.35
		if (i == 0 and hold) or pose == "reiben" or pose == "schlagen":
			want = 1.0
		elif speed > 3.5:
			want = 0.75
		_grip[i] = lerpf(_grip[i], want, 1.0 - exp(-dt * 10.0))
	for f: Array in _fingers:
		_skel.set_bone_pose_rotation(f[0], (f[1] as Quaternion) * Quaternion(f[2] as Vector3, float(_grip[f[3]]) * (0.25 if f[4] else 0.95)))

func _axe(at: Vector3) -> void:
	hand_axe = MeshInstance3D.new()
	hand_axe.mesh = MeshTools.rock(5, Color(0.36, 0.35, 0.34), _mat, 1.5)
	hand_axe.scale = Vector3(0.026, 0.055, 0.042)
	hand_axe.position = at
	hand_axe.visible = false
	_el[0].add_child(hand_axe)

func _build_simple() -> void:
	_mat = StandardMaterial3D.new()
	_mat.vertex_color_use_as_albedo = true
	_mat.vertex_color_is_srgb = true
	_mat.roughness = 0.78
	_mat.metallic_specular = 0.3
	_mat.rim_enabled = true
	_mat.rim = 0.25
	_mat.rim_tint = 0.6
	var skin := Color(0.47, 0.32, 0.23)
	var dark := Color(0.41, 0.27, 0.19)
	var hair := Color(0.13, 0.10, 0.085)
	var hide_ := Color(0.52, 0.38, 0.25)
	_hips = _joint(self, Vector3(0, 0.82, 0), func(st: SurfaceTool) -> void:
		MeshTools.ball(st, Vector3(0, 0, -0.01), Vector3(0.142, 0.115, 0.115), skin)
		# Fellschurz
		MeshTools.loft(st, [[Vector3(0, -0.23, 0), 0.178, 0.160, hide_ * 0.62], [Vector3(0, -0.10, 0), 0.170, 0.146, hide_ * 0.9], [Vector3(0, 0.03, 0), 0.152, 0.126, hide_], [Vector3(0, 0.065, 0), 0.146, 0.120, hide_ * 0.7], [Vector3(0, 0.07, 0), 0.10, 0.08, hide_ * 0.5]], 16)
		MeshTools.loft(st, [[Vector3(0, -0.06, 0), 0.06, 0.06, hide_ * 0.3], [Vector3(0, -0.23, 0), 0.176, 0.158, hide_ * 0.35]], 16))
	var fr := RandomNumberGenerator.new()
	fr.seed = 4
	_joint(_hips, Vector3.ZERO, func(st: SurfaceTool) -> void:
		for i in 26:
			var w := TAU * i / 26
			var o := Vector3(cos(w) * 0.172, -0.21, sin(w) * 0.154)
			MeshTools.tube(st, o, o + Vector3(cos(w) * 0.006, -fr.randf_range(0.035, 0.085), sin(w) * 0.006), 0.021, 0.006, hide_ * fr.randf_range(0.55, 0.8), 6))
	_spine = _joint(_hips, Vector3(0, 0.04, 0), func(st: SurfaceTool) -> void:
		MeshTools.loft(st, [[Vector3(0, -0.06, 0), 0.05, 0.05, skin], [Vector3(0, -0.03, 0), 0.128, 0.100, skin], [Vector3(0, 0.07, 0.004), 0.122, 0.094, skin], [Vector3(0, 0.17, 0.006), 0.134, 0.100, skin], [Vector3(0, 0.27, 0.006), 0.158, 0.114, skin], [Vector3(0, 0.35, -0.004), 0.166, 0.112, skin], [Vector3(0, 0.41, -0.014), 0.142, 0.092, skin], [Vector3(0, 0.45, -0.014), 0.078, 0.066, skin], [Vector3(0, 0.50, 0.004), 0.050, 0.052, skin], [Vector3(0, 0.56, 0.02), 0.046, 0.048, skin]], 18)
		# Fellkleid, ueber einer Schulter gehalten
		var hr := []
		for q: Array in [[-0.05, 0.140, 0.112, 0.7], [0.07, 0.137, 0.109, 0.95], [0.17, 0.147, 0.113, 1.0], [0.26, 0.166, 0.124, 0.95], [0.30, 0.169, 0.124, 0.7], [0.305, 0.150, 0.105, 0.5]]:
			hr.append([Vector3(0, q[0], 0.006), q[1], q[2], hide_ * float(q[3])])
		MeshTools.loft(st, hr, 18)
		for z: float in [-1.0, 1.0]:
			var sr := []
			for i in 8:
				var u := i / 7.0
				sr.append([Vector3(lerpf(0.050, 0.098, u), lerpf(0.275, 0.448, u), z * (0.092 * sqrt(1.0 - u * u * 0.96)) - 0.008), lerpf(0.060, 0.042, u), 0.028, hide_ * lerpf(0.95, 0.8, u)])
			MeshTools.loft(st, sr, 10))
	_head = _joint(_spine, Vector3(0, 0.545, 0.018), func(st: SurfaceTool) -> void:
		MeshTools.ball(st, Vector3(0, 0.105, -0.004), Vector3(0.074, 0.092, 0.094), skin, 16, 10)
		MeshTools.ball(st, Vector3(0, 0.040, 0.044), Vector3(0.055, 0.050, 0.056), skin, 14, 8)
		MeshTools.ball(st, Vector3(0, 0.118, 0.080), Vector3(0.056, 0.012, 0.016), dark, 12, 6)
		MeshTools.ball(st, Vector3(0, 0.076, 0.094), Vector3(0.017, 0.014, 0.017), dark, 10, 6)
		MeshTools.ball(st, Vector3(0, 0.096, 0.088), Vector3(0.010, 0.022, 0.012), skin, 8, 6)
		MeshTools.ball(st, Vector3(0, 0.040, 0.097), Vector3(0.026, 0.0055, 0.006), Color(0.33, 0.18, 0.15), 10, 5)
		for s: float in [-1.0, 1.0]:
			MeshTools.ball(st, Vector3(s * 0.029, 0.100, 0.0765), Vector3(0.0125, 0.0070, 0.009), Color(0.72, 0.66, 0.58), 10, 6)
			MeshTools.ball(st, Vector3(s * 0.029, 0.100, 0.0815), Vector3(0.0062, 0.0062, 0.0055), Color(0.035, 0.02, 0.015), 8, 6)
			MeshTools.ball(st, Vector3(s * 0.029, 0.1085, 0.079), Vector3(0.0155, 0.0045, 0.010), dark, 8, 5)
			MeshTools.ball(st, Vector3(s * 0.075, 0.090, -0.008), Vector3(0.010, 0.025, 0.017), dark, 8, 6)
		var rng := RandomNumberGenerator.new()
		rng.seed = 2
		for i in 90: # Haare: viele kleine Straehnen
			var a := rng.randf() * TAU
			var e := rng.randf_range(-0.25, 1.45)
			var d := Vector3(cos(e) * cos(a), sin(e), cos(e) * sin(a))
			if d.z > 0.35 and d.y < 0.62 or (absf(d.x) > 0.6 and d.y < 0.05 and d.z > -0.1):
				continue
			var p := Vector3(0, 0.112, -0.008) + d * Vector3(0.079, 0.095, 0.098)
			MeshTools.ball(st, p, Vector3(0.024, 0.030, 0.024) * rng.randf_range(0.8, 1.25), hair * rng.randf_range(0.8, 1.7), 6, 4)
		for i in 34: # Bart
			var a := rng.randf_range(-1.25, 1.25)
			var y := rng.randf_range(-0.022, 0.026)
			MeshTools.ball(st, Vector3(sin(a) * 0.056, y + absf(a) * 0.020, 0.040 + cos(a) * 0.052), Vector3(0.014, 0.020, 0.011) * rng.randf_range(0.8, 1.2), hair * rng.randf_range(0.8, 1.5), 6, 4))
	for s: float in [-1.0, 1.0]:
		var sh := _joint(_spine, Vector3(s * 0.168, 0.378, -0.008), func(st: SurfaceTool) -> void:
			MeshTools.limb(st, [[0.006, 0.056], [-0.06, 0.053], [-0.15, 0.043], [-0.265, 0.036]], skin))
		_sh.append(sh)
		_el.append(_joint(sh, Vector3(0, -0.265, 0), func(st: SurfaceTool) -> void:
			MeshTools.limb(st, [[0.0, 0.037], [-0.06, 0.041], [-0.15, 0.031], [-0.225, 0.024]], skin)
			MeshTools.ball(st, Vector3(0, -0.268, 0.004), Vector3(0.021, 0.042, 0.033), dark, 10, 6)
			for f in 4:
				MeshTools.tube(st, Vector3(0, -0.295, -0.018 + f * 0.0145), Vector3(-s * 0.014, -0.348 + absf(f - 1.5) * 0.006, -0.018 + f * 0.0145), 0.0078, 0.005, dark, 6)
			MeshTools.tube(st, Vector3(0, -0.262, 0.028), Vector3(-s * 0.008, -0.305, 0.047), 0.009, 0.006, dark, 6)))
		var th := _joint(_hips, Vector3(s * 0.078, -0.03, 0), func(st: SurfaceTool) -> void:
			MeshTools.limb(st, [[0.0, 0.082], [-0.10, 0.080], [-0.24, 0.062], [-THIGH, 0.047]], skin))
		_th.append(th)
		var kn := _joint(th, Vector3(0, -THIGH, 0), func(st: SurfaceTool) -> void:
			MeshTools.limb(st, [[0.0, 0.047], [-0.10, 0.054, -0.014], [-0.22, 0.038, -0.006], [-SHIN, 0.029]], skin))
		_kn.append(kn)
		_ft.append(_joint(kn, Vector3(0, -SHIN, 0), func(st: SurfaceTool) -> void:
			MeshTools.ball(st, Vector3(0, -0.032, 0.045), Vector3(0.040, 0.026, 0.104), dark, 12, 6)
			MeshTools.ball(st, Vector3(0, -0.028, -0.026), Vector3(0.030, 0.030, 0.034), dark, 10, 6)
			for f in 5:
				MeshTools.ball(st, Vector3((f - 2) * 0.0145, -0.042, 0.140 - absf(f - 1.5 - s * -0.8) * 0.007), Vector3(0.0085, 0.010, 0.017), dark, 6, 4)))
	_chain.append(_spine)
	_axe(Vector3(0.02, -0.33, 0.01))

func _process(dt: float) -> void:
	animate(dt)

## Ein Treffer wirft den Koerper kurz aus dem Tritt; from zeigt zur Quelle
func stagger(from: Vector3) -> void:
	_stag = 1.0
	_stag_dir = (global_basis.inverse() * (global_position - from)).normalized()

## Schlag mit dem ganzen Koerper: ausholen, Huefte dreht vor, treffen, stecken bleiben, zurueck
func _blow_pose() -> Array:
	var to := Vector3(0, 0.95, 0.7)
	if swing_at != Vector3.ZERO:
		to = global_transform.affine_inverse() * swing_at
	var hit := -atan2(clampf(Vector2(to.x, to.z).length(), 0.35, 0.9), clampf(1.12 - to.y, -0.7, 0.9)) # Schulter zeigt zum Ziel
	# Ruecken, Kopf, Schenkel R/L, Knie R/L, Schulter R/L, Ellbogen R/L, innen, Drehung, Arm seitlich
	var rest := [0.12, 0.0, 0.18, -0.38, 0.32, 0.42, -0.55, -0.35, -0.95, -0.7, 0.10, -0.10, 0.0]
	var wind := [-0.12, 0.10, 0.34, -0.42, 0.50, 0.30, -2.35, -0.95, -1.75, -0.55, 0.05, -0.80, 0.42]
	var land := [0.42, -0.05, 0.42, -0.72, 0.36, 0.86, hit - 0.30, 0.45, -0.16, -1.05, 0.16, 0.52, 0.0]
	var pull := [0.30, 0.0, 0.34, -0.60, 0.36, 0.70, hit - 0.10, 0.15, -0.75, -0.95, 0.12, 0.20, 0.05]
	var keys := [[0.0, rest], [0.36, wind], [0.44, wind], [0.55, land], [0.70 if stuck else 0.60, land], [0.82, pull], [1.0, rest]]
	for i in keys.size() - 1:
		if swing_u <= keys[i + 1][0]:
			var u := clampf((swing_u - float(keys[i][0])) / (float(keys[i + 1][0]) - float(keys[i][0])), 0.0, 1.0)
			u = u * u if i == 2 else smoothstep(0.0, 1.0, u) # der Hieb wird immer schneller
			var out := []
			for k in 13:
				out.append(lerpf(keys[i][1][k], keys[i + 1][1][k], u))
			return out
	return rest

func animate(dt: float) -> void:
	_t += dt
	var run := smoothstep(2.6, 5.0, speed)
	var amt := smoothstep(0.05, 1.4, speed)
	var old := _ph
	_ph += dt * speed * 0.76 / (THIGH + SHIN) * lerpf(4.3 / maxf(amt, 0.45), 2.55, run) # kleine Schritte beim Losgehen statt Rutschen
	if amt > 0.3 and int(old / PI) != int(_ph / PI) and step_cb.is_valid():
		step_cb.call()
	# Anstrengung laesst den Atem schneller und tiefer gehen
	_pant = move_toward(_pant, clampf(run + float(pose == "hauen") * 0.8, 0.0, 1.0), dt * (0.10 if run > 0.5 or pose == "hauen" else 0.05))
	var puff := maxf(tired * 0.8, _pant)
	_breath += dt * lerpf(1.5, 5.2, puff)
	var br := sin(_breath) * (1.0 + puff * 2.6)
	var dt_ := maxf(dt, 0.001)
	_push = lerpf(_push, clampf((speed - _last_speed) / dt_ * 0.030, -0.16, 0.16), 1.0 - exp(-dt * 6.0))
	_bank = lerpf(_bank, clampf(angle_difference(_last_yaw, rotation.y) / dt_ * speed * 0.018, -0.17, 0.17), 1.0 - exp(-dt * 6.0))
	_last_speed = speed
	_last_yaw = rotation.y
	_stag = move_toward(_stag, 0.0, dt * 1.5)
	var g := PackedFloat32Array([0.05 + run * 0.24 + tired * 0.16 + br * 0.008, -0.03 - run * 0.16 + tired * 0.16, 0, 0, 0, 0, 0, 0, 0, 0, 0.07])
	for i in 2:
		var p := _ph + i * PI
		var sw := sin(p)
		var c := fposmod(p, TAU)
		if c > PI * 0.5 and c < PI * 1.5: # Standbein: gleichmaessig nach hinten, sonst rutscht der Fuss
			sw = lerpf(1.0 - 2.0 * (c - PI * 0.5) / PI, sw, 0.25)
		g[2 + i] = -(sw * lerpf(0.49, 0.88, run) + 0.10 + run * 0.20) * amt - 0.03
		g[4 + i] = (0.14 + maxf(0.0, cos(p + 0.25)) * lerpf(0.80, 1.65, run)) * amt + 0.06
		g[6 + i] = sw * lerpf(0.36, 0.75, run) * amt - run * 0.1 + br * 0.012
		g[8 + i] = -(0.30 + run * 1.15 + maxf(0, -sw) * 0.22 * amt)
	var k := 13.0
	var turn := 0.0
	var wide := 0.0
	if pose != "":
		k = 7.0
		var w := sin(_t * 13.0)
		match pose:
			"sammeln": g = PackedFloat32Array([0.75, -0.2, -1.55, -0.55, 2.0, 1.75, -0.95, -0.75, -0.35, -0.55, 0.05])
			"trinken": g = PackedFloat32Array([0.95, 0.15, -1.75, -0.45, 2.2, 1.95, -0.85, -0.85, -0.9 + sin(_t * 4) * 0.5, -0.9 + sin(_t * 4) * 0.5, 0.35])
			"reiben": g = PackedFloat32Array([0.62, 0.25, -1.9, -1.9, 2.65, 2.65, -0.62 + w * 0.16, -0.62 - w * 0.16, -0.55, -0.55, 0.42])
			"schlagen": g = PackedFloat32Array([0.45, 0.35, -1.9, -1.9, 2.65, 2.65, -0.55, -0.75 - maxf(0, sin(_t * 8)) * 0.6, -1.0, -1.0, 0.36])
			"hauen":
				k = 34.0
				var b := _blow_pose()
				turn = b[11]
				wide = b[12]
				g = PackedFloat32Array(b.slice(0, 11))
			"sitzen": g = PackedFloat32Array([0.32 + br * 0.015, 0.08, -1.75, -1.75, 2.15, 2.15, -0.62, -0.62, -0.65, -0.65, 0.22])
			"liegen": g = PackedFloat32Array([0.25 + br * 0.02, 0.15, -0.95, -0.65, 1.4, 1.1, -0.75, -0.45, -1.3, -1.0, 0.12])
	# Beim Gehen folgen die Beine fast sofort, sonst hinken sie nach und der Fuss gleitet
	_legs = move_toward(_legs, 90.0, dt * 220.0) if pose == "" and amt > 0.05 else k
	for i in g.size():
		_a[i] = lerpf(_a[i], g[i], 1.0 - exp(-dt * (_legs if i >= 2 and i < 6 else k)))
	_twist = lerpf(_twist, turn, 1.0 - exp(-dt * (k if pose == "hauen" else 8.0)))
	_out = lerpf(_out, wide, 1.0 - exp(-dt * 16.0))
	var shake := sin(_t * 41.0) * 0.014 * cold
	_lie = lerpf(_lie, 1.0 if pose == "liegen" else 0.0, 1.0 - exp(-dt * 4.0))
	# Huefthoehe folgt dem Standbein, so stehen die Fuesse immer auf dem Boden
	var hy := 0.0
	for i in 2:
		hy = maxf(hy, cos(_a[2 + i]) * THIGH + cos(_a[2 + i] + _a[4 + i]) * SHIN)
	hy = maxf(hy + _ankle, 0.13) + absf(sin(_ph)) * run * amt * 0.045
	# Am Hang: jeder Fuss sucht seinen Boden, die Huefte sinkt zum tieferen
	var feet := ground_cb.is_valid() and _lie < 0.05 and speed < 7.0
	var low := 0.0
	for i in 2:
		var want := 0.0
		if feet:
			var fz := -sin(_a[2 + i]) * THIGH - sin(_a[2 + i] + _a[4 + i]) * SHIN
			var fp := global_transform * Vector3((-1.0 if i == 0 else 1.0) * (_hip_x + _stance * (THIGH + SHIN)), 0, fz)
			want = clampf(float(ground_cb.call(fp.x, fp.z)) - global_position.y, -0.24, 0.24)
		_lift[i] = lerpf(_lift[i], want, 1.0 - exp(-dt * (14.0 + amt * 40.0)))
		low = minf(low, _lift[i])
	_drop = lerpf(_drop, low, 1.0 - exp(-dt * 12.0))
	hy += _drop
	var stag := sin(minf(_stag, 1.0) * PI) * 0.9
	_hips.position = Vector3(0, lerpf(hy, 0.15, _lie), 0) + Vector3(_stag_dir.x, 0, _stag_dir.z) * stag * 0.14
	_hips.rotation = Vector3(0, sin(_ph) * 0.09 * amt + _twist * 0.4, _bank * 0.5 + _lie * PI / 2 + cos(_ph) * 0.035 * amt)
	var bend_ := Vector3(_a[0] + shake + _push + _stag_dir.z * stag * 0.5, -sin(_ph) * 0.17 * amt + _twist * 0.6, _bank - _stag_dir.x * stag * 0.45)
	for n in _chain: # der Ruecken biegt sich ueber mehrere Wirbel
		n.rotation = bend_ / _chain.size()
	_chain[-1].scale = Vector3(1.0 + br * 0.0035, 1.0, 1.0 + br * 0.007) # Brustkorb
	var see := Vector2.ZERO
	if pose == "hauen":
		see.x = -_twist # der Blick bleibt beim Ziel
	elif gaze != Vector3.INF and pose != "liegen":
		var gd := global_transform.affine_inverse() * gaze - Vector3(0, 1.45, 0)
		var gy := atan2(gd.x, gd.z)
		if absf(gy) < 2.0: # nicht nach hinten verrenken
			see = Vector2(clampf(gy, -1.05, 1.05), clampf(-atan2(gd.y, Vector2(gd.x, gd.z).length()), -0.5, 0.5))
	elif amt < 0.1 and pose == "": # sieht sich um: hinschauen, verweilen, weiter
		var spot := floorf(_t / 2.7)
		see = Vector2(sin(spot * 12.9) * 0.65, sin(spot * 7.3) * 0.12)
	_look = _look.lerp(see, 1.0 - exp(-dt * (20.0 if pose == "hauen" else 4.0)))
	var nod := Vector3(_a[1] - _a[0] * 0.55 + _look.y - stag * 0.25, sin(_ph) * 0.07 * amt + _look.x, -_bank * 0.7)
	if _neck:
		_neck.rotation = nod * 0.45
		_head.rotation = nod * 0.55
	else:
		_head.rotation = nod
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var ha := _a[2 + i]
		var ka := _a[4 + i]
		var up: float = _lift[i] - _drop
		if feet and up > 0.002: # Bein so weit beugen, dass der Knoechel um up hoeher steht
			var y := cos(ha) * THIGH + cos(ha + ka) * SHIN - up
			var z := sin(ha) * THIGH + sin(ha + ka) * SHIN
			var l2 := clampf(y * y + z * z, 0.05, pow(THIGH + SHIN - 0.002, 2))
			ka = acos(clampf((l2 - THIGH * THIGH - SHIN * SHIN) / (2.0 * THIGH * SHIN), -1.0, 1.0))
			ha = atan2(z, y) - atan2(SHIN * sin(ka), THIGH + SHIN * cos(ka))
		_th[i].rotation = Vector3(ha, 0, s * (_stance + absf(_twist) * 0.10))
		_kn[i].rotation = Vector3(ka, 0, 0)
		_ft[i].rotation = Vector3((-(ha + ka) + maxf(0, _a[4 + i] - 0.6) * 0.35 * amt) * (1.0 - _lie * 0.8), 0, 0)
		_sh[i].rotation = Vector3(_a[6 + i] + shake, 0, s * _a[10] - s * maxf(0, _a[10] - 0.1) * 2.0 + (s * _out if i == 0 else 0.0))
		_el[i].rotation = Vector3(_a[8 + i], 0, 0)
	if pose == "hauen" and swing_at != Vector3.ZERO: # im Treffer zeigt der Arm genau zum Ziel
		var w := smoothstep(0.46, 0.55, swing_u) * (1.0 - smoothstep(0.70 if stuck else 0.60, 0.82, swing_u))
		var chest := _hips.transform
		for n in _chain:
			chest *= n.transform
		var to: Vector3 = chest.affine_inverse() * (global_transform.affine_inverse() * swing_at) - _sh[0].position
		if to.length() > 0.05:
			_sh[0].quaternion = _sh[0].quaternion.slerp(Quaternion(Vector3.DOWN, to.normalized()), w)
			var reach := clampf(to.length(), 0.35, _upper + _fore - 0.01) # Ellbogen gibt nach, wenn das Ziel nah ist
			var bend := acos(clampf((reach * reach - _upper * _upper - _fore * _fore) / (2.0 * _upper * _fore), -1.0, 1.0))
			_el[0].rotation.x = lerpf(_el[0].rotation.x, -bend, w)
			_sh[0].quaternion = _sh[0].quaternion * Quaternion(Vector3.RIGHT, atan2(_fore * sin(bend), _upper + _fore * cos(bend)) * w)
	if _skel:
		_drive(dt)
