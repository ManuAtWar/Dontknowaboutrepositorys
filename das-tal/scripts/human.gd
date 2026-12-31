class_name Human
extends Node3D
## Der Mensch: aus weichen Formen gebaut, komplett per Code bewegt. Blickt nach +Z.

const THIGH := 0.39
const SHIN := 0.37
var speed := 0.0         ## aktuelle Geschwindigkeit in m/s
var pose := ""           ## "", sammeln, trinken, reiben, schlagen, sitzen, liegen
var tired := 0.0         ## 0..1, laesst Schultern und Kopf sinken
var cold := 0.0          ## 0..1, zittern
var hand_axe: MeshInstance3D
var step_cb := Callable()
var _ph := 0.0
var _t := 0.0
var _lie := 0.0
var _swing := 0.0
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
	hand_axe = MeshInstance3D.new()
	hand_axe.mesh = MeshTools.rock(5, Color(0.36, 0.35, 0.34), _mat, 1.5)
	hand_axe.scale = Vector3(0.026, 0.055, 0.042)
	hand_axe.position = Vector3(0.02, -0.33, 0.01)
	hand_axe.visible = false
	_el[0].add_child(hand_axe)

func _process(dt: float) -> void:
	animate(dt)

func animate(dt: float) -> void:
	_t += dt
	var run := smoothstep(2.6, 5.0, speed)
	var amt := smoothstep(0.05, 1.4, speed)
	var old := _ph
	_ph += dt * speed * lerpf(4.3, 2.55, run)
	if amt > 0.3 and int(old / PI) != int(_ph / PI) and step_cb.is_valid():
		step_cb.call()
	var br := sin(_t * lerpf(1.5, 3.2, tired))
	var g := PackedFloat32Array([0.05 + run * 0.24 + tired * 0.16 + br * 0.008, -0.03 - run * 0.16 + tired * 0.16, 0, 0, 0, 0, 0, 0, 0, 0, 0.07])
	for i in 2:
		var p := _ph + i * PI
		var sw := sin(p)
		g[2 + i] = -(sw * lerpf(0.46, 0.80, run) + 0.10 + run * 0.20) * amt - 0.03
		g[4 + i] = (0.14 + maxf(0.0, cos(p + 0.25)) * lerpf(0.80, 1.65, run)) * amt + 0.06
		g[6 + i] = sw * lerpf(0.36, 0.75, run) * amt - run * 0.1 + br * 0.012
		g[8 + i] = -(0.30 + run * 1.15 + maxf(0, -sw) * 0.22 * amt)
	var k := 13.0
	if pose != "hauen":
		_swing = 0.0
	if pose != "":
		k = 7.0
		var w := sin(_t * 13.0)
		match pose:
			"sammeln": g = PackedFloat32Array([0.75, -0.2, -1.55, -0.55, 2.0, 1.75, -0.95, -0.75, -0.35, -0.55, 0.05])
			"trinken": g = PackedFloat32Array([0.95, 0.15, -1.75, -0.45, 2.2, 1.95, -0.85, -0.85, -0.9 + sin(_t * 4) * 0.5, -0.9 + sin(_t * 4) * 0.5, 0.35])
			"reiben": g = PackedFloat32Array([0.62, 0.25, -1.9, -1.9, 2.65, 2.65, -0.62 + w * 0.16, -0.62 - w * 0.16, -0.55, -0.55, 0.42])
			"schlagen": g = PackedFloat32Array([0.45, 0.35, -1.9, -1.9, 2.65, 2.65, -0.55, -0.75 - maxf(0, sin(_t * 8)) * 0.6, -1.0, -1.0, 0.36])
			"hauen":
				k = 22.0
				_swing += dt
				var up := _swing < 0.24
				g = PackedFloat32Array([-0.12 if up else 0.42, 0.05, -0.35, 0.25, 0.35, 0.25, -2.5 if up else -0.7, -0.9 if up else -0.5, -1.0 if up else -0.25, -0.8, 0.12])
			"sitzen": g = PackedFloat32Array([0.32 + br * 0.015, 0.08, -1.75, -1.75, 2.15, 2.15, -0.62, -0.62, -0.65, -0.65, 0.22])
			"liegen": g = PackedFloat32Array([0.25 + br * 0.02, 0.15, -0.95, -0.65, 1.4, 1.1, -0.75, -0.45, -1.3, -1.0, 0.12])
	for i in g.size():
		_a[i] = lerpf(_a[i], g[i], 1.0 - exp(-dt * k))
	var shake := sin(_t * 41.0) * 0.014 * cold
	_lie = lerpf(_lie, 1.0 if pose == "liegen" else 0.0, 1.0 - exp(-dt * 4.0))
	# Huefthoehe folgt dem Standbein, so stehen die Fuesse immer auf dem Boden
	var hy := 0.0
	for i in 2:
		hy = maxf(hy, cos(_a[2 + i]) * THIGH + cos(_a[2 + i] + _a[4 + i]) * SHIN)
	hy = maxf(hy + 0.09, 0.13) + absf(sin(_ph)) * run * amt * 0.045
	_hips.position = Vector3(0, lerpf(hy, 0.15, _lie), 0)
	_hips.rotation = Vector3(0, sin(_ph) * 0.09 * amt, _lie * PI / 2 + cos(_ph) * 0.035 * amt)
	_spine.rotation = Vector3(_a[0] + shake, -sin(_ph) * 0.17 * amt, 0)
	_head.rotation = Vector3(_a[1] - _a[0] * 0.55, sin(_ph) * 0.07 * amt + (sin(_t * 0.37) * 0.25 if amt < 0.1 and pose == "" else 0.0), 0)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		_th[i].rotation = Vector3(_a[2 + i], 0, s * 0.03)
		_kn[i].rotation = Vector3(_a[4 + i], 0, 0)
		_ft[i].rotation = Vector3((-(_a[2 + i] + _a[4 + i]) + maxf(0, _a[4 + i] - 0.6) * 0.35 * amt) * (1.0 - _lie * 0.8), 0, 0)
		_sh[i].rotation = Vector3(_a[6 + i] + shake, 0, s * _a[10] - s * maxf(0, _a[10] - 0.1) * 2.0)
		_el[i].rotation = Vector3(_a[8 + i], 0, 0)
