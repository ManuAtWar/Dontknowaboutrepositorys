extends Node3D
## Epoche 3, die ersten Bauern (8000 v. Chr.): Korn, Felder, Zaeune, Hund, Schafe, Wildschweine, Brot und Sturm.
## Kapitel 21 bis 27. Gibt es nur in Epoche 3.

const Stueck := preload("res://scripts/stueck.gd")
const KAPITEL := {21: "Kapitel 1: Das grüne Tal", 22: "Kapitel 2: Die Saat", 23: "Kapitel 3: Was nachts kommt", 24: "Kapitel 4: Der erste Hund", 25: "Kapitel 5: Brot", 26: "Kapitel 6: Der Sturm", 27: "Das Dorf gehört euch"}
const LEUTE := [
	{"name": "Asa", "modell": "res://assets/figur/pelz/ina.gltf", "ton": Color(1.30, 1.10, 0.88), "gross": 0.95, "dank": "Asa kaut lange. Dann bricht sie das Brot und gibt dir die Hälfte zurück."},
	{"name": "Jorn", "modell": Human.MODEL, "ton": Color(0.80, 0.68, 0.55), "gross": 1.04, "dank": "Jorn riecht erst daran. Dann ist es weg, und er sieht dich an, als hättest du gezaubert."},
	{"name": "Mio", "modell": "res://assets/figur/pelz/lu.gltf", "ton": Color(1.45, 1.30, 1.10), "gross": 0.70, "dank": "Mio versteckt ein Stück für den Hund. Der Hund weiß es längst."}]
const FELD := Vector2(2.6, 1.9)        ## halbe Breite und Tiefe eines Ackers
const REIFE := 30.0                    ## Stunden von der Saat bis zur Ernte
const HERDE := 4

var v: Survival
var g: Node
var w: World
var stueck: Stueck
var ort := Vector3.ZERO                ## Platz der drei
var leute: Array[Dictionary] = []
var schafe: Array[Dictionary] = []     ## node, st: wild, folgt, daheim
var hund: Beast
var schweine: Array[Beast] = []
var ueberfall := false
var sturm := 0.0                       ## so viele Sekunden tobt er noch
var _zelt: Node3D
var _uhr := -1.0
var _boe := 0.0
var _plan := 0                         ## Tag des letzten Ueberfalls
var _bell := 0.0
var _biss := 0.0
var _satt := 0.0
var _ramm := {}
var _stiess := {}                      ## hat gerade zugestossen und laesst danach vom Menschen ab
var _scheu := {}                       ## wie oft die Fackel ein Wildschwein schon verscheucht hat
var _hint := {}
var _loch_t := 0.0
var _korn: Mesh
var _wind := 1.0

# ---------------------------------------------------------------- Zeitsprung
static func anfang(n: Dictionary) -> void:
	n.epoche = 3
	n.kap = 21
	n.stufe = 6
	n.wasser = 0.60
	n.nahrung = 0.62
	n.waerme = 0.85
	n.alt = {"bilder": ["hand", "feuer", "jagd", "huette", "rudel"], "wo": []}

static func erbe(alt: Dictionary, dna: Array) -> Dictionary:
	var n: Dictionary = load("res://scripts/main.gd").fresh()
	anfang(n)
	n.dna = dna.slice(0, 3)
	n.alt = alt
	return n

func setup(s: Survival) -> void:
	v = s
	g = s.g
	w = g.world
	stueck = Stueck.new()
	add_child(stueck)
	stueck.setup(s)
	_korn = _halme()
	hund = _tier("hund", true)
	hund.visible = false
	hund.mode = "weg"
	for i in HERDE:
		schafe.append({"node": _tier("schaf", false), "st": "wild", "heim": Vector3.ZERO, "wolle": 0})
	for i in 3:
		var b := _tier("schwein", false)
		b.visible = false
		b.mode = "weg"
		schweine.append(b)

func _tier(k: String, cat: bool) -> Beast:
	var b := Beast.new()
	add_child(b)
	b.kind = k
	b.setup(cat, w, Vector3(172, 0, 150))
	w.breaks.bodies.append(b)
	return b

func reset() -> void:
	stueck.reset()
	for p in leute:
		p.node.queue_free()
	leute.clear()
	w.kahl.clear()
	w.kahl_zeigen()
	hund.visible = false
	hund.mode = "weg"
	for b in schweine:
		b.visible = false
		b.mode = "weg"
	ueberfall = false
	sturm = 0.0
	_uhr = -1.0
	_plan = 0
	_satt = 0.0
	_ramm.clear()
	_hint.clear()

func aufstellen() -> void:
	ort = _platz(Vector3(-22, 0, 74), 2.5)
	if _zelt:
		_zelt.queue_free()
	_zelt = Node3D.new()
	add_child(_zelt)
	var h := Bauten.build("huette", w)
	_zelt.add_child(h)
	_zelt.position = ort
	_zelt.rotation.y = 0.5
	for p in leute:
		p.node.queue_free()
	leute.clear()
	for i in 3:
		var q: Dictionary = LEUTE[i]
		var a := 0.5 + (i - 1) * 0.7
		var m := v._person(ort + Vector3(sin(a), 0, cos(a)) * 3.1, q.ton, q.modell)
		m.scale = Vector3.ONE * q.gross
		m.wear(["kleid"], w)
		m.rotation.y = a
		leute.append({"node": m, "tut": "wartet", "t": randf_range(1, 5), "ziel": m.position, "an": 0.0, "heim": m.position})
	var d: Array = v.s.schafe
	for i in HERDE:
		var q := schafe[i]
		var b: Beast = q.node
		b.revive()
		if i < d.size():
			q.st = "daheim"
			q.heim = w.ground(Vector3(d[i][0], 0, d[i][1]))
			q.wolle = int(d[i][2])
			b.position = q.heim
		else:
			q.st = "wild"
			b.position = _platz(Vector3(-4 + i * 2.2, 0, 112 + (i % 2) * 3.0), 0.8)
		b.home = b.position
		b.goal = b.position
	_hund_da()

func _platz(p: Vector3, r: float) -> Vector3:
	for i in 700: # trockener, ebener Platz so nah wie moeglich
		var q := p + Vector3(cos(i * 0.7), 0, sin(i * 0.7)) * i * 0.10
		if w.river_dist(q.x, q.z) > 4.0 and w.normal(q.x, q.z).y > 0.93 and w.inside(q, 205.0) and w.push_out(q, r) == q:
			return w.ground(q)
	return w.ground(p)

func _platz_um(p: Vector3, r0: float, r1: float) -> Vector3:
	for i in 60:
		var a := randf() * TAU
		var q := p + Vector3(cos(a), 0, sin(a)) * randf_range(r0, r1)
		if w.river_dist(q.x, q.z) > 3.0 and w.inside(q, 210.0) and w.normal(q.x, q.z).y > 0.88 and w.push_out(q, 0.7) == q:
			return w.ground(q)
	return w.ground(p)

# ---------------------------------------------------------------- Acker
## Ein Buschel Getreide: Halme mit Blaettern, oben begrannte Aehren. UV.x = 1 an der Aehre, Alpha = Hoehe
func _halme() -> Mesh:
	var st := MeshTools.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	st.set_smooth_group(0)
	var band := func(a: Vector3, b: Vector3, br0: float, br1: float, c: Color, u: float) -> void:
		var x := Vector3(cos(rng.randf() * TAU), 0, sin(rng.randf() * TAU)).normalized()
		for q: Array in [[a - x * br0, a], [b - x * br1, b], [b + x * br1, b], [a - x * br0, a], [b + x * br1, b], [a + x * br0, a]]:
			c.a = clampf((q[1] as Vector3).y / 0.95, 0.0, 1.0)
			st.set_color(c)
			st.set_uv(Vector2(u, 0))
			st.add_vertex(q[0])
	for i in 9:
		var o := Vector3(rng.randfn() * 0.055, 0, rng.randfn() * 0.055)
		var h := rng.randf_range(0.68, 0.86)
		var k := o + Vector3(rng.randfn() * 0.05, h, rng.randfn() * 0.05)
		var c := Color.WHITE * rng.randf_range(0.8, 1.15)
		band.call(o, k, 0.006, 0.004, c, 0.0)
		var l := o.lerp(k, rng.randf_range(0.3, 0.7))
		band.call(l, l + Vector3(rng.randfn() * 0.10, 0.10, rng.randfn() * 0.10), 0.009, 0.001, c * 0.85, 0.0)
		var spitze := k + (k - o).normalized() * 0.10 + Vector3(rng.randfn() * 0.02, -0.01, rng.randfn() * 0.02)
		band.call(k, spitze, 0.013, 0.009, c, 1.0)
		band.call(k, spitze, 0.013, 0.009, c, 1.0)
		for n in 4: # Grannen
			band.call(k.lerp(spitze, n / 4.0), spitze + Vector3(rng.randfn() * 0.030, 0.07, rng.randfn() * 0.030), 0.0022, 0.0006, c, 1.0)
	return st.commit()

static func acker_vorschau() -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(FELD.x * 2, 0.25, FELD.y * 2)
	m.mesh = b
	n.add_child(m)
	return n

## stand: [Wuchs, gejaetet]; Wuchs unter 0 heisst brach
func acker(p: Vector3, rot: float, stand: Array) -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	n.position = w.ground(p)
	n.rotation.y = rot
	var hoch := func(x: float, z: float) -> float:
		var q := n.to_global(Vector3(x, 0, z))
		return w.height(q.x, q.z) - n.position.y
	var nz := FastNoiseLite.new()
	nz.seed = int(absf(p.x * 7.0 + p.z))
	nz.frequency = 2.6
	var st := MeshTools.begin()
	var punkt := func(iu: int, iv: int) -> void: # Furchen laengs, der Rand verlaeuft im Boden
		var x := lerpf(-FELD.x - 0.15, FELD.x + 0.15, iu / 40.0) + 0.10 * nz.get_noise_2d(iv * 0.35, iu * 0.1)
		var z := lerpf(-FELD.y - 0.15, FELD.y + 0.15, iv / 60.0)
		var rand := clampf(minf(FELD.x + 0.15 - absf(x), FELD.y + 0.15 - absf(z)) / 0.45 + 0.5 * nz.get_noise_2d(x * 0.9 + 9.0, z * 0.9), 0.0, 1.0)
		var f := cos(z / 0.38 * TAU) * 0.5 + 0.5
		var y: float = hoch.call(x, z) - 0.10 + rand * (0.11 + 0.075 * f + 0.035 * nz.get_noise_2d(x * 2.0, z * 2.0))
		var c := Color(0.25, 0.165, 0.10).lerp(Color(0.40, 0.285, 0.185), f * 0.6 + 0.3 * nz.get_noise_2d(x * 5.0, z * 5.0))
		c.a = 1.0
		st.set_color(c)
		st.add_vertex(Vector3(x, y, z))
	for iu in 40:
		for iv in 60:
			for e: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				punkt.call(iu + e[0], iv + e[1])
	var erde := MeshInstance3D.new()
	erde.mesh = MeshTools.done(st, w.vcol)
	n.add_child(erde)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/korn.gdshader")
	mat.set_shader_parameter("noise", w.noise_tex)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _korn
	var lagen: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for r in 10:
		for i in 26:
			var x := lerpf(-FELD.x + 0.15, FELD.x - 0.15, i / 25.0) + rng.randfn() * 0.04
			var z := (r - 4.5) * 0.38 + rng.randfn() * 0.03
			lagen.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.85, 1.2)), Vector3(x, hoch.call(x, z) + 0.03, z)))
	mm.instance_count = lagen.size()
	for i in lagen.size():
		mm.set_instance_transform(i, lagen[i])
	var halme := MultiMeshInstance3D.new()
	halme.multimesh = mm
	halme.material_override = mat
	n.add_child(halme)
	var kraut := MeshInstance3D.new() # Unkraut zwischen den Reihen
	st = MeshTools.begin()
	var blobs := []
	for i in 26:
		var x := rng.randf_range(-FELD.x + 0.2, FELD.x - 0.2)
		var z := (rng.randi_range(-4, 4)) * 0.38
		blobs.append([Vector3(x, hoch.call(x, z) + 0.10, z), Vector3(0.15, 0.10, 0.15)])
	MeshTools.leaf_cloud(st, blobs, 9, 0.10, Color(0.13, 0.22, 0.07), Color(0.30, 0.44, 0.14), rng)
	kraut.mesh = MeshTools.done(st, w.leaf_mats[0])
	n.add_child(kraut)
	var b := {"art": "acker", "node": n, "pos": n.position, "rot": rot, "hp": 1.0, "full": 1.0, "blocks": [], "schief": false, "wuchs": 0.0, "rein": false, "mat": mat, "halme": halme, "kraut": kraut, "schon": false}
	if stand.size() >= 2:
		b.wuchs = float(stand[0])
		b.rein = bool(stand[1])
	_acker_zeigen(b)
	return b

func _acker_zeigen(b: Dictionary) -> void:
	b.mat.set_shader_parameter("wuchs", maxf(b.wuchs, 0.0))
	b.mat.set_shader_parameter("sturm", clampf(sturm, 0.0, 1.0))
	b.halme.visible = b.wuchs > 0.02
	b.kraut.visible = unkraut(b)

func unkraut(b: Dictionary) -> bool:
	return not b.rein and b.wuchs > 0.30 and b.wuchs < 0.98

func kahl() -> void: ## Gras aus Aeckern und Haeusern nehmen
	w.kahl.clear()
	for b in v.builds:
		if b.art == "acker":
			w.kahl.append([b.pos.x, b.pos.z, FELD.x, FELD.y, b.rot])
		elif b.art == "bauernhaus":
			w.kahl.append([b.pos.x, b.pos.z, Stueck.HX, Stueck.HZ, b.rot])
	w.kahl_zeigen()

func _felder() -> Array:
	return v.builds.filter(func(b: Dictionary) -> bool: return b.art == "acker")

func _auf(b: Dictionary, p: Vector3, rand := 0.5) -> bool:
	var q: Vector3 = (b.node as Node3D).to_local(p)
	return absf(q.x) < FELD.x + rand and absf(q.z) < FELD.y + rand

func _wachsen() -> void:
	var jetzt: float = w.day * 24.0 + w.hour
	var h := clampf(jetzt - _uhr, 0.0, 2.0) if _uhr >= 0.0 else 0.0
	_uhr = jetzt
	for b: Dictionary in _felder():
		if b.wuchs >= 0.0 and b.wuchs < 1.0:
			b.wuchs = minf(1.0, b.wuchs + h / REIFE * (1.0 + 0.6 * v.rain) * (0.4 if unkraut(b) else 1.0))
			if b.wuchs >= 1.0 and not b.schon:
				b.schon = true
				g.hud.say(["Das Feld ist golden. Jetzt ernten, bevor es jemand anderes tut."])
		_acker_zeigen(b)

# ---------------------------------------------------------------- Umzaeunt?
## Wie viele Zaunstuecke stehen rund um einen Ort, und wie viele Loecher haben sie?
func gehege(p: Vector3, r := 7.5) -> Array:
	var n := 0
	var loch := 0
	for b in v.builds:
		if b.art in ["zaun", "tor"] and b.pos.distance_to(p) < r:
			n += 1
			loch += int(stueck.schaden(b) > 0.0 or b.offen)
	return [n, loch]

func _zaeune() -> int:
	return v.builds.filter(func(b: Dictionary) -> bool: return b.art in ["zaun", "tor"]).size()

func loecher() -> int:
	var n := 0
	for b in v.builds:
		if b.has("teile"):
			for t: Dictionary in b.teile:
				n += int(not stueck.heil(t))
	return n

# ---------------------------------------------------------------- Handgriffe
func find() -> Dictionary:
	var s: Dictionary = v.s
	var p: Vector3 = g.pos
	if v.hoehle.drin:
		return {}
	if s.hund in [1, 2] and _satt <= 0.0 and hund.visible and hund.position.distance_to(p) < 2.8:
		return {"art": "welpe", "pos": hund.position, "text": "E  Fleisch hinlegen"}
	for i in leute.size():
		var m: Human = leute[i].node
		if m.position.distance_to(p) < 2.2:
			if v.did("dorf") == 0:
				return {"art": "gruss", "pos": m.position + Vector3(0, 0.3, 0), "text": "E  Hand heben"}
			if s.kap >= 25 and s.brot > 0 and i not in s.gegeben:
				return {"art": "geben", "wer": i, "pos": m.position + Vector3(0, 0.3, 0), "text": "E  %s Brot geben" % LEUTE[i].name}
	for b: Beast in schweine:
		if b.mode == "tot" and b.visible and b.fresh_kill and b.position.distance_to(p) < 1.9:
			return {"art": "beute", "node": b, "pos": b.position}
	for q in schafe:
		var b: Beast = q.node
		if b.mode == "tot":
			if b.visible and b.fresh_kill and b.position.distance_to(p) < 1.9:
				return {"art": "beute", "node": b, "pos": b.position}
			continue
		if b.position.distance_to(p) < 2.6:
			if q.st == "wild" and s.korn > 0 and s.kap >= 24:
				return {"art": "locken", "schaf": q, "pos": b.position, "text": "E  Korn hinhalten"}
			if q.st == "folgt" and gehege(b.position)[0] >= 4:
				return {"art": "lassen", "schaf": q, "pos": b.position, "text": "E  Hier bleibt das Schaf"}
			if q.st == "daheim" and q.wolle < w.day:
				return {"art": "scheren", "schaf": q, "pos": b.position, "text": "E  Wolle zupfen und melken"}
	var l := stueck.luecke(p, 1.9)
	if not l.is_empty():
		var t: Dictionary = l[1]
		var k: Array = Stueck.KOSTEN[t.art]
		return {"art": "flicken", "bau": l[0], "teil": t, "pos": Vector3(t.pos.x, p.y + 0.6, t.pos.z), "text": "E  %s flicken  (%d %s, du hast %d)" % [Stueck.NAME[t.art], k[1], Survival.DINGE[k[0]], s[k[0]]]}
	for b in v.builds:
		if b.art == "tor" and b.pos.distance_to(p) < 1.6:
			return {"art": "tor", "bau": b, "pos": b.pos, "text": "E  Tor %s" % ("schließen" if b.offen else "öffnen")}
		if b.art == "mahlstein" and b.pos.distance_to(p) < 1.7 and s.korn >= 2:
			return {"art": "mahlen", "pos": b.pos, "text": "E  Korn mahlen  (%d)" % s.korn}
	if s.mehl > 0 and g.near_fire(2.4):
		return {"art": "backen", "pos": g.near_fire(2.4).position, "text": "E  Fladen backen  (%d Mehl)" % s.mehl}
	for b: Dictionary in _felder():
		if _auf(b, p):
			if b.wuchs < 0.0:
				return {"art": "saeen", "bau": b, "text": "E  Neu säen  (3 Korn, du hast %d)" % s.korn}
			if b.wuchs >= 1.0:
				return {"art": "ernten", "bau": b, "text": "E  Ernten"}
			if unkraut(b):
				return {"art": "jaeten", "bau": b, "text": "E  Unkraut jäten"}
	return {}

func begin(t: Dictionary) -> bool:
	var s: Dictionary = v.s
	match t.art:
		"welpe":
			if s.fleisch + s.braten < 1:
				g.hud.info("Er riecht an deiner Hand. Er hat Hunger. Du brauchst Fleisch.")
			else:
				g._begin("fuettern", 2.0)
		"gruss": g._begin("gruss", 1.2)
		"geben": g._begin("geben", 1.4)
		"locken": g._begin("locken", 1.6)
		"lassen":
			_daheim(t.schaf)
		"scheren": g._begin("scheren", 2.6)
		"flicken":
			var k: Array = Stueck.KOSTEN[t.teil.art]
			if s[k[0]] < k[1]:
				g.hud.info("Dafür brauchst du: %s." % Survival.DINGE[k[0]])
			else:
				g._begin("flicken", 1.5 - 0.2 * v.lvl("bauen"))
		"tor":
			stueck.tor(t.bau)
			g._play("knarren", -8, 1.3)
			if not t.bau.offen:
				g.pos = w.ground(w.push_out(g.pos, 0.28))
		"mahlen": g._begin("mahlen", 3.2)
		"backen": g._begin("backen", 3.0)
		"saeen":
			if s.korn < 3:
				g.hud.info("Zum Säen brauchst du 3 Korn. Iss nicht alles auf.")
			else:
				g._begin("saeen", 3.0)
		"ernten": g._begin("ernten", 2.6 if s.sichel else 4.6)
		"jaeten": g._begin("jaeten", 3.2)
		_: return false
	return true

func finish(was: String) -> void:
	var s: Dictionary = v.s
	var t: Dictionary = g.target
	match was:
		"fuettern":
			s["fleisch" if s.fleisch > 0 else "braten"] -= 1
			s.hund += 1
			_satt = 8.0
			hund.mode = "frisst"
			if s.hund == 2:
				g.hud.say(["Er frisst, ohne dich aus den Augen zu lassen. Sein Schwanz zuckt einmal.", "Er ist kein Wolf mehr. Aber er weiß noch nicht, was er sonst ist."])
			else:
				v.count("hund")
				g._play("bellen", -2)
				g.hud.banner("Der erste Hund")
				g.hud.say(["Irgendwo in ihm läuft der junge Wolf aus dem Schnee, zweihundert Leben her.", "Er legt sich quer vor dein Feuer. Als hätte er das schon immer getan."])
			g.save_game()
		"gruss":
			v.count("dorf")
			g.hud.say(["Drei Menschen. Sie haben keine Angst. Sie haben Hunger.", "Die Frau zeigt auf sich: „Asa.“ Auf den Mann: „Jorn.“ Auf das Kind: „Mio.“", "In ihrer Hand liegt Gras. Nein. Körner. Sie legt eines in die Erde und wartet, ob du verstehst."])
			g.save_game()
		"geben":
			s.brot -= 1
			s.gegeben.append(t.wer)
			g._play("nehmen", -4, 1.1)
			g.hud.say([LEUTE[t.wer].dank])
		"locken":
			s.korn -= 1
			t.schaf.st = "folgt"
			g._play("schaf%d" % (randi() % 2), -4)
			v.learn("schleichen", 0.5)
			g.hud.info("Es folgt dem Korn in deiner Hand. Führ es hinter deinen Zaun.")
		"scheren":
			t.schaf.wolle = w.day
			v.give("fell")
			s.nahrung = minf(1.0, s.nahrung + 0.14)
			s.wasser = minf(1.0, s.wasser + 0.10)
			v.count("wolle")
			v.learn("sammeln", 1.0)
			g._play("schaf%d" % (randi() % 2), -6)
			g.hud.info("Wolle für ein Fell (%d) und ein Schluck warme Milch. Morgen wieder." % s.fell)
			_schafe_merken()
		"flicken":
			var k: Array = Stueck.KOSTEN[t.teil.art]
			s[k[0]] -= k[1]
			stueck.flicken(t.bau, t.teil)
			v.count("geflickt")
			v.learn("bauen", 0.6)
			g._play("bauen", -4, 1.2)
			var n := loecher()
			g.hud.info("Geflickt. %s" % ("Alles ist wieder ganz." if n == 0 else "Noch %d kaputte Stelle%s." % [n, "" if n == 1 else "n"]))
		"mahlen":
			s.korn -= 2
			v.give("mehl")
			v.count("gemahlen")
			g.hud.info("Mehl (%d). Am Feuer wird daraus Brot." % s.mehl)
		"backen":
			s.mehl -= 1
			if v.botch("feuer"):
				g.hud.info("Außen Kohle, innen Brei. Mio lacht.")
			else:
				v.give("brot")
				v.count("gebacken")
				g._play("nehmen", -4, 0.9)
				g.hud.info("Es duftet, wie noch nie etwas geduftet hat. Brot (%d)" % s.brot)
		"saeen":
			s.korn -= 3
			t.bau.wuchs = 0.0
			t.bau.rein = false
			t.bau.schon = false
			v.count("gesaet")
			v.learn("sammeln", 1.0)
			g.hud.info("Gesät. Regen hilft. Unkraut nicht.")
		"jaeten":
			t.bau.rein = true
			v.count("gejaetet")
			v.learn("sammeln", 1.5)
			g._play("laub", -4)
			g.hud.info("Sauber. Jetzt wächst nur noch, was wachsen soll.")
		"ernten":
			var n := (9 if s.sichel else 6) + int(v.lvl("sammeln") / 2.0)
			t.bau.wuchs = -1.0
			v.give("korn", n)
			v.give("gras", 2)
			v.count("geerntet")
			v.learn("sammeln", 2.0)
			g._play("sichel" if s.sichel else "laub", -2)
			g.hud.info("%d Korn und Stroh. %s" % [n, "" if s.sichel else "Mit einer Sichel ginge es schneller: Knochen und Stein."])
			g.save_game()
	_acker_neu()

func _acker_neu() -> void:
	for b: Dictionary in _felder():
		_acker_zeigen(b)

func befehl() -> void:
	if v.s.hund < 3:
		return
	v.s.hund = 4 if v.s.hund == 3 else 3
	g.hud.info("Der Hund bleibt hier und wacht." if v.s.hund == 4 else "Der Hund kommt mit.")
	hund.home = hund.position
	g._play("bellen", -8, 1.1)

## Der Schlag geht ins Bauwerk
func schlag() -> bool:
	var d := Vector3(-sin(g.look.x), 0, -cos(g.look.x))
	var q := stueck.ziel(g.pos, d, 1.5)
	if q.is_empty():
		return false
	stueck.treffen(q[0], q[1], 0.45 if v.s.waffe == "axt" else 0.28, d)
	return true

# ---------------------------------------------------------------- Schafe
func _daheim(q: Dictionary) -> void:
	q.st = "daheim"
	q.heim = q.node.position
	q.wolle = w.day
	v.count("schaf")
	_schafe_merken()
	g._play("schaf%d" % (randi() % 2), -4)
	g.hud.info("Es schnuppert am Zaun und beginnt zu fressen. Mach das Tor zu, wenn du gehst.")
	g.save_game()

func _schafe_merken() -> void:
	schafe.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.st == "daheim" and b.st != "daheim")
	v.s.schafe = schafe.filter(func(q: Dictionary) -> bool: return q.st == "daheim").map(func(q: Dictionary) -> Array: return [q.heim.x, q.heim.z, q.wolle])

func zahm() -> int:
	return schafe.filter(func(q: Dictionary) -> bool: return q.st == "daheim" and q.node.mode != "tot").size()

func _schafe(dt: float) -> void:
	for q in schafe:
		var b: Beast = q.node
		var d: float = b.position.distance_to(g.pos)
		if b.mode == "tot":
			if q.st == "daheim":
				q.st = "wild"
				_schafe_merken()
			b.graze(dt, g.pos, -1.0)
			continue
		if g.busy == "locken" and g.target.get("schaf") == q and b.mode != "flucht": # es steht und schnuppert am Korn
			b.look = g.pos
			b.toward(b.position, 0.0, dt)
			b.tick(dt)
			continue
		if b.mode == "flucht" or q.st == "wild":
			var laut: float = v.loud(smoothstep(1.5, 5.0, g.vel.length()))
			b.graze(dt, g.pos, minf(laut, -0.68) if v.s.korn > 0 and g.vel.length() < 2.2 else laut) # Korn in der Hand macht mutig
			if q.st == "folgt" and b.mode == "flucht":
				q.st = "wild"
			continue
		if q.st == "folgt":
			b.mode = "ruhe"
			b.look = g.pos
			if d > 40.0:
				q.st = "wild"
				b.home = b.position
			b.toward(g.pos if d > 1.9 else b.position, 4.6 if d > 7.0 else 1.7, dt)
			if randf() < dt * 0.10:
				g._play("schaf%d" % (randi() % 2), -12)
		else:
			b.mode = "ruhe"
			b.timer -= dt
			if b.timer < 0.0:
				b.timer = randf_range(4.0, 12.0)
				b.goal = q.heim + Vector3(randf_range(-1.8, 1.8), 0, randf_range(-1.8, 1.8))
				if randf() < 0.3 and d < 25.0:
					g._play("schaf%d" % (randi() % 2), -12 - d * 0.5)
			b.toward(b.goal, 0.9, dt)
		b.tick(dt)
	# Ein Loch im Zaun bleibt nicht folgenlos
	_loch_t = _loch_t + dt if schafe.any(func(q: Dictionary) -> bool: return q.st == "daheim" and _offen(q)) else 0.0
	if _loch_t > 150.0 and not ueberfall:
		_loch_t = 0.0
		for q in schafe:
			if q.st == "daheim" and _offen(q):
				q.st = "wild"
				q.node.home = _platz_um(q.heim, 14.0, 22.0)
				q.node.goal = q.node.home
				_schafe_merken()
				g._play("schaf0", -4)
				g.hud.say(["Ein Schaf ist durch das Loch im Zaun entwischt. Korn lockt es zurück."])
				break

func _offen(q: Dictionary) -> bool:
	var z := gehege(q.heim)
	return z[1] > 0 or z[0] < 4

# ---------------------------------------------------------------- Hund
func _hund_da() -> void:
	if v.s.hund < 1:
		return
	hund.revive()
	hund.position = _platz_um(g.pos, 22.0, 30.0) if v.s.hund < 3 else _platz_um(g.pos, 2.5, 4.0)
	hund.home = hund.position
	hund.mode = "ruhe"

func _hund(dt: float) -> void:
	var s: Dictionary = v.s
	if s.hund == 0 and s.kap == 24 and not v.hoehle.drin:
		s.hund = 1
		_hund_da()
		g.hud.say(["Zwischen den Bäumen sitzt ein Wolf. Nein. Zu klein, und die Ohren hängen.", "Er sieht nicht dich an. Er sieht dein Feuer an."])
	if s.hund < 1:
		return
	if v.hoehle.drin:
		hund.visible = false
		return
	if not hund.visible:
		_hund_da()
	if hund.mode == "tot": # schwer verletzt, aber zaeh
		hund.timer -= dt
		if hund.timer < 90.0:
			hund.revive()
			hund.life = 0.4
			g.hud.info("Der Hund steht wieder auf und schüttelt sich.")
		hund.tick(dt)
		return
	var d := hund.position.distance_to(g.pos)
	hund.look = g.pos + Vector3(0, 1.0, 0) if d < 14.0 else Vector3.INF
	hund.life = minf(hund.full, hund.life + dt * 0.01)
	_satt = maxf(0.0, _satt - dt)
	_bell -= dt
	_biss -= dt
	if _satt > 0.0:
		hund.mode = "frisst"
		hund.toward(hund.position, 0.0, dt)
		hund.tick(dt)
		return
	if s.hund < 3: # haelt Abstand, laeuft aber nicht weg
		if d > 120.0:
			_hund_da()
		hund.mode = "folgt"
		var hin := hund.position
		if d > 16.0:
			hin = g.pos
		elif d < 4.5 and g.vel.length() > 2.4:
			hin = hund.position + (hund.position - g.pos)
		hund.toward(hin, 1.8 if d > 16.0 else 2.6, dt)
		hund.tick(dt)
		return
	if s.hund == 3 and d > 75.0:
		_hund_da()
		return
	var ziel: Node3D = null
	var bd := 16.0
	for f in v.foes():
		if f is Beast and (f in g.herd and (f as Beast).life >= (f as Beast).full or _ist_schaf(f)):
			continue
		var weit: float = f.position.distance_to(hund.position)
		if weit < bd:
			bd = weit
			ziel = f
	if ziel and hund.life > 0.15:
		if _bell < 0.0:
			_bell = randf_range(2.2, 4.0)
			g._play("bellen", -5 - d * 0.15)
		hund.mode = "angriff"
		hund.toward(ziel.position, 8.0, dt)
		if bd < 1.5 and _biss <= 0.0:
			_biss = 1.4
			v.hurt(ziel, 0.12, true)
			v.count("hund_biss")
	elif g.sleeping and d < 3.0:
		hund.mode = "schlaf"
	else:
		hund.mode = "folgt"
		var hin: Vector3 = hund.home if s.hund == 4 else g.pos - Vector3(sin(g.yaw + 0.7), 0, cos(g.yaw + 0.7)) * 1.8
		var weit := hund.position.distance_to(hin)
		hund.toward(hin if weit > 1.6 else hund.position, 6.4 if weit > 9.0 else (3.6 if weit > 5.0 else 1.6), dt)
	hund.tick(dt)

func _ist_schaf(f: Node3D) -> bool:
	return schafe.any(func(q: Dictionary) -> bool: return q.node == f)

# ---------------------------------------------------------------- Wildschweine
func feinde() -> Array[Node3D]:
	var l: Array[Node3D] = []
	for b in schweine:
		if b.visible and b.mode not in ["tot", "weg"]:
			l.append(b)
	for q in schafe:
		if q.node.visible and q.node.mode != "tot" and q.st == "wild":
			l.append(q.node)
	return l

func ziel_acker() -> Dictionary:
	var best := {}
	var bd := 90.0
	for b: Dictionary in _felder():
		if b.wuchs > 0.05 and b.pos.distance_to(g.pos) < bd:
			bd = b.pos.distance_to(g.pos)
			best = b
	return best

func kommen() -> void:
	var f := ziel_acker()
	if f.is_empty():
		return
	ueberfall = true
	_scheu.clear()
	_stiess.clear()
	_plan = w.day
	_ramm.clear()
	var o := _platz_um(f.pos, 30.0, 38.0)
	for i in schweine.size():
		var b := schweine[i]
		b.revive()
		b.position = _platz_um(o, 0.5, 4.0)
		b.home = b.position
		b.mode = "lauern"
		b.timer = 0.0
	g._play("schwein", -3)
	g.hud.banner("Wildschweine!")
	g.hud.say(["Der Hund hebt den Kopf und knurrt. Im Dunkel grunzt es." if v.s.hund >= 3 else "Es grunzt im Dunkel. Äste knacken. Sie riechen dein Feld."])
	if g.sleeping:
		g._wake("Grunzen und brechendes Holz.")

func _schweine(dt: float) -> void:
	if not ueberfall:
		var nacht: bool = w.hour > 21.0 and w.hour < 23.5
		if nacht and _plan != w.day and v.siege == "" and sturm <= 0.0 and not v.hoehle.drin and (v.s.kap == 23 or v.s.kap > 23 and w.day % 3 == 1):
			kommen()
		for b in schweine:
			if b.visible and b.mode == "tot":
				b.tick(dt)
				if not b.fresh_kill:
					b.visible = false
		return
	var feld := ziel_acker()
	var da := 0
	for b in schweine:
		if not b.visible:
			continue
		if b.mode == "tot":
			b.tick(dt)
			continue
		var d := b.position.distance_to(g.pos)
		b.timer -= dt
		if b.mode == "flucht":
			b.toward(b.position + (b.position - g.pos) * Vector3(1, 0, 1), 7.2, dt)
			if b.timer < 0.0:
				if b.life < b.full * 0.55 or d > 45.0:
					if d > 32.0:
						b.visible = false
						b.mode = "weg"
				elif _stiess.has(b) or _scheu.get(b, 0) % 2 == 1: # zugestossen oder nur ausgewichen: naechster Versuch am Zaun
					_stiess.erase(b)
					b.mode = "lauern"
				else: # wuetend kommt es zurueck
					b.mode = "angriff"
					b.timer = 6.0
		elif b.mode == "angriff":
			da += 1
			g.fear = maxf(g.fear, 0.8)
			b.toward(g.pos, 6.4, dt)
			if d < 1.3:
				v.wound(0.14, b.position)
				_stiess[b] = true
				g._play("schwein", -2, 1.2)
				b.mode = "flucht"
				b.timer = 2.0
			elif b.timer < 0.0:
				b.mode = "lauern"
		elif feld.is_empty():
			b.mode = "flucht"
			b.timer = 0.0
			b.life = minf(b.life, b.full * 0.5)
		else:
			da += 1
			if d < 3.6 and v.s.waffe == "fackel" and v.s.glut > 0: # Feuer scheucht, aber erst beim dritten Mal gibt es auf
				_scheu[b] = int(_scheu.get(b, 0)) + 1
				b.mode = "flucht"
				b.timer = 2.4
				g._play("schwein", -6, 1.25)
				if _scheu[b] >= 3:
					b.life = minf(b.life, b.full * 0.5)
					v.count("vertrieben")
			elif _auf(feld, b.position, -0.3):
				b.mode = "frisst"
				b.toward(b.position, 0.0, dt)
				feld.wuchs = maxf(0.06, feld.wuchs - dt * 0.006)
				if not _hint.has("frisst"):
					_hint.frisst = true
					g.hud.say(["Sie sind im Feld! Vertreib sie, mit Speer oder Fackel."])
			else:
				b.mode = "lauern"
				var vor := b.position
				b.toward(feld.pos, 3.4, dt)
				var kam: float = vor.distance_to(feld.pos) - b.position.distance_to(feld.pos) # naeher gekommen, nicht nur am Zaun entlang
				var halt := stueck.naechstes(b.position, 1.15, ["zaun", "tor"])
				if not halt.is_empty() and kam < 1.7 * dt or not halt.is_empty() and _ramm.has(b):
					_ramm[b] = float(_ramm.get(b, 0.6)) - dt
					if _ramm[b] < 0.0: # Anlauf und Stoss
						_ramm[b] = 1.25
						stueck.treffen(halt[0], halt[1], 0.34, (feld.pos - b.position).normalized())
						v.count("gerammt")
				elif halt.is_empty():
					_ramm.erase(b)
		if randf() < dt * 0.12:
			g._play("schwein", -8 - d * 0.35, 1.0)
		b.look = Vector3.INF
		b.tick(dt)
	if da == 0 and schweine.all(func(b: Beast) -> bool: return not b.visible or b.mode in ["tot", "weg", "flucht"] and (b.mode == "tot" or b.life < b.full * 0.56)) or w.hour > 5.0 and w.hour < 12.0:
		ueberfall = false
		for b in schweine:
			if b.mode != "tot":
				b.visible = false
				b.mode = "weg"
		v.count("schweine")
		var n := loecher()
		g.hud.say(["Ruhe. Im Zaun klaffen %d Löcher." % n if n > 1 else ("Ruhe. Ein Stück Zaun ist hin." if n == 1 else "Ruhe. Der Zaun hat gehalten.")])
		g.save_game()

## Wer am Zaun haengen bleibt, beisst und drueckt sich durch
func _woelfe(dt: float) -> void:
	for b in v.pack:
		if b.visible and b.mode == "angriff" and b.vel > 1.0:
			var halt := stueck.naechstes(b.position, 0.95, Stueck.ARTEN)
			if halt.is_empty():
				continue
			_ramm[b] = float(_ramm.get(b, 0.4)) - dt
			if _ramm[b] < 0.0:
				_ramm[b] = 1.0
				stueck.treffen(halt[0], halt[1], 0.22, ((g.pos as Vector3) - b.position).normalized())

func rudelnacht(day: int) -> bool:
	return v.s.kap >= 25 and day % 3 == 0 and sturm <= 0.0

# ---------------------------------------------------------------- Sturm
func losstuermen(dauer: float) -> void:
	sturm = dauer
	_boe = 5.0
	v._rain_want = 1.0
	v._rain_t = dauer + 12.0
	g.hud.banner("Sturm")
	g.hud.say(["Der Himmel wird grün. Dann schwarz. Die Tiere sind still.", "Der Wind nimmt, was nicht fest genug steht."])

func _sturm(dt: float) -> void:
	var s: Dictionary = v.s
	if sturm <= 0.0:
		if s.kap == 26 and v.did("bau_bauernhaus") > 0 and v.did("sturm") == 0 and v.siege == "" and not ueberfall and not v.hoehle.drin and v.did("hausnacht") > 0:
			losstuermen(75.0)
		return
	sturm = maxf(0.0, sturm - dt)
	_boe -= dt
	if _boe < 0.0:
		_boe = randf_range(4.5, 8.0)
		g._play("donner", -8, 1.3)
		w.breaks.shake = maxf(w.breaks.shake, 0.35)
		var l := []
		for b in v.builds:
			if b.has("teile") and b.pos.distance_to(g.pos) < 70.0 and stueck.schaden(b) < 0.45:
				for t: Dictionary in b.teile:
					if stueck.heil(t) and t.art != "geruest":
						l.append([b, t, 3 if t.art == "dach" else (2 if t.art == "geflecht" else 1)])
		if l.size() > 0:
			var q: Array = l.pick_random()
			for i in 2: # Daecher und Flechtwerk trifft es eher
				var r: Array = l.pick_random()
				if r[2] > q[2]:
					q = r
			stueck.treffen(q[0], q[1], 9.0, Vector3(0.9, 0.25, 0.35))
	if sturm <= 0.0:
		v.count("sturm")
		v._rain_want = 0.0
		var n := loecher()
		g.hud.say(["Der Wind legt sich so plötzlich, wie er kam.", "%d Stellen sind kaputt. Jede einzelne kennst du, du hast sie gebaut." % n if n > 1 else "Es steht noch alles. Fast."])
		g.save_game()

# ---------------------------------------------------------------- Die drei
func _leute(dt: float) -> void:
	if v.hoehle.drin:
		return
	var haus := v.home()
	var feuer: Campfire = null
	for f: Campfire in g.fires:
		if f.burning() and (f.position.distance_to(ort) < 30.0 or haus.is_finite() and f.position.distance_to(haus) < 14.0):
			feuer = f
	for i in leute.size():
		var p := leute[i]
		var m: Human = p.node
		p.t -= dt
		p.an += dt
		m.gaze = g.pos + Vector3(0, 1.4, 0) if m.position.distance_to(g.pos) < 8.0 else Vector3.INF
		if v.did("dorf") == 0:
			m.speed = 0.0
			continue
		if w.night > 0.5 or sturm > 0.0: # abends ans Feuer oder ins Haus
			var mitte := feuer.position if feuer and sturm <= 0.0 else ort
			var a := TAU * i / 5.0 + 0.9
			var platz := mitte + Vector3(cos(a), 0, sin(a)) * (1.8 if feuer else 2.3)
			if p.tut != "sitzt" or m.position.distance_to(platz) > 1.1:
				m.pose = ""
				p.tut = "heim"
				if v._walk(m, platz, 2.0, dt) or p.an > 90.0 or m.position.distance_to(platz) < 0.8:
					p.tut = "sitzt"
					p.an = 0.0
					if m.position.distance_to(platz) > 1.1:
						m.position = w.ground(platz)
			else:
				m.speed = 0.0
				m.pose = "sitzen"
				m.rotation.y = lerp_angle(m.rotation.y, atan2(mitte.x - m.position.x, mitte.z - m.position.z), 1.0 - exp(-dt * 3.0))
			continue
		if m.pose == "sitzen":
			m.pose = ""
			p.tut = "wartet"
			p.t = randf_range(1, 4)
		match p.tut:
			"geht":
				if v._walk(m, p.ziel, 1.5, dt) or p.an > 40.0:
					p.tut = "arbeitet"
					p.t = randf_range(4.0, 8.0)
					m.pose = "sammeln" if m.position.distance_to(p.ziel) < 1.6 else ""
			"arbeitet":
				m.speed = 0.0
				if p.t < 0.0:
					m.pose = ""
					_fertig(i, p)
					p.tut = "wartet"
					p.t = randf_range(3.0, 9.0)
			_:
				m.speed = move_toward(m.speed, 0.0, dt * 6.0)
				if p.t < 0.0:
					p.tut = "geht"
					p.an = 0.0
					p.ziel = _arbeit(i)

## Asa schaut nach den Feldern, Jorn sammelt Holz, Mio ist bei den Schafen
func _arbeit(i: int) -> Vector3:
	var felder := _felder()
	if i == 0 and felder.size() > 0:
		var b: Dictionary = felder.pick_random()
		return (b.node as Node3D).to_global(Vector3(randf_range(-2, 2), 0, FELD.y + 0.5)) if b.pos.distance_to(ort) < 70.0 else _platz_um(ort, 3.0, 9.0)
	if i == 2:
		for q in schafe:
			if q.st == "daheim" and q.heim.distance_to(ort) < 70.0:
				return _platz_um(q.heim, 3.5, 7.0)
	return _platz_um(ort, 4.0, 20.0 if i == 1 else 9.0)

func _fertig(i: int, p: Dictionary) -> void:
	var nah: bool = p.node.position.distance_to(g.pos) < 45.0
	if i == 0 and v.did("gejaetet") > 0: # was du ihr gezeigt hast, macht sie nach
		for b: Dictionary in _felder():
			if unkraut(b) and b.pos.distance_to(p.node.position) < 5.0:
				b.rein = true
				if nah:
					g.hud.info("Asa hat ein Feld gejätet.")
				return
	if i == 1 and v.s.kap >= 22 and v.s.ast < v.limit("ast") and randf() < 0.6:
		v.give("ast", 2)
		if nah:
			g.hud.info("Jorn bringt Äste (%d)" % v.s.ast)

# ---------------------------------------------------------------- Kapitel
func steps() -> Array:
	var s: Dictionary = v.s
	match int(s.kap):
		21: return [
			["Am Waldrand steht ein Zelt. Geh zu den drei Menschen", v.did("dorf") > 0, "noch %d m" % int(g.pos.distance_to(ort))],
			["Pflück wildes Korn. Es steht hell zwischen dem Gras", v.did("korn") >= 6, "%d/6" % mini(6, v.did("korn"))],
			["Bind eine Steinaxt", bool(s.axt), "Ast %d/1  Stein %d/1  Schnur %d/1" % [mini(s.ast, 1), mini(s.stein, 1), mini(s.schnur, 1)]],
			["Fäll zwei Bäume. Wo Wald war, kann ein Feld sein", v.did("baum") >= 2, "%d/2" % mini(2, v.did("baum"))]]
		22: return [
			["Leg Korn und Ast zusammen: ein Acker", v.did("bau_acker") > 0, "Korn %d/3  Äste %d/2" % [mini(s.korn, 3), mini(s.ast, 2)]],
			["Zieh einen Flechtzaun darum. Ast und Schnur", _zaeune() >= 8, "%d/8" % mini(8, _zaeune())],
			["Bau ein Tor hinein. Ast und Fell", v.did("bau_tor") > 0, "Äste %d/4  Fell %d/1" % [mini(s.ast, 4), mini(s.fell, 1)]],
			["Jäte, sobald Unkraut kommt", v.did("gejaetet") > 0, _wuchstext()]]
		23: return [
			["Nach Sonnenuntergang: Verteidige das Feld", v.did("schweine") > 0, "ab 21 Uhr" if not ueberfall else "Jetzt!"],
			["Flick jede Stelle, die sie zerbrochen haben", v.did("schweine") > 0 and loecher() == 0, "%d kaputt" % loecher() if v.did("schweine") > 0 else ""]]
		24: return [
			["Jemand beobachtet dein Feuer. Gib ihm Fleisch", s.hund >= 3, "%d/2" % clampi(int(s.hund) - 1, 0, 2)],
			["Lock Schafe mit Korn hinter einen Zaun", zahm() >= 2, "%d/2" % mini(2, zahm())],
			["Zupf Wolle und melke", v.did("wolle") > 0, "ab morgen" if zahm() > 0 else ""]]
		25: return [
			["Ernte ein reifes Feld", v.did("geerntet") > 0, _wuchstext()],
			["Bau einen Mahlstein aus Steinen", v.did("bau_mahlstein") > 0, "Steine %d/4" % mini(s.stein, 4)],
			["Mahl Korn und back Brot am Feuer", v.did("gebacken") >= 3, "%d/3" % mini(3, v.did("gebacken"))],
			["Gib Asa, Jorn und Mio davon", s.gegeben.size() >= 3, "%d/3" % s.gegeben.size()]]
		26: return [
			["Bau ein Haus. Ast, Trockengras und Fell", v.did("bau_bauernhaus") > 0, "Äste %d/12  Gras %d/8  Felle %d/2" % [mini(s.ast, 12), mini(s.gras, 8), mini(s.fell, 2)]],
			["Geh hinein und sieh dich um", v.did("hausnacht") > 0, ""],
			["Übersteh den Sturm", v.did("sturm") > 0, "%d s" % int(sturm) if sturm > 0.0 else ""],
			["Flick Haus und Zaun, bis nichts mehr fehlt", v.did("sturm") > 0 and loecher() == 0, "%d kaputt" % loecher() if v.did("sturm") > 0 else ""]]
	return []

func _wuchstext() -> String:
	var x := -1.0
	for b: Dictionary in _felder():
		x = maxf(x, b.wuchs)
	return "" if x < 0.0 else "Feld %d %%" % int(x * 100.0)

func kapitel() -> void:
	var s: Dictionary = v.s
	if s.kap == 26 and v.did("hausnacht") == 0 and v.hut().get("art", "") == "bauernhaus":
		v.count("hausnacht")
		g.hud.say(["Vier Wände. Lehm unter den Fingernägeln, Stroh in den Haaren.", "Draußen wird es auf einmal sehr still."])
	var st := steps()
	if st.is_empty() or not st.all(func(x: Array) -> bool: return x[1]):
		return
	match int(s.kap):
		21: v._open(22, ["Licht fällt auf den Boden, wo eben noch Bäume standen.", "Asa kniet sich hin und steckt den Finger in die Erde. Ein Loch. Ein Korn. Zu."])
		22: v._open(23, ["Grün. Ganz dünn, in geraden Reihen. So etwas hat das Tal noch nie gesehen.", "Aber nicht nur ihr riecht, dass hier etwas wächst."])
		23: v._open(24, ["Jeder Zaun hat eine Stelle, an der er bricht. Jetzt kennst du deine.", "Du kannst nicht jede Nacht wach bleiben. Jemand müsste für dich hören."])
		24: v._open(25, ["Der Hund passt auf die Schafe auf. Niemand hat es ihm gezeigt.", "Das Feld wird gelb."])
		25: v._open(26, ["Ihr sitzt da und sagt nichts. Nur Kauen.", "Zum ersten Mal muss morgen niemand weiterziehen. Dann braucht ihr auch ein richtiges Haus."])
		26:
			v._open(27, ["Ihr habt alles wieder aufgebaut. Der Wind kommt zurück, irgendwann. Ihr auch.", "Mio hat ein Korn in den Spalt der Türschwelle gesteckt. Nur um zu sehen, was passiert."])
			v.panel.choose_dna()

func goal_text() -> String:
	var t: String = KAPITEL[int(v.s.kap)]
	if v.s.kap >= 27:
		var n := loecher()
		return t + "\nFelder %d, Schafe %d%s. Tag %d." % [_felder().size(), zahm(), ", %d kaputte Stellen" % n if n else "", w.day]
	for x: Array in steps():
		t += "\n%s %s%s" % ["✓" if x[1] else "•", x[0], "  (%s)" % x[2] if x[2] and not x[1] else ""]
	return t

func wanted() -> Array:
	var s: Dictionary = v.s
	var l := []
	if s.kap == 21 and v.did("dorf") > 0:
		if v.did("korn") < 6: l.append("korn")
		if not s.axt:
			if s.ast < 1: l.append("ast")
			if s.stein < 1: l.append("stein")
			if s.schnur < 1 and s.gras < 1: l.append("gras")
	elif s.kap == 22:
		if v.did("bau_acker") == 0 and s.korn < 3: l.append("korn")
		if _zaeune() < 8:
			if s.ast < 3: l.append("ast")
			if s.schnur < 1 and s.gras < 1: l.append("gras")
	elif s.kap == 24 and s.korn < 2: l.append("korn")
	elif s.kap == 25 and v.did("bau_mahlstein") == 0 and s.stein < 4: l.append("stein")
	elif s.kap == 26 and v.did("bau_bauernhaus") == 0:
		if s.ast < 12: l.append("ast")
		if s.gras < 8: l.append("gras")
	if loecher() > 0 and s.ast < 1 and "ast" not in l: l.append("ast")
	return l

func zeichen() -> Array:
	var l := []
	if v.hoehle.drin:
		return l
	if v.did("dorf") == 0:
		l.append([ort + Vector3(0, 2.6, 0), "Ein Zelt", ort.distance_to(g.pos)])
	if v.s.hund in [1, 2] and hund.visible:
		l.append([hund.position + Vector3(0, 1.0, 0), "Jemand beobachtet dich", hund.position.distance_to(g.pos)])
	if v.s.kap == 24 and zahm() < 2:
		var best: Beast = null
		for q in schafe:
			if q.st == "wild" and q.node.mode != "tot" and (best == null or q.node.position.distance_to(g.pos) < best.position.distance_to(g.pos)):
				best = q.node
		if best:
			l.append([best.position + Vector3(0, 1.1, 0), "Schaf", best.position.distance_to(g.pos)])
	if ueberfall and (v.s.hund >= 3 or v.s.kap == 23):
		for b in schweine:
			if b.visible and b.mode not in ["tot", "weg"]:
				l.append([b.position + Vector3(0, 1.1, 0), "Wildschwein", b.position.distance_to(g.pos)])
	else:
		for b in v.builds: # Loecher zeigen
			if b.has("teile") and l.size() < 8:
				for t: Dictionary in b.teile:
					if not stueck.heil(t) and l.size() < 8:
						l.append([t.pos + Vector3(0, 0.5, 0), "Loch" if t.art != "dach" else "Dach", t.pos.distance_to(g.pos)])
	return l

func ankunft() -> void:
	g.hud.banner("30.000 Jahre später")
	g.hud.say(["Kein Schnee. Zum ersten Mal seit tausend Leben kein Schnee.", "Das Tal ist grün. Wo Eis lag, steht Wald.", "Du hast Hunger. Und dort drüben, am Waldrand, steht ein Zelt."])

func tick(dt: float) -> void:
	_wachsen()
	stueck.tick(dt)
	_hund(dt)
	_schafe(dt)
	_schweine(dt)
	_woelfe(dt)
	_sturm(dt)
	_leute(dt)
	_wind = move_toward(_wind, 2.6 if sturm > 0.0 else 1.0, dt * 0.5)
	w.grass_mat.set_shader_parameter("wind", _wind)
	for m in w.leaf_mats:
		m.set_shader_parameter("wind", _wind)
