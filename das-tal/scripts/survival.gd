class_name Survival
extends Node3D
## Epoche 1: Lernen durch Tun, Ausprobieren, Waffen, Jagd, Bauen, Wetter, Rudel, Fremde und Kapitel.

const RANG := ["Dummbolzen", "Tollpatsch", "Lehrling", "Könner", "Meister"]
const STUFEN := [0.0, 3.0, 9.0, 20.0, 38.0]
const KOENNEN := {"steine": "Steine schlagen", "feuer": "Feuer machen", "wurf": "Speerwurf", "bogen": "Bogenschießen", "kampf": "Nahkampf", "sammeln": "Sammeln", "schleichen": "Schleichen", "bauen": "Bauen", "magen": "Essen vertragen"}
const DNA := {"steine": "Geschickte Finger", "feuer": "Feuersinn", "wurf": "Ruhige Hand", "bogen": "Falkenauge", "kampf": "Kämpferherz", "sammeln": "Wacher Blick", "schleichen": "Leiser Schritt", "bauen": "Baumeisterblut", "magen": "Eiserner Magen"}
const DINGE := {"stein": "Stein", "ast": "Ast", "gras": "Trockengras", "schnur": "Schnur", "kraut": "Heilkraut", "fell": "Fell", "knochen": "Knochen", "beeren": "Rote Beeren", "dunkel": "Dunkle Beeren", "fleisch": "Rohes Fleisch", "braten": "Braten", "verband": "Verband", "korn": "Korn", "mehl": "Mehl", "brot": "Brot", "speer": "Speer", "pfeil": "Pfeile", "fackel": "Fackel"}
## Name, was man zusammenlegt, Kosten, Ergebnis, Bauwerk?, Erklaerung
const REZEPTE := {
	"schnur": ["Schnur", {"gras": 1}, "Gras gedreht. Hält Dinge zusammen."],
	"speer": ["Speer", {"ast": 1, "stein": 1}, "Taste 3. Stechen, oder rechts zielen, links ausholen und loslassen."],
	"bogen": ["Bogen", {"ast": 1, "schnur": 1, "knochen": 1}, "Taste 5. Rechts zielen, links spannen, loslassen."],
	"pfeil": ["Vier Pfeile", {"ast": 1, "stein": 1, "gras": 1}, "Für den Bogen. Such sie nach dem Schuss wieder."],
	"fackel": ["Fackel", {"ast": 1, "gras": 1}, "Taste 4. Licht und Wärme, Raubtiere scheuen sie."],
	"axt": ["Steinaxt", {"ast": 1, "stein": 1, "schnur": 1}, "Taste 2. Fällt Bäume schneller, trifft hart."],
	"verband": ["Verband", {"kraut": 1, "schnur": 1}, "Taste V. Heilt Wunden."],
	"beutel": ["Beutel", {"fell": 1, "schnur": 1}, "Du trägst doppelt so viel."],
	"umhang": ["Fellumhang", {"fell": 1, "knochen": 1}, "Hält warm und mildert Bisse."],
	"schlauch": ["Wasserschlauch", {"fell": 1, "gras": 1}, "Taste G. Drei Schluck Wasser für unterwegs."],
	"nadel": ["Knochennadel", {"knochen": 1, "stein": 1}, "Ein Splitter mit Loch. Damit nähst du Felle zusammen."],
	"kleid": ["Fellkleidung", {"fell": 3, "knochen": 1, "schnur": 2}, "Mütze, Jacke, Hose. Bei Tag frierst du nicht mehr."],
	"schuhe": ["Schneeschuhe", {"ast": 2, "fell": 1}, "Du sinkst nicht mehr ein und gehst im Schnee so schnell wie auf Gras."],
	"grube": ["Fallgrube", {"ast": 6, "gras": 4, "knochen": 2}, "Mit Knochen gegraben, mit Zweigen bedeckt. Was hineintritt, kommt so schnell nicht heraus."],
	"mammuthuette": ["Mammuthütte", {"knochen": 8, "fell": 4, "ast": 6}, "Wände aus Rippen, darüber dicke Felle. Der wärmste Ort im Tal."],
	"acker": ["Acker", {"korn": 3, "ast": 2}, "Mit dem Stock die Erde aufgebrochen, Korn hinein, zugedeckt. Dann warten."],
	"zaun": ["Flechtzaun", {"ast": 3, "schnur": 1}, "Pfosten und geflochtene Ruten. Schnappt am nächsten Stück ein. Was bricht, kannst du flicken."],
	"tor": ["Tor", {"ast": 4, "fell": 1}, "Fellstreifen als Angeln. Mit E auf und zu."],
	"sichel": ["Sichel", {"knochen": 1, "stein": 1}, "Scharfe Splitter in einem Knochen. Du erntest schneller und mehr."],
	"mahlstein": ["Mahlstein", {"stein": 4}, "Korn darauf, Stein darüber. Geduld."],
	"bauernhaus": ["Haus", {"ast": 12, "gras": 8, "fell": 2}, "Lehmwände, Strohdach, zwei Betten. Jede Wand und jede Lage Dach bricht für sich und lässt sich flicken."],
	"huette": ["Hütte", {"ast": 10, "gras": 4, "schnur": 1}, "Trocken und sicher schlafen. Hier erwachst du wieder."],
	"dornenwand": ["Dornenwand", {"ast": 4, "schnur": 1}, "Hält Tiere auf und sticht sie."],
	"spiesse": ["Spieße", {"ast": 3, "knochen": 1}, "Wer hineinrennt, wird verletzt."]}
const BAUEN := ["huette", "dornenwand", "spiesse", "grube", "mammuthuette", "acker", "zaun", "tor", "mahlstein", "bauernhaus"]
const HUETTEN := ["huette", "mammuthuette", "bauernhaus"]
const EINMAL := ["axt", "bogen", "beutel", "umhang", "schlauch", "nadel", "kleid", "schuhe", "sichel"]
const NUR_EIS := ["nadel", "kleid", "schuhe", "grube", "mammuthuette"]
const NUR_BAUERN := ["acker", "zaun", "tor", "sichel", "mahlstein", "bauernhaus"]
const STUECKE := ["zaun", "tor", "bauernhaus"]     ## brechen Stueck fuer Stueck, siehe stueck.gd
const Bauern := preload("res://scripts/bauern.gd")
const Eis := preload("res://scripts/eiszeit.gd")
const WAFFEN := ["hand", "axt", "speer", "fackel", "bogen"]
const CAMP := Vector3(-138, 0, -186)
const KAPITEL := {1: "Kapitel 1: Allein", 2: "Kapitel 2: Der Jäger", 3: "Kapitel 3: Das Lager", 4: "Kapitel 4: Der Rauch", 5: "Kapitel 5: Die Blutnacht", 6: "Kapitel 6: Der Berg", 7: "Das Tal gehört dir"}

var g: Node            ## Spiel
var s: Dictionary:
	get: return g.s
var luck := false      ## Tests: nichts misslingt
var panel: Control
var aiming := false
var guard := false
var sneak := false
var stam := 1.0
var _rest := 0.0
var _dash := 0.0
var _dash_dir := Vector3.ZERO
var _safe := 0.0
var _hop := 0.0
var sick := 0.0
var fails := {}
var foe: Node3D        ## Ziel des laufenden Schlags
var fisch := -1                ## Fisch, auf den der Speer zielt
var _fischtipp := false
var tools := {}
var flight: Geschoss
var funde: Node3D       ## besondere Fundstuecke
var hoehle: Node3D
var wild: Node3D        ## Jagd der Hyaenen, Geier
var eis: Eis            ## nur in Epoche 2
var bauern: Bauern      ## nur in Epoche 3
var ep: Node3D          ## Modul der laufenden Epoche, in Epoche 1 leer
var ruhe := 0.0         ## Floetenspiel wirkt noch so lange
var charge := 0.0      ## 0..1 ausgeholt oder gespannt
var pulling := false
var _held := 0.0
var _go := -1.0        ## Zeit bis zum Loslassen
var _cool := 0.0
var _empty := 0.0
var builds: Array[Dictionary] = []   ## art, node, pos, rot, hp, blocks
var ghost: Node3D
var ghost_kind := ""
var ghost_rot := 0.0
var ghost_ok := false
var pack: Array[Beast] = []
var siege := ""        ## "", "rudel", "blut"
var _left := 0
var _size := 0         ## so viele kamen in dieser Welle
var _wave := 0
var _next_wave := 0.0
var _siege_day := 0
var boss: Beast
var others: Array[Dictionary] = []
var mate: Human
var mate_do := "folgen"
var _mate_t := 0.0
var _mate_goal := {}
var _mate_try := 0.0
var _around := {}      ## Umwege um Hindernisse, je Mensch
var rain := 0.0
var _rain_want := 0.0
var _rain_t := 400.0
var _flash := 0.0
var _drops: CPUParticles3D
var _torch: OmniLight3D
var _flame: CPUParticles3D
var _t := 0.0
var _red := 0.0

static func fresh() -> Dictionary:
	return {"kap": 1, "koennen": {}, "wissen": [], "rezepte": [], "zahl": {}, "waffe": "hand", "axt": false, "bogen": false, "pfeil": 0, "beutel": false, "umhang": false, "schlauch": false, "schluck": 0, "speer": 0, "fackel": 0, "glut": 0.0, "schnur": 0, "kraut": 0, "fell": 0, "knochen": 0, "dunkel": 0, "fleisch": 0, "braten": 0, "verband": 0, "bruder": false, "dna": [], "funde": [], "bilder": [], "epoche": 1, "alt": {}, "wolf": 0, "nadel": false, "kleid": false, "schuhe": false, "mammut_ort": [], "sippe": 0, "sippe_satt": 0, "sippe_ort": [], "sippe_start": 0, "erzaehlt": 0, "korn": 0, "mehl": 0, "brot": 0, "sichel": false, "hund": 0, "schafe": [], "gegeben": []}

func setup(game: Node) -> void:
	g = game
	for k: String in ["axt", "speer", "fackel"]:
		var t := Bauten.tool_(k, g.world)
		t.visible = false
		tools[k] = t
		g.man.hold(t)
	var bow := Bogen.new()
	bow.setup(g.world)
	bow.visible = false
	tools.bogen = bow
	g.man.hold(bow, 1)
	flight = Geschoss.new()
	add_child(flight)
	hoehle = preload("res://scripts/hoehle.gd").new()
	add_child(hoehle)
	hoehle.setup(self)
	funde = preload("res://scripts/funde.gd").new()
	add_child(funde)
	funde.setup(self)
	flight.setup(self)
	wild = preload("res://scripts/wild.gd").new()
	add_child(wild)
	wild.setup(self)
	_torch = OmniLight3D.new()
	_torch.light_color = Color(1.0, 0.55, 0.24)
	_torch.omni_range = 11
	_torch.light_energy = 1.6
	_torch.position = Vector3(0, 0, 0.6)
	tools.fackel.add_child(_torch)
	var fl := Campfire.new()
	_flame = fl._parts(16, 0.45, 0.17, fl._grad([[0.0, Color(1.0, 0.78, 0.30, 0.0)], [0.12, Color(1.0, 0.62, 0.20, 0.85)], [0.55, Color(1.0, 0.30, 0.06, 0.55)], [1.0, Color(0.6, 0.08, 0.02, 0.0)]]), true, 0.9, 0.03)
	fl.remove_child(_flame)
	fl.free()
	_flame.position = Vector3(0, 0, 0.5)
	tools.fackel.add_child(_flame)
	_make_rain()
	if World.epoche == 2:
		eis = Eis.new()
		add_child(eis)
		eis.setup(self)
		ep = eis
		for k: String in tools: # kein Schnee auf dem, was man in der Hand hat
			for mi: MeshInstance3D in (tools[k] as Node).find_children("*", "MeshInstance3D", true, false):
				mi.set_instance_shader_parameter("trocken", 1.0)
	elif World.epoche == 3:
		bauern = Bauern.new()
		add_child(bauern)
		bauern.setup(self)
		ep = bauern
	panel = preload("res://scripts/werk.gd").new()
	g.hud.add_child(panel)
	panel.setup(self)

# ---------------------------------------------------------------- Lernen
func lvl(k: String) -> int:
	var v := float(s.koennen.get(k, 0.0))
	var n := 0
	for i in STUFEN.size():
		if v >= STUFEN[i]:
			n = i
	return mini(4, n + int(k in s.dna))

func learn(k: String, amount := 1.0) -> void:
	var old := lvl(k)
	s.koennen[k] = float(s.koennen.get(k, 0.0)) + amount * (1.5 if k in s.dna else 1.0)
	if lvl(k) > old:
		g.hud.banner("%s: %s" % [KOENNEN[k], RANG[lvl(k)]])
		g._play("nehmen", -2, 1.6)

## Misslingt es? Nach wenigen Fehlschlaegen klappt es sicher, Fehler lehren am meisten
func botch(k: String) -> bool:
	var most: int = [2, 1, 1, 0, 0][lvl(k)]
	var bad: bool = not luck and int(fails.get(k, 0)) < most and (randf() < [0.85, 0.5, 0.2, 0.0, 0.0][lvl(k)])
	fails[k] = int(fails.get(k, 0)) + 1 if bad else 0
	learn(k, 1.5 if bad else 1.0)
	return bad

func count(k: String, n := 1) -> void:
	s.zahl[k] = int(s.zahl.get(k, 0)) + n

func did(k: String) -> int:
	return int(s.zahl.get(k, 0))

func limit(k: String) -> int:
	var base: int = {"stein": 6, "ast": 12, "gras": 8, "beeren": 5, "dunkel": 5, "speer": 3, "fackel": 3, "pfeil": 16, "fleisch": 6, "korn": 24}.get(k, 8)
	return base * (2 if s.beutel and k not in ["speer", "fackel", "pfeil"] else 1)

func give(k: String, n := 1) -> void:
	s[k] = mini(maxi(limit(k), int(s[k])), int(s[k]) + n)

# ---------------------------------------------------------------- Ausprobieren und Herstellen
## Kennt diese Epoche das Ding ueberhaupt?
func gibt(r: String) -> bool:
	if r in NUR_EIS:
		return eis != null
	if r in NUR_BAUERN:
		return bauern != null
	return not (bauern and r == "dornenwand") # dort wird aus Ast und Schnur ein Zaun

func try_mix(items: Array) -> void:
	if items.is_empty():
		return
	var a := items.duplicate()
	a.sort()
	for r: String in REZEPTE:
		if not gibt(r):
			continue
		var b: Array = (REZEPTE[r][1] as Dictionary).keys()
		b.sort()
		if a == b:
			if r not in s.rezepte:
				s.rezepte.append(r)
				g.hud.banner("Entdeckt: " + REZEPTE[r][0])
				g.hud.info(REZEPTE[r][2])
				g._play("nehmen", 0, 1.4)
			else:
				g.hud.info("Das kennst du schon: %s." % REZEPTE[r][0])
			panel.refresh()
			return
	var near_ := ""
	for r: String in REZEPTE:
		var b: Array = (REZEPTE[r][1] as Dictionary).keys()
		if not gibt(r):
			continue
		if r not in s.rezepte and a.size() < b.size() and a.all(func(x: String) -> bool: return x in b):
			near_ = "Fast! Da fehlt noch etwas."
	g._play("stein", -10, 1.3)
	g.hud.info(near_ if near_ else ["Du drehst es hin und her. Nichts.", "Es fällt auseinander.", "Du riechst daran. Hilft auch nicht.", "Du schlägst es aneinander. Aua."].pick_random())

func can(r: String) -> bool:
	for k: String in REZEPTE[r][1]:
		if int(s[k]) < int(REZEPTE[r][1][k]):
			return false
	return not (r in EINMAL and s[r])

func craft(r: String) -> void:
	if r in EINMAL and s[r]:
		g.hud.info("Das hast du schon.")
		return
	if not can(r):
		g.hud.info("Dafür fehlt dir etwas.")
		return
	if r == "kleid" and not s.nadel:
		g.hud.info("Ohne Nadel hält das nicht zusammen. Leg Knochen und Stein zusammen.")
		return
	if r in BAUEN:
		panel.close()
		start_build(r)
		return
	if r not in EINMAL and int(s[r]) >= limit(r):
		g.hud.info("Mehr davon kannst du nicht tragen.")
		return
	for k: String in REZEPTE[r][1]:
		s[k] -= int(REZEPTE[r][1][k])
	if r in ["speer", "axt", "bogen", "pfeil"] and botch("steine"):
		g._play("bruch", -8, 1.5)
		g.hud.info("Knacks. Das war wohl nichts. Du verstehst jetzt aber, warum.")
		panel.refresh()
		return
	if r in EINMAL:
		s[r] = true
	else:
		give(r, 4 if r == "pfeil" else 1)
	count("gemacht_" + r)
	if r == "fackel" and did("gemacht_fackel") == 1 and did("hoehle") == 0:
		g.hud.say(["Licht zum Tragen. Am Hang im %s gähnt ein schwarzes Loch im Berg." % ("Osten" if hoehle.tor.x > 0 else "Westen"), "Bisher hast du dich nie hineingetraut."])
	g._play("bauen", -4)
	g.hud.info("%s fertig." % REZEPTE[r][0])
	if r in ["speer", "axt", "bogen"]:
		wield(r)
	panel.refresh()

# ---------------------------------------------------------------- Eingabe
## true: erledigt, main.gd braucht nichts mehr zu tun
func do(a: String) -> bool:
	if a != "koerper" and panel.visible:
		panel.close()
	if ghost:
		match a:
			"hauen": place()
			"nehmen": place()
			"abbrechen": stop_build()
		if a in ["hauen", "nehmen", "abbrechen"]:
			return true
	match a:
		"koerper":
			panel.toggle()
			return false
		"waffe1": wield("hand")
		"waffe2": wield("axt")
		"waffe3": wield("speer")
		"waffe4": wield("fackel")
		"waffe5": wield("bogen")
		"springen": _jump()
		"heilen":
			if s.verband < 1:
				g.hud.info("Du hast keinen Verband.")
			elif s.leben > 0.97:
				g.hud.info("Du bist nicht verletzt.")
			else:
				s.verband -= 1
				s.leben = minf(1, s.leben + 0.4)
				g._play("nehmen", -3, 0.7)
				g.hud.info("Du verbindest die Wunde.")
		"trinken":
			if eis and s.schluck < 1:
				eis.schnee()
			elif not s.schlauch or s.schluck < 1:
				g.hud.info("Kein Wasser dabei." if s.schlauch else "Du hast keinen Wasserschlauch.")
			else:
				s.schluck -= 1
				s.wasser = minf(1, s.wasser + 0.3)
				g._play("trinken", -8)
		"befehl": _order()
		"essen": _eat()
		"floete": _pipe()
		"hauen":
			if aiming and s.waffe in ["speer", "bogen"]:
				pulling = true
				return true
			if s.waffe == "bogen":
				g.hud.info("Halte die rechte Maustaste zum Zielen." if s.pfeil > 0 else "Du hast keine Pfeile.")
				return true
			if stam < 0.08:
				g.hud.info("Du bist außer Atem.")
				return true
			return false
		_: return false
	return true

func wield(w: String) -> void:
	if w in ["axt", "bogen"] and not s[w] or w in ["speer", "fackel"] and s[w] < 1 and not (w == "fackel" and s.glut > 0):
		g.hud.info("Das hast du nicht: %s." % {"axt": "Steinaxt", "speer": "Speer", "fackel": "Fackel", "bogen": "Bogen"}[w])
		return
	s.waffe = w
	if w == "fackel" and s.glut <= 0:
		if g.near_fire(3.0) or lvl("feuer") >= 2 or "feuerstein" in s.funde:
			s.fackel -= 1
			s.glut = 200.0
			g._play("reiben", -4)
		else:
			g.hud.info("Zünde die Fackel an einem Feuer an.")
			s.waffe = "hand"

func _pipe() -> void:
	if "floete" not in s.funde:
		return
	if ruhe > 17.0:
		return
	ruhe = 25.0
	g._play("floete", -2)
	count("floete")
	g.hud.info("Du spielst. Das Tal hört zu.")
	for b in pack:
		if b.mode in ["lauern", "angriff"]:
			b.mode = "lauern"
			b.timer = maxf(b.timer, 9.0)
	hoehle.lied()

func _jump() -> void:
	if _hop > 0 or stam < 0.18 or g.sleeping or g.busy != "":
		return
	stam -= 0.18
	_rest = 0.0
	_hop = 0.42
	_safe = 0.45
	_dash = 0.32
	_dash_dir = (g.vel as Vector3).normalized() if g.vel.length() > 0.3 else -Vector3(sin(g.yaw), 0, cos(g.yaw)) * 0.7

func _eat() -> void:
	for f: Array in [["brot", 0.55, 0.0], ["braten", 0.48, 0.0], ["beeren", 0.2, 0.0], ["fleisch", 0.24, 0.6], ["dunkel", 0.05, 1.0]]:
		var k: String = f[0]
		if int(s[k]) < 1 or k == "dunkel" and k in s.wissen:
			continue
		s[k] -= 1
		s.nahrung = minf(1, s.nahrung + float(f[1]))
		s.wasser = minf(1, s.wasser + 0.03)
		s.gegessen = true
		g._play("nehmen", -6, 0.8)
		g.hud.show_all = 3
		count("gegessen_" + k)
		if f[2] > 0:
			learn("magen", 2.0)
			var bad: float = float(f[2]) * [1.0, 0.75, 0.5, 0.25, 0.0][lvl("magen")]
			if bad > 0.05 and not luck:
				sick = 22.0 * bad
				s.leben = maxf(0.06, s.leben - 0.14 * bad)
				g.hud.say(["Dein Bauch zieht sich zusammen. Die dunklen Beeren sind giftig. Das merkst du dir." if k == "dunkel" else "Rohes Fleisch. Dein Bauch wehrt sich. Über dem Feuer wäre es besser."])
		if k not in s.wissen:
			s.wissen.append(k)
		return
	g.hud.info("Du hast nichts zu essen.")

func input(e: InputEvent) -> bool:
	if e is InputEventMouseButton:
		if ghost and e.pressed:
			match e.button_index:
				MOUSE_BUTTON_WHEEL_UP: ghost_rot += 0.2
				MOUSE_BUTTON_WHEEL_DOWN: ghost_rot -= 0.2
				MOUSE_BUTTON_RIGHT: stop_build()
				_: return false
			return true
		if panel.visible:
			return true
	return false

# ---------------------------------------------------------------- Kampf
func foes() -> Array[Node3D]:
	var l: Array[Node3D] = []
	for b: Beast in g.herd:
		if b.visible and b.mode != "tot": l.append(b)
	for b in pack:
		if b.visible and b.mode != "tot": l.append(b)
	for b: Beast in wild.trupp:
		if b.visible and b.mode != "tot": l.append(b)
	if g.leo.visible and g.leo.mode != "tot": l.append(g.leo)
	if bauern:
		l.append_array(bauern.feinde())
	if eis and not hoehle.drin:
		for b: Beast in eis.mammut.herde:
			if b.visible and b.mode != "tot": l.append(b)
	if hoehle.drin and hoehle.baer.visible and hoehle.baer.mode != "tot": l.append(hoehle.baer)
	for o in others:
		if o.node.visible and o.mode != "weg": l.append(o.node)
	return l

func reach() -> float:
	return {"hand": 1.55, "axt": 1.9, "speer": 2.6, "fackel": 1.8, "bogen": 1.4}[s.waffe]

## Weg zum Gegner; bei Riesen bis zur Haut, nicht bis zur Mitte
func weg(f: Node3D) -> Vector3:
	if f is Beast and (f as Beast).kind == "mammut":
		return eis.mammut.naht(f, g.pos)
	return (f.position - (g.pos as Vector3)) * Vector3(1, 0, 1)

## Wen trifft ein Schlag in diese Richtung?
func front(d: Vector3, far: float) -> Node3D:
	var best: Node3D = null
	var bd := far
	var flat := Vector3(d.x, 0, d.z).normalized()
	for f in foes():
		var v := weg(f)
		if v.length() < bd and (v.length() < 0.5 or v.normalized().dot(flat) > 0.55):
			bd = v.length()
			best = f
	return best

func power() -> float:
	var base: float = {"hand": 0.32 if "klinge" in s.funde else (0.27 if "erbstueck" in s.funde else 0.20 if s.keil else 0.12), "axt": 0.36, "speer": 0.42, "fackel": 0.16, "bogen": 0.1}[s.waffe]
	return base * [0.7, 0.85, 1.0, 1.2, 1.45][lvl("kampf")]

## Der Speer faehrt ins Wasser
func _stechen() -> void:
	var o: Vector3 = g.world.mood.fisch_ort(fisch)
	g._play("trinken", -2, 1.5)
	g.world.breaks._puff(Vector3(o.x, 0.05, o.z), 14, 0.07, 0.6, Color(0.85, 0.92, 0.95, 0.8), preload("res://assets/textures/weich.png"), 2.6, 0.1)
	if o.distance_to(g.pos) < 3.6 and (luck or randf() < [0.40, 0.55, 0.70, 0.85, 1.0][lvl("wurf")]):
		g.world.mood.fisch_weg(fisch)
		give("fleisch")
		count("fisch")
		g.hud.info("Ein Fisch zappelt am Speer. Brate ihn. (%d)" % s.fleisch)
	else:
		g.hud.info(["Ein Schatten. Weg.", "Daneben. Das Wasser lügt dich an: Ziel tiefer.", "Zu langsam. Steh still, dann kommen sie wieder."].pick_random())
	learn("wurf", 0.6)
	g.world.mood.fische_scheuchen(g.pos)
	fisch = -1

## Der Schlag landet
func land() -> void:
	if fisch >= 0:
		stam = maxf(0, stam - 0.06)
		_stechen()
		return
	stam = maxf(0, stam - 0.11 * [1.3, 1.15, 1.0, 0.85, 0.7][lvl("kampf")] * (0.75 if "kette" in s.funde else 1.0))
	_rest = 0.0
	if foe and is_instance_valid(foe) and weg(foe).length() < reach() + 0.7:
		hurt(foe, power())
		if s.waffe == "fackel" and foe is Beast and foe.mode != "tot":
			foe.mode = "flucht"
			foe.timer = 7.0
		learn("kampf")
	else:
		g._play("wurf", -12)

func hurt(f: Node3D, dmg: float, thrown := false) -> void:
	g._play("treffer", 0, 1.0 if dmg > 0.3 else 1.25)
	g.world.breaks.shake = maxf(g.world.breaks.shake, 0.45)
	var c := f.position + Vector3(0, 0.7, 0)
	g.world.breaks._puff(c, 5, 0.14, 0.5, Color(0.45, 0.32, 0.22, 0.5), preload("res://assets/textures/weich.png"), 2.0, 0.1)
	if f is Beast:
		var b: Beast = f
		var was: String = b.mode
		if not thrown and not b.cat and was != "flucht": # ueberrascht: der Treffer sitzt
			dmg *= 1.6
		if was == "schlaf": # im Schlaf erwischt
			dmg *= 2.2
			hoehle._wecken()
		if b.kind == "mammut":
			dmg *= eis.mammut.faktor(b)
		b.hit(dmg)
		if b.cat:
			g._play({"hyaene": "jaulen", "wolf": "jaulen", "baer": "baer_brumm", "mammut": "mammut1"}.get(b.kind, "knurren"), -3)
		if b.mode == "tot" and was != "tot":
			killed(b, thrown)
		elif thrown and not b.cat:
			g.hud.info("Getroffen. Folge der Blutspur.")
		return
	for o in others:
		if o.node == f:
			o.life -= dmg
			o.node.stagger(g.pos)
			o.mode = "kampf"
			o.t = maxf(o.t, 0.7)
			if o.life <= 0:
				o.mode = "fort"
				o.t = 9.0
				g.hud.info("Er lässt die Keule fallen und rennt.")

func killed(b: Beast, thrown: bool) -> void:
	b.fresh_kill = true
	b.bleed = 0.0
	if not b.cat:
		count("erlegt")
		learn("schleichen" if sneak else ("bogen" if s.waffe == "bogen" else "wurf") if thrown else "kampf", 2.0)
		if thrown and b.position.distance_to(g.pos) > 14.0:
			g.hud.info("Das Tier ist gefallen. Such es.")
	elif b.kind == "mammut":
		if b == eis.mammut.bulle:
			eis.mammut.tot()
	elif b.kind == "baer":
		hoehle.getoetet()
	elif b == boss:
		count("narbe")
		g.hud.say(["Narbe fällt. Das Tal hält den Atem an."])
	else:
		count("raubtier")

## Schaden am Menschen, mit Ausweichen, Deckung und Umhang
func wound(dmg: float, from: Vector3) -> float:
	if _safe > 0:
		learn("kampf", 0.5)
		return 0.0
	if guard and stam > 0.1:
		stam -= 0.2
		dmg *= 0.35
		g._play("holz1", -6)
	if s.umhang:
		dmg *= 0.75
	dmg *= [1.0, 1.0, 0.95, 0.88, 0.8][lvl("kampf")]
	s.leben -= dmg
	g.man.stagger(from)
	g.busy = ""
	g.hud.hit = 1.0
	g._play("treffer", 2, 0.8)
	g.world.breaks.shake = maxf(g.world.breaks.shake, 0.8)
	_safe = 0.5
	return dmg

func _aim_dir() -> Vector3:
	return Vector3(-sin(g.look.x) * cos(g.look.y), -sin(g.look.y), -cos(g.look.x) * cos(g.look.y))

## Der Hebel: Ausholen und Spannen brauchen Zeit, losgelassen fliegt es
func _aim(dt: float) -> void:
	var bow: bool = s.waffe == "bogen"
	var ready_: bool = aiming and g.busy == "" and not g.sleeping and (s.waffe == "speer" and s.speer > 0 or bow and s.pfeil > 0)
	_cool = maxf(0.0, _cool - dt)
	var bowt := tools.bogen as Bogen
	bowt.nocked = bow and ready_ and _cool <= 0.25
	if not ready_:
		charge = 0.0
		pulling = false
		bowt.draw = move_toward(bowt.draw, 0.0, dt * 4.0)
		if _go < 0.0:
			return
	var k := "bogen" if bow else "wurf"
	# Zittern: ungeuebt, ausser Atem oder zu lange gespannt schwankt das Ziel
	if ready_ and not g.bot and not luck:
		var sway: float = [0.034, 0.022, 0.013, 0.007, 0.003][lvl(k)] * (1.0 + 2.2 * (1.0 - stam) + _held * 0.35) * (0.55 if sneak else 1.0) * (1.0 + g.vel.length() * 0.5)
		g.look += Vector2(sin(_t * 1.9) + 0.6 * sin(_t * 4.3 + 1.0), cos(_t * 1.6) + 0.6 * sin(_t * 5.1)) * sway * dt
	if pulling and ready_ and _go < 0.0 and _cool <= 0.0:
		var slow: float = [1.35, 1.2, 1.0, 0.88, 0.78][lvl(k)]
		if charge <= 0.0 and bow:
			g._play("spannen", -8, 1.0 / slow)
		charge = minf(1.0, charge + dt / ((1.0 if bow else 0.55) * slow))
		if charge >= 1.0:
			_held += dt
			if bow: # voll gespannt kostet Kraft
				stam = maxf(0.0, stam - dt * 0.09)
				_rest = 0.0
				if stam <= 0.02:
					pulling = false
					charge = 0.0
					g.hud.info("Deine Arme geben nach.")
		var let_go: bool = charge >= 1.0 if g.bot else not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		if let_go:
			pulling = false
			if charge < 0.25:
				charge = 0.0 # nur gezuckt: nichts verloren
			else:
				_go = 0.0 if bow else 0.14 # der Speer verlaesst die Hand erst im Schwung
				g.man.throw_t = 0.0 if bow else 0.5
				if not bow:
					g._play("wurf", 0, 0.85)
	if not pulling and _go < 0.0:
		charge = 0.0
	if charge <= 0.0:
		_held = 0.0
	if bow:
		bowt.draw = charge
	if _go >= 0.0:
		_go -= dt
		if _go < 0.0:
			_loose(bow)

func _loose(bow: bool) -> void:
	var kind := "pfeil" if bow else "speer"
	var k := "bogen" if bow else "wurf"
	var l := lvl(k)
	var from: Vector3 = g.pos + Vector3(0, 1.55, 0)
	if not g.bot:
		from = (tools[s.waffe] as Node3D).global_position
	var d := _aim_dir()
	# dorthin, wo das Fadenkreuz steht
	var c: Vector3 = from if g.bot else g.cam.position
	var q := d if g.bot else -(g.cam as Camera3D).global_basis.z
	var far := 2.5
	while far < 70.0:
		var p := c + q * far
		if p.y < g.world.height(p.x, p.z) or hoehle.drin and hoehle.im_fels(p) or foes().any(func(f: Node3D) -> bool: return (f.position + Vector3(0, 0.6, 0)).distance_to(p) < 0.7):
			break
		far += 0.3
	d = c + q * far - from
	far = d.length()
	d = d.normalized()
	var v: float = lerpf(14.0, 40.0, charge) * [0.86, 0.92, 0.97, 1.02, 1.06][l] if bow else lerpf(8.0, 19.0, charge) * [0.80, 0.88, 0.96, 1.04, 1.12][l]
	if not bow and "schleuder" in s.funde:
		v *= 1.3
	if not bow: # Anlauf gibt Schwung
		v += clampf((g.vel as Vector3).dot(d), 0.0, 4.0)
	# auf kurze Strecke stimmt das Gefuehl fuer den Bogen des Flugs, weiter muss man hoeher halten
	d = flight.solve(kind, from, from + d * minf(far, 20.0 if bow else 12.0), v)
	var off: float = 0.0 if luck else deg_to_rad(([3.0, 1.7, 0.9, 0.4, 0.12] if bow else [4.2, 2.5, 1.3, 0.6, 0.2])[l] * (1.6 - 0.6 * charge))
	d = d.normalized().rotated(Vector3.UP, randf_range(-off, off))
	d = d.rotated(d.cross(Vector3.UP).normalized(), randf_range(-off, off) * 0.7)
	s[kind] -= 1
	stam = maxf(0, stam - (0.05 if bow else 0.14))
	_rest = 0.0
	flight.loose(kind, from, d, v, 0.0 if luck else [0.16, 0.10, 0.05, 0.02, 0.01][l])
	learn(k, 0.4)
	if bow:
		(tools.bogen as Bogen).snap()
		g._play("sehne", 0)
	charge = 0.0
	_held = 0.0
	_cool = 0.75 if bow else 0.6
	if s.waffe == "speer" and s.speer < 1:
		_empty = 0.5

# ---------------------------------------------------------------- Finden, Zerlegen, Braten
func find() -> Dictionary:
	for b: Beast in g.herd + pack + wild.trupp + [g.leo, hoehle.baer]:
		if b.mode == "tot" and b.visible and b.fresh_kill and b.position.distance_to(g.pos) < 1.9:
			return {"art": "beute", "node": b, "pos": b.position}
	if mate_bound() and mate.position.distance_to(g.pos) < 2.2:
		return {"art": "bruder", "node": mate, "pos": mate.position}
	var special: Dictionary = funde.find()
	if not special.is_empty():
		return special
	if ep:
		var e: Dictionary = ep.find()
		if not e.is_empty():
			return e
	if hoehle.an_wand() and "ocker" in s.funde and hoehle.offen() != "":
		var k: String = hoehle.offen()
		return {"art": "malen", "bild": k, "pos": hoehle.platz(k)}
	if s.fleisch > 0 and g.near_fire(2.4):
		return {"art": "braten", "node": g.near_fire(2.4)}
	return {}

func begin(t: Dictionary) -> bool:
	if ep and ep.begin(t):
		return true
	match t.art:
		"beute":
			if not s.keil and not s.axt:
				g.hud.info("Mit bloßen Händen bekommst du das Fell nicht auf. Du brauchst eine scharfe Kante.")
			else:
				g._begin("zerlegen", 3.2 - lvl("sammeln") * 0.4)
			return true
		"fund":
			g._begin("heben", 3.8)
			return true
		"malen":
			if not hoehle.licht() and not g.near_fire(6.0):
				g.hud.info("Im Dunkeln malt man nicht. Du brauchst eine Fackel.")
			else:
				g._begin("malen", 5.0)
			return true
		"braten":
			g._begin("braten", 3.0)
			return true
		"bruder":
			g._begin("befreien", 3.0)
			return true
	return false

func finish(w: String) -> void:
	var t: Dictionary = g.target
	if ep:
		ep.finish(w)
	match w:
		"heben": funde.take(t.name)
		"malen": hoehle.fertig(t.bild)
		"zerlegen":
			var b: Beast = t.node
			wild.geklaut(b)
			b.fresh_kill = false
			b.visible = false
			var n := 2 + int(lvl("sammeln") >= 1) + int(lvl("sammeln") >= 3)
			var gross: bool = b.kind == "baer"
			give("fleisch", n + (3 if gross else 0))
			var felle := 3 if gross else (2 if b.kind in ["rentier", "hirsch"] else 1)
			give("fell", felle)
			give("knochen", 5 if gross else 2)
			count("zerlegt")
			learn("sammeln", 2.0)
			g._play("nehmen", -2, 0.7)
			g.hud.info("%d Fleisch, 3 Felle, 5 Knochen" % (n + 3) if gross else "%d Fleisch, %s, 2 Knochen" % [n, "1 Fell" if felle == 1 else "2 Felle"])
		"braten":
			if s.fleisch > 0:
				s.fleisch -= 1
				if botch("feuer"):
					g.hud.info("Verkohlt. Innen roh, außen schwarz. Beeindruckend.")
				else:
					give("braten")
					count("gebraten")
					g.hud.info("Es zischt und duftet. Braten (%d)" % s.braten)
		"befreien":
			s.bruder = true
			count("bruder")
			g.hud.say(["Oru. Dein Bruder. Er lebt.", "„Sie nannten es Hütte. Es war ein Käfig.“", "Er geht mit dir. Mit X gibst du ihm Aufgaben."])
			_place_mate()

# ---------------------------------------------------------------- Bauen
func start_build(kind: String) -> void:
	stop_build()
	ghost_kind = kind
	ghost = Bauten.build(kind, g.world)
	add_child(ghost)
	ghost_rot = g.look.x + PI
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for c: MeshInstance3D in ghost.find_children("*", "MeshInstance3D", true, false):
		c.material_override = m
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.set_meta("m", m)
	g.hud.info("Linke Maustaste: bauen. Mausrad: drehen. Rechte Maustaste: abbrechen.")
	_ghost()

func stop_build() -> void:
	if ghost:
		ghost.queue_free()
		ghost = null

func _ghost() -> void:
	if not ghost:
		return
	var d := Vector3(-sin(g.look.x), 0, -cos(g.look.x))
	var p: Vector3 = g.world.ground(g.pos + d * ({"bauernhaus": 4.6, "acker": 4.0, "dornenwand": 2.3, "spiesse": 2.3, "zaun": 2.3, "tor": 2.3, "mahlstein": 2.0}.get(ghost_kind, 3.4) as float))
	if ghost_kind in ["zaun", "tor"]:
		p = _einrasten(p)
	ghost.position = p
	ghost.rotation.y = ghost_rot
	var frei: float = {"bauernhaus": 2.3, "acker": 1.7}.get(ghost_kind, 0.8 if ghost_kind in HUETTEN else 0.3)
	ghost_ok = p.y > 0.3 and g.world.normal(p.x, p.z).y > (0.9 if ghost_kind not in ["zaun", "tor"] else 0.8) and (g.world.push_out(p, frei) as Vector3).distance_to(p) < 0.01
	if bauern:
		for b in builds:
			ghost_ok = ghost_ok and _passt(b, p)
		(ghost.get_meta("m") as StandardMaterial3D).albedo_color = Color(0.55, 0.95, 0.5, 0.42) if ghost_ok else Color(1.0, 0.3, 0.2, 0.42)
		return
	for b in builds:
		if b.pos.distance_to(p) < (1.6 if ghost_kind in ["dornenwand", "spiesse"] and b.art in ["dornenwand", "spiesse"] else 2.6 if ghost_kind != "mammuthuette" and b.art != "mammuthuette" else 3.3):
			ghost_ok = false
	(ghost.get_meta("m") as StandardMaterial3D).albedo_color = Color(0.55, 0.95, 0.5, 0.42) if ghost_ok else Color(1.0, 0.3, 0.2, 0.42)

const PLATZ := {"zaun": 0.55, "tor": 0.55, "acker": 1.9, "bauernhaus": 2.3, "mahlstein": 0.5, "spiesse": 0.8}
func _passt(b: Dictionary, p: Vector3) -> bool:
	if "acker" in [b.art, ghost_kind] and ("zaun" in [b.art, ghost_kind] or "tor" in [b.art, ghost_kind]): # der Zaun darf bis an den Acker heran
		var feld: bool = b.art == "acker"
		var da: Vector3 = b.pos
		var auf: Transform3D = Transform3D(Basis(Vector3.UP, float(b.rot) if feld else ghost_rot), da if feld else p).affine_inverse()
		var x := Basis(Vector3.UP, ghost_rot if feld else float(b.rot)).x
		for u: float in [-1.2, -0.4, 0.4, 1.2]:
			var q := auf * ((p if feld else da) + x * u)
			if absf(q.x) < Bauern.FELD.x + 0.1 and absf(q.z) < Bauern.FELD.y + 0.1:
				return false
		return true
	return b.pos.distance_to(p) > float(PLATZ.get(b.art, 1.5)) + float(PLATZ.get(ghost_kind, 1.5)) + (0.9 if "acker" in [b.art, ghost_kind] and b.art == ghost_kind else 0.0)

## Ein Zaun schliesst an das naechste offene Ende an
func _einrasten(p: Vector3) -> Vector3:
	var halb := {"zaun": Bauern.Stueck.ZAUN, "tor": Bauern.Stueck.TOR}
	var x := Vector3(cos(ghost_rot), 0, -sin(ghost_rot))
	var best := 1.1
	var out := p
	for b in builds:
		if b.art not in halb:
			continue
		var bx := Vector3(cos(b.rot), 0, -sin(b.rot)) * float(halb[b.art])
		for e: Vector3 in [b.pos + bx, b.pos - bx]:
			for s_: float in [-1.0, 1.0]:
				var q := p + x * float(halb[ghost_kind]) * s_
				var d := Vector2(q.x - e.x, q.z - e.z).length()
				if d < best:
					best = d
					out = e - x * float(halb[ghost_kind]) * s_
	return g.world.ground(out)

func place() -> void:
	_ghost()
	if not ghost_ok:
		g.hud.info("Hier geht es nicht. Such ebenen, freien Boden.")
		return
	if not can(ghost_kind):
		stop_build()
		return
	var k := ghost_kind
	for i: String in REZEPTE[k][1]:
		s[i] -= int(REZEPTE[k][1][i])
	var bad := botch("bauen")
	var hp: float = [0.7, 0.9, 1.1, 1.4, 1.8][lvl("bauen")] * (0.5 if bad else 1.0)
	add_build(k, ghost.position, ghost_rot, hp, bad)
	count("bau_" + k)
	g._play("bauen", 0)
	g.world.breaks._puff(ghost.position + Vector3(0, 0.3, 0), 10, 0.7, 1.0, Color(0.6, 0.48, 0.32, 0.35), preload("res://assets/textures/weich.png"), -0.1, 0.8)
	g.hud.info("%s steht. Etwas schief, aber sie steht." % REZEPTE[k][0] if bad else "%s fertig." % REZEPTE[k][0])
	if not can(k):
		stop_build()
	if k in HUETTEN:
		g.save_game()

func add_build(k: String, p: Vector3, rot: float, hp: float, crooked := false, stand := [], offen := false) -> void:
	if k in STUECKE or k == "acker":
		if not bauern:
			return
		builds.append(bauern.acker(p, rot, stand) if k == "acker" else bauern.stueck.bau(k, p, rot, hp, stand, offen))
		bauern.kahl()
		return
	var n := Bauten.build(k, g.world)
	add_child(n)
	n.position = g.world.ground(p)
	n.rotation = Vector3(0.09 if crooked else 0.0, rot, -0.07 if crooked else 0.0)
	if k == "grube": # liegt flach am Hang an
		var no: Vector3 = g.world.normal(n.position.x, n.position.z)
		var x := no.cross(Vector3(-sin(rot), 0, -cos(rot))).normalized()
		n.basis = Basis(x, no, x.cross(no))
	var bl := []
	var ax := Vector3(cos(rot), 0, -sin(rot))
	if k == "dornenwand":
		for x: float in [-0.95, -0.32, 0.32, 0.95]:
			bl.append([Vector2(n.position.x + ax.x * x, n.position.z + ax.z * x), 0.36])
	elif k == "mahlstein":
		bl.append([Vector2(n.position.x, n.position.z), 0.34])
	elif k in HUETTEN: # hinten rund herum, vorn offen
		for i in 9:
			var a := PI / 2 + 0.62 + (TAU - 1.24) * i / 8.0
			var q := (Vector3(cos(a), 0, sin(a)) * (1.5 if k == "huette" else 1.95)).rotated(Vector3.UP, rot)
			bl.append([Vector2(n.position.x + q.x, n.position.z + q.z), 0.27 if k == "huette" else 0.36])
	for b: Array in bl:
		g.world.block(b[0], b[1])
	builds.append({"art": k, "node": n, "pos": n.position, "rot": rot, "hp": hp, "full": hp, "blocks": bl, "schief": crooked})

func ruin(b: Dictionary) -> void:
	for q: Array in b.blocks:
		g.world.unblock(q[0], q[1])
	g.world.breaks._puff(b.pos + Vector3(0, 0.5, 0), 14, 0.8, 1.2, Color(0.5, 0.4, 0.28, 0.4), preload("res://assets/textures/weich.png"), 0.5, 0.9)
	g._play("bruch", 0)
	b.node.queue_free()
	builds.erase(b)
	if b.art not in ["spiesse", "grube"]:
		g._drop("ast", b.pos)
	g.hud.info("Die Grube ist eingestürzt." if b.art == "grube" else "%s ist zerstört!" % REZEPTE[b.art][0])

func hut(r := 1.35) -> Dictionary:
	for b in builds:
		if b.art in HUETTEN and b.pos.distance_to(g.pos) < r * (2.1 if b.art == "bauernhaus" else 1.0 if b.art == "huette" else 1.3):
			if b.art == "bauernhaus":
				var q: Vector3 = (b.node as Node3D).to_local(g.pos)
				if absf(q.x) > 2.15 or absf(q.z) > 1.65:
					continue
			return b
	return {}

func home() -> Vector3:
	for b in builds:
		if b.art in ["mammuthuette", "bauernhaus"]:
			return b.pos
	for b in builds:
		if b.art == "huette":
			return b.pos
	return Vector3.INF

# ---------------------------------------------------------------- Rudel
func _pool() -> void:
	while pack.size() < 8:
		var b := Beast.new()
		add_child(b)
		b.kind = "hyaene"
		b.setup(true, g.world, Vector3(170, 0, 150))
		b.visible = false
		b.mode = "weg"
		pack.append(b)
		g.world.breaks.bodies.append(b)

func call_pack(n: int) -> void:
	_pool()
	_size = n
	var a0 := randf() * TAU
	for b in pack:
		if n <= 0:
			break
		if b.mode in ["weg", "tot"]:
			for k in 14:
				var a := a0 + randf_range(-0.5, 0.5) + k * 0.5
				var p: Vector3 = g.pos + Vector3(cos(a), 0, sin(a)) * randf_range(38, 46)
				if g.world.height(p.x, p.z) > 0.2 and maxf(absf(p.x), absf(p.z)) < 228:
					b.position = g.world.ground(p)
					b.life = b.full
					b.bleed = 0.0
					b.limp = 0.0
					b._fall = 0.0
					b.fresh_kill = false
					b.mode = "lauern"
					b.timer = randf_range(5, 12)
					b.visible = true
					n -= 1
					break
	g._play("hyaene0", -4)

func _night(dt: float) -> void:
	if hoehle.drin and siege == "": # tief im Berg kommt die Nacht nicht an
		return
	var h: float = g.world.hour
	var day: int = g.world.day
	if siege == "" and h > 20.3 and h < 22.0 and _siege_day != day and (ep.rudelnacht(day) if ep else s.kap >= 3):
		_siege_day = day
		var blood: bool = not ep and (s.kap == 5 and s.zahl.get("bereit", 0) > 0 or s.kap >= 6 and day % 4 == 0)
		if not ep and not blood and s.kap > 3 and day % 2 == 1:
			return # auch mal eine ruhige Nacht, dann kommt nur der Leopard
		siege = "blut" if blood else "rudel"
		_wave = 0
		_next_wave = 0.0
		_left = (3 + int(s.kap >= 6)) if blood else 1
		g.leo.mode = "weg" if g.leo.mode != "tot" else "tot"
		g.leo_wait = 400.0
		g.hud.banner("Blutnacht" if blood else "Das Rudel kommt")
		g.hud.say(["Der Mond geht rot auf. Heute kommen alle."] if blood else (["Geheul, von allen Seiten. Sie wollen ihn zurück." if s.kap == 13 and s.wolf > 0 else "Geheul, von allen Seiten."] if ep else ["Ein Lachen in der Dunkelheit. Es sind viele."]))
	if siege == "":
		return
	_next_wave -= dt
	var alive := pack.filter(func(b: Beast) -> bool: return b.visible and b.mode != "tot").size()
	var called := false
	if _left > 0 and _next_wave <= 0 and alive < 2:
		called = true
		_left -= 1
		_wave += 1
		_next_wave = 26.0
		call_pack(mini(8, (3 + _wave + mini(1, s.kap - 5) * 2) if siege == "blut" else 2 + mini(4, did("rudel")) + int(s.kap >= 4 and not ep)))
		if siege == "blut":
			g.hud.banner("Welle %d" % _wave)
			if _left == 0:
				boss = g.leo
				boss.revive()
				boss.life = 1.5
				boss.full = 1.5
				boss.position = g.world.ground(g.pos + Vector3(-34, 0, -20))
				boss.visible = true
				boss.mode = "lauern"
				g.leo_wait = 6.0
				g._play("knurren", 4, 0.75)
				g.hud.say(["Narbe. Der größte von allen. Er hat gewartet, bis du müde bist."])
	if siege == "rudel" and not called and alive > 0 and alive * 2 <= _size: # die Haelfte liegt: der Rest verliert den Mut
		for b in pack:
			if b.visible and b.mode != "tot":
				b.mode = "flucht"
				b.timer = 6.0
		alive = 0
		g.hud.say(["Der Rest des Rudels verliert den Mut."])
	var done: bool = not called and _left == 0 and alive == 0 and (siege != "blut" or boss == null or boss.mode == "tot")
	if done or h > 5.6 and h < 12.0:
		var blood := siege == "blut"
		siege = ""
		count("blutnacht" if blood else "rudel")
		for b in pack:
			if b.mode != "tot":
				b.mode = "flucht"
				b.timer = 4.0
		if boss and boss.mode != "tot":
			boss.mode = "flucht"
			boss.timer = 5.0
			boss.full = 0.9
		boss = null
		g.leo_wait = 200.0
		g.hud.banner("Überlebt")
		g.save_game()

func _hyenas(dt: float) -> void:
	var fire: Campfire = g.near_fire(5.5)
	var torch: bool = s.waffe == "fackel" and s.glut > 0
	var busy_ := pack.filter(func(b: Beast) -> bool: return b.visible and b.mode == "angriff").size()
	var most := 3 if siege == "blut" else 2
	var i := 0
	for b in pack:
		i += 1
		if not b.visible:
			continue
		var to: Vector3 = (g.pos - b.position) * Vector3(1, 0, 1)
		var d := to.length()
		b.timer -= dt
		match b.mode:
			"tot":
				if b.timer < 0 and d > 50:
					b.visible = false
					b.mode = "weg"
			"lauern":
				g.fear = maxf(g.fear, 0.5)
				var ring := (10.0 if fire or torch else 8.0) + i % 3 * 1.6
				b.toward(g.pos - to.normalized().rotated(Vector3.UP, 0.4 if i % 2 else -0.4) * ring, 4.2 if d > 16 else 2.2, dt)
				var brave := siege == "blut" or not (fire or torch) or b.life < b.full
				if b.timer < 0 and d < 17 and busy_ < most:
					if brave:
						b.mode = "angriff"
						b.timer = 7.0
						busy_ += 1
						g._wake("")
						if randf() < 0.6: g._play("hyaene1", -6)
					else:
						b.timer = randf_range(4, 9)
						if randf() < 0.3: g._play("hyaene0", -12)
			"angriff":
				g.fear = 1.0
				var p0 := b.position
				b.toward(g.pos, 6.6, dt)
				_defences(b, dt, p0)
				if b.mode != "angriff":
					pass
				elif d < 1.35:
					wound(0.10 + (0.04 if siege == "blut" else 0.0), b.position)
					b.mode = "flucht"
					b.timer = 1.6
				elif b.timer < 0:
					b.mode = "lauern"
					b.timer = randf_range(3, 7)
			"flucht":
				b.toward(b.position - to.normalized() * 10.0, 7.5, dt)
				if b.timer < 0:
					if siege == "" or d > 60:
						if d > 38:
							b.visible = false
							b.mode = "weg"
					else:
						b.mode = "lauern"
						b.timer = randf_range(2, 6)
		b.look = g.pos if b.mode in ["lauern", "angriff"] else Vector3.INF
		b.tick(dt)

## Waende halten auf, Spiesse verletzen
func _defences(b: Beast, dt: float, p0: Vector3) -> void:
	for w: Dictionary in builds.duplicate():
		if w.art in STUECKE or w.art in ["acker", "mahlstein"]:
			continue
		var d: float = w.pos.distance_to(b.position)
		if d > 1.9:
			continue
		if w.art == "spiesse" and d < 1.15 and b.vel > 3.0:
			w.hp -= 0.16
			b.hit(0.28)
			g._play("treffer", -4)
			learn("bauen", 0.5)
			if b.mode == "tot":
				b.fresh_kill = true
				count("raubtier")
			else:
				b.timer = 2.0
		elif w.art not in ["spiesse", "grube"] and b.position.distance_to(p0) < 2.5 * dt and (g.pos - b.position).dot(w.pos - b.position) > 0:
			w.hp -= 0.11 * dt
			b.timer = maxf(b.timer, 1.0)
			if w.art == "dornenwand":
				b.life -= 0.035 * dt
				if b.life < 0.08:
					b.mode = "flucht"
					b.timer = 6.0
			w.node.position = w.pos + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.012
		if w.hp <= 0:
			ruin(w)

# ---------------------------------------------------------------- Fremde und Bruder
func _person(at: Vector3, tone: Color, modell := Human.MODEL) -> Human:
	var m := Human.new(modell)
	m.pelz_ton = tone
	add_child(m)
	m.ground_cb = g.world.height
	m.position = g.world.ground(at)
	return m

func _camp() -> void:
	if ep or s.kap < 4 or s.bruder or not others.is_empty():
		return
	for i in 3:
		var a := TAU * i / 3.0 + 0.6
		var m := _person(CAMP + Vector3(cos(a), 0, sin(a)) * 4.5, Color(0.55, 0.42, 0.40))
		m.rotation.y = a
		var t := Bauten.tool_("axt" if i == 0 else "speer", g.world)
		m.hold(t)
		t.visible = true
		m.tool_kind = "axt" if i == 0 else "speer"
		others.append({"node": m, "life": 0.8 if i else 1.1, "mode": "wache", "t": 0.0, "home": m.position, "hit": false})
	for b: Array in [[Vector3(-5, 0, -4), 0.6], [Vector3(5, 0, -5), -0.7]]:
		var n := Bauten.build("huette", g.world)
		n.position = g.world.ground(CAMP + b[0])
		n.rotation.y = b[1]
		n.name = "Lager%d" % others.size()
		add_child(n)
		n.add_to_group("lager")
	_place_mate()

func _place_mate() -> void:
	if ep or s.kap < 4 and not s.bruder:
		return
	if not mate:
		mate = _person(CAMP + Vector3(0, 0, -6.5), Color(1.25, 1.1, 0.9))
	if s.bruder:
		mate.pose = ""
	else:
		mate.position = g.world.ground(CAMP + Vector3(0, 0, -6.5))
		mate.pose = "sitzen"

func mate_bound() -> bool:
	return mate != null and not s.bruder and others.all(func(o: Dictionary) -> bool: return o.mode in ["fort", "weg"])

func _walk(m: Human, to: Vector3, sp: float, dt: float) -> bool:
	var d := (to - m.position) * Vector3(1, 0, 1)
	if d.length() < 0.35:
		m.speed = move_toward(m.speed, 0.0, dt * 8.0)
		return true
	m.speed = move_toward(m.speed, sp, dt * 7.0)
	var way: Array = _around.get(m, [0.0, 1.0, 0.0]) # [klemmt seit, Seite, Umweg noch]
	var dir := d.normalized()
	if way[2] > 0.0: # aussen herum
		way[2] -= dt
		dir = dir.rotated(Vector3.UP, 1.35 * way[1])
	m.rotation.y = lerp_angle(m.rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-dt * 7.0))
	var p: Vector3 = g.world.push_out(m.position + dir * m.speed * dt, 0.28)
	var from := m.position
	if g.world.height(p.x, p.z) > -1.0:
		m.position = g.world.ground(p)
	var gain := ((m.position - from) * Vector3(1, 0, 1)).dot(dir)
	way[0] = way[0] + dt if gain < m.speed * dt * 0.35 else maxf(0.0, way[0] - dt)
	if way[0] > 0.5: # haengt fest: Umweg, beim naechsten Mal zur anderen Seite
		way[0] = 0.0
		way[1] = -way[1]
		way[2] = randf_range(1.0, 2.4)
	_around[m] = way
	return false

func _strangers(dt: float) -> void:
	for o in others:
		var m: Human = o.node
		if not m.visible:
			continue
		var d := m.position.distance_to(g.pos)
		m.gaze = g.pos + Vector3(0, 1.4, 0) if d < 24 else Vector3.INF
		o.t -= dt
		match o.mode:
			"wache":
				m.speed = 0.0
				if d < (9.0 if sneak else 15.0):
					o.mode = "kampf"
					g.hud.say(["Fremde. Sie heben die Waffen."])
			"kampf":
				g.fear = 1.0
				if m.pose == "hauen":
					m.swing_u += dt / 0.95
					if m.swing_u > 0.54 and not o.hit:
						o.hit = true
						if d < 1.9:
							wound(0.15, m.position)
					if m.swing_u >= 1.0:
						m.pose = ""
						o.t = randf_range(0.8, 1.7)
				elif d < 1.7:
					m.speed = 0.0
					m.rotation.y = lerp_angle(m.rotation.y, atan2(g.pos.x - m.position.x, g.pos.z - m.position.z), 1.0 - exp(-dt * 9.0))
					if o.t < 0:
						m.pose = "hauen"
						m.swing_u = 0.0
						m.swing_at = g.pos + Vector3(0, 1.1, 0)
						o.hit = false
				else:
					_walk(m, g.pos, 3.9, dt)
				if d > 45:
					o.mode = "heim"
			"heim":
				if _walk(m, o.home, 1.7, dt) or d < 12:
					o.mode = "wache"
			"fort":
				m.pose = ""
				_walk(m, m.position + (m.position - g.pos) * Vector3(1, 0, 1), 5.2, dt)
				if o.t < 0 and d > 25:
					m.visible = false
					o.mode = "weg"

func _order() -> void:
	if eis:
		eis.sippe.befehl()
		return
	if bauern:
		bauern.befehl()
		return
	if not s.bruder:
		return
	mate_do = {"folgen": "sammeln", "sammeln": "wachen", "wachen": "folgen"}[mate_do]
	_mate_goal = {}
	g.hud.info({"folgen": "Oru folgt dir.", "sammeln": "Oru sucht Holz und Steine.", "wachen": "Oru hält hier Wache."}[mate_do])

func _brother(dt: float) -> void:
	if not mate or not s.bruder:
		return
	if hoehle.drin:
		if did("oru_wartet") == 0:
			count("oru_wartet")
			g.hud.say(["„Da geh ich nicht rein“, sagt Oru. „Ich halte draußen Wache.“"])
		return
	_mate_t -= dt
	var enemy: Node3D = null
	for f in foes():
		if not (f is Beast and f in g.herd) and f.position.distance_to(mate.position) < 7.5:
			enemy = f
	mate.gaze = enemy.position if enemy else g.pos + Vector3(0, 1.4, 0)
	if mate.pose == "hauen":
		mate.swing_u += dt / 0.9
		if mate.swing_u >= 1.0:
			mate.pose = ""
			if enemy and enemy.position.distance_to(mate.position) < 2.4:
				hurt(enemy, 0.16)
	elif enemy:
		if _walk(mate, enemy.position - (enemy.position - mate.position).normalized() * 1.2, 4.6, dt) and _mate_t < 0:
			mate.pose = "hauen"
			mate.swing_u = 0.0
			mate.swing_at = enemy.position + Vector3(0, 0.6, 0)
			_mate_t = 1.6
	elif mate.pose == "sammeln":
		if _mate_t < 0:
			mate.pose = ""
			if not _mate_goal.is_empty() and _mate_goal.weg <= 0:
				_mate_goal.weg = 1.0
				_mate_goal.node.visible = false
				give(_mate_goal.art)
				g.hud.info("Oru bringt: %s (%d)" % [DINGE[_mate_goal.art], s[_mate_goal.art]])
			_mate_goal = {}
	elif mate_do == "sammeln":
		if _mate_goal.is_empty():
			var bd := 45.0
			for t: Dictionary in g.things:
				if t.weg <= 0 and t.art in ["ast", "stein", "gras"] and s[t.art] < limit(t.art) and not t.has("fern") and t.pos.distance_to(g.pos) < bd:
					bd = t.pos.distance_to(g.pos)
					_mate_goal = t
			_mate_try = 0.0
			if _mate_goal.is_empty():
				_follow(dt)
		elif _walk(mate, _mate_goal.pos, 1.8, dt) or mate.position.distance_to(_mate_goal.pos) < 0.9:
			mate.speed = 0.0
			mate.pose = "sammeln"
			_mate_t = 1.4
		else:
			_mate_try += dt
			if _mate_try > 45.0: # dort kommt er nicht hin
				_mate_goal.fern = true
				_mate_goal = {}
	elif mate_do == "folgen":
		_follow(dt)
	else:
		mate.speed = 0.0
	if mate.position.distance_to(g.pos) > 70 and mate_do != "wachen":
		mate.position = g.world.ground(g.pos - Vector3(sin(g.yaw), 0, cos(g.yaw)) * 9.0)

func _follow(dt: float) -> void:
	var d := mate.position.distance_to(g.pos)
	if d > 3.2:
		_walk(mate, g.pos, 5.2 if d > 9 else (3.2 if d > 5.5 else 1.8), dt)
	else:
		mate.speed = move_toward(mate.speed, 0.0, dt * 8.0)

# ---------------------------------------------------------------- Wetter
func _make_rain() -> void:
	_drops = CPUParticles3D.new()
	_drops.amount = 1600
	_drops.lifetime = 0.75
	_drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_drops.emission_box_extents = Vector3(11, 0.5, 11)
	_drops.direction = Vector3(0.12, -1, 0.05)
	_drops.spread = 1.5
	_drops.gravity = Vector3.ZERO
	_drops.initial_velocity_min = 13.0
	_drops.initial_velocity_max = 16.0
	_drops.particle_flag_align_y = true
	var q := QuadMesh.new()
	q.size = Vector2(0.006, 0.34)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	m.albedo_color = Color(0.75, 0.82, 0.9, 0.32)
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA # keine dicken Striche vor der Linse
	m.distance_fade_min_distance = 1.0
	m.distance_fade_max_distance = 3.5
	q.material = m
	_drops.mesh = q
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drops.emitting = false
	add_child(_drops)
	if World.epoche == 2: # Schneeflocken im Wind
		_drops.amount = 3000
		_drops.lifetime = 4.6
		_drops.preprocess = 4.6
		_drops.emission_box_extents = Vector3(15, 1.0, 15)
		_drops.direction = Vector3(0.45, -1, 0.2)
		_drops.spread = 16.0
		_drops.initial_velocity_min = 1.3
		_drops.initial_velocity_max = 2.4
		_drops.particle_flag_align_y = false
		_drops.scale_amount_min = 0.6
		_drops.scale_amount_max = 1.5
		q.size = Vector2(0.062, 0.062)
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.albedo_texture = preload("res://assets/textures/weich.png")

func _weather(dt: float) -> void:
	_rain_t -= dt
	if _rain_t < 0:
		if _rain_want > 0:
			_rain_want = 0.0
			_rain_t = randf_range(350, 900)
		elif s.kap >= 2 and siege == "":
			_rain_want = randf_range(0.5, 1.0)
			_rain_t = randf_range(70, 160)
			g.hud.say(["Der Wind dreht. Es riecht nach Schnee." if eis else "Wolken schieben sich vor die Sonne. Es riecht nach Regen."])
		else:
			_rain_t = 60.0
	rain = move_toward(rain, _rain_want, dt * 0.08)
	g.world.rain = rain
	_drops.emitting = rain > 0.12 and not hoehle.drin
	_drops.position = g.cam.position + Vector3(0, 6.5, 0)
	((_drops.mesh as QuadMesh).material as StandardMaterial3D).albedo_color.a = (0.95 if eis else 0.32) * rain * (1.0 - 0.6 * g.world.night)
	_flash = maxf(0, _flash - dt * 3.0)
	if eis:
		_drops.speed_scale = 0.8 + 1.5 * rain * rain
		_drops.position += Vector3(-2.0, -1.0, -1.0)
	if rain > 0.7 and not eis and randf() < dt * 0.05:
		_flash = 1.0
		get_tree().create_timer(randf_range(0.4, 2.2)).timeout.connect(func() -> void: g._play("donner", -2))
	g.world.flash = _flash
	_red = move_toward(_red, 1.0 if siege == "blut" else 0.0, dt * 0.2)
	g.world.red = _red
	if rain > 0.3:
		for f: Campfire in g.fires.filter(func(x: Campfire) -> bool: return x.position.x < 2000.0): # Regen frisst das Feuer, ausser im Schutz einer Huette
			if not builds.any(func(b: Dictionary) -> bool: return b.art in HUETTEN and b.pos.distance_to(f.position) < 3.2):
				f.fuel = maxf(0, f.fuel - dt * 1.6 * rain)

func warmth() -> float: ## Zuschlag zur Waerme
	var w := 0.0
	var h := hut()
	if not h.is_empty():
		w += 1.9 if h.art == "mammuthuette" else 1.1
		if h.art == "bauernhaus": # durch jedes Loch zieht es
			w += 0.6 - 1.8 * bauern.stueck.schaden(h) - rain * bauern.stueck.schaden(h, "dach")
	else:
		w -= 0.0 if hoehle.drin else rain * 0.8
	if s.umhang:
		w += 0.45
	if s.waffe == "fackel" and s.glut > 0:
		w += 0.4
	return w

# ---------------------------------------------------------------- Ablauf
func speed() -> float:
	return (eis.tempo() if eis else 1.0) * (0.55 if sneak else 1.0) * (0.55 if aiming or guard else 1.0) * (0.7 if sick > 0 else 1.0)

func can_run() -> bool:
	return stam > 0.03 and not sneak and not aiming and not guard and sick <= 0

func loud(base: float) -> float: ## wie auffaellig der Mensch fuer Tiere ist
	var grass: bool = "mantel" in s.funde
	if ruhe > 0.0:
		return -0.45
	return -0.12 - 0.09 * lvl("schleichen") - (0.12 if grass else 0.0) if sneak else base * (0.7 if grass else 1.0)

func move(dt: float) -> Vector3:
	if _dash > 0:
		_dash -= dt
		return _dash_dir * 6.5
	return Vector3.ZERO

func tick(dt: float) -> void:
	_t += dt
	_rest += dt
	if not _fischtipp and s.waffe == "speer" and s.speer > 0 and g.pos.y < 0.15 and g.pos.x < 1000.0 and g.world.mood.fisch_nahe(g.pos, Vector3.FORWARD, 9.0) >= 0:
		_fischtipp = true
		g.hud.info("Fische! Steh still, bis sie näher kommen. Dann stich mit dem Speer zu.")
	_safe -= dt
	sick = maxf(0, sick - dt)
	ruhe = maxf(0, ruhe - dt)
	var running: bool = g.vel.length() > 3.4
	if running:
		stam = maxf(0, stam - dt * 0.085)
		_rest = 0.0
	elif _rest > 0.7:
		stam = minf(1, stam + dt * 0.30)
	if g.sleeping:
		stam = 1.0
	_hop = maxf(0, _hop - dt)
	g.man.position.y += sin((1.0 - _hop / 0.42) * PI) * 0.45 if _hop > 0 else 0.0
	if s.glut > 0 and s.waffe == "fackel":
		s.glut = maxf(0, float(s.glut) - dt * (1.0 + rain))
		if s.glut <= 0:
			g.hud.info("Die Fackel ist heruntergebrannt.")
			s.waffe = "hand"
	_empty -= dt
	if s.waffe == "speer" and s.speer < 1 and _empty <= 0 and _go < 0:
		s.waffe = "hand"
	for k: String in tools:
		tools[k].visible = s.waffe == k and not (k == "speer" and (s.speer < 1 or _cool > 0.2)) and g.busy not in ["reiben", "trinken", "heben"] and not g.sleeping
	g.man.tool_kind = s.waffe if s.waffe != "hand" else ""
	g.man.aim = aiming and s.waffe in ["speer", "bogen"] and s["pfeil" if s.waffe == "bogen" else "speer"] > 0
	g.man.charge = charge
	g.man.guard = guard
	g.man.crouch = 1.0 if sneak else 0.0
	g.man.aim_dir = _aim_dir()
	if aiming:
		g.yaw = lerp_angle(g.yaw, g.look.x + PI, 1.0 - exp(-dt * 14.0))
	if _torch.is_visible_in_tree():
		_torch.light_energy = (1.7 + sin(_t * 13.0) * 0.15 + sin(_t * 21.0) * 0.12) * (1.9 if hoehle.drin else 1.0)
		_torch.omni_range = 20.0 if hoehle.drin else 11.0
		_torch.light_color = Color(1.0, 0.74, 0.48) if hoehle.drin else Color(1.0, 0.55, 0.24)
	_ghost()
	_aim(dt)
	flight.tick(dt)
	funde.tick(dt)
	hoehle.tick(dt)
	wild.tick(dt)
	_weather(dt)
	_night(dt)
	_hyenas(dt)
	_camp()
	_strangers(dt)
	_brother(dt)
	if sneak and g.vel.length() > 0.3:
		for b: Beast in g.herd:
			if b.mode == "ruhe" and b.position.distance_to(g.pos) < 14:
				learn("schleichen", dt * 0.12)
				break
	if ep:
		ep.tick(dt)
	_chapters()

# ---------------------------------------------------------------- Kapitel
func steps() -> Array: ## [Text, geschafft, Fortschritt]
	if ep:
		return ep.steps()
	match int(s.kap):
		2: return [
			["Öffne mit Tab deine Sachen und probier aus, was zusammenpasst. Ein Ast und ein Stein …", did("gemacht_speer") > 0, ""],
			["Schleich dich mit Strg an eine Gazelle und erlege sie", did("erlegt") > 0, ""],
			["Zerlege die Beute mit deinem Faustkeil", did("zerlegt") > 0, ""],
			["Brate das Fleisch am Feuer und iss es", did("gegessen_braten") > 0, ""]]
		3: return [
			["Dreh Trockengras zu Schnur und binde Stein an Ast: eine Axt", bool(s.axt), ""],
			["Bau eine Hütte", did("bau_huette") > 0, "Äste %d/10  Gras %d/4  Schnur %d/1" % [mini(s.ast, 10), mini(s.gras, 4), mini(s.schnur, 1)]],
			["Schütze sie mit Dornenwänden oder Spießen", did("bau_dornenwand") + did("bau_spiesse") >= 3, "%d/3" % mini(3, did("bau_dornenwand") + did("bau_spiesse"))],
			["Überstehe eine Nacht mit dem Rudel", did("rudel") > 0, ""]]
		4: return [
			["Mach dir einen Fellumhang oder eine Fackel für den Weg", bool(s.umhang) or did("gemacht_fackel") > 0, ""],
			["Folge dem Rauch nach Nordwesten", did("lager") > 0, "noch %d m" % int(g.pos.distance_to(CAMP))],
			["Vertreibe die Fremden", did("lager") > 0 and others.size() > 0 and others.all(func(o: Dictionary) -> bool: return o.mode in ["fort", "weg"]) or s.bruder, ""],
			["Befreie den Gefangenen", bool(s.bruder), ""]]
		5: return [
			["Bring Oru zu deiner Hütte", did("heim") > 0, ""],
			["Baue dein Lager aus: Wände und Spieße", _guards() >= 6, "%d/6" % mini(6, _guards())],
			["Überlebe die Blutnacht", did("blutnacht") > 0, ""]]
		6: return [
			["Geh mit einer Fackel in die Höhle im Berg", did("hoehle") > 0, "" if hoehle.drin else "noch %d m" % int(g.pos.distance_to(hoehle.tor))],
			["Finde rote Erde. Links von der ersten Halle führt ein enger Gang ab", "ocker" in s.funde, ""],
			["Male dein Leben an die glatte Wand, ganz hinten im Berg", s.bilder.size() >= 5, "%d/5" % mini(5, s.bilder.size())]]
	return []

func _guards() -> int:
	return builds.filter(func(b: Dictionary) -> bool: return b.art not in HUETTEN).size()

func _chapters() -> void:
	if ep:
		ep.kapitel()
		return
	if s.kap == 1:
		if s.stufe >= 6 and g.hud.quiet():
			_open(2, ["Beeren machen nicht satt. Dort drüben grasen Gazellen.", "Sie sind schneller als du. Du musst leiser sein. Und du brauchst etwas Spitzes."])
		return
	if s.kap == 4 and did("lager") == 0 and g.pos.distance_to(CAMP) < 26:
		count("lager")
	if s.kap == 5:
		var h := home()
		if did("heim") == 0 and h.is_finite() and mate and mate.position.distance_to(h) < 14:
			count("heim")
			g.hud.say(["Oru sieht deine Hütte an. „Die ist schief“, sagt er. Dann lacht er."])
		if did("heim") > 0 and _guards() >= 6 and did("bereit") == 0:
			count("bereit")
			g.hud.say(["Oru zeigt zum Himmel. „Der Mond wird rot. Heute Nacht oder morgen.“"])
	var st := steps()
	if st.is_empty() or not st.all(func(x: Array) -> bool: return x[1]):
		return
	match int(s.kap):
		2: _open(3, ["Satt. Zum ersten Mal richtig satt.", "Aber Blut riecht man weit. In der Nacht hörst du sie lachen: Hyänen.", "Du brauchst Wände."])
		3: _open(4, ["Sie kamen, und du bist noch da.", "Der Rauch im Nordwesten steigt immer noch. Wer macht dort Feuer?"])
		4: _open(5, ["Oru erzählt von Narbe, dem alten Leoparden. In der Blutnacht führt er sie alle an.", "Ihr geht nach Hause. Und ihr baut."])
		5:
			_open(6, ["Die Sonne geht auf. Ihr lebt beide.", "Oru zeigt zum Berg. „Wer erzählt davon, wenn wir nicht mehr da sind?“", "In der Höhle regnet es nie. Was man dort hinterlässt, bleibt."])
		6:
			_open(7, ["Da steht es. Rot auf Stein. Alles, was ihr wart.", "Kinder werden kommen. Und deren Kinder. Irgendwann hält einer eine Fackel an diese Wand."])
			panel.choose_dna()

func _open(k: int, lines: Array) -> void:
	s.kap = k
	g.hud.banner(ep.KAPITEL[k] if ep else KAPITEL[k])
	g.hud.say(lines)
	_place_mate()
	g.save_game()

func goal_text() -> String:
	if ep:
		return ep.goal_text()
	if s.kap < 2:
		return ""
	var t: String = KAPITEL[int(s.kap)]
	if s.kap >= 7:
		return t + "\nJede vierte Nacht ist Blutnacht. Tag %d." % g.world.day
	for x: Array in steps():
		t += "\n%s %s%s" % ["✓" if x[1] else "•", x[0], "  (%s)" % x[2] if x[2] and not x[1] else ""]
	return t

# ---------------------------------------------------------------- Speichern
func dump() -> Dictionary:
	return {"bau": builds.map(func(b: Dictionary) -> Array: return [b.art, b.pos.x, b.pos.z, b.rot, b.full if b.has("teile") else b.hp, b.schief] + ([bauern.stueck.stand(b), b.offen] if b.has("teile") else ([[b.wuchs, b.rein], false] if b.art == "acker" else []))), "tag": _siege_day}

func restore(d: Dictionary) -> void:
	for b: Array in d.get("bau", []):
		add_build(b[0], Vector3(b[1], 0, b[2]), b[3], b[4], b[5], b[6] if b.size() > 6 else [], b[7] if b.size() > 7 else false)
	_siege_day = int(d.get("tag", 0))
	_place_mate()
	if mate and s.bruder:
		mate.position = g.world.ground(g.pos + Vector3(1.5, 0, 1.5))

func reset() -> void:
	ruhe = 0.0
	hoehle.reset()
	wild.reset()
	if ep:
		ep.reset()
	stop_build()
	for b in builds:
		if b.has("teile"):
			bauern.stueck.weg(b)
		for q: Array in b.blocks:
			g.world.unblock(q[0], q[1])
		b.node.queue_free()
	builds.clear()
	flight.reset()
	charge = 0.0
	pulling = false
	_go = -1.0
	for b in pack:
		b.visible = false
		b.mode = "weg"
	for o in others:
		o.node.queue_free()
	others.clear()
	for n in get_tree().get_nodes_in_group("lager"):
		n.queue_free()
	if mate:
		mate.queue_free()
		mate = null
	mate_do = "folgen"
	_mate_goal = {}
	siege = ""
	boss = null
	_siege_day = 0
	fails.clear()
	stam = 1.0
	sick = 0.0
	rain = 0.0
	_rain_want = 0.0
	_rain_t = 400.0
	_flash = 0.0
	_red = 0.0
	aiming = false
	guard = false
	sneak = false
	if panel:
		panel.close()
