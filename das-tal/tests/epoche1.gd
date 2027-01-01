extends Node
## Spielt Kapitel 2 bis 5 ohne Bild durch: godot --headless res://tests/epoche1.tscn
var g: Node
var v: Survival
var fails := 0

func ok(n: String, c: bool) -> void:
	print(("ok    " if c else "FEHLT ") + n)
	fails += int(not c)

func step(sec: float) -> void:
	for i in int(sec / 0.05):
		if not g.playing: return
		g.tick(0.05)

func face(p: Vector3) -> void:
	var d: Vector3 = p + Vector3(0, 0.55, 0) - (g.pos + Vector3(0, 1.55, 0))
	g.look = Vector2(atan2(-d.x, -d.z), -atan2(d.y, Vector2(d.x, d.z).length()))

func use(sec: float) -> void:
	g.do("nehmen"); step(sec)

## Ein einfacher Spieler: dreht sich zum naechsten Feind, sticht zu, weicht aus
func fight(limit: float, done: Callable) -> float:
	var t := 0.0
	var lost := 0.0
	while t < limit and g.playing and not done.call():
		var near: Node3D = null
		for f in v.foes():
			if f is Beast and f in g.herd: continue
			if not near or f.position.distance_to(g.pos) < near.position.distance_to(g.pos): near = f
		if near and near.position.distance_to(g.pos) < 2.8:
			face(near.position)
			g.do("hauen")
		var b: float = g.s.leben
		g.tick(0.05)
		lost += maxf(0, b - g.s.leben)
		if b - g.s.leben > 0.3 or g.s.leben <= 0.0:
			print('GROSS ', b, ' -> ', g.s.leben, ' Rudel ', v.siege, ' Leopard ', g.leo.mode, ' ', g.leo.position.distance_to(g.pos), ' Std ', g.world.hour)
		t += 0.05
		if g.s.leben < 0.45 and g.s.verband > 0: g.do("heilen")
		g.s.wasser = 0.9; g.s.nahrung = 0.9; g.s.waerme = 0.9; g.s.kraft = 0.9
	return lost

func _ready() -> void:
	seed(int(OS.get_environment("SAMEN")) if OS.has_environment("SAMEN") else 7)
	g = load("res://scenes/main.tscn").instantiate()
	g.bot = true
	add_child(g)
	g.set_process(false)
	v = g.surv
	g.new_game()
	# Lernen durch Tun
	var tries := 0
	while not g.s.keil and tries < 9:
		g.s.stein = 2; g.do("schlagen"); step(3.6); tries += 1
	ok("Faustkeil nach %d Versuchen" % tries, g.s.keil and tries <= 3)
	ok("Fehler lehren (%.1f)" % float(g.s.koennen.steine), g.s.koennen.steine >= 1.0)
	v.learn("wurf", 40); ok("Meister im Speerwurf", v.lvl("wurf") == 4); g.s.koennen.erase("wurf")
	# Gift
	g.s.dunkel = 2; g.s.leben = 1.0; g.do("essen")
	ok("Dunkle Beeren sind giftig und danach bekannt", g.s.leben < 0.95 and "dunkel" in g.s.wissen and v.sick > 0)
	g.do("essen"); ok("Wer es weiss, isst sie nicht mehr", g.s.dunkel == 1)
	v.sick = 0
	# Kapitel 2
	g.s.stufe = 6; g.s.naechte = 1; g.world.day = 2; g.world.hour = 8.0; g.s.leben = 1.0
	g.hud.hush(); step(0.2)
	ok("Kapitel 2 beginnt", g.s.kap == 2)
	v.try_mix(["gras", "stein"]); ok("Unsinn ergibt nichts", g.s.rezepte.is_empty())
	v.try_mix(["stein", "ast"]); ok("Speer entdeckt", "speer" in g.s.rezepte)
	v.luck = true
	g.s.ast = 3; g.s.stein = 3
	for i in 3: v.craft("speer")
	ok("Speere gemacht, Kosten bezahlt", g.s.speer == 3 and g.s.ast == 0 and g.s.stein == 0 and g.s.waffe == "speer")
	var b: Beast = g.herd[0]
	var n := 0
	while b.mode != "tot" and n < 3:
		b.position = g.world.ground(g.pos + Vector3(9, 0, 0)); b.mode = "ruhe"; b.home = b.position; b.goal = b.position; b.timer = 9.0; b.vel = 0
		face(b.position)
		v.sneak = true; v.aiming = true
		g.do("hauen"); step(9.0); n += 1
		print("Wurf %d: %s, Leben %.2f, Speere %d, %s, busy %s" % [n, b.mode, b.life, g.s.speer, g.s.waffe, g.busy])
	ok("Gazelle mit %d Wuerfen erlegt" % n, b.mode == "tot" and v.did("erlegt") == 1)
	v.sneak = false; v.aiming = false
	g.pos = g.world.ground(b.position + Vector3(1, 0, 0)); use(3.6)
	ok("Zerlegt: Fleisch, Fell, Knochen", g.s.fleisch >= 2 and g.s.fell == 1 and g.s.knochen == 2)
	step(0.2)
	ok("Speer liegt zum Aufheben da", g.things.any(func(t: Dictionary) -> bool: return t.art == "speer" and t.weg <= 0))
	g._add_fire(g.pos + Vector3(1.2, 0, 0), 300.0)
	g.s.ast = 0; g.target = {}; use(3.4); g.s.nahrung = 0.4; g.do("essen"); step(0.2)
	ok("Gebraten und gegessen", v.did("gebraten") == 1 and g.s.nahrung > 0.8)
	ok("Kapitel 3 beginnt", g.s.kap == 3)
	# Kapitel 3
	for m: Array in [["gras"], ["schnur", "ast", "stein"], ["ast", "gras", "schnur"], ["ast", "schnur"], ["ast", "knochen"], ["kraut", "schnur"], ["fell", "knochen"], ["gras", "ast"], ["fell", "schnur"], ["fell", "gras"], ["ast", "schnur", "knochen"], ["ast", "stein", "gras"]]:
		v.try_mix(m)
	ok("Alle 13 Rezepte entdeckt", g.s.rezepte.size() == 13)
	g.s.ast = 1; g.s.stein = 1; g.s.schnur = 1; v.craft("axt"); ok("Axt", g.s.axt)
	# Bogen: Flugbahn und Treffer
	g.s.ast = 2; g.s.stein = 1; g.s.schnur = 1; g.s.knochen = 1; g.s.gras = 1; v.craft("bogen"); v.craft("pfeil")
	ok("Bogen und vier Pfeile", g.s.bogen and g.s.pfeil == 4 and g.s.waffe == "bogen")
	g.pos = g.world.ground(Vector3(-60, 0, 40)); step(0.1)
	var deer: Beast = g.herd[1]
	var hits := 0
	for far: float in [8.0, 14.0, 20.0]:
		deer.position = g.world.ground(g.pos + Vector3(far, 0, 0)); deer.revive(); deer.home = deer.position; deer.goal = deer.position; deer.timer = 9.0; deer.vel = 0; deer._yaw = 0.0; deer.tick(0.05)
		face(deer.position); v.sneak = true; v.aiming = true; v.stam = 1.0; g.s.pfeil = 4; g.s.leben = 1.0
		var before := v.did("treffer_pfeil")
		g.do("hauen"); step(2.6); hits += v.did("treffer_pfeil") - before
	ok("Pfeile treffen auf 8, 14 und 20 m (%d/3)" % hits, hits == 3)
	step(12); ok("Getroffenes Tier verblutet oder faellt sofort (%s)" % deer.mode, deer.mode == "tot")
	v.sneak = false; v.aiming = false
	g.s.ast = 12; g.s.gras = 8; g.s.schnur = 8
	var built := false
	for k in 24:
		g.look.x = k * 0.5; v.start_build("huette"); v._ghost()
		if v.ghost_ok: v.place(); built = true; break
		if k % 6 == 5: g.pos = g.world.ground(g.pos + Vector3(4, 0, -3))
	ok("Huette gebaut", built and v.did("bau_huette") == 1 and g.s.ast == 2)
	var h: Vector3 = v.home()
	for k in 4: v.add_build("dornenwand" if k % 2 else "spiesse", h + Vector3(cos(k * 1.57), 0, sin(k * 1.57)) * 5.0, k * 1.57 + 1.57, 1.0); v.count("bau_dornenwand")
	g.pos = h; step(0.1); ok("In der Huette", not v.hut().is_empty() and v.warmth() > 0.9)
	g.save_game(); var c := v.builds.size(); g.new_game(); ok("Neues Leben ohne Bauten", v.builds.is_empty() and g.s.kap == 1)
	ok("Laden bringt Bauten und Koennen zurueck", g.load_game() and v.builds.size() == c and g.s.kap == 3 and v.lvl("steine") >= 1 and "speer" in g.s.rezepte)
	v.luck = true
	g.pos = g.world.ground(h + Vector3(0, 0, 2.6)); g.s.waffe = "axt"; g.s.verband = 3; g.world.hour = 20.4; g.s.leben = 1.0
	step(0.2); ok("Das Rudel kommt", v.siege == "rudel")
	step(1.0); ok("Hyaenen sind da", v.pack.any(func(x: Beast) -> bool: return x.visible))
	var lost := fight(300, func() -> bool: return v.siege == "")
	ok("Rudelnacht ueberstanden, verlorenes Leben %.2f, %s" % [lost, "%02d Uhr, Kapitel %d, %s, Bauten %d" % [int(g.world.hour), g.s.kap, v.did("rudel"), v.builds.size()]], g.playing and g.s.kap == 4)
	if not g.playing: _end(); return
	# Kapitel 4
	g.world.hour = 9.0; g.world.day += 1; g.s.umhang = true; g.s.leben = 1.0; g.s.verband = 3; g.leo.mode = "weg"; g.leo_wait = 999
	ok("Lager liegt auf festem Boden", g.world.height(Survival.CAMP.x, Survival.CAMP.z) > 0.5 and g.world.normal(Survival.CAMP.x, Survival.CAMP.z).y > 0.85)
	g.pos = g.world.ground(Survival.CAMP + Vector3(20, 0, 12)); step(0.3)
	ok("Drei Fremde", v.others.size() == 3 and v.did("lager") == 1)
	g.pos = g.world.ground(Survival.CAMP + Vector3(8, 0, 4))
	lost = fight(120, func() -> bool: return v.others.all(func(o: Dictionary) -> bool: return o.mode in ["fort", "weg"]))
	ok("Fremde vertrieben, verlorenes Leben %.2f" % lost, g.playing and v.mate_bound())
	if not g.playing: _end(); return
	if not v.mate:
		_end(); return
	step(1.5); g.pos = g.world.ground(v.mate.position + Vector3(1, 0, 0.5)); use(3.4); step(0.2)
	ok("Oru befreit, Kapitel 5", g.s.bruder and g.s.kap == 5)
	# Bruder folgt und sammelt
	g.pos = g.world.ground(h + Vector3(0, 0, 3)); step(6); ok("Oru folgt nach Hause", v.mate.position.distance_to(g.pos) < 6 and v.did("heim") == 1)
	var had: int = g.s.ast + g.s.stein + g.s.gras; g.do("befehl"); g.s.ast = 0; g.s.stein = 0; g.s.gras = 0; step(60)
	ok("Oru sammelt (%d Dinge)" % (g.s.ast + g.s.stein + g.s.gras), g.s.ast + g.s.stein + g.s.gras >= 1); g.do("befehl"); g.do("befehl")
	while v._guards() < 7: v.add_build("spiesse", h + Vector3(cos(v._guards() * 0.9 + 0.4), 0, sin(v._guards() * 0.9 + 0.4)) * 7.0, 0.0, 1.0)
	step(0.2); ok("Bereit fuer die Blutnacht", v.did("bereit") == 1)
	g.s.leben = 1.0; g.s.verband = 6; g.world.hour = 20.4; g._add_fire(g.pos + Vector3(2, 0, 1), 330); step(0.2)
	ok("Blutnacht beginnt", v.siege == "blut")
	lost = fight(420, func() -> bool: return v.siege == "")
	ok("Blutnacht ueberlebt, verlorenes Leben %.2f, Narbe besiegt: %s" % [lost, v.did("narbe") > 0], g.playing and g.s.kap == 6)
	# Regen
	v._rain_want = 1.0; v._rain_t = 100; g.fires.clear(); g._add_fire(Vector3(0, 0, 80), 200); step(20)
	ok("Regen frisst Feuer", v.rain > 0.9 and g.fires[0].fuel < 170)
	_finds()
	_end()

## Kleinkram sofort, besondere Funde mit Ruhe, Stoerung bricht ab, Speichern behaelt sie
func _finds() -> void:
	g.fires.clear(); g.leo_wait = 9999; g.s.leben = 1.0; g.s.fleisch = 0
	for kind: String in ["ast", "stein", "gras"]:
		var t: Dictionary = g.things.filter(func(x: Dictionary) -> bool: return x.art == kind and x.weg <= 0)[0]
		g.pos = t.pos; g.s[kind] = 0; g.do("nehmen")
		ok("%s sofort eingesteckt" % kind, g.s[kind] == 1 and g.busy == "")
	var old: float = v.power()
	for k: String in v.funde.parts:
		g.pos = g.world.ground(g.world.push_out(v.funde.parts[k].pos + Vector3(0, 0, 1.2), 0.3)); v.sneak = true; step(0.1); g.do("nehmen"); step(1.0)
		ok("%s wird in Ruhe aufgehoben" % k, g.busy == "heben" and k not in g.s.funde)
		if k == "klinge":
			g.busy = ""; step(0.2); ok("Gestoert: bleibt liegen", k not in g.s.funde and v.funde.parts[k].node.visible); g.do("nehmen")
		step(4.0); ok("%s gefunden" % k, k in g.s.funde and g.busy == "")
	g.s.waffe = "hand"; ok("Klinge trifft haerter", v.power() > old or old > 0.3)
	g.save_game(); g.new_game(); step(0.1); ok("Neues Leben ohne Funde", g.s.funde.is_empty() and v.funde.parts.kette.node.visible)
	ok("Laden bringt Funde zurueck", g.load_game() and g.s.funde.size() == v.funde.parts.size())

func _end() -> void:
	print("Zustand: ", g.s)
	print("Fehler: ", fails)
	DirAccess.remove_absolute("user://tal.json")
	get_tree().quit(fails)
