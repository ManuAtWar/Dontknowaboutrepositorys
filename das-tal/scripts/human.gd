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
var _foot_y := 0.06           ## Knoechel ueber der Sohle
var _ball_z := 0.10           ## Knoechel bis Fussballen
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
var tool_kind := ""          ## axt, speer, fackel
var aim := false             ## Speer erhoben
var aim_dir := Vector3.FORWARD
var throw_t := 0.0           ## Rest des Wurfs, beginnt bei 0.5
var charge := 0.0            ## 0..1 ausgeholt oder gespannt
var _hands := [0.0, 0.0]     ## wie sehr die Haende an ihrem Zielpunkt sind
var _hand_at := [Vector3.ZERO, Vector3.ZERO]
var _pole := [Vector3.BACK, Vector3.BACK]
var _sides := {}
var guard := false
var crouch := 0.0
var _duck := 0.0
var _held: Array[Node3D] = []
var _sp := false             ## Stich statt Hieb
var pick: Node3D               ## besonderer Fund, der gerade aufgehoben wird
var paint := Vector3.ZERO      ## Stelle an der Wand, an der die Hand malt
var pick_from := Vector3.ZERO
var pick_u := 0.0
var _worn := {}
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
var _ph := 0.0                ## Gangphase: bei 0 setzt der rechte Fuss auf, bei PI der linke
var _run := 0.0
var _gait := 0.0              ## 0 steht, 1 geht oder laeuft
var _dir := Vector3.BACK      ## Bewegungsrichtung aus Sicht der Figur
var _was := Vector3.INF
var _clav := []               ## je Seite [Knochen, Ansatz, Schulter, Ruhelage zur Brust], alles aus Sicht der Brust
var _shrug := [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _fist := []               ## je Hand [Knochen, Griffpunkt, Stielrichtung]
var _turn := [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _bow_off := Vector3.ZERO
var _toes := []               ## [Knochen, Ruhe, Achse]
var _roll := [0.0, 0.0]       ## wie weit die Zehen gerade abknicken
var _wrist := []              ## [Zeile in _map, Drehung, Handgelenk, Seite]
var _palm := [0.0, 0.0]
var _bent := [0.0, 0.0]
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

var _modell := MODEL
var pelz_ton := Color.WHITE    ## Farbe der Fellkleidung
static var pelz_lagen := 14    ## Schichten des Fells, je nach Grafikstufe
static var _pelz_mat := {}
static var _innen: Shader
var _haar: MeshInstance3D

func _ready() -> void:
	_sommer()

func _init(modell := MODEL) -> void:
	_modell = modell
	if not simple and ResourceLoader.exists(_modell):
		_build_model()
	else:
		_build_simple()

func _build_model() -> void:
	var model: Node3D = (load(_modell) as PackedScene).instantiate()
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
		var cb := _skel.find_bone("clavicle" + s)
		_clav.append([cb, (at.call("clavicle" + s) as Vector3) - from, _sh[-1].position, _skel.get_bone_global_rest(cb).basis])
		var iu: int = bind.call(_sh[-1], il, "upperarm" + s, "lowerarm" + s)
		_el.append(_joint(_sh[-1], Vector3(0, -_upper, 0), Callable()))
		var ie: int = bind.call(_el[-1], iu, "lowerarm" + s, "hand" + s)
		# Der Unterarm dreht sich ein, damit die Handflaeche zum Koerper zeigt
		var side := -1.0 if s == "_r" else 1.0
		_map[-1][3] = Basis(Vector3.UP, side * 0.45) * (_map[-1][3] as Basis)
		var hand := _joint(_el[-1], Vector3(0, -(at.call("lowerarm" + s) as Vector3).distance_to(at.call("hand" + s)), 0), Callable())
		hand.rotation.y = side * 1.05
		bind.call(hand, ie, "hand" + s, "middle_01" + s)
		_wrist.append([ie, _map[ie][3], hand, side])
		_th.append(_joint(_hips, (at.call("thigh" + s) as Vector3) - pelvis, Callable()))
		var it: int = bind.call(_th[-1], ih, "thigh" + s, "calf" + s)
		_kn.append(_joint(_th[-1], Vector3(0, -THIGH, 0), Callable()))
		var ik: int = bind.call(_kn[-1], it, "calf" + s, "foot" + s)
		_ft.append(_joint(_kn[-1], Vector3(0, -SHIN, 0), Callable()))
		bind.call(_ft[-1], ik, "foot" + s)
		var tb := _skel.find_bone("ball" + s)
		_toes.append([tb, _skel.get_bone_rest(tb).basis.get_rotation_quaternion(), (_skel.get_bone_global_rest(tb).basis.inverse() * Vector3.RIGHT).normalized()])
		_foot_y = (at.call("foot" + s) as Vector3).y
		_ball_z = (at.call("ball" + s) as Vector3).z - (at.call("foot" + s) as Vector3).z
		# Finger beugen sich um die Querachse der Hand
		var across := ((at.call("index_01" + s) as Vector3) - (at.call("pinky_01" + s) as Vector3)).normalized()
		for f: String in ["index", "middle", "ring", "pinky", "thumb"]:
			for k: String in ["_01", "_02", "_03"]:
				var b := _skel.find_bone(f + k + s)
				var along := ((at.call("middle_01" + s) as Vector3) - (at.call("hand" + s) as Vector3)).normalized()
				var ax := across * (-1.0 if s == "_l" else 1.0) # zur Handflaeche hin
				var palm := ax.cross(along).normalized() # aus der Handflaeche heraus
				if f == "index" and k == "_01": # Griff: Mitte der geschlossenen Faust und Richtung eines Stiels darin
					var hb := _skel.find_bone("hand" + s)
					var hi := _skel.get_bone_global_rest(hb).basis.inverse()
					_fist.append([hb, hi * (along * 0.088 + palm * 0.030), (hi * across).normalized()])
				if f == "thumb": # der Daumen legt sich den Fingern entgegen
					ax = across.cross(palm).normalized()
				_fingers.append([b, _skel.get_bone_rest(b).basis.get_rotation_quaternion(), (_skel.get_bone_global_rest(b).basis.inverse() * ax).normalized(), 0 if s == "_r" else 1, f == "thumb",
					{"index": 0.72, "middle": 0.88, "ring": 1.0, "pinky": 1.1, "thumb": 0.62}[f] * {"_01": 0.85, "_02": 1.15, "_03": 0.8}[k],
					(_skel.get_bone_global_rest(b).basis.inverse() * palm).normalized(),
					{"index": -0.10, "middle": 0.0, "ring": 0.09, "pinky": 0.20, "thumb": -0.42}[f] if k == "_01" else 0.0])
	if _modell == MODEL:
		for n: String in ["fell", "kleid_oben", "kleid_unten"]: # das Haar kommt aus Schalen, nicht mehr aus Karten
			_skel.find_child(n, true, false).free()
		_anhaengen("res://assets/figur/pelz/sommer.gltf")[0].name = "sommer"
	_mat = StandardMaterial3D.new()
	_mat.vertex_color_use_as_albedo = true
	_mat.vertex_color_is_srgb = true
	_mat.roughness = 0.78
	_axe(Vector3(0.030, -_fore + 0.045, 0.015))

## Haltung der Gelenke auf die Knochen uebertragen
func _drive(dt: float) -> void:
	for i in _wrist.size(): # freie Haende zeigen beim Gehen mit der Flaeche zum Koerper
		var free := pose == "" and not aim and not guard and throw_t <= 0 and (i == 1 or tool_kind == "" or tool_kind == "bogen") and not (i == 1 and tool_kind == "bogen")
		_palm[i] = lerpf(_palm[i], 1.0 if free else 0.0, 1.0 - exp(-dt * 8.0))
		var q: Array = _wrist[i]
		_map[q[0]][3] = Basis(Vector3.UP, float(q[3]) * -0.55 * float(_palm[i])) * (q[1] as Basis)
		(q[2] as Node3D).rotation.y = float(q[3]) * (1.05 - 0.65 * float(_palm[i]))
	var done: Array[Transform3D] = []
	for m: Array in _map:
		var x: Transform3D = (m[0] as Node3D).transform
		if m[1] >= 0:
			x = done[m[1]] * x
		done.append(x)
		_skel.set_bone_global_pose(m[2], Transform3D(x.basis * (m[3] as Basis), x.origin))
	var top: Transform3D = done[_chain.size()] # Brust: Zeile 0 ist das Becken, dann die Wirbel
	for i in 2:
		var c: Array = _clav[i]
		_skel.set_bone_global_pose(c[0], Transform3D(top.basis.orthonormalized() * Basis(_shrug[i] as Quaternion) * (c[3] as Basis), top * (c[1] as Vector3)))
		var arm: int = int(_wrist[i][0]) - 1 # Oberarm, Unterarm und Hand haengen am Schluesselbein: neu setzen
		for k in 3:
			_skel.set_bone_global_pose(_map[arm + k][2], Transform3D(done[arm + k].basis * (_map[arm + k][3] as Basis), done[arm + k].origin))
	for i in 2: # die Faust dreht sich zum Stiel, das Werkzeug liegt mitten in ihr
		var it: Node3D = null
		for h in _held:
			if h.visible and _sides[h] == i:
				it = h
		if i == 0 and pick and pick_u > 0.30:
			it = pick
			var turn_ := smoothstep(0.36, 0.62, pick_u)
			var upright := Basis(Vector3.UP, rotation.y + sin((pick_u - 0.62) * 9.0) * 0.9 * turn_)
			it.global_basis = Basis(it.global_basis.get_rotation_quaternion().slerp(upright.get_rotation_quaternion(), turn_ * (1.0 - exp(-dt * 12.0))))
		var fist: Array = _fist[i]
		var inv := _skel.global_basis.inverse()
		var pose_ := _skel.get_bone_global_pose(fist[0])
		var q := Quaternion.IDENTITY
		if it:
			var u: Vector3 = (inv * (it.global_basis.z if tool_kind == "speer" and it != pick else it.global_basis.y)).normalized()
			var a: Vector3 = (pose_.basis * (fist[2] as Vector3)).normalized()
			if a.dot(u) < 0.0:
				u = -u
			q = Quaternion(a, u)
			q = Quaternion.IDENTITY.slerp(q, minf(1.0, 1.15 / maxf(q.get_angle(), 0.01)))
		_turn[i] = (_turn[i] as Quaternion).slerp(q, 1.0 - exp(-dt * 25.0))
		pose_.basis = Basis(_turn[i] as Quaternion) * pose_.basis
		_skel.set_bone_global_pose(fist[0], pose_)
		if it:
			it.global_position = _skel.global_transform * (pose_ * (fist[1] as Vector3))
			if it is Bogen:
				_bow_off = it.global_position - (_hand_at[1] as Vector3)
	var hold := hand_axe.visible or tool_kind != ""
	for i in 2:
		var want := 0.16
		if (i == 0 and hold and tool_kind != "bogen") or (tool_kind == "bogen" and (i == 1 or aim)) or pose == "reiben" or pose == "schlagen" or i == 0 and pick and pick_u > 0.27:
			want = 1.0
		elif speed > 3.5:
			want = 0.5
		elif pose == "sitzen":
			want = 0.42
		_grip[i] = lerpf(_grip[i], want, 1.0 - exp(-dt * 10.0))
	for i in _toes.size():
		_bent[i] = lerpf(_bent[i], minf(float(_roll[i]), 0.85), 1.0 - exp(-dt * 40.0))
		_skel.set_bone_pose_rotation(_toes[i][0], (_toes[i][1] as Quaternion) * Quaternion(_toes[i][2] as Vector3, -float(_bent[i])))
	for f: Array in _fingers:
		_skel.set_bone_pose_rotation(f[0], (f[1] as Quaternion) * Quaternion(f[6] as Vector3, float(f[7])) * Quaternion(f[2] as Vector3, float(_grip[f[3]]) * float(f[5])))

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

func hold(t: Node3D, side := 0) -> void:
	_el[side].add_child(t)
	t.position = (hand_axe.position + Vector3(0, 0.035, 0)) * Vector3(1 if side == 0 else -1, 1, 1)
	_sides[t] = side
	_held.append(t)

## Gefundene Stuecke sieht man an ihm: Klinge in der Hand, Mantel auf den Schultern, Kette am Hals
func wear(what: Array, w: World) -> void:
	for k: String in ["klinge", "mantel", "kette", "kleid"]:
		if (k in what) == _worn.has(k):
			continue
		if _worn.has(k):
			var old: Variant = _worn[k]
			_worn.erase(k)
			if old is Mesh:
				hand_axe.mesh = old
				hand_axe.scale = Vector3(0.026, 0.055, 0.042)
			elif old is Array:
				for x: Node in old:
					x.queue_free()
				_nackt(true)
			else:
				old.queue_free()
			for c in hand_axe.get_children():
				if k == "klinge":
					c.queue_free()
			continue
		if k == "klinge":
			_worn[k] = hand_axe.mesh
			hand_axe.mesh = null
			hand_axe.scale = Vector3.ONE
			var b: Node3D = load("res://scripts/funde.gd").make(k, w)
			b.rotation = Vector3(PI * 0.5, 0, 0)
			hand_axe.add_child(b)
			continue
		if k == "kleid":
			_worn[k] = _pelz(w)
			continue
		var n := Node3D.new()
		_chain[-1].add_child(n)
		var neck: Vector3 = _neck.position if _neck else Vector3(0, 0.3, 0)
		var st := MeshTools.begin()
		if k == "kette":
			for i in 34:
				var a := TAU * i / 34.0
				var p := neck + Vector3(sin(a) * 0.088, -0.035 - 0.050 * maxf(cos(a), -0.2), 0.012 + cos(a) * 0.092)
				MeshTools.ball(st, p, Vector3.ONE * 0.0068, Color(0.86, 0.80, 0.66) if i % 3 else Color(0.55, 0.20, 0.12), 7, 5)
				if cos(a) > 0.75 and i % 2 == 0:
					MeshTools.tube(st, p, p + Vector3(0, -0.038, 0.010), 0.0062, 0.001, Color(0.93, 0.89, 0.78), 6)
		else:
			var rng := RandomNumberGenerator.new()
			rng.seed = 12
			for i in 420: # Halme ueber Schultern und Ruecken
				var a := rng.randf_range(0.62, TAU - 0.62)
				var out := Vector3(sin(a), 0, cos(a))
				var r := rng.randf_range(0.6, 1.0)
				var p := neck + Vector3(out.x * 0.175 * r, -0.045 - 0.055 * r + rng.randf() * 0.02, out.z * 0.125 * r - 0.01)
				var e := p + Vector3(out.x * 0.06, -rng.randf_range(0.14, 0.34), out.z * 0.055)
				MeshTools.tube(st, p, e, 0.0055, 0.0018, Color(0.68, 0.60, 0.31).lerp(Color(0.36, 0.42, 0.17), rng.randf()) * rng.randf_range(0.75, 1.05), 3)
		var m := MeshInstance3D.new()
		m.mesh = MeshTools.done(st, w.vcol)
		n.add_child(m)
		_worn[k] = n

## Fellkleidung: Jacke, Hose und Stiefel haengen am selben Skelett wie der Koerper und biegen sich mit
func _pelz(w: World) -> Array:
	var out := []
	if _modell == MODEL and _skel:
		out = _anhaengen("res://assets/figur/pelz/pelz.gltf")
		for mi: MeshInstance3D in out:
			if mi.name.contains("haut"):
				mi.set_surface_override_material(0, _teil("body").mesh.surface_get_material(0))
		_nackt(false)
	for mi: MeshInstance3D in _skel.find_children("pelz*", "MeshInstance3D", true, false):
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if not (mi.name.contains("haut") or mi.name.contains("guertel")):
			out.append(_haarlagen(mi))
	return out

## Kleidungsstueck aus einer eigenen Datei an das Skelett haengen
func _anhaengen(datei: String) -> Array:
	var out := []
	var von: Node3D = (load(datei) as PackedScene).instantiate()
	for mi: MeshInstance3D in von.find_children("*", "MeshInstance3D"):
		mi.get_parent().remove_child(mi)
		mi.owner = null
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		_skel.add_child(mi)
		mi.skeleton = mi.get_path_to(_skel)
		out.append(mi)
	von.free()
	return out

## Die Haare ueber der Lederhaut, ohne eigenen Schatten
func _haarlagen(mi: MeshInstance3D) -> MeshInstance3D:
	mi.set_surface_override_material(0, fell_lage(0.0, pelz_ton))
	var hoch := mi.duplicate() as MeshInstance3D
	hoch.name = "haarlagen"
	hoch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hoch.set_surface_override_material(0, lagen(pelz_ton))
	mi.add_sibling(hoch)
	hoch.skeleton = hoch.get_path_to(_skel)
	return hoch

## Sommerkleid in seiner Farbe; erst hier, weil der Ton nach dem Bauen feststeht
func _sommer() -> void:
	var mi := _skel.get_node_or_null("sommer") as MeshInstance3D if _skel else null
	if mi and not _haar:
		_haar = _haarlagen(mi)
		_haar.visible = mi.visible

func _teil(name_: String) -> MeshInstance3D:
	for mi: MeshInstance3D in _skel.find_children("*" + name_ + "*", "MeshInstance3D", true, false):
		return mi
	return null

## Sommerkleid und bedeckte Haut zeigen oder verstecken
func _nackt(an: bool) -> void:
	if _haar:
		_haar.visible = an
	for n: String in ["sommer", "guertel", "mensch_body"]:
		var mi := _skel.find_child(n, true, false) as MeshInstance3D
		if mi:
			mi.visible = an

static func fell_lage(h: float, farbe: Color, grob := 1.0, lang := 1.0, tracht := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/pelz.gdshader")
	if h == 0.0: # die Lederhaut sieht man am Saum auch von innen
		if not _innen:
			_innen = Shader.new()
			_innen.code = m.shader.code.replace("cull_back", "cull_disabled")
		m.shader = _innen
	m.set_shader_parameter("hoch", h)
	m.set_shader_parameter("ton", Vector3(farbe.r, farbe.g, farbe.b))
	m.set_shader_parameter("grob", grob)
	m.set_shader_parameter("lang", lang)
	m.set_shader_parameter("tracht", tracht)
	return m

static func lagen(farbe: Color, grob := 1.0, lang := 1.0, tracht := 1.0) -> ShaderMaterial:
	var k := "%s %d %s %s" % [farbe.to_html(), pelz_lagen, grob, lang]
	if not _pelz_mat.has(k):
		var vor: ShaderMaterial = null
		for i in range(pelz_lagen, 0, -1):
			var m := fell_lage(float(i) / pelz_lagen, farbe, grob, lang, tracht)
			m.next_pass = vor
			vor = m
		_pelz_mat[k] = vor
	return _pelz_mat[k]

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

## Stich mit dem Speer: zurueckziehen, vorstossen, zurueck
func _stab_pose() -> Array:
	var u := smoothstep(0.0, 0.34, swing_u) - smoothstep(0.38, 0.54, swing_u)
	var f := smoothstep(0.38, 0.54, swing_u) - smoothstep(0.68, 1.0, swing_u)
	return [0.12 + f * 0.30 - u * 0.05, 0.0, 0.20 + f * 0.25, -0.38 - f * 0.40, 0.32, 0.42 + f * 0.45, -0.35 + u * 0.55 - f * 1.05, -0.55 - f * 0.2, -1.15 - u * 0.55 + f * 0.95, -0.9, 0.10, -u * 0.55 + f * 0.45, 0.0]

## Wurf in Phasen: Gewicht hinten, Huefte und Schulter schnellen vor, Arm peitscht, Ausschwung
func _throw_pose(g: PackedFloat32Array, still: float) -> float:
	var u := 1.0 - throw_t / 0.5 if throw_t > 0 else 0.0
	var go := smoothstep(0.0, 0.34, u)
	var back := smoothstep(0.72, 1.0, u)
	var c := lerpf(0.35, 1.0, charge) if throw_t <= 0 else 1.0
	g[0] = lerpf(-0.04 - 0.16 * c, 0.46, go) - back * 0.30
	g[1] = lerpf(0.05, -0.15, go)
	var legs := [0.22 + 0.16 * c, -0.30 - 0.10 * c, 0.24 + 0.26 * c, 0.20] # hinten eingeknickt, vorn gestreckt
	var step := [0.42, -0.52, 0.42, 0.50]
	for i in 4:
		g[2 + i] = lerpf(g[2 + i], lerpf(legs[i], step[i], go) * (1.0 - back * 0.4), still)
	g[7] = lerpf(-1.35, 0.35, go) # freier Arm zeigt zum Ziel und zieht dann zurueck
	g[9] = lerpf(-0.18, -1.1, go)
	var a := lerpf(-0.24, -0.36, c)
	var path := [Vector3(-0.30, 1.60 + 0.06 * c, a), Vector3(-0.27, 1.80, 0.02), Vector3(-0.16, 1.72, 0.44), Vector3(0.06, 1.12, 0.52), Vector3(0.10, 0.92, 0.36)]
	var t := u * 4.0 / 0.85
	var i := clampi(int(t), 0, 3)
	_hand_at[0] = global_transform * (path[i] as Vector3).lerp(path[i + 1], clampf(t - i, 0.0, 1.0))
	_pole[0] = global_basis * Vector3(-0.75, -0.35, -0.55)
	return lerpf(-0.45 - 0.45 * c, 0.65, go) - back * 0.4

## Bogen: seitlich stehen, linker Arm gestreckt zum Ziel, rechte Hand zieht zur Wange
func _bow_pose(g: PackedFloat32Array, still: float) -> float:
	g[0] = 0.02 - 0.05 * charge
	g[1] = 0.0
	var legs := [0.20, -0.24, 0.12, 0.12]
	for i in 4:
		g[2 + i] = lerpf(g[2 + i], legs[i], still)
	return lerpf(-0.42, -1.12, smoothstep(0.0, 0.8, charge)) # erst beim Spannen dreht sich die Brust zur Seite

func _reach(i: int, w: float, chest: Transform3D) -> void:
	var inv := global_transform * chest
	if not _clav.is_empty(): # das Schluesselbein geht mit, sonst steckt der Oberarm in der Brust
		var c: Array = _clav[i]
		var bone_: Vector3 = (c[2] as Vector3) - (c[1] as Vector3)
		var goal: Vector3 = inv.affine_inverse() * (_hand_at[i] as Vector3) - (c[1] as Vector3)
		var q0 := Quaternion(bone_.normalized(), goal.normalized())
		_shrug[i] = Quaternion.IDENTITY.slerp(q0, minf(0.55, 0.48 / maxf(q0.get_angle(), 0.01)) * w)
		_sh[i].position = (c[1] as Vector3) + (_shrug[i] as Quaternion) * bone_
	var to: Vector3 = inv.affine_inverse() * (_hand_at[i] as Vector3) - _sh[i].position
	var pole: Vector3 = inv.basis.inverse() * (_pole[i] as Vector3)
	var d := to.normalized()
	pole = (pole - d * pole.dot(d)).normalized()
	var fore := _fore - 0.08
	var r := clampf(to.length(), absf(_upper - fore) + 0.03, _upper + fore - 0.004)
	var bend := acos(clampf((r * r - _upper * _upper - fore * fore) / (2.0 * _upper * fore), -1.0, 1.0))
	var y := -d
	var z := -pole
	var q := Quaternion(Basis(y.cross(z), y, z).orthonormalized()) * Quaternion(Vector3.RIGHT, atan2(fore * sin(bend), _upper + fore * cos(bend)))
	_sh[i].quaternion = _sh[i].quaternion.slerp(q, w)
	_el[i].rotation.x = lerpf(_el[i].rotation.x, -bend, w)

## Weiche Kurve durch Stuetzpunkte [Zeit, Wert]
func _curve(k: Array, w: float) -> float:
	for i in range(1, k.size()):
		if w <= k[i][0]:
			var a: Array = k[i - 1]
			var b: Array = k[i]
			var h: float = b[0] - a[0]
			var ma: float = (b[1] - k[i - 2][1]) / (b[0] - k[i - 2][0]) if i > 1 else (b[1] - a[1]) / h
			var mb: float = (k[i + 1][1] - a[1]) / (k[i + 1][0] - a[0]) if i + 1 < k.size() else (b[1] - a[1]) / h
			return hermite(a[1], b[1], ma * h, mb * h, (w - a[0]) / h)
	return k[-1][1]

func hermite(a: float, b: float, ta: float, tb: float, x: float) -> float:
	var x2 := x * x
	var x3 := x2 * x
	return a * (2 * x3 - 3 * x2 + 1) + b * (3 * x2 - 2 * x3) + ta * (x3 - 2 * x2 + x) + tb * (x3 - x2)

## Knoechel beim Abrollen: flach stehender Knoechel bei z, Fuss um a gekippt (plus = Ferse hoch, minus = Zehen hoch)
func _pivot(z: float, a: float) -> Vector2:
	var pz := _ball_z if a > 0.0 else -0.045
	return Vector2(z + pz + _foot_y * sin(a) - pz * cos(a), _foot_y * cos(a) + pz * sin(a))

## Weg eines Fusses im Gangzyklus. u = 0: Ferse setzt auf. Ergebnis: vor/zurueck, Hoehe des Knoechels, Kippung
func _foot(u: float, stride: float, duty: float, run: float, small: float) -> Vector3:
	var travel := stride * duty
	var front := travel * 0.5 - lerpf(0.055, 0.155, run)
	var strike := lerpf(-0.36, -0.10, run) * small
	var off := lerpf(1.02, 1.0, run) * small
	if u < duty: # am Boden: der Fuss steht fest, der Koerper zieht darueber
		var s := u / duty
		var a := strike * (1.0 - smoothstep(0.0, 0.17, s)) + off * pow(clampf((s - lerpf(0.50, 0.42, run)) / lerpf(0.50, 0.58, run), 0.0, 1.0), 1.7)
		var q := _pivot(front - travel * s, a)
		return Vector3(q.x, q.y, a)
	var w := (u - duty) / (1.0 - duty)
	var from := _pivot(front - travel, off)
	var to := _pivot(front, strike)
	var air := stride * (1.0 - duty)
	var z := hermite(from.x, to.x, -air * lerpf(0.10, 0.45, run), -air * lerpf(0.35, 0.55, run), w)
	var fy := _foot_y
	var walk_y := _curve([[0.0, from.y], [0.18, from.y + 0.040 * small], [0.50, fy + 0.066 * small], [0.80, fy + 0.055 * small], [1.0, to.y]], w)
	var run_y := _curve([[0.0, from.y], [0.30, fy + 0.40], [0.52, fy + 0.36], [0.78, fy + 0.15], [1.0, to.y]], w)
	var walk_a := _curve([[0.0, off], [0.15, off * 1.02], [0.48, 0.20 * small], [0.78, strike * 0.75], [1.0, strike]], w)
	var run_a := _curve([[0.0, off], [0.30, 1.72], [0.55, 0.95], [0.80, 0.10], [1.0, strike]], w)
	return Vector3(z, lerpf(walk_y, run_y, run), lerpf(walk_a, run_a, run))

func animate(dt: float) -> void:
	_t += dt
	_run = move_toward(_run, smoothstep(2.0, 3.4, speed), dt * 2.6) # vom Gehen ins Laufen in gut einem halben Schritt
	var run := smoothstep(0.0, 1.0, _run)
	var amt := smoothstep(0.05, 0.9, speed)
	if _was != Vector3.INF and dt > 0.0 and is_inside_tree(): # wohin es wirklich geht, auch rueckwaerts und seitwaerts
		var mv := global_basis.inverse() * (global_position - _was) / dt * Vector3(1, 0, 1)
		if mv.length() > 0.25 and mv.length() < 9.0:
			_dir = _dir.lerp(mv.normalized(), 1.0 - exp(-dt * 12.0))
	_was = global_position
	var ahead := clampf(_dir.z, 0.0, 1.0)
	# Schrittlaenge waechst beim Gehen mit der Wurzel des Tempos, beim Laufen bleibt der Takt fast gleich
	var stride := lerpf(1.19 * sqrt(clampf(speed, 0.12, 3.2)), maxf(speed, 1.6) * 0.66, run) * (THIGH + SHIN) / 0.843 * lerpf(0.72, 1.0, ahead) * (1.0 - _duck * 0.12)
	var duty := lerpf(lerpf(0.66, 0.61, smoothstep(0.6, 1.8, speed)), lerpf(0.39, 0.285, smoothstep(2.5, 5.4, speed)), run)
	var old := _ph
	_ph += dt * speed / stride * TAU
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
	var g := PackedFloat32Array([0.035 + run * 0.13 + tired * 0.16 + br * 0.008, -0.02 - run * 0.05 + tired * 0.16, 0, 0, 0, 0, 0, 0, 0, 0, 0.07])
	for i in 2:
		var sw := cos(_ph + i * PI) * amt # Arm geht zurueck, wenn das Bein derselben Seite vorn aufsetzt
		g[2 + i] = -0.03
		g[4 + i] = 0.06
		g[6 + i] = sw * lerpf(0.31, 0.56, run) + amt * lerpf(0.05, 0.30, run) + br * 0.012
		g[8 + i] = -(0.20 + amt * 0.08 + run * 1.28 + maxf(0.0, -sw) * lerpf(0.26, 0.30, run))
	_duck = lerpf(_duck, crouch, 1.0 - exp(-dt * 8.0))
	if _duck > 0.01: # geduckt schleichen
		g[0] += 0.42 * _duck
		g[1] -= 0.25 * _duck
		for i in 2:
			g[6 + i] -= 0.50 * _duck
			g[8 + i] -= 0.45 * _duck
			g[2 + i] -= 0.62 * _duck
			g[4 + i] += 1.05 * _duck
	throw_t = maxf(0.0, throw_t - dt)
	var side_on := 0.0
	if pose == "" or pose == "hauen" and tool_kind == "speer":
		if throw_t > 0 or aim and tool_kind == "speer":
			side_on = _throw_pose(g, 1.0 - amt)
		elif aim and tool_kind == "bogen":
			side_on = _bow_pose(g, 1.0 - amt)
		elif guard:
			g[6] = -1.15; g[8] = -1.75; g[7] = -1.05; g[9] = -1.7; g[0] += 0.15
		elif tool_kind == "fackel":
			g[6] = -0.75; g[8] = -1.25
		elif tool_kind == "speer":
			g[6] = g[6] * 0.4 - 0.15; g[8] = -0.75
	var k := 13.0
	if aim or throw_t > 0 or guard:
		k = 40.0 if throw_t > 0 else 14.0
	var turn := side_on
	var wide := 0.0
	if pose != "":
		k = 7.0
		var w := sin(_t * 13.0)
		match pose:
			"sammeln": g = PackedFloat32Array([0.75, -0.2, -1.55, -0.55, 2.0, 1.75, -0.95, -0.75, -0.35, -0.55, 0.05])
			"heben": # auf ein Knie, greifen, aufstehen, anschauen
				k = 14.0
				var low_ := smoothstep(0.0, 0.24, pick_u) * (1.0 - smoothstep(0.38, 0.62, pick_u))
				var kneel := [0.62, 0.05, 0.12, -1.42, 1.62, 1.50, -0.5, -0.75, -0.5, -0.9, 0.12]
				for i in 11:
					g[i] = lerpf(g[i], kneel[i], low_)
				g[1] += 0.10 * (1.0 - low_)
			"trinken": g = PackedFloat32Array([0.95, 0.15, -1.75, -0.45, 2.2, 1.95, -0.85, -0.85, -0.9 + sin(_t * 4) * 0.5, -0.9 + sin(_t * 4) * 0.5, 0.35])
			"reiben": g = PackedFloat32Array([0.62, 0.25, -1.9, -1.9, 2.65, 2.65, -0.62 + w * 0.16, -0.62 - w * 0.16, -0.55, -0.55, 0.42])
			"schlagen": g = PackedFloat32Array([0.45, 0.35, -1.9, -1.9, 2.65, 2.65, -0.55, -0.75 - maxf(0, sin(_t * 8)) * 0.6, -1.0, -1.0, 0.36])
			"hauen":
				k = 34.0
				_sp = tool_kind == "speer"
				var b := _stab_pose() if _sp else _blow_pose()
				turn = b[11]
				wide = b[12]
				g = PackedFloat32Array(b.slice(0, 11))
			"sitzen": g = PackedFloat32Array([0.36 + br * 0.015, 0.02, -2.22, -2.10, 1.66, 1.50, -0.62, -0.55, -1.15, -1.25, 0.10]) # am Boden, Arme auf den Knien
			"liegen": g = PackedFloat32Array([0.25 + br * 0.02, 0.15, -0.95, -0.65, 1.4, 1.1, -0.75, -0.45, -1.3, -1.0, 0.12])
	# Beim Gehen folgen die Arme fast sofort, sonst hinken sie dem Takt nach
	_legs = move_toward(_legs, 60.0, dt * 150.0) if pose == "" and amt > 0.05 and not aim and not guard and throw_t <= 0 else k
	for i in g.size():
		_a[i] = lerpf(_a[i], g[i], 1.0 - exp(-dt * (_legs if i >= 6 and i < 10 else k)))
	_twist = lerpf(_twist, turn, 1.0 - exp(-dt * (k if pose == "hauen" or throw_t > 0 else 8.0)))
	_out = lerpf(_out, wide, 1.0 - exp(-dt * 16.0))
	var shake := sin(_t * 41.0) * 0.014 * cold
	_lie = lerpf(_lie, 1.0 if pose == "liegen" else 0.0, 1.0 - exp(-dt * 4.0))
	# Huefthoehe folgt dem Standbein, so stehen die Fuesse immer auf dem Boden
	var hy := 0.0
	for i in 2:
		hy = maxf(hy, cos(_a[2 + i]) * THIGH + cos(_a[2 + i] + _a[4 + i]) * SHIN)
	hy = maxf(hy + _ankle, 0.13)
	# Gang: die Huefte ist beim Aufsetzen (Gehen) oder mitten im Stand (Laufen) am tiefsten
	_gait = lerpf(_gait, smoothstep(0.08, 0.65, speed) if pose == "" else 0.0, 1.0 - exp(-dt * 14.0))
	var small := clampf(stride / 1.45, 0.25, 1.0) * ahead # kleine Schritte rollen weniger ab
	var full := THIGH + SHIN + _ankle
	var beat := cos(2.0 * _ph - TAU * 2.0 * lerpf(0.04, duty * 0.5, run))
	var tall := full - lerpf(0.008 + 0.029 * small, 0.066, run) - beat * lerpf(0.028 * small, 0.032, run) - _duck * 0.17
	hy = lerpf(hy, tall, _gait)
	var way: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	for i in 2:
		way[i] = _foot(fposmod(_ph / TAU + i * 0.5, 1.0), stride, duty, run, small)
	# Am Hang: jeder Fuss sucht seinen Boden, die Huefte sinkt zum tieferen
	var feet := ground_cb.is_valid() and _lie < 0.05 and speed < 7.0
	var low := 0.0
	for i in 2:
		var want := 0.0
		if feet:
			var fz := -sin(_a[2 + i]) * THIGH - sin(_a[2 + i] + _a[4 + i]) * SHIN
			fz = lerpf(fz, way[i].x, _gait)
			var fp := global_transform * Vector3((-1.0 if i == 0 else 1.0) * (_hip_x + _stance * (THIGH + SHIN)), 0, fz)
			want = clampf(float(ground_cb.call(fp.x, fp.z)) - global_position.y, -0.24, 0.24)
		_lift[i] = lerpf(_lift[i], want, 1.0 - exp(-dt * (14.0 + amt * 40.0)))
		low = minf(low, _lift[i])
	_drop = lerpf(_drop, low, 1.0 - exp(-dt * 12.0))
	hy += _drop
	var stag := sin(minf(_stag, 1.0) * PI) * 0.9
	_hips.position = Vector3(0, lerpf(hy, 0.15, _lie), 0) + Vector3(_stag_dir.x, 0, _stag_dir.z) * stag * 0.14 + Vector3(-sin(_ph) * lerpf(0.020, 0.010, run) * _gait, 0, 0)
	_hips.rotation = Vector3(0, cos(_ph) * lerpf(0.085, 0.13, run) * _gait + _twist * 0.4, _bank * 0.5 + _lie * PI / 2 - sin(_ph) * 0.05 * _gait)
	var bend_ := Vector3(_a[0] + shake + _push + _stag_dir.z * stag * 0.5, -cos(_ph) * lerpf(0.17, 0.30, run) * _gait + _twist * 0.6, _bank + sin(_ph) * 0.055 * _gait - _stag_dir.x * stag * 0.45)
	for n in _chain: # der Ruecken biegt sich ueber mehrere Wirbel
		n.rotation = bend_ / _chain.size()
	_chain[-1].scale = Vector3(1.0 + br * 0.0035, 1.0, 1.0 + br * 0.007) # Brustkorb
	var see := Vector2.ZERO
	if pose == "hauen" or aim or throw_t > 0:
		see.x = -_twist # der Blick bleibt beim Ziel
		if aim:
			see.y = clampf(-asin(clampf(aim_dir.y, -1, 1)), -0.5, 0.5)
	elif (gaze != Vector3.INF or pick) and pose != "liegen":
		var gd := global_transform.affine_inverse() * (pick.global_position if pick else gaze) - Vector3(0, 1.45, 0)
		var gy := atan2(gd.x, gd.z)
		if absf(gy) < 2.0: # nicht nach hinten verrenken
			see = Vector2(clampf(gy, -1.05, 1.05), clampf(-atan2(gd.y, Vector2(gd.x, gd.z).length()), -0.5, 0.5))
	elif amt < 0.1 and pose == "": # sieht sich um: hinschauen, verweilen, weiter
		var spot := floorf(_t / 2.7)
		see = Vector2(sin(spot * 12.9) * 0.65, sin(spot * 7.3) * 0.12)
	_look = _look.lerp(see, 1.0 - exp(-dt * (20.0 if pose == "hauen" else 4.0)))
	var nod := Vector3(_a[1] - _a[0] * 0.55 + _look.y - stag * 0.25, cos(_ph) * lerpf(0.085, 0.17, run) * _gait + _look.x, -_bank * 0.7)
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
		_roll[i] = 0.0
		if _gait > 0.001: # Bein so stellen, dass der Fuss genau auf seinem Weg ist
			var f := way[i]
			var at := Vector3(s * lerpf(0.058, 0.030, run) + _dir.x * f.x, f.y + _lift[i], _dir.z * f.x)
			var pt := _hips.transform.affine_inverse() * at - _th[i].position
			var most := THIGH + SHIN
			var l := pt.length()
			if l > most * 0.985: # weich strecken, nie durchschnappen
				l = most * (0.985 + 0.0145 * (1.0 - exp(-(l / most - 0.985) / 0.0145)))
				pt = pt.normalized() * l
			var kb := acos(clampf((l * l - THIGH * THIGH - SHIN * SHIN) / (2.0 * THIGH * SHIN), -1.0, 1.0))
			var ly := THIGH + SHIN * cos(kb)
			var rz := asin(clampf(pt.x / ly, -0.6, 0.6))
			var rx := atan2(pt.z, pt.y) - atan2(-SHIN * sin(kb), -ly * cos(rz))
			_th[i].quaternion = _th[i].quaternion.slerp(Quaternion.from_euler(Vector3(wrapf(rx, -PI, PI), 0, rz)), _gait)
			_kn[i].rotation.x = lerpf(_kn[i].rotation.x, kb, _gait)
			var leg := _hips.basis * _th[i].basis * _kn[i].basis
			_ft[i].quaternion = _ft[i].quaternion.slerp((leg.inverse() * Basis.from_euler(Vector3(f.z, s * 0.09, 0))).get_rotation_quaternion(), _gait)
			var u := fposmod(_ph / TAU + i * 0.5, 1.0) # die Zehen bleiben liegen, bis der Fuss frei ist
			_roll[i] = maxf(f.z, 0.0) * _gait * (1.0 - smoothstep(0.15, 0.50, (u - duty) / (1.0 - duty)))
		_sh[i].rotation = Vector3(_a[6 + i] + shake, -s * 0.30 * run * amt, s * _a[10] - s * maxf(0, _a[10] - 0.1) * 2.0 + (s * _out if i == 0 else 0.0))
		_el[i].rotation = Vector3(_a[8 + i], 0, 0)
	if pose == "hauen" and not _sp and swing_at != Vector3.ZERO: # im Treffer zeigt der Arm genau zum Ziel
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
	var chest_ := _hips.transform
	for n in _chain:
		chest_ *= n.transform
	var bowing := aim and tool_kind == "bogen" and throw_t <= 0
	var throwing := throw_t > 0 or aim and tool_kind == "speer"
	var lifting := pick != null and pose == "heben" and pick_u > 0.10 and pick_u < 0.92
	var painting := pose == "malen"
	for i in 2:
		_hands[i] = move_toward(_hands[i], 1.0 if bowing or (throwing or lifting) and i == 0 or painting and i == 1 else 0.0, dt * (12.0 if throw_t > 0 else (2.2 if pose == "heben" else 5.0)))
	if lifting:
		var up_ := smoothstep(0.36, 0.66, pick_u)
		_hand_at[0] = pick_from.lerp(global_transform * Vector3(-0.07, 1.36, 0.40), up_) + global_basis.z * sin(up_ * PI) * 0.06
		_pole[0] = global_basis * Vector3(-0.65, -0.65, -0.35)
	if painting: # die linke Hand malt, die rechte haelt das Licht
		_hand_at[1] = paint + global_basis.x * (sin(_t * 3.1) * 0.13 + sin(_t * 1.3) * 0.07) + Vector3(0, sin(_t * 4.3) * 0.09, 0) - global_basis.z * 0.10
		_pole[1] = global_basis * Vector3(0.6, -0.7, -0.2)
	if bowing:
		var sh: Vector3 = global_transform * chest_ * ((_clav[1][2] as Vector3) if not _clav.is_empty() else _sh[1].position)
		_hand_at[1] = sh + aim_dir * (_upper + _fore - 0.10) * lerpf(0.80, 1.0, smoothstep(0.0, 0.5, charge)) + Vector3(0, 0.09, 0) - global_basis.x * 0.13 * charge # die Sehne kommt an die rechte Kinnseite
		_pole[1] = global_basis * Vector3(0.5, -0.6, -0.2)
	for i in _clav.size():
		if _hands[i] <= 0.0:
			_shrug[i] = Quaternion.IDENTITY
			_sh[i].position = _clav[i][2]
	if _hands[1] > 0.0:
		_reach(1, smoothstep(0.0, 1.0, _hands[1]), chest_)
	if bowing: # die rechte Hand folgt der Sehne
		for t in _held:
			if t is Bogen:
				_hand_at[0] = (_hand_at[1] as Vector3) + _bow_off.limit_length(0.15) + aim_dir * (t as Bogen).nock().z
		_pole[0] = global_basis * Vector3(-0.75, lerpf(-0.45, -0.05, charge), -0.65)
	if _hands[0] > 0.0:
		_reach(0, smoothstep(0.0, 1.0, _hands[0]), chest_)
	if tool_kind != "":
		var th := {"axt": 0.95, "fackel": 0.0, "speer": 0.35}.get(tool_kind, 0.0) as float
		if pose == "hauen" and tool_kind == "axt":
			th = 0.62
		for t in _held:
			if not t.visible:
				continue
			t.rotation = Vector3(th, 0, 0)
			var d := Vector3.ZERO
			if tool_kind == "speer" and (aim or throw_t > 0):
				d = aim_dir
			elif tool_kind == "bogen":
				d = aim_dir if bowing else global_basis * Vector3(0.12, -0.75, 0.65)
			elif tool_kind == "speer" and pose == "hauen":
				d = swing_at - t.global_position if swing_at != Vector3.ZERO else global_basis.z
			elif tool_kind == "speer" and pose == "":
				d = global_basis * Vector3(-0.10, 0.45, 0.9)
			if d.length() > 0.01:
				t.global_basis = Basis.looking_at(-d.normalized(), (Vector3.UP + global_basis.x * (-0.18 if t is Bogen else 0.0)) if absf(d.normalized().y) < 0.95 else Vector3.RIGHT)
	if _skel:
		_drive(dt)
