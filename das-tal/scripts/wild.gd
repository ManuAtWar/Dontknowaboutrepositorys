extends Node3D
## Tiere mit eigenem Leben: Drei Hyaenen jagen Gazellen, fressen, verteidigen ihre Beute.
## Ueber allem, was tot im Gras liegt, kreisen Geier und zeigen so den Weg.

var v: Survival
var g: Node
var trupp: Array[Beast] = []
var opfer: Beast               ## gejagte oder erlegte Gazelle
var lage := "weg"              ## weg, schleichen, hetzen, fressen, abzug
var futter := 0.0              ## was noch dran ist, 1 = ganz
var _wait := 150.0
var _dauer := 0.0
var _t := 0.0
var _geier: Array[Dictionary] = []   ## je Aas: Tier, Schar, Alter
var _mesh: Mesh
var _hint := {}

func setup(s: Survival) -> void:
	v = s
	g = s.g
	for i in 3:
		var b := Beast.new()
		add_child(b)
		b.kind = "hyaene"
		b.setup(true, g.world, Vector3(175, 0, 150))
		b.visible = false
		b.mode = "weg"
		trupp.append(b)
	_mesh = _geier_form()

func reset() -> void:
	for b in trupp:
		b.visible = false
		b.mode = "weg"
	for a in _geier:
		a.node.queue_free()
	_geier.clear()
	lage = "weg"
	opfer = null
	_wait = 150.0
	_hint.clear()

# ---------------------------------------------------------------- Jagd
## Sucht eine Herde, die der Spieler sehen kann, und schickt den Trupp los
func start() -> bool:
	var best: Beast = null
	var bd := 1e9
	for b: Beast in g.herd:
		var d := absf(b.position.distance_to(g.pos) - 75.0)
		if b.mode == "ruhe" and b.position.distance_to(g.pos) > 32.0 and d < bd:
			bd = d
			best = b
	if not best:
		return false
	var from: Vector3 = best.position - (g.pos as Vector3)
	for k in 24:
		var a := atan2(from.x, from.z) + randf_range(-1.4, 1.4)
		var p: Vector3 = best.position + Vector3(sin(a), 0, cos(a)) * 38.0
		if g.world.height(p.x, p.z) > 0.3 and g.world.inside(p, 205.0) and p.distance_to(g.pos) > 45.0:
			opfer = best
			lage = "schleichen"
			_dauer = 0.0
			futter = 1.0
			for i in 3:
				var h := trupp[i]
				h.revive()
				h.home = p
				h.position = g.world.ground(p + Vector3((i - 1) * 2.6, 0, i * 1.7))
				h.mode = "lauern"
			return true
	return false

func _nah(b: Beast) -> Vector3: ## die naechste Hyaene
	var best := Vector3.INF
	var bd := 1e9
	for h in trupp:
		if h.visible and h.mode != "tot" and h.position.distance_to(b.position) < bd:
			bd = h.position.distance_to(b.position)
			best = h.position
	return best

func _jagd(dt: float) -> void:
	_dauer += dt
	var alive := trupp.filter(func(h: Beast) -> bool: return h.visible and h.mode != "tot").size()
	if lage == "weg":
		_wait -= dt
		if _wait < 0 and not g.bot and not v.hoehle.drin and v.siege == "" and v.s.kap >= 2 and g.world.hour > 6.5 and g.world.hour < 19.0:
			_wait = randf_range(170, 320) if start() else 20.0
		for h in trupp:
			if h.visible: # Gefallene bleiben liegen
				h.timer -= dt
				h.tick(dt)
				if h.timer < 0 and h.position.distance_to(g.pos) > 50.0:
					h.visible = false
					h.mode = "weg"
		return
	if lage in ["schleichen", "hetzen"]:
		var lost: bool = opfer.mode == "tot" or _dauer > 60.0 or alive == 0 or v.siege != "" or v.hoehle.drin
		if lost:
			if opfer.mode == "tot" and opfer.fresh_kill and alive > 0: # der Mensch war schneller, sie wollen es trotzdem
				lage = "fressen"
				_dauer = 0.0
			else:
				_abzug()
			return
	var bite := false
	var i := 0
	for h in trupp:
		i += 1
		if not h.visible:
			continue
		var to_me: Vector3 = (g.pos - h.position) * Vector3(1, 0, 1)
		h.timer -= dt
		h.look = Vector3.INF
		if h.mode == "tot":
			h.tick(dt)
			continue
		if h.mode == "flucht": # getroffen oder verjagt
			h.toward(h.position - to_me.normalized() * 10.0, 7.5, dt)
			h.tick(dt)
			if h.timer < 0:
				h.mode = "lauern" if h.life > h.full * 0.55 and lage != "abzug" else "fort"
			continue
		if h.mode == "fort" or lage == "abzug":
			h.mode = "fort"
			h.toward(h.position - to_me.normalized() * 10.0, 5.5, dt)
			h.tick(dt)
			if to_me.length() > 75.0:
				h.visible = false
				h.mode = "weg"
			continue
		var d := h.position.distance_to(opfer.position)
		match lage:
			"schleichen":
				h.look = opfer.position
				h.toward(opfer.position + Vector3(sin(i * 2.1), 0, cos(i * 2.1)) * 4.0, 2.4, dt)
				if d < 15.0 or opfer.mode == "flucht":
					lage = "hetzen"
					_dauer = 0.0
					for q in trupp:
						q.mode = "hetzt"
					_schall("hyaene0", h.position, 1.0)
			"hetzen": # sie wechseln sich ab, das Opfer wird muede
				h.toward(opfer.position + (Vector3.ZERO if i == 1 else opfer.position.direction_to(h.position).rotated(Vector3.UP, 0.5) * 1.5), 8.3, dt)
				if d < 1.5:
					bite = true
			"fressen":
				_mahl(h, i, to_me, dt)
		h.tick(dt)
	match lage:
		"hetzen":
			opfer.feind = _nah(opfer)
			opfer.limp = clampf((_dauer - 2.5) / 9.0, 0.0, 0.62)
			for b: Beast in g.herd:
				if b != opfer and b.mode != "tot" and b.position.distance_to(opfer.position) < 30.0:
					b.feind = _nah(b)
			if bite:
				opfer.hit(9.0)
				opfer.timer = 260.0
				opfer.fresh_kill = true
				lage = "fressen"
				_dauer = 0.0
				_schall("treffer", opfer.position, 0.8)
				if opfer.position.distance_to(g.pos) < 110.0 and not _hint.has("riss"):
					_hint.riss = true
					g.hud.say(["Wölfe haben ein Rentier gerissen. Drei gegen dich." if v.eis else "Wölfe haben einen Hirsch gerissen. Drei gegen dich." if World.epoche == 3 else "Hyänen haben eine Gazelle gerissen. Drei gegen dich.", "Mit Feuer oder einem guten Wurf gehört das Fleisch dir."])
		"fressen":
			if alive > 0 and trupp.any(func(h: Beast) -> bool: return h.mode == "frisst"):
				futter -= dt / 100.0
			if not opfer.fresh_kill or not opfer.visible: # jemand hat es zerlegt
				_abzug()
			elif futter <= 0.0:
				opfer.fresh_kill = false
				opfer.visible = false
				_abzug()
			elif alive == 0 or trupp.all(func(h: Beast) -> bool: return not h.visible or h.mode in ["tot", "fort", "weg"]):
				lage = "abzug"
		"abzug":
			if alive == 0:
				lage = "weg"
				_wait = randf_range(170, 320)

func _mahl(h: Beast, i: int, to_me: Vector3, dt: float) -> void:
	var d := to_me.length()
	var fire: bool = v.hoehle.licht() or g.near_fire(6.0) != null
	var ring := 11.0 if fire else 6.5
	var aas := opfer.position
	if h.mode == "angriff":
		g.fear = maxf(g.fear, 0.8)
		h.look = g.pos
		h.toward(g.pos, 6.4, dt)
		if d < 1.35:
			v.wound(0.09, h.position)
			h.mode = "flucht"
			h.timer = 1.4
		elif h.timer < 0 or fire:
			h.mode = "droht"
			h.timer = randf_range(2, 5)
	elif g.pos.distance_to(aas) < 13.0: # der Mensch will an die Beute
		h.mode = "droht"
		h.look = g.pos
		g.fear = maxf(g.fear, 0.45)
		if not _hint.has("nah"):
			_hint.nah = true
			_schall("hyaene1", h.position, 1.0)
		if v.ruhe > 0.0 or fire and d < ring:
			h.toward(h.position - to_me.normalized() * 4.0, 4.0, dt)
		else:
			h.toward(aas + Vector3(sin(i * 2.1 + _t * 0.3), 0, cos(i * 2.1 + _t * 0.3)) * 2.6, 2.2, dt)
			var busy := trupp.filter(func(q: Beast) -> bool: return q.mode == "angriff").size()
			if not fire and d < ring and h.timer < 0 and busy < 2:
				h.mode = "angriff"
				h.timer = 4.0
				if randf() < 0.6: _schall("hyaene1", h.position, 1.1)
			elif h.timer < -6.0:
				h.timer = randf_range(1, 4)
	else:
		h.mode = "frisst"
		var platz := aas + Vector3(sin(i * 2.1), 0, cos(i * 2.1)) * 1.15
		h.toward(platz, 2.4, dt)
		if h.position.distance_to(platz) < 0.7:
			h._yaw = lerp_angle(h._yaw, atan2(aas.x - h.position.x, aas.z - h.position.z), 1.0 - exp(-dt * 4.0))

func _abzug() -> void:
	lage = "abzug"
	for b: Beast in g.herd:
		b.feind = Vector3.INF
	if opfer and opfer.mode != "tot":
		opfer.limp = 0.0

func _schall(n: String, at: Vector3, pitch: float) -> void:
	var d := at.distance_to(g.pos)
	if d < 130.0:
		g._play(n, -4.0 - d * 0.16, pitch)

## Fleisch, das andere erlegt haben
func geklaut(b: Beast) -> void:
	if b == opfer and lage == "fressen":
		v.count("geklaut")
		v.learn("schleichen", 2.0)
		g.hud.say([["Ihr Fleisch. Jetzt deins.", "Sie sehen dir lange nach."].pick_random()])

# ---------------------------------------------------------------- Geier
func _geier_form() -> Mesh:
	var st := MeshTools.begin()
	var dark := Color(0.13, 0.10, 0.085)
	var fly := Color(0.055, 0.045, 0.042)
	MeshTools.ball(st, Vector3(0, 0, 0), Vector3(0.10, 0.09, 0.30), dark, 10, 7)
	MeshTools.ball(st, Vector3(0, 0.0, 0.33), Vector3(0.045, 0.045, 0.09), Color(0.72, 0.58, 0.50), 8, 6)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
		for q: Vector3 in [a, b, c]:
			st.set_color(col)
			st.add_vertex(q)
	tri.call(Vector3(-0.05, 0, -0.2), Vector3(0.05, 0, -0.2), Vector3(-0.19, 0.01, -0.52), fly)
	tri.call(Vector3(0.05, 0, -0.2), Vector3(0.19, 0.01, -0.52), Vector3(-0.19, 0.01, -0.52), fly)
	for s: float in [-1.0, 1.0]:
		var a := Vector3(s * 0.06, 0.03, 0.18)
		var b := Vector3(s * 0.62, 0.10, 0.27)
		var c := Vector3(s * 0.98, 0.17, 0.18)
		var d := Vector3(s * 0.95, 0.14, -0.20)
		var e := Vector3(s * 0.50, 0.07, -0.30)
		var f := Vector3(s * 0.06, 0.02, -0.24)
		tri.call(a, b, e, dark)
		tri.call(a, e, f, fly)
		tri.call(b, c, d, dark)
		tri.call(b, d, e, fly)
		for i in 5: # gespreizte Handschwingen
			var z := lerpf(0.17, -0.18, i / 4.0)
			tri.call(Vector3(s * 0.94, 0.165, z + 0.045), Vector3(s * 0.94, 0.16, z - 0.045), Vector3(s * (1.42 - absf(i - 1.5) * 0.07), 0.27, z * 1.9 - 0.02), fly)
	var m: StandardMaterial3D = g.world.vcol.duplicate()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return MeshTools.done(st, m)

func _voegel(dt: float) -> void:
	var hell: bool = g.world.night < 0.5
	for b: Beast in g.herd:
		if b.mode == "tot" and b.visible and b.fresh_kill and hell and not _geier.any(func(a: Dictionary) -> bool: return a.b == b):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = _mesh
			mm.instance_count = 7
			var n := MultiMeshInstance3D.new()
			n.multimesh = mm
			n.custom_aabb = AABB(Vector3(-60, 0, -60), Vector3(120, 90, 120))
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n)
			_geier.append({"b": b, "node": n, "t": 0.0, "at": b.position, "aus": 0.0})
	for a: Dictionary in _geier.duplicate():
		a.t += dt
		var b: Beast = a.b
		if b.mode != "tot" or not b.visible or not b.fresh_kill or not hell:
			a.aus += dt / 14.0
			if a.aus >= 1.0:
				a.node.queue_free()
				_geier.erase(a)
				continue
		a.node.position = a.at
		for i in 7: # einer nach dem anderen gleitet heran und schraubt sich herunter
			var u := clampf((a.t - i * 5.0) / 16.0, 0.0, 1.0)
			var out := maxf(1.0 - smoothstep(0.0, 1.0, u), smoothstep(0.0, 1.0, a.aus))
			var r := 8.0 + i * 1.9 + out * 46.0
			var w := (0.42 - i * 0.018) * (1.0 if i % 3 else -1.0)
			var ang: float = a.t * w + i * 0.9
			var y := 19.0 + i * 2.7 + sin(a.t * 0.21 + i) * 1.6 + out * 34.0
			var p := Vector3(cos(ang) * r, y, sin(ang) * r)
			var yaw := atan2(-sin(ang) * w, cos(ang) * w)
			var flap := maxf(0.0, sin(a.t * 0.37 + i * 1.7) - 0.86) * 7.0 * sin(a.t * 11.0)
			var bs := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -signf(w) * 0.42) * Basis.from_scale(Vector3(1.35, 1.35 * (1.0 + flap * 2.0), 1.35))
			if u <= 0.0:
				bs = Basis.from_scale(Vector3.ONE * 0.0001)
			a.node.multimesh.set_instance_transform(i, Transform3D(bs, p))
		var d: float = a.at.distance_to(g.pos)
		if d > 25.0 and d < 170.0 and a.t > 14.0 and not _hint.has("geier"):
			_hint.geier = true
			g.hud.say(["Geier. Wo sie kreisen, liegt Fleisch."])

## Stellen fuer den Wegweiser: [Ort, Abstand]
func zeichen() -> Array:
	var l := []
	for a: Dictionary in _geier:
		var d: float = a.at.distance_to(g.pos)
		if a.aus <= 0.0 and a.t > 8.0 and d > 14.0 and d < 170.0:
			l.append([a.at + Vector3(0, 21, 0), d])
	return l

func tick(dt: float) -> void:
	_t += dt
	_jagd(dt)
	if not v.hoehle.drin:
		_voegel(dt)
	visible = not v.hoehle.drin
