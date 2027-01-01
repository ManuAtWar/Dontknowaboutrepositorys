extends Node3D
## Die Sippe: Ina, Bero und der kleine Lu. Halb erfroren gefunden, leben sie spaeter am Lager, arbeiten und erzaehlen.

const LEUTE := [
	{"name": "Ina", "modell": "res://assets/figur/pelz/ina.gltf", "ton": Color(1.18, 1.02, 0.86), "gross": 0.95, "dank": "„Ina“, sagt sie und zeigt auf sich. Dann zeigt sie auf das Holz im Schnee. Sie weiß, wo man sucht."},
	{"name": "Bero", "modell": Human.MODEL, "ton": Color(0.62, 0.55, 0.50), "gross": 1.05, "dank": "„Bero.“ Er isst langsam und schaut dabei auf deinen Speer. So einen hatte er auch."},
	{"name": "Lu", "modell": "res://assets/figur/pelz/lu.gltf", "ton": Color(1.55, 1.42, 1.25), "gross": 0.70, "dank": "Lu sagt nichts. Lu isst. Dann lacht Lu, weil dein Wolf ihm die Finger ableckt."}]
const GESCHICHTEN := [
	"Ina erzählt von einem Meer, das man im Winter zu Fuß überqueren kann.",
	"Bero zeigt mit den Händen, wie groß der Löwe war. Jeden Abend wird er größer.",
	"Lu macht das Mammut nach. Alle lachen, sogar Bero.",
	"Du erzählst von der Hand im Berg. Danach ist es lange still.",
	"Ina summt etwas. Der Wolf legt den Kopf auf Lus Füße."]

var v: Survival
var g: Node
var w: World
var leute: Array[Dictionary] = []   ## node, name, tut, t, ziel
var mit := true                      ## Bero kommt mit
var _hilfe := 0.0

func setup(s: Survival) -> void:
	v = s
	g = s.g
	w = g.world

func reset() -> void:
	for p in leute:
		p.node.queue_free()
	leute.clear()
	mit = true

func daheim() -> bool:
	return v.s.sippe >= 3

## Das Lager ist die Mammuthuette
func lager() -> Vector3:
	for b in v.builds:
		if b.art == "mammuthuette":
			return b.pos
	return v.home()

func feuer() -> Campfire:
	var l := lager()
	var best: Campfire = null
	if l.is_finite():
		for f: Campfire in g.fires:
			if f.position.distance_to(l) < 9.0 and (best == null or f.position.distance_to(l) < best.position.distance_to(l)):
				best = f
	return best

func _mach(i: int, at: Vector3) -> void:
	var q: Dictionary = LEUTE[i]
	var m := v._person(at, q.ton, q.modell)
	m.scale = Vector3.ONE * q.gross
	m.wear(["kleid"], w)
	if i == 1:
		var t := Bauten.tool_("speer", w)
		m.hold(t)
		t.visible = true
		m.tool_kind = "speer"
	leute.append({"node": m, "name": q.name, "tut": "sitzt", "t": randf_range(2, 6), "ziel": at, "an": 0.0})

func aufstellen() -> void:
	reset()
	if v.s.sippe < 1:
		return
	var o: Vector3 = Vector3(v.s.sippe_ort[0], 0, v.s.sippe_ort[1]) if v.s.sippe_ort.size() == 2 else g.pos
	if daheim() and lager().is_finite():
		o = lager() + Vector3(0, 0, 3.0)
	elif v.s.sippe == 2:
		o = g.pos
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		_mach(i, o + Vector3(cos(a), 0, sin(a)) * (2.2 if v.s.sippe == 2 else 0.75))
		leute[i].node.rotation.y = a + PI + (0.0 if v.s.sippe != 1 else 0.3)
		leute[i].node.pose = "sitzen"

func erscheinen() -> void:
	var um: Vector3 = v.home() if v.home().is_finite() else g.pos
	var o: Vector3 = v.eis._platz_um(um, 48.0, 66.0)
	v.s.sippe = 1
	v.s.sippe_ort = [o.x, o.z]
	v.s.sippe_satt = 0
	aufstellen()

func find() -> Dictionary:
	if v.s.sippe == 1:
		var i: int = v.s.sippe_satt
		if i < 3 and leute[i].node.position.distance_to(g.pos) < 2.4:
			return {"art": "sippe", "pos": leute[i].node.position + Vector3(0, 0.3, 0), "wer": i}
	elif daheim() and w.night > 0.4 and v.s.erzaehlt != w.day and v.siege == "":
		var f := feuer()
		if f and f.burning() and f.position.distance_to(g.pos) < 3.6 and leute.any(func(p: Dictionary) -> bool: return p.tut == "sitzt"):
			return {"art": "erzaehlen", "pos": f.position}
	return {}

func begin(t: Dictionary) -> bool:
	match t.art:
		"sippe":
			if v.s.braten < 1:
				g.hud.info("%s zittert zu sehr für rohes Fleisch. Bring etwas Gebratenes." % LEUTE[t.wer].name if v.did("sippe_da") > 0 else "Sie zittern.")
			else:
				g._begin("geben", 1.6)
			return true
		"erzaehlen":
			g._begin("erzaehlen", 4.5)
			return true
	return false

func finish(was: String) -> void:
	var s: Dictionary = v.s
	if was == "geben":
		s.braten -= 1
		var i: int = s.sippe_satt
		s.sippe_satt = i + 1
		g._play("nehmen", -4, 1.1)
		g.hud.say([LEUTE[i].dank])
		if s.sippe_satt >= 3:
			s.sippe = 2
			for p in leute:
				p.node.pose = ""
				p.tut = "folgt"
			g.hud.banner("Ina, Bero und Lu gehen mit dir")
		g.save_game()
	elif was == "erzaehlen":
		s.erzaehlt = w.day
		v.count("erzaehlt")
		var best := ""
		for k: String in Survival.KOENNEN: # was man am schlechtesten kann, lernt man von den anderen
			if best == "" or float(s.koennen.get(k, 0.0)) < float(s.koennen.get(best, 0.0)):
				best = k
		v.learn(best, 3.0)
		s.waerme = minf(1.0, s.waerme + 0.2)
		g.hud.say([GESCHICHTEN[(v.did("erzaehlt") - 1) % GESCHICHTEN.size()], "Du lernst dabei etwas: %s." % Survival.KOENNEN[best]])

func befehl() -> void:
	if v.s.sippe < 3:
		return
	mit = not mit
	g.hud.info("Bero nimmt den Speer und kommt mit." if mit else "Bero bleibt am Lager und geht dort jagen.")

func _einzug() -> void:
	var f := feuer()
	if v.did("bau_mammuthuette") > 0 and f and f.burning() and f.position.distance_to(g.pos) < 7.0 and f.position.distance_to(lager()) < 9.0:
		v.s.sippe = 3
		v.s.sippe_start = v.did("rudel")
		mit = false
		g.hud.banner("Eine Sippe")
		g.hud.say(["Vier Menschen, ein Wolf, ein Feuer. Drinnen riecht es nach Rauch und Fell.", "Niemand sagt etwas. Es ist warm. Das genügt.", "Ina sammelt, Bero jagt, Lu hütet das Feuer. Mit X nimmst du Bero mit."])
		g.save_game()

func _geh(p: Dictionary, hin: Vector3, sp: float, dt: float) -> bool:
	var m: Human = p.node
	m.pose = "" if m.pose in ["sitzen", "sammeln"] else m.pose
	return v._walk(m, hin, sp * lerpf(1.0, 0.85, float(m.scale.x < 0.8)), dt)

## Feind in der Naehe eines Menschen
func _feind(at: Vector3, r: float) -> Node3D:
	var best: Node3D = null
	for f in v.foes():
		if f is Beast and (f in g.herd or f.kind == "mammut"):
			continue
		if f.position.distance_to(at) < r:
			r = f.position.distance_to(at)
			best = f
	return best

func _kampf(p: Dictionary, dt: float) -> bool:
	var m: Human = p.node
	var f := _feind(m.position, 11.0)
	p.an -= dt
	if m.pose == "hauen":
		m.swing_u += dt / 0.9
		if m.swing_u >= 1.0:
			m.pose = ""
			if f and f.position.distance_to(m.position) < 2.8:
				v.hurt(f, 0.20, true)
				v.count("bero_trifft")
		return true
	if not f:
		return false
	m.gaze = f.position
	if _geh(p, f.position - (f.position - m.position).normalized() * 1.5, 4.8, dt) and p.an < 0.0:
		m.pose = "hauen"
		m.swing_u = 0.0
		m.swing_at = f.position + Vector3(0, 0.6, 0)
		p.an = 1.5
	return true

func _folgen(p: Dictionary, i: int, dt: float) -> void:
	var m: Human = p.node
	var hin: Vector3 = g.pos - Vector3(sin(g.yaw + (i - 1) * 0.6), 0, cos(g.yaw + (i - 1) * 0.6)) * (2.6 + 0.7 * i)
	var d: float = m.position.distance_to(g.pos)
	if d > 75.0:
		m.position = w.ground(g.pos - Vector3(sin(g.yaw), 0, cos(g.yaw)) * 10.0)
	if d > 3.8 + i * 0.5:
		_geh(p, hin, 5.2 if d > 10.0 else (3.3 if d > 6.0 else 1.7), dt)
	else:
		m.speed = move_toward(m.speed, 0.0, dt * 8.0)

func _alltag(p: Dictionary, i: int, dt: float) -> void:
	var m: Human = p.node
	var l := lager()
	if not l.is_finite():
		_folgen(p, i, dt)
		return
	var f := feuer()
	var mitte := f.position if f else l
	p.t -= dt
	var ruht: bool = w.night > 0.45
	if ruht or i == 2 and p.tut == "sitzt" and p.t > 0.0: # abends sitzen alle ums Feuer
		var a := TAU * i / 5.0 + 0.9
		var platz := mitte + Vector3(cos(a), 0, sin(a)) * 1.75
		if p.tut != "sitzt" or m.position.distance_to(platz) > 0.9:
			if _geh(p, platz, 1.6, dt) or m.position.distance_to(platz) < 0.7:
				p.tut = "sitzt"
		else:
			m.speed = 0.0
			m.pose = "sitzen"
			m.rotation.y = lerp_angle(m.rotation.y, atan2(mitte.x - m.position.x, mitte.z - m.position.z), 1.0 - exp(-dt * 3.0))
			if i == 2 and f and f.fuel < 80.0 and f.fuel > 0.0: # Lu legt nach
				f.fuel += 40.0
		return
	match p.tut:
		"geht":
			p.an += dt
			if _geh(p, p.ziel, 1.5, dt) or p.an > 25.0:
				p.tut = "arbeitet"
				p.t = randf_range(3.0, 6.0)
				m.pose = "sammeln" if i != 2 else ""
		"arbeitet":
			m.speed = 0.0
			if p.t < 0.0:
				p.tut = "heim"
				p.an = 0.0
				m.pose = ""
		"heim":
			p.an += dt
			if _geh(p, mitte + Vector3(cos(i * 2.0), 0, sin(i * 2.0)) * 2.3, 1.5, dt) or p.an > 30.0:
				p.tut = "sitzt" if i == 2 else "wartet"
				p.t = randf_range(8.0, 20.0)
				p.an = 0.0
				_bringt(i)
		_:
			m.speed = 0.0
			m.gaze = g.pos + Vector3(0, 1.4, 0) if m.position.distance_to(g.pos) < 7.0 else Vector3.INF
			if p.t < 0.0:
				p.tut = "geht"
				p.an = 0.0
				p.ziel = v.eis._platz_um(mitte, 7.0, 24.0 if i == 1 else (16.0 if i == 0 else 9.0))

func _bringt(i: int) -> void:
	if i == 2:
		return
	var k: String = "fleisch" if i == 1 else ["ast", "ast", "gras", "stein", "kraut"].pick_random()
	if i == 1 and randf() < 0.45 or int(v.s[k]) >= v.limit(k):
		return
	v.give(k)
	v.count("sippe_bringt")
	if g.pos.distance_to(lager()) < 40.0:
		g.hud.info("%s bringt: %s (%d)" % [LEUTE[i].name, Survival.DINGE[k], v.s[k]])

func tick(dt: float) -> void:
	var s: Dictionary = v.s
	if s.sippe < 1:
		if s.kap == 16 and v.siege == "" and not v.hoehle.drin and w.night < 0.4:
			erscheinen()
			g.hud.say(["Der Geruch von Fleisch zieht weit. Da hinten bewegt sich etwas. Drei Gestalten, eng beisammen."])
		return
	if s.sippe == 2:
		_einzug()
	if v.hoehle.drin:
		return
	for i in leute.size():
		var p := leute[i]
		var m: Human = p.node
		m.gaze = g.pos + Vector3(0, 1.4, 0) if m.position.distance_to(g.pos) < 9.0 else Vector3.INF
		if s.sippe == 1:
			m.pose = "sitzen"
			if i == 0 and m.position.distance_to(g.pos) < 6.5 and v.did("sippe_da") == 0:
				v.count("sippe_da")
				g.hud.say(["Eine Frau, ein Mann, ein Kind. Raureif in den Haaren.", "Sie haben Angst vor dir. Aber sie sind zu kalt, um wegzulaufen."])
		elif i == 1 and _kampf(p, dt):
			pass
		elif s.sippe == 2 or i == 1 and mit:
			if p.tut == "sitzt":
				m.pose = ""
			p.tut = "folgt"
			_folgen(p, i, dt)
		else:
			_alltag(p, i, dt)

func zeichen() -> Array:
	if v.s.sippe == 1 and leute.size() > 0:
		var p: Vector3 = leute[mini(2, int(v.s.sippe_satt))].node.position
		return [[p + Vector3(0, 1.5, 0), "Drei Gestalten", p.distance_to(g.pos)]]
	return []
