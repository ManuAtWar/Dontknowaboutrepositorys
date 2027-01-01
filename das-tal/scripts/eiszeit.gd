extends Node3D
## Epoche 2, die Eiszeit: dasselbe Tal 40.000 Jahre vor heute. Kaelte, Eisloecher, Ruine und Erbstueck,
## Fellkleidung, Spuren im Schnee, der junge Wolf und die Kapitel 11 bis 15. Gibt es nur in Epoche 2.

const KAPITEL := {11: "Kapitel 1: Das weiße Tal", 12: "Kapitel 2: Die Kälte", 13: "Kapitel 3: Der Wolf, der blieb", 14: "Kapitel 4: Die Hand im Berg", 15: "Kapitel 5: Der Berg, der geht", 16: "Kapitel 6: Die Sippe", 17: "Das weiße Tal gehört dir"}
const AHNEN := ["hand", "feuer", "jagd", "huette", "rudel"]   ## wenn kein altes Leben bekannt ist
const SPUREN := 1100

var v: Survival
var g: Node
var w: World
var ruine: Node3D
var ort := Vector3.INF            ## Ruine
var loecher: Array[Dictionary] = []
var wolf: Beast
var mammut: Node3D
var sippe: Node3D
var _biss := 0.0
var _satt := 0.0                  ## so lange frisst er noch
var _ruf := 4.0
var _t := 0.0
var _mm: MultiMesh
var _n := 0
var _links := false
var _zuletzt := {}                ## Tier -> Ort des letzten Abdrucks
var _hint := {}

# ---------------------------------------------------------------- Zeitsprung
## Leben des Nachfahren: alles vergessen, nur Blut, Huette und Bilder bleiben
static func erbe(alt: Dictionary, dna: Array) -> Dictionary:
	var n: Dictionary = load("res://scripts/main.gd").fresh()
	anfang(n)
	n.dna = dna.slice(0, 3)
	n.alt = alt
	return n

static func anfang(n: Dictionary) -> void:
	n.epoche = 2
	n.kap = 11
	n.stufe = 6
	n.wasser = 0.62
	n.nahrung = 0.72
	n.waerme = 0.75
	n.alt = {"bilder": AHNEN.duplicate(), "wo": []}

func setup(s: Survival) -> void:
	v = s
	g = s.g
	w = g.world
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = preload("res://assets/textures/weich.png")
	m.albedo_color = Color(0.20, 0.29, 0.46, 0.80)
	m.roughness = 1.0
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 60.0
	m.distance_fade_max_distance = 35.0
	q.material = m
	_mm.mesh = q
	_mm.instance_count = SPUREN
	for i in SPUREN:
		_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -50, 0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-260, -20, -260), Vector3(520, 90, 520))
	w.add_child(mi)
	wolf = Beast.new()
	add_child(wolf)
	wolf.kind = "hyaene"
	wolf.setup(true, w, Vector3(172, 0, 150))
	wolf.scale = Vector3.ONE * 0.80
	wolf.visible = false
	wolf.mode = "weg"
	w.breaks.bodies.append(wolf)
	mammut = preload("res://scripts/mammut.gd").new()
	add_child(mammut)
	mammut.setup(s)
	sippe = preload("res://scripts/sippe.gd").new()
	add_child(sippe)
	sippe.setup(s)

func reset() -> void:
	mammut.reset()
	sippe.reset()
	for l in loecher:
		l.node.queue_free()
	loecher.clear()
	for i in SPUREN:
		_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -50, 0)))
	_zuletzt.clear()
	_hint.clear()
	_satt = 0.0
	wolf.visible = false
	wolf.mode = "weg"

## Nach dem Laden: Ruine dorthin, wo die Huette der Ahnen stand
func aufstellen() -> void:
	if ruine:
		ruine.queue_free()
	var a: Array = v.s.alt.get("wo", [])
	var p := Vector3(-6, 0, 96)
	var rot := 0.7
	if a.size() >= 3:
		p = Vector3(a[0], 0, a[1])
		rot = a[2]
	for i in 500: # trockener, ebener Platz so nah wie moeglich
		var q := p + Vector3(cos(i * 0.7), 0, sin(i * 0.7)) * i * 0.12
		if w.river_dist(q.x, q.z) > 4.0 and w.normal(q.x, q.z).y > 0.90 and w.inside(q, 215.0) and w.push_out(q, 1.6) == q:
			p = q
			break
	ort = w.ground(p)
	ruine = Node3D.new()
	add_child(ruine)
	ruine.position = ort
	ruine.rotation.y = rot
	var h := Bauten.build("huette", w)
	h.rotation = Vector3(-0.20, 0, 0.17)
	h.position = Vector3(0.1, -0.62, -0.15)
	ruine.add_child(h)
	for c: MeshInstance3D in h.get_children(): # Das Gras ist grau geworden
		if c.mesh.surface_get_material(0) is StandardMaterial3D:
			var m := c.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
			m.albedo_color = Color(0.52, 0.52, 0.56)
			c.material_override = m
	var st := MeshTools.begin()
	var weiss := Color(0.90, 0.925, 0.95)
	var nz := FastNoiseLite.new()
	nz.seed = 9
	nz.frequency = 0.55
	var flaeche := func(nu: int, nv: int, wo: Callable) -> void:
		for iu in nu:
			for iv in nv:
				for x: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
					st.set_color(weiss)
					st.add_vertex(wo.call(float(iu + x[0]) / nu, float(iv + x[1]) / nv))
	# Verwehung: ein Wall rings um die Huette, vorn offen, laeuft weich in den Boden aus
	flaeche.call(56, 14, func(u: float, q: float) -> Vector3:
		var wi := PI / 2 + TAU * u
		var ra := lerpf(0.75, 3.3, q)
		var auf := smoothstep(0.10, 0.24, u) * (1.0 - smoothstep(0.76, 0.90, u))
		var hoch := (0.62 + 0.45 * nz.get_noise_2d(cos(wi) * 2.2, sin(wi) * 2.2)) * auf * exp(-pow((q - 0.36) / 0.27, 2.0))
		var pk := Vector3(cos(wi) * ra, 0, sin(wi) * ra)
		var welt := ruine.to_global(pk)
		pk.y = w.height(welt.x, welt.z) - ort.y + hoch + 0.05 * nz.get_noise_2d(pk.x * 6.0, pk.z * 6.0) * auf - 0.05 - 0.10 * smoothstep(0.8, 1.0, q)
		return pk)
	# Schnee auf dem Dach: folgt der Schraege und bricht unregelmaessig ab
	var dach := h.transform
	flaeche.call(48, 20, func(u: float, q: float) -> Vector3:
		var wi := PI / 2 + 0.60 + (TAU - 1.20) * u
		var o := Vector3(cos(wi), 0, sin(wi))
		var xo := lerpf(0.22, 1.0, q)
		var dick := 0.10 * smoothstep(-0.18, 0.22, nz.get_noise_2d(wi * 2.6, xo * 3.2 + 7.0) + 0.45 * (xo - 0.55) + 0.10) * smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.92, 1.0, u))
		return dach * ((o * 1.6).lerp(Vector3(0, 2.25, -0.1), xo) + o * (0.02 + 0.16 * sin(xo * PI) + dick * 1.7) + Vector3(0, dick * 0.5, 0)))
	var schnee := StandardMaterial3D.new()
	schnee.vertex_color_use_as_albedo = true
	schnee.vertex_color_is_srgb = true
	schnee.roughness = 0.9
	schnee.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = MeshTools.done(st, schnee)
	ruine.add_child(mi)
	v.funde.setze("erbstueck", ruine.to_global(Vector3(0.05, 0, 1.15)))
	mammut.aufstellen()
	sippe.aufstellen()
	_wolf_da()

# ---------------------------------------------------------------- Eis und Schnee
func _auf_eis(p: Vector3) -> bool:
	return p.x < 2000.0 and w.river_dist(p.x, p.z) < 0.0 and w.tief(p.x, p.z) < -0.35

func _loch() -> Dictionary:
	for l in loecher:
		if l.pos.distance_to(g.pos) < 1.7:
			return l
	return {}

func find() -> Dictionary:
	if v.s.wolf in [1, 2] and _satt <= 0.0 and wolf.visible and wolf.position.distance_to(g.pos) < 2.8:
		return {"art": "welpe", "pos": wolf.position}
	for x: Node3D in [mammut, sippe]:
		var f: Dictionary = x.find()
		if not f.is_empty():
			return f
	var l := _loch()
	if not l.is_empty():
		if v.s.waffe == "speer" and v.s.speer > 0 and v.s.wasser > 0.55 and l.fische > 0:
			return {"art": "fisch", "pos": l.pos, "loch": l}
		return {"art": "wasser", "pos": l.pos}
	var p: Vector3 = g.pos + Vector3(sin(g.yaw), 0, cos(g.yaw)) * 0.85
	if _auf_eis(p) and _auf_eis(g.pos):
		return {"art": "eis", "pos": w.ground(p)}
	return {}

func begin(t: Dictionary) -> bool:
	if sippe.begin(t):
		return true
	match t.art:
		"mammut":
			if not v.s.keil and not v.s.axt:
				g.hud.info("Du brauchst eine scharfe Kante.")
			else:
				g._begin("ausnehmen", 4.0 - v.lvl("sammeln") * 0.4)
			return true
		"eis":
			if not v.s.keil and not v.s.axt and v.s.stein < 1:
				g.hud.info("Das Eis ist dick. Du brauchst etwas Hartes: den Faustkeil oder einen Stein.")
			else:
				g._begin("hacken", 2.4 if v.s.keil or v.s.axt else 3.6)
			return true
		"fisch":
			g._begin("fischen", 3.0)
			return true
		"welpe":
			if v.s.fleisch + v.s.braten < 1:
				g.hud.info("Er riecht an deiner Hand. Er hat Hunger. Du brauchst Fleisch.")
			else:
				g._begin("fuettern", 2.0)
			return true
	return false

func finish(what: String) -> void:
	var s: Dictionary = v.s
	sippe.finish(what)
	match what:
		"ausnehmen":
			mammut.zerlegt()
		"hacken":
			_loch_auf(g.target.pos)
			v.count("eisloch")
			g._play("bruch", -2, 0.8)
			g.hud.info("Ein Loch im Eis. Darunter fließt das Wasser noch. Mit dem Speer in der Hand kannst du hier fischen.")
		"fischen":
			var l: Dictionary = g.target.loch
			v.learn("wurf", 0.6)
			g._play("trinken", -8, 1.4)
			if v.luck or randf() < [0.45, 0.6, 0.75, 0.9, 1.0][v.lvl("wurf")]:
				l.fische -= 1
				v.give("fleisch")
				v.count("fisch")
				g.hud.info("Ein Fisch zappelt am Speer. Brate ihn. (%d)" % s.fleisch)
			else:
				g.hud.info(["Ein Schatten. Weg.", "Daneben. Das Wasser lügt dich an: Ziel tiefer.", "Kalte Finger, kein Fisch."].pick_random())
		"schnee":
			if g.near_fire(3.5):
				s.wasser = minf(1.0, s.wasser + 0.24)
				g.hud.info("Am Feuer geschmolzen. So kühlt er dich nicht aus.")
			else:
				s.wasser = minf(1.0, s.wasser + 0.11)
				s.waerme = maxf(0.0, s.waerme - 0.055)
				if not _hint.has("schnee"):
					_hint.schnee = true
					g.hud.say(["Schnee löscht den Durst, aber er frisst deine Wärme."])
			s.getrunken = true
			g.hud.show_all = 3
		"fuettern":
			s["fleisch" if s.fleisch > 0 else "braten"] -= 1
			s.wolf += 1
			_satt = 9.0
			if s.wolf == 2:
				wolf.mode = "frisst"
				g.hud.say(["Er zieht das Fleisch zu sich. Er lässt dich dabei nicht aus den Augen.", "Er steht wieder auf. Noch hat er Hunger."])
			else:
				wolf.mode = "frisst"
				v.count("wolf")
				g.hud.banner("Ein Wolf an deiner Seite")
				g.hud.say(["Er frisst aus deiner Hand.", "Du gehst. Nach ein paar Schritten hörst du Pfoten hinter dir."])
			g.save_game()

func _loch_auf(p: Vector3) -> void:
	if loecher.size() > 7:
		loecher.pop_front().node.queue_free()
	var n := Node3D.new()
	w.add_child(n)
	n.position = w.ground(p)
	var st := MeshTools.begin()
	for i in 13: # aufgeworfene Schollen
		var a := TAU * i / 13.0
		var c := Color(0.66, 0.80, 0.88).lerp(Color(0.86, 0.92, 0.96), fposmod(i * 0.62, 1.0))
		MeshTools.ball(st, Vector3(cos(a) * 0.44, 0.01, sin(a) * 0.44), Vector3(0.10, 0.045, 0.075), c, 5, 3, Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.4 * sin(i * 2.3)))
	var eis := StandardMaterial3D.new()
	eis.vertex_color_use_as_albedo = true
	eis.vertex_color_is_srgb = true
	eis.roughness = 0.25
	var r := MeshInstance3D.new()
	r.mesh = MeshTools.done(st, eis)
	n.add_child(r)
	var d := MeshInstance3D.new()
	var zy := CylinderMesh.new()
	zy.top_radius = 0.41
	zy.bottom_radius = 0.41
	zy.height = 0.012
	var nass := StandardMaterial3D.new()
	nass.albedo_color = Color(0.012, 0.035, 0.05)
	nass.roughness = 0.04
	nass.metallic_specular = 0.7
	zy.material = nass
	d.mesh = zy
	d.position.y = 0.012
	n.add_child(d)
	loecher.append({"pos": n.position, "node": n, "fische": 3})

## Taste G ohne Schlauch
func schnee() -> void:
	if v.hoehle.drin:
		g.hud.info("Hier liegt kein Schnee.")
		return
	if v.s.wasser > 0.95:
		g.hud.info("Du hast keinen Durst.")
		return
	g.target = {}
	g._begin("schnee", 1.3)

# ---------------------------------------------------------------- Kaelte und Schritte
func waerme() -> float:
	var x := lerpf(-0.42, -1.05, w.night) + v.warmth()
	if v.s.kleid:
		x += 0.60
	if g.vel.length() > 3.0:
		x += 0.12
	return x

func tempo() -> float:
	if g.pos.x > 2000.0 or v.s.schuhe or _auf_eis(g.pos):
		return 1.0
	return 0.84

func schritt() -> void:
	if g.pos.x > 2000.0:
		g._play("schritt%d" % (randi() % 4), -13 if g.vel.length() < 3 else -8)
		return
	_links = not _links
	if _auf_eis(g.pos):
		g._play("schritt%d" % (randi() % 4), -15, 1.5)
		return
	g._play("schnee%d" % (randi() % 3), -15 if g.vel.length() < 3 else -10, 0.9 if v.s.schuhe else 1.0)
	var r := Vector3(cos(g.yaw), 0, -sin(g.yaw))
	_spur(g.pos + r * (0.11 if _links else -0.11), g.yaw, Vector2(0.42, 0.80) if v.s.schuhe else Vector2(0.25, 0.50))

func _spur(p: Vector3, yaw: float, size: Vector2) -> void:
	var y := w.height(p.x, p.z)
	if w.tief(p.x, p.z) < 0.02:
		return
	var n := w.normal(p.x, p.z)
	var f := Vector3(sin(yaw), 0, cos(yaw))
	var x := n.cross(f).normalized()
	f = x.cross(n).normalized()
	_mm.set_instance_transform(_n, Transform3D(Basis(x * size.x, n, f * size.y), Vector3(p.x, y, p.z) + n * 0.04))
	_n = (_n + 1) % SPUREN

func _tierspuren() -> void:
	for b: Beast in g.herd + v.wild.trupp + v.pack + [wolf, g.leo] + mammut.herde:
		if b.kind == "mammut" and mammut.st == "grube" and b == mammut.bulle:
			continue
		if not b.visible or b.mode == "tot":
			continue
		var alt: Vector3 = _zuletzt.get(b, Vector3.INF)
		if alt.is_finite() and alt.distance_to(b.position) < (0.62 if b.kind != "mammut" else 0.42 * b.mass()):
			continue
		_zuletzt[b] = b.position
		if b.position.distance_to(g.pos) > 90.0:
			continue
		if b.kind == "mammut":
			var q := Vector3(cos(b.rotation.y), 0, -sin(b.rotation.y)) * 0.12 * b.mass()
			_links = not _links
			_spur(b.position + (q if _links else -q), b.rotation.y, Vector2.ONE * 0.24 * b.mass())
			continue
		var r := Vector3(cos(b.rotation.y), 0, -sin(b.rotation.y)) * 0.12
		var gr := 0.22 if b.kind != "loewe" else 0.31
		_spur(b.position + r, b.rotation.y, Vector2(gr, gr * 1.3))
		_spur(b.position - r + Vector3(sin(b.rotation.y), 0, cos(b.rotation.y)) * 0.3, b.rotation.y, Vector2(gr, gr * 1.3))

# ---------------------------------------------------------------- Der junge Wolf
func _platz_um(p: Vector3, r0: float, r1: float) -> Vector3:
	for i in 60:
		var a := randf() * TAU
		var q := p + Vector3(cos(a), 0, sin(a)) * randf_range(r0, r1)
		if w.river_dist(q.x, q.z) > 3.0 and w.inside(q, 210.0) and w.normal(q.x, q.z).y > 0.9 and w.push_out(q, 0.7) == q:
			return w.ground(q)
	return w.ground(p)

func _wolf_da() -> void:
	var s: Dictionary = v.s
	if s.wolf < 1 or s.wolf >= 3 and g.pos.x > 2000.0:
		return
	wolf.revive()
	wolf.position = _platz_um(g.pos, 34.0, 46.0) if s.wolf < 3 else _platz_um(g.pos, 2.5, 4.0)
	wolf.home = wolf.position
	wolf.mode = "schlaf" if s.wolf < 3 else "folgt"
	wolf.visible = true

func _wolf(dt: float) -> void:
	var s: Dictionary = v.s
	if s.kap == 13 and s.wolf == 0 and v.did("bau_huette") > 0 and v.siege == "" and not v.hoehle.drin:
		s.wolf = 1
		_wolf_da()
		g.hud.say(["Da. Im Wind. Ein dünnes Winseln."])
	if s.wolf < 1:
		return
	if v.hoehle.drin:
		wolf.visible = false
		return
	if not wolf.visible:
		_wolf_da()
	var d := wolf.position.distance_to(g.pos)
	wolf.look = g.pos + Vector3(0, 1.0, 0) if d < 14.0 else Vector3.INF
	_satt = maxf(0.0, _satt - dt)
	_biss -= dt
	if s.wolf < 3:
		if d > 130.0: # nicht verlieren
			_wolf_da()
		_ruf -= dt
		if _ruf < 0.0:
			_ruf = randf_range(6.0, 11.0)
			if d < 70.0 and _satt <= 0.0:
				g._play("jaulen", -10.0 - d * 0.25, 1.35)
		if d < 7.0 and v.did("welpe") == 0:
			v.count("welpe")
			g.hud.say(["Ein junger Wolf. Sein Rudel hat ihn zurückgelassen.", "Er knurrt, aber er kommt nicht hoch. Er hat mehr Angst als du."])
		if _satt <= 0.0:
			wolf.mode = "schlaf"
		wolf.tick(dt)
		return
	if d > 75.0:
		_wolf_da()
		return
	if _satt > 0.0:
		wolf.mode = "frisst"
		wolf.toward(wolf.position, 0.0, dt)
		wolf.tick(dt)
		return
	var ziel: Node3D = null
	var bd := 13.0
	for f in v.foes():
		var weit: float = f.position.distance_to(wolf.position)
		if f is Beast and f.kind == "mammut" and (f != mammut.bulle or mammut.st not in ["grube", "angriff"]):
			continue
		var gut: bool = f not in g.herd or (f as Beast).life < (f as Beast).full and f.mode == "flucht"
		if gut and weit < bd * (2.0 if f in g.herd else 1.0) and f.position.distance_to(g.pos) < 26.0:
			bd = weit
			ziel = f
	if ziel:
		wolf.mode = "angriff"
		wolf.toward(ziel.position, 9.4 if ziel in g.herd else 7.6, dt)
		if ziel.position.distance_to(wolf.position) < (1.5 if ziel is not Beast or ziel.kind != "mammut" else 0.5 * ziel.mass()) and _biss <= 0.0:
			_biss = 1.5
			v.hurt(ziel, 0.13, true)
			g._play("wolf1", -8, 1.25)
			v.count("wolf_biss")
	elif g.sleeping and d < 3.0:
		wolf.mode = "schlaf"
	else:
		wolf.mode = "folgt"
		var hin: Vector3 = g.pos - Vector3(sin(g.yaw + 0.7), 0, cos(g.yaw + 0.7)) * 1.8
		wolf.toward(hin if d > 3.0 else wolf.position, 6.4 if d > 9.0 else (3.6 if d > 5.0 else 1.6), dt)
	wolf.tick(dt)

## In welcher Nacht kommt das Rudel?
func rudelnacht(day: int) -> bool:
	return v.s.kap == 13 and v.did("bau_huette") > 0 or v.s.kap >= 14 and day % 2 == 0 or v.s.kap == 16 and v.s.sippe >= 3

# ---------------------------------------------------------------- Kapitel
func steps() -> Array:
	var s: Dictionary = v.s
	match int(s.kap):
		11: return [
			["Etwas ragt aus dem Schnee. Such die Ruine", v.did("ruine") > 0, "noch %d m" % int(g.pos.distance_to(ort))],
			["Grab den Faustkeil deiner Ahnen aus", "erbstueck" in s.funde, ""],
			["Trink: Iss Schnee mit G oder schlag auf dem Fluss mit E ein Loch ins Eis", bool(s.getrunken), ""],
			["Mach Feuer, bevor die Nacht kommt", s.feuer_gemacht > 0, "Äste %d/4  Gras %d/2" % [mini(s.ast, 4), mini(s.gras, 2)]]]
		12: return [
			["Folge den Spuren und erlege ein Rentier", v.did("erlegt") > 0, ""],
			["Leg Knochen und Stein zusammen: eine Nadel", bool(s.nadel), ""],
			["Näh dir warme Kleidung", bool(s.kleid), "Felle %d/3  Knochen %d/1  Schnur %d/2" % [mini(s.fell, 3), mini(s.knochen, 1), mini(s.schnur, 2)]]]
		13: return [
			["Bau eine Hütte gegen den Wind", v.did("bau_huette") > 0, "Äste %d/10  Gras %d/4  Schnur %d/1" % [mini(s.ast, 10), mini(s.gras, 4), mini(s.schnur, 1)]],
			["Etwas winselt im Schnee. Geh nachsehen", v.did("welpe") > 0, "noch %d m" % int(g.pos.distance_to(wolf.position)) if s.wolf > 0 else ""],
			["Gib dem jungen Wolf Fleisch", s.wolf >= 3, "%d/2" % clampi(int(s.wolf) - 1, 0, 2)],
			["Überstehe die Nacht, in der sein Rudel kommt", v.did("rudel") > 0, ""]]
		14: return [
			["Geh mit einer Fackel in den Berg", v.did("hoehle") > 0, "" if v.hoehle.drin else "noch %d m" % int(g.pos.distance_to(v.hoehle.tor))],
			["Such ganz hinten, was die Ahnen hinterlassen haben", v.did("ahnen") > 0, ""],
			["Hol rote Erde. Links von der ersten Halle führt ein enger Gang ab", "ocker" in s.funde, ""],
			["Leg deine Hand neben die alte", "hand2" in s.bilder, ""],
			["Male, was ihr erlebt habt", s.bilder.size() >= 3, "%d/3" % mini(3, s.bilder.size())]]
		15: return [
			["Etwas Riesiges geht durch das Tal. Folge den großen Spuren", v.did("mammut_da") > 0, "noch %d m" % int(g.pos.distance_to(mammut.bulle.position))],
			["Bau eine Fallgrube. Leg Ast, Trockengras und Knochen zusammen", v.did("bau_grube") + v.did("mammut") > 0, "Äste %d/6  Gras %d/4  Knochen %d/2" % [mini(s.ast, 6), mini(s.gras, 4), mini(s.knochen, 2)]],
			["Treib den Bullen mit der Fackel hinein. Er flieht vor Feuer, weg von dir", v.did("grube") + v.did("mammut") > 0, ""],
			["Erlege ihn mit dem Speer, solange er feststeckt", v.did("mammut") > 0, "%d %%" % int(100.0 * mammut.bulle.life / mammut.bulle.full) if mammut.bulle.life < mammut.bulle.full else ""],
			["Zerleg ihn", v.did("mammut_teil") >= 3, "%d/3" % mini(3, v.did("mammut_teil"))]]
		16: return [
			["Drei Gestalten im Schnee. Geh hin", v.did("sippe_da") > 0, ""],
			["Gib jedem etwas Gebratenes", s.sippe >= 2, "%d/3  Braten %d" % [mini(3, int(s.sippe_satt)), int(s.braten)]],
			["Bau eine Mammuthütte. Leg Knochen, Fell und Ast zusammen", v.did("bau_mammuthuette") > 0, "Knochen %d/8  Felle %d/4  Äste %d/6" % [mini(s.knochen, 8), mini(s.fell, 4), mini(s.ast, 6)]],
			["Mach ein Feuer davor und setz dich mit allen dazu", s.sippe >= 3, ""],
			["Beschützt euch gemeinsam in der Nacht", s.sippe >= 3 and v.did("rudel") > int(s.sippe_start), ""],
			["Erzähl abends am Feuer eine Geschichte", v.did("erzaehlt") > 0, ""]]
	return []

func kapitel() -> void:
	var s: Dictionary = v.s
	if v.did("mammut_da") == 0 and not v.hoehle.drin and mammut.bulle.position.distance_to(g.pos) < 34.0:
		v.count("mammut_da")
		g.hud.say(["Der Boden zittert. Du dachtest, es sei ein Hügel. Dann bewegt er sich.", "Allein mit dem Speer? Nein. Du brauchst eine List."])
	if s.kap == 11 and v.did("ruine") == 0 and g.pos.distance_to(ort) < 8.0:
		v.count("ruine")
		g.hud.say(["Stangen. Altes Gras. Jemand hat hier gewohnt, vor sehr langer Zeit.", "Deine Hände zittern. Nicht nur vor Kälte."])
	if s.kap == 14 and v.did("ahnen") == 0 and v.hoehle.an_wand() and v.hoehle.licht():
		v.count("ahnen")
		g.hud.banner("Ich war hier")
		g.hud.say(["Eine Hand. Rot auf Stein. Sie ist so groß wie deine.", "Feuer. Eine Jagd. Eine schiefe Hütte. Jemand hat sein ganzes Leben hierher gemalt.", "Du hast sie nie gekannt. Du kennst sie."])
	if s.waerme < 0.34 and not _hint.has("kalt") and not v.hoehle.drin:
		_hint.kalt = true
		g.hud.say(["Du spürst die Finger nicht mehr. Feuer, eine Hütte oder dickes Fell. Schnell."])
	elif s.waerme > 0.6:
		_hint.erase("kalt")
	var st := steps()
	if st.is_empty() or not st.all(func(x: Array) -> bool: return x[1]):
		return
	match int(s.kap):
		11: v._open(12, ["Der Stein passt in deine Hand, als wäre er für dich gemacht.", "Aber ein Stein wärmt nicht. Dort draußen ziehen Rentiere. Sie tragen, was du brauchst."])
		12: v._open(13, ["Warm. Zum ersten Mal seit Tagen spürst du deine Zehen.", "Nachts heulen sie. Du brauchst Wände. Und vielleicht einen Freund."])
		13: v._open(14, ["Sie kamen, um ihn zu holen. Er blieb bei dir.", "Er läuft zum Berg und bleibt vor dem schwarzen Loch stehen. Dort riecht es nach etwas sehr Altem."])
		14:
			v._open(15, ["Zwei Hände auf dem Stein. Vierzigtausend Winter liegen zwischen dem ersten Feuer und deinem.", "Draußen zittert der Schnee von den Ästen. Etwas sehr Großes ist unterwegs."])
		15: v._open(16, ["Fleisch für viele Monde, und Knochen, so lang wie du.", "Es ist zu viel für einen allein. Der Geruch zieht weit über den Schnee."])
		16:
			v._open(17, ["Lu ist an deiner Schulter eingeschlafen. Draußen heult der Wind, drinnen brennt das Feuer.", "Das Licht wird länger. Irgendwann taut es."])
			v.panel.choose_dna()

func goal_text() -> String:
	var t: String = KAPITEL[int(v.s.kap)]
	if v.s.kap >= 17:
		return t + "\nJede zweite Nacht kommt das Rudel. Tag %d." % w.day
	for x: Array in steps():
		t += "\n%s %s%s" % ["✓" if x[1] else "•", x[0], "  (%s)" % x[2] if x[2] and not x[1] else ""]
	return t

func wanted() -> Array:
	var s: Dictionary = v.s
	var l := []
	if s.kap == 11 and "erbstueck" in s.funde and s.feuer_gemacht == 0:
		if s.gras < 2: l.append("gras")
		if s.ast < 4: l.append("ast")
	elif s.kap == 12 and not s.kleid:
		if s.schnur + s.gras < 2: l.append("gras")
		if s.nadel == false and s.stein < 1: l.append("stein")
	elif s.kap == 15 and v.did("bau_grube") == 0 or s.kap == 16 and v.did("bau_mammuthuette") == 0:
		if s.ast < 6: l.append("ast")
		if s.gras < 4 and s.kap == 15: l.append("gras")
	elif s.kap == 13 and v.did("bau_huette") == 0:
		if s.gras < 4: l.append("gras")
		if s.ast < 10: l.append("ast")
	return l

func zeichen() -> Array:
	var l := []
	if v.hoehle.drin:
		return l
	if "erbstueck" not in v.s.funde and g.pos.distance_to(ort) > 5.0:
		l.append([ort + Vector3(0, 2.2, 0), "Etwas ragt aus dem Schnee", g.pos.distance_to(ort)])
	if v.s.wolf in [1, 2] and wolf.visible:
		l.append([wolf.position + Vector3(0, 1.0, 0), "Winseln", wolf.position.distance_to(g.pos)])
	return l + mammut.zeichen() + sippe.zeichen()

func ankunft() -> void:
	g.hud.banner("40.000 Jahre später")
	g.hud.say(["Du öffnest die Augen. Alles ist weiß.", "Deine Leute sind weitergezogen, den Herden nach. Du bist im Sturm zurückgeblieben.", "Dieses Tal warst du noch nie. Und doch kennst du jeden Hügel."])

func tick(dt: float) -> void:
	_t += dt
	_tierspuren()
	_wolf(dt)
	mammut.tick(dt)
	sippe.tick(dt)
	for q: Dictionary in v.builds.duplicate(): # auch kleinere Tiere fallen hinein
		if q.art != "grube" or q == mammut._loch:
			continue
		for b: Beast in g.herd + v.pack + v.wild.trupp + [g.leo]:
			if b.visible and b.mode != "tot" and b.position.distance_to(q.pos) < 1.25:
				b.hit(9.0)
				v.killed(b, true)
				v.ruin(q)
				g.hud.info("In deiner Grube liegt Beute.")
				break
