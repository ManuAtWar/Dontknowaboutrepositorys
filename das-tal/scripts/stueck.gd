extends Node3D
## Bauwerke aus einzelnen Stuecken: Flechtzaun, Tor und Bauernhaus. Jedes Stueck bricht fuer sich,
## seine Truemmer fallen mit echter Physik, und genau an dieser Stelle kann man es flicken.

const ARTEN := ["zaun", "tor", "bauernhaus"]
const FELD := 0.8              ## Breite eines Zaunfelds
const ZAUN := 1.2              ## halbe Laenge eines Zaunstuecks
const TOR := 1.2               ## so breit wie ein Zaunstueck, damit ein Ring immer aufgeht
const HX := 2.2                ## Haus: halbe Breite, halbe Tiefe
const HZ := 1.7
const WAND := 2.05
const FIRST := 3.55
const LEBEN := {"pfosten": 1.6, "geflecht": 0.8, "blatt": 1.0, "wand": 1.3, "dach": 0.7, "geruest": 99.0}
const KOSTEN := {"pfosten": ["ast", 1], "geflecht": ["ast", 1], "blatt": ["ast", 1], "wand": ["ast", 1], "dach": ["gras", 1]}
const NAME := {"pfosten": "Pfosten", "geflecht": "Zaun", "blatt": "Tor", "wand": "Wand", "dach": "Dach"}
const WEIDE := Color(0.40, 0.295, 0.19)
const MOST := 70

var v: Survival
var w: World
var _schutt: Array[Dictionary] = []     ## node, t
static var _netze := {}
static var _welt: World

func setup(s: Survival) -> void:
	v = s
	w = s.g.world

# ---------------------------------------------------------------- Formen
static func netz(k: String, w_: World) -> Mesh:
	if _welt != w_: # neue Welt, neue Materialien
		_netze.clear()
		_welt = w_
	if _netze.has(k):
		return _netze[k]
	var st := MeshTools.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(k)
	var mat: Material = w_.rinde
	match k.left(5):
		"pfost":
			MeshTools.branch(st, [Vector3(0, -0.45, 0), Vector3(0.008, 0.5, -0.006), Vector3(0, 1.28, 0)], [0.066, 0.060, 0.054], Bauten.HOLZ, 10, 3)
			MeshTools.ball(st, Vector3(0, 1.28, 0), Vector3(0.054, 0.022, 0.054), Bauten.HELL, 10, 4)
		"gefle", "blatt": # Ruten um duenne Staken gewunden
			var breit := FELD if k.begins_with("gefle") else TOR * 2.0 - 0.14
			var n := 4 if k.begins_with("gefle") else 7
			for i in n:
				var x := lerpf(-breit / 2 + 0.08, breit / 2 - 0.08, float(i) / (n - 1))
				MeshTools.branch(st, [Vector3(x, -0.25 if n == 4 else 0.06, 0), Vector3(x + rng.randfn() * 0.01, 0.5, 0), Vector3(x + rng.randfn() * 0.015, 1.14 + rng.randf() * 0.10, 0)], [0.020, 0.018, 0.012], Bauten.HOLZ * 0.9, 6, i)
			for z in 15:
				var y := 0.07 + z * 0.070
				var pts := []
				var rad := []
				for i in n * 2 + 1:
					var u := float(i) / (n * 2)
					pts.append(Vector3(lerpf(-breit / 2 - 0.03, breit / 2 + 0.03, u), y + rng.randfn() * 0.006, 0.027 * (1.0 if (i / 2 + z) % 2 else -1.0) * (1.0 if i % 2 else 0.25)))
					rad.append(rng.randf_range(0.013, 0.021))
				MeshTools.branch(st, pts, rad, WEIDE.lerp(Color(0.52, 0.44, 0.30), rng.randf() * 0.7) * rng.randf_range(0.75, 1.1), 5, z * 7)
			if n == 7: # Querhoelzer am Tor
				for q: Array in [[0.18, 0.95], [0.95, 0.95], [0.18, 0.18]]:
					MeshTools.branch(st, [Vector3(-breit / 2, q[0], 0.05), Vector3(0, (q[0] + q[1]) / 2, 0.055), Vector3(breit / 2, q[1], 0.05)], [0.026, 0.024, 0.024], Bauten.HOLZ, 7, 5)
		"wand0", "wand1", "wand2": # Lehm auf Geflecht, von Hand verstrichen
			var nz := FastNoiseLite.new()
			nz.seed = k.hash() % 1000
			nz.frequency = 1.6
			var b := 0.86
			var punkt := func(iu: int, iv: int, s: float) -> Vector3:
				var x := lerpf(-b / 2, b / 2, iu / 12.0)
				var y := lerpf(-0.12, WAND, iv / 26.0)
				var rand := minf(minf(iu, 12 - iu), 2.0) / 2.0
				return Vector3(x, y, s * (0.062 + 0.018 * rand + 0.022 * nz.get_noise_2d(x * 2.2 + s * 9.0, y * 1.3) + 0.007 * nz.get_noise_2d(x * 12.0, y * 5.0 + s * 3.0)))
			for s: float in [1.0, -1.0]:
				for iu in 12:
					for iv in 26:
						for e: Array in ([[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]] if s > 0 else [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]):
							var p: Vector3 = punkt.call(iu + e[0], iv + e[1], s)
							var c := Color(0.56, 0.475, 0.37) * (0.88 + 0.22 * nz.get_noise_2d(p.x * 5.0, p.y * 4.0 + 20.0))
							c = c.lerp(Color(0.36, 0.27, 0.19), smoothstep(0.55, 0.0, p.y) * 0.7) # unten spritzt der Regen
							c.a = 1.0
							st.set_color(c)
							st.set_uv(Vector2.ZERO)
							st.add_vertex(p)
			for i in 40: # Strohhalme im Lehm
				var p := Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(0.1, WAND - 0.1), 0.083 * (1.0 if i % 2 else -1.0))
				MeshTools.tube(st, p, p + Vector3(rng.randfn() * 0.05, rng.randfn() * 0.03, 0.006 * signf(p.z)), 0.0028, 0.002, Bauten.HALM, 3)
			mat = w_.vcol
		"dach0", "dach1", "dach2": # eine Lage Stroh, 1 m breit, oben am Ursprung, faellt nach +z
			st.set_smooth_group(0)
			for i in 380:
				var u := rng.randf()
				var x := rng.randf_range(-0.53, 0.53)
				var oben := Vector3(x, 0.02 + 0.07 * rng.randf() + 0.03 * u, u * 1.15 - 0.05)
				var unten := Vector3(x + rng.randfn() * 0.05, 0.05 + 0.05 * rng.randf() - 0.03 * u, oben.z + rng.randf_range(0.42, 0.56))
				var sd := Vector3(rng.randf_range(0.014, 0.034), rng.randfn() * 0.008, 0)
				var c := Bauten.HALM * rng.randf_range(0.50, 1.02)
				c = c.lerp(Color(0.40, 0.38, 0.30), rng.randf() * 0.4)
				c.a = 1.0
				for p: Vector3 in [oben - sd * 0.7, unten - sd, unten + sd * 0.4, oben - sd * 0.7, unten + sd * 0.4, oben + sd]:
					st.set_color(c)
					st.add_vertex(p)
			for p: Vector3 in [Vector3(-0.52, 0, 0), Vector3(0.52, 0, 0), Vector3(0.52, 0, 1.5), Vector3(-0.52, 0, 0), Vector3(0.52, 0, 1.5), Vector3(-0.52, 0, 1.5)]: # dunkle Unterseite, damit kein Licht durchscheint
				st.set_color(Color(0.30, 0.23, 0.13))
				st.add_vertex(p)
			var stroh := w_.vcol.duplicate() as StandardMaterial3D
			stroh.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat = stroh
		"gerue": # Pfosten, Raehm, Sparren, First; Giebel aus Stangen; die Einrichtung kommt dazu
			for x: float in [-HX, 0.0, HX]:
				for z: float in [-HZ, HZ]:
					if x == 0.0 and z > 0.0:
						continue
					MeshTools.branch(st, [Vector3(x, -0.5, z), Vector3(x + 0.01, 1.0, z), Vector3(x, WAND + 0.05, z)], [0.105, 0.095, 0.085], Bauten.HOLZ, 10, int(x * 3 + z))
			for x: float in [-0.58, 0.58]:
				MeshTools.branch(st, [Vector3(x, -0.4, HZ), Vector3(x, 1.0, HZ), Vector3(x, WAND, HZ)], [0.085, 0.078, 0.07], Bauten.HOLZ, 9, int(x * 9))
			for z: float in [-HZ, HZ]:
				MeshTools.branch(st, [Vector3(-HX - 0.25, WAND, z), Vector3(0, WAND + 0.02, z), Vector3(HX + 0.25, WAND, z)], [0.08, 0.085, 0.07], Bauten.HOLZ, 9, int(z * 5))
			MeshTools.branch(st, [Vector3(-HX - 0.35, FIRST - 0.06, 0), Vector3(0, FIRST - 0.05, 0), Vector3(HX + 0.35, FIRST - 0.06, 0)], [0.07, 0.08, 0.06], Bauten.HOLZ, 9, 4)
			for i in 6:
				var x := lerpf(-HX - 0.05, HX + 0.05, i / 5.0)
				for z: float in [-1.0, 1.0]:
					MeshTools.branch(st, [Vector3(x, FIRST + 0.04, -z * 0.07), Vector3(x, lerpf(FIRST, WAND, 0.5) - 0.02, z * HZ * 0.5), Vector3(x, WAND - 0.17, z * (HZ + 0.2))], [0.045, 0.045, 0.036], Bauten.HOLZ * 0.95, 6, i)
			for x: float in [-HX, HX]: # Giebel
				for i in 15:
					var z := lerpf(-HZ + 0.14, HZ - 0.14, i / 14.0)
					var hoch := lerpf(FIRST, WAND, absf(z) / HZ) - 0.04
					MeshTools.branch(st, [Vector3(x, WAND - 0.02, z), Vector3(x + rng.randfn() * 0.01, hoch, z)], [0.050, 0.044], Bauten.HOLZ * rng.randf_range(0.8, 1.15), 6, i)
	_netze[k] = MeshTools.done(st, mat)
	if k == "geruest":
		_netze[k] = MeshTools.done(_einrichtung(), w_.vcol, _netze[k])
	return _netze[k]

## Zwei Lager aus Stroh und Fell, dazu Vorratskoerbe
static func _einrichtung() -> SurfaceTool:
	var st := MeshTools.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for q: Array in [[Vector3(-1.45, 0.05, -0.55), 0.0], [Vector3(1.45, 0.05, -0.75), 0.1]]:
		var bs := Basis(Vector3.UP, q[1])
		for i in 260: # Stroh, das unter dem Fell hervorschaut
			var o: Vector3 = q[0] + bs * Vector3(rng.randf_range(-0.42, 0.42), rng.randf_range(-0.02, 0.07), rng.randf_range(-0.85, 0.85))
			var d := Vector3(rng.randfn(), rng.randfn() * 0.12, rng.randfn() * 1.4).normalized() * 0.16
			MeshTools.tube(st, o - d, o + d, 0.007, 0.004, Bauten.HALM * rng.randf_range(0.65, 1.0), 3)
		MeshTools.ball(st, q[0] + Vector3(0, 0.06, 0.1), Vector3(0.38, 0.055, 0.68), Color(0.40, 0.29, 0.20), 18, 7, bs)
		MeshTools.ball(st, q[0] + bs * Vector3(0, 0.11, -0.62), Vector3(0.24, 0.07, 0.12), Color(0.55, 0.47, 0.37), 14, 6, bs)
	for i in 4:
		var m := Vector3(-0.35 + i * 0.36, 0.0, -1.38 + 0.05 * (i % 2))
		for r in 9:
			var h := r * 0.03 + 0.015
			var ra := 0.125 + 0.05 * sin(float(r) / 8.0 * PI * 0.8)
			for a in 14: # Wulst auf Wulst gewickelt
				var u := TAU * a / 14.0
				var u2 := TAU * (a + 1) / 14.0
				MeshTools.tube(st, m + Vector3(cos(u) * ra, h, sin(u) * ra), m + Vector3(cos(u2) * ra, h, sin(u2) * ra), 0.017, 0.017, WEIDE * (0.95 + 0.2 * ((a + r) % 2)), 5)
		MeshTools.ball(st, m + Vector3(0, 0.20, 0), Vector3(0.12, 0.03, 0.12), Color(0.80, 0.62, 0.30), 12, 4)
	return st

## Bauplan: [Art, Netz, Lage, Sperrkreise [Ort, Radius], Mitte]
static func plan(kind: String) -> Array:
	var l := []
	match kind:
		"zaun":
			for x: float in [-ZAUN, ZAUN]:
				l.append(["pfosten", "pfosten", Transform3D(Basis(Vector3.UP, x), Vector3(x, 0, 0)), [[Vector2(x, 0), 0.10]], Vector3(x, 0.7, 0)])
			for i in 3:
				var x := (i - 1) * FELD
				l.append(["geflecht", "geflecht%d" % i, Transform3D(Basis(), Vector3(x, 0, 0)), [[Vector2(x - 0.2, 0), 0.27], [Vector2(x + 0.2, 0), 0.27]], Vector3(x, 0.55, 0)])
		"tor":
			for x: float in [-TOR, TOR]:
				l.append(["pfosten", "pfosten", Transform3D(Basis(Vector3.UP, x), Vector3(x, 0, 0)), [[Vector2(x, 0), 0.10]], Vector3(x, 0.7, 0)])
			l.append(["blatt", "blatt", Transform3D(Basis(), Vector3(0, 0, 0)), [-0.9, -0.54, -0.18, 0.18, 0.54, 0.9].map(func(x: float) -> Array: return [Vector2(x, 0), 0.25]), Vector3(0, 0.55, 0)])
		"bauernhaus":
			l.append(["geruest", "geruest", Transform3D(), [[Vector2(-HX, -HZ), 0.16], [Vector2(HX, -HZ), 0.16], [Vector2(-HX, HZ), 0.16], [Vector2(HX, HZ), 0.16], [Vector2(-0.62, HZ), 0.10], [Vector2(0.62, HZ), 0.10]], Vector3(0, 1, 0)])
			var n := 0
			var wand := func(p: Vector3, dreh: float, breit: float) -> void:
				var bs := Basis(Vector3.UP, dreh)
				var a: Vector3 = bs * Vector3(breit * 0.27, 0, 0)
				l.append(["wand", "wand%d" % (n % 3), Transform3D(bs * Basis.from_scale(Vector3(breit / 0.86, 1, 1)), p), [[Vector2(p.x + a.x, p.z + a.z), 0.24], [Vector2(p.x - a.x, p.z - a.z), 0.24]], p + Vector3(0, 1.0, 0)])
			for i in 5:
				n = i
				wand.call(Vector3((i - 2) * 0.88, 0, -HZ), PI, 0.88)
			for s: float in [-1.0, 1.0]:
				for i in 4:
					n = i + int(s)
					wand.call(Vector3(s * HX, 0, (i - 1.5) * 0.85), s * PI / 2, 0.85)
				for i in 2:
					n = i
					wand.call(Vector3(s * (0.99 + i * 0.81), 0, HZ), 0.0, 0.81)
			var fall := atan2(FIRST - WAND, HZ)
			for s: float in [1.0, -1.0]:
				for reihe in [1, 0]: # unten zuerst, oben liegt darueber
					for i in 5:
						var bs := Basis(Vector3.UP, 0.0 if s > 0 else PI) * Basis(Vector3.RIGHT, fall)
						var o := Vector3((i - 2) * 1.0, FIRST + 0.02, 0) + bs * Vector3(0, 0.03 + 0.035 * (1 - reihe), reihe * 1.02 - 0.04)
						l.append(["dach", "dach%d" % ((i + reihe) % 3), Transform3D(bs, o), [], o + bs * Vector3(0, 0, 0.7)])
	return l

static func vorschau(kind: String, w_: World) -> Node3D:
	var n := Node3D.new()
	for q: Array in plan(kind):
		var m := MeshInstance3D.new()
		m.mesh = netz(q[1], w_)
		m.transform = q[2]
		n.add_child(m)
	return n

# ---------------------------------------------------------------- Aufbauen
## Stellt ein Bauwerk hin. stand: gespeicherte Leben der Stuecke (0 = zerbrochen), offen: Tor
func bau(kind: String, p: Vector3, rot: float, guete: float, stand := [], offen := false) -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	n.position = w.ground(p)
	n.rotation.y = rot
	var b := {"art": kind, "node": n, "pos": n.position, "rot": rot, "hp": guete, "full": guete, "blocks": [], "schief": false, "teile": [], "offen": false}
	var haus := kind == "bauernhaus"
	for q: Array in plan(kind):
		var m := MeshInstance3D.new()
		m.mesh = netz(q[1], w)
		n.add_child(m)
		m.transform = q[2]
		if haus:
			m.set_meta("haus", true)
		else: # Zaun folgt dem Hang
			var at := n.to_global((q[2] as Transform3D).origin)
			var d := n.basis.x * 0.4
			var hang := w.height(at.x + d.x, at.z + d.z) - w.height(at.x - d.x, at.z - d.z)
			m.position.y += w.height(at.x, at.z) - n.position.y
			if q[0] != "pfosten":
				m.basis = Basis(Vector3(1, hang / 0.8, 0), Vector3.UP, Vector3.BACK) * m.basis
		var bl := []
		for c: Array in q[3]:
			var o := n.to_global(Vector3(c[0].x, 0, c[0].y))
			bl.append([Vector2(o.x, o.z), c[1]])
		var t := {"art": q[0], "node": m, "ruhe": m.transform, "hp": float(LEBEN[q[0]]) * guete, "full": float(LEBEN[q[0]]) * guete, "sperre": bl, "zu": false, "pos": n.to_global(q[4]), "wackel": 0.0}
		if not haus:
			t.pos.y = w.height(t.pos.x, t.pos.z) + q[4].y
		b.teile.append(t)
		_sperren(t, true)
	for i in mini(stand.size(), b.teile.size()):
		var t: Dictionary = b.teile[i]
		t.hp = minf(float(stand[i]), t.full)
		if t.hp <= 0.0:
			t.node.visible = false
			_sperren(t, false)
	if offen:
		tor(b)
	return b

func _sperren(t: Dictionary, an: bool) -> void:
	if t.zu == an:
		return
	t.zu = an
	for q: Array in t.sperre:
		if an: w.block(q[0], q[1])
		else: w.unblock(q[0], q[1])

func weg(b: Dictionary) -> void:
	for t: Dictionary in b.teile:
		_sperren(t, false)

func heil(t: Dictionary) -> bool:
	return t.hp > 0.0

func tor(b: Dictionary) -> void:
	b.offen = not b.offen
	for t: Dictionary in b.teile:
		if t.art == "blatt" and heil(t):
			_sperren(t, not b.offen)

func stand(b: Dictionary) -> Array:
	return b.teile.map(func(t: Dictionary) -> float: return snappedf(maxf(t.hp, 0.0), 0.01))

## Anteil der zerbrochenen Stuecke
func schaden(b: Dictionary, art := "") -> float:
	var n := 0
	var k := 0
	for t: Dictionary in b.teile:
		if t.art != "geruest" and (art == "" or t.art == art):
			n += 1
			k += int(not heil(t))
	return float(k) / maxf(n, 1)

# ---------------------------------------------------------------- Brechen und Flicken
## true, wenn das Stueck dabei zerbricht. hin: Richtung des Stosses
func treffen(b: Dictionary, t: Dictionary, dmg: float, hin: Vector3) -> bool:
	if not heil(t) or t.art == "geruest":
		return false
	t.hp -= dmg
	t.wackel = 1.0
	v.g._play("knarren" if t.art != "wand" else "stein", -10, 1.5)
	w.breaks._puff(t.pos, 5, 0.10, 0.7, Color(0.55, 0.43, 0.28, 0.5), preload("res://assets/textures/weich.png"), 2.0, 0.2)
	if heil(t):
		return false
	t.hp = 0.0
	t.node.visible = false
	_sperren(t, false)
	_truemmer(t, hin)
	var weit: float = t.pos.distance_to(v.g.pos)
	v.g._play("bruch", -2.0 - weit * 0.25, 1.1 if t.art != "wand" else 0.8)
	if weit < 9.0:
		w.breaks.shake = maxf(w.breaks.shake, 0.4)
	b.hp = b.full * (1.0 - schaden(b))
	return true

func flicken(b: Dictionary, t: Dictionary) -> void:
	t.hp = t.full
	t.node.visible = true
	t.wackel = 0.6
	if not (t.art == "blatt" and b.offen):
		_sperren(t, true)
		var p: Vector3 = w.push_out(v.g.pos, 0.28) # nicht im frischen Zaun stecken
		if p != v.g.pos:
			v.g.pos = w.ground(p)
	b.hp = b.full * (1.0 - schaden(b))

func _truemmer(t: Dictionary, hin: Vector3) -> void:
	var x: Vector3 = (t.node as Node3D).global_basis.x.normalized()
	var mitte: Vector3 = t.pos
	var stuecke := []    # [Netz, Lage, Masse]
	match t.art:
		"wand":
			for i in 9:
				stuecke.append([_klumpen(i % 3), mitte + x * randf_range(-0.35, 0.35) + Vector3(0, randf_range(-0.8, 0.8), 0), Vector3(0.16, 0.13, 0.08) * randf_range(0.6, 1.25), 3.0])
			for i in 4:
				stuecke.append([_rute(i % 3), mitte + Vector3(0, randf_range(-0.7, 0.7), 0), Vector3.ONE, 0.5])
		"dach":
			for i in 7:
				stuecke.append([_buendel(), mitte + x * randf_range(-0.4, 0.4) + Vector3(0, randf_range(0.0, 0.25), 0), Vector3.ONE * randf_range(0.7, 1.2), 0.4])
		_:
			for i in 8 if t.art == "geflecht" else (12 if t.art == "blatt" else 2):
				stuecke.append([_rute(i % 3), mitte + x * randf_range(-0.2, 0.2) + Vector3(0, randf_range(-0.45, 0.45), 0), Vector3.ONE * (1.0 if t.art != "pfosten" else 1.8), 0.6])
	for q: Array in stuecke:
		var rb := RigidBody3D.new()
		rb.mass = q[3]
		rb.collision_mask = 1
		rb.angular_damp = 0.8
		var m := MeshInstance3D.new()
		m.mesh = q[0]
		m.scale = q[2]
		rb.add_child(m)
		var c := CollisionShape3D.new()
		var f := BoxShape3D.new()
		f.size = (q[0] as Mesh).get_aabb().size.max(Vector3.ONE * 0.04) * (q[2] as Vector3)
		c.shape = f
		rb.add_child(c)
		add_child(rb)
		rb.global_position = (q[1] as Vector3).max(w.ground(q[1]) * Vector3(0, 1, 0) + Vector3(-1e9, 0.12, -1e9))
		rb.rotation = Vector3(randf_range(-0.5, 0.5), (t.node as Node3D).global_rotation.y + randf_range(-0.5, 0.5), randf_range(-0.6, 0.6))
		rb.linear_velocity = hin * randf_range(0.8, 2.6) + Vector3(randfn(0, 0.6), randf_range(0.3, 1.8), randfn(0, 0.6))
		rb.angular_velocity = Vector3(randfn(0, 3), randfn(0, 3), randfn(0, 3))
		_schutt.append({"node": rb, "t": randf_range(16.0, 24.0)})
	while _schutt.size() > MOST:
		_schutt.pop_front().node.queue_free()
	w.breaks._puff(mitte, 16, 0.5, 1.3, Color(0.60, 0.48, 0.32, 0.35), preload("res://assets/textures/weich.png"), 0.3, 0.4)

func _klumpen(i: int) -> Mesh:
	var k := "klump%d" % i
	if not _netze.has(k):
		_netze[k] = MeshTools.rock(50 + i, Color(0.56, 0.44, 0.31), w.vcol, 0.6, 8, 6)
	return _netze[k]

func _rute(i: int) -> Mesh:
	var k := "rute%d" % i
	if not _netze.has(k):
		var st := MeshTools.begin()
		var l := 0.28 + 0.08 * i
		MeshTools.branch(st, [Vector3(-l, 0, 0), Vector3(0, 0.02, 0.015), Vector3(l, 0, 0)], [0.017, 0.019, 0.013], WEIDE, 6, i)
		MeshTools.ball(st, Vector3(l, 0, 0), Vector3(0.008, 0.013, 0.013), Bauten.HELL, 6, 4)
		_netze[k] = MeshTools.done(st, w.rinde)
	return _netze[k]

func _buendel() -> Mesh:
	if not _netze.has("buendel"):
		var st := MeshTools.begin()
		for i in 26:
			var o := Vector3(randfn(0, 0.04), randfn(0, 0.03), 0)
			MeshTools.tube(st, o - Vector3(0, 0, 0.26), o * 1.5 + Vector3(0, 0, 0.26), 0.006, 0.003, Bauten.HALM * randf_range(0.6, 1.0), 3)
		_netze["buendel"] = MeshTools.done(st, w.vcol)
	return _netze["buendel"]

## Welches heile Stueck liegt vor einem? von: Koerpermitte, d: Blickrichtung
func ziel(von: Vector3, d: Vector3, weit: float) -> Array:
	var flach := Vector3(d.x, 0, d.z).normalized()
	var best := []
	var bd := weit
	for b: Dictionary in v.builds:
		if not b.has("teile") or b.pos.distance_to(von) > 6.0:
			continue
		for t: Dictionary in b.teile:
			if not heil(t) or t.art in ["geruest", "dach"] or t.art == "blatt" and b.offen:
				continue
			var q: Vector3 = (t.pos - von) * Vector3(1, 0, 1)
			if q.length() < bd and q.normalized().dot(flach) > 0.72:
				bd = q.length()
				best = [b, t]
	return best

## Naechstes zerbrochenes Stueck
func luecke(von: Vector3, weit: float) -> Array:
	var best := []
	var bd := weit
	for b: Dictionary in v.builds:
		if not b.has("teile") or b.pos.distance_to(von) > weit + 4.0:
			continue
		for t: Dictionary in b.teile:
			if heil(t):
				continue
			var q := Vector2(t.pos.x - von.x, t.pos.z - von.z).length() - (1.0 if t.art == "dach" else 0.0)
			if q < bd:
				bd = q
				best = [b, t]
	return best

func naechstes(von: Vector3, weit: float, arten: Array) -> Array: ## heiles Stueck, egal in welcher Richtung
	var best := []
	for b: Dictionary in v.builds:
		if b.has("teile") and b.art in arten and b.pos.distance_to(von) < weit + 4.0:
			for t: Dictionary in b.teile:
				if heil(t) and t.art != "geruest" and not (t.art == "blatt" and b.offen):
					var d := Vector2(t.pos.x - von.x, t.pos.z - von.z).length()
					if d < weit:
						weit = d
						best = [b, t]
	return best

func tick(dt: float) -> void:
	for i in range(_schutt.size() - 1, -1, -1):
		var q := _schutt[i]
		q.t -= dt
		if q.t < 1.0:
			(q.node.get_child(0) as Node3D).scale *= 1.0 - minf(dt * 2.5, 0.9)
		if q.t <= 0.0:
			q.node.queue_free()
			_schutt.remove_at(i)
	var drin := v.hut()
	for b: Dictionary in v.builds:
		if not b.has("teile"):
			continue
		for t: Dictionary in b.teile:
			var m: MeshInstance3D = t.node
			if t.wackel > 0.0:
				t.wackel = maxf(0.0, t.wackel - dt * 2.4)
				m.transform = (t.ruhe as Transform3D) if b.art == "bauernhaus" else m.transform
				m.rotation.x = (t.ruhe as Transform3D).basis.get_euler().x + sin(t.wackel * 26.0) * 0.05 * t.wackel
			if b.art == "bauernhaus": # steht man drin, schaut die Kamera durch Dach und Waende
				var weg_ := false
				if not drin.is_empty() and drin.node == b.node and t.art != "geruest":
					var zur: Vector3 = (v.g.cam.position - (v.g.pos as Vector3)) * Vector3(1, 0, 1)
					weg_ = t.art == "dach" or ((t.pos - (b.pos as Vector3)) * Vector3(1, 0, 1)).dot(zur.normalized()) > 0.35
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if weg_ else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			elif t.art == "blatt": # Tor schwingt um den linken Pfosten
				var auf: float = b.get("auf", 0.0)
				var will := 1.0 if b.offen else 0.0
				if auf != will:
					auf = move_toward(auf, will, dt * 2.2)
					b.auf = auf
					var dreh := Transform3D(Basis(Vector3.UP, smoothstep(0.0, 1.0, auf) * 1.75), Vector3.ZERO)
					var angel := Transform3D(Basis(), Vector3(-TOR + 0.06, 0, 0))
					m.transform = angel * dreh * angel.affine_inverse() * (t.ruhe as Transform3D)

func reset() -> void:
	for q in _schutt:
		q.node.queue_free()
	_schutt.clear()
