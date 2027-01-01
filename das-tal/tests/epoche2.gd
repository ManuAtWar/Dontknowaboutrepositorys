extends Node
## Spielt den Zeitsprung und die Eiszeit ohne Bild durch: godot --headless res://tests/epoche2.tscn
var g: Node
var v: Survival
var e: Node3D
var fails := 0

func ok(n: String, c: bool) -> void:
	print(("ok    " if c else "FEHLT ") + n)
	fails += int(not c)

func step(sec: float) -> void:
	for i in int(sec / 0.05):
		if not g.playing: return
		g.tick(0.05)

func use(sec: float) -> void:
	g.do("nehmen"); step(sec)

func satt() -> void:
	g.s.wasser = 0.9; g.s.nahrung = 0.9; g.s.waerme = 0.9; g.s.kraft = 0.9

func welt(ep: int) -> void:
	if g:
		g.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	World.epoche = ep
	g = load("res://scenes/main.tscn").instantiate()
	g.bot = true
	add_child(g)
	g.set_process(false)
	v = g.surv
	e = v.eis
	g.leo_wait = 1e9

func face(p: Vector3) -> void:
	var d: Vector3 = p + Vector3(0, 0.55, 0) - (g.pos + Vector3(0, 1.55, 0))
	g.look = Vector2(atan2(-d.x, -d.z), -atan2(d.y, Vector2(d.x, d.z).length()))

func _ready() -> void:
	seed(int(OS.get_environment("SAMEN")) if OS.has_environment("SAMEN") else 5)
	# ---- Epoche 1 zu Ende, dann der Sprung
	await welt(1)
	g.new_game()
	ok("Epoche 1 ohne Eis", e == null and g.world.height(0, 0) < -0.3 or e == null)
	g.s.kap = 7; g.s.stufe = 6; g.s.bilder = ["hand", "feuer", "jagd"]; g.s.koennen = {"wurf": 40.0, "feuer": 12.0}; g.s.fleisch = 3
	var platz: Vector3 = g.world.ground(Vector3(20, 0, 60))
	for i in 300:
		var q: Vector3 = Vector3(20 + cos(i) * i * 0.2, 0, 60 + sin(i) * i * 0.2)
		if g.world.river_dist(q.x, q.z) > 8 and g.world.push_out(q, 2.0) == q and g.world.normal(q.x, q.z).y > 0.95:
			platz = g.world.ground(q); break
	v.add_build("huette", platz, 0.4, 1.0)
	g.save_game()
	var alt_stand: Dictionary = g._load_json(g.SAVE)
	var neu: Dictionary = g.erbe(["wurf", "feuer"])
	ok("Erbe: Bilder, Huette und Gaben", neu.s.alt.bilder.size() == 3 and absf(neu.s.alt.wo[0] - platz.x) < 0.1 and neu.s.dna.size() == 2)
	ok("Alles andere vergessen", neu.s.koennen.is_empty() and neu.s.fleisch == 0 and not neu.s.keil and neu.s.rezepte.is_empty())
	g._store(g.SAVE, neu)
	ok("Falsche Epoche wird nicht einfach geladen", not g.load_game())
	await welt(2)
	ok("Laden in der Eiszeit", g.load_game())
	g._start(false); g.leo_wait = 1e9
	ok("Kapitel 11, Gaben im Blut", g.s.kap == 11 and v.lvl("wurf") == 1 and v.lvl("bogen") == 0)
	ok("Ruine steht, wo die Huette stand (%.1f m)" % e.ort.distance_to(platz), e.ort.distance_to(platz) < 6.0)
	ok("Aufwachen nicht direkt daneben", g.pos.distance_to(e.ort) > 30.0)
	ok("Rentiere, Woelfe und Hoehlenloewe", g.herd[0].kind == "rentier" and v.wild.trupp[0].kind == "wolf" and g.leo.kind == "loewe")
	# ---- Kapitel 11
	satt()
	g.pos = g.world.ground(e.ort + Vector3(sin(0.4), 0, cos(0.4)) * 2.0); step(0.5)
	ok("Ruine gefunden", v.did("ruine") == 1)
	var t: Dictionary = g._find()
	ok("Erbstueck liegt darin", t.get("art", "") == "fund" and t.name == "erbstueck")
	use(4.2)
	ok("Faustkeil der Ahnen in der Hand", "erbstueck" in g.s.funde and g.s.keil)
	# Eis
	var fl := Vector3.ZERO
	for i in 800:
		fl = Vector3(-120 + i * 0.3, 0, 12)
		if g.world.river_dist(fl.x, fl.z) < -2.0 and g.world.tief(fl.x, fl.z) < -0.6: break
	g.pos = g.world.ground(fl); g.yaw = 0.0; step(0.2)
	ok("Der Fluss traegt (%.2f)" % g.pos.y, g.pos.y >= 0.0)
	ok("Eis aufschlagen moeglich", g._find().get("art", "") == "eis")
	g.s.wasser = 0.2; use(3.0)
	ok("Loch im Eis", e.loecher.size() == 1 and g._find().get("art", "") == "wasser")
	use(2.2); ok("Trinken am Loch (%.2f)" % g.s.wasser, g.s.wasser > 0.45 and g.s.getrunken)
	g.s.speer = 1; g.s.waffe = "speer"; g.s.wasser = 0.9; v.luck = true
	ok("Fischen moeglich", g._find().get("art", "") == "fisch")
	use(3.4); ok("Fisch gefangen", g.s.fleisch == 1 and v.did("fisch") == 1)
	v.luck = false; g.s.waffe = "hand"; g.s.speer = 0
	# Schnee essen
	g.pos = g.world.ground(g.START); g.s.wasser = 0.3; g.s.waerme = 0.8
	g.do("trinken"); step(1.6)
	ok("Schnee loescht Durst und kuehlt", g.s.wasser > 0.38 and g.s.waerme < 0.77)
	# Kaelte: ohne Fell kaelter, mit Kleidung waermer
	g.world.hour = 11.0; g.world.advance(0, g.pos, g.pos)
	var ohne: float = e.waerme(); g.s.kleid = true
	ok("Am Tag friert man nur ohne Kleidung (%.2f / %.2f)" % [ohne, e.waerme()], ohne < -0.2 and e.waerme() > 0.0)
	g.s.kleid = false
	var lang: float = e.tempo(); g.s.schuhe = true
	ok("Schneeschuhe machen schneller", lang < 0.9 and e.tempo() == 1.0); g.s.schuhe = false
	# Feuer
	satt(); v.luck = true; g.s.ast = 6; g.s.gras = 4
	g.pos = g.world.ground(g.world.push_out(g.START + Vector3(6, 0, 4), 1.5)); g.hold = true; g.do("feuer"); step(9.5); g.hold = false
	ok("Feuer brennt", g.s.feuer_gemacht == 1)
	step(0.5); ok("Kapitel 12", g.s.kap == 12)
	# ---- Kapitel 12
	for i in 2:
		var b: Beast = g.herd[i]
		b.life = 0.05; g.pos = g.world.ground(b.position + Vector3(1.0, 0, 0)); v.hurt(b, 0.5); step(0.2); satt()
		ok("Rentier %d liegt" % (i + 1), b.mode == "tot"); g.pos = g.world.ground(b.position); use(3.6)
	ok("Zwei Felle je Rentier (%d)" % g.s.fell, g.s.fell == 4)
	g.s.stein = 2; g.s.schnur = 3
	v.try_mix(["fell", "knochen", "schnur"]); v.craft("kleid")
	ok("Ohne Nadel keine Kleidung", "kleid" in g.s.rezepte and not g.s.kleid)
	v.try_mix(["knochen", "stein"]); v.craft("nadel"); v.craft("kleid")
	ok("Nadel und Fellkleidung", g.s.nadel and g.s.kleid)
	g.s.ast = 6; v.try_mix(["ast", "fell"]); v.craft("schuhe"); ok("Schneeschuhe", g.s.schuhe)
	step(0.5); ok("Kapitel 13", g.s.kap == 13)
	ok("Fellkleidung ist zu sehen", g.man._worn.has("kleid"))
	# ---- Kapitel 13
	g.world.hour = 10.0; satt()
	g.pos = g.world.ground(g.START + Vector3(8, 0, 6))
	v.add_build("huette", g.pos + Vector3(4, 0, 0), 0.0, 1.0); v.count("bau_huette"); step(0.3)
	ok("Der junge Wolf winselt (%.0f m)" % e.wolf.position.distance_to(g.pos), g.s.wolf == 1 and e.wolf.visible and e.wolf.position.distance_to(g.pos) < 60)
	ok("Wegweiser zum Wolf", e.zeichen().any(func(x: Array) -> bool: return x[1] == "Winseln"))
	g.pos = g.world.ground(e.wolf.position + Vector3(1.6, 0, 0)); g.s.fleisch = 0; g.s.braten = 0; step(0.2)
	use(0.5); ok("Ohne Fleisch geht es nicht", g.s.wolf == 1 and v.did("welpe") == 1)
	g.s.fleisch = 2; use(2.4); ok("Einmal gefuettert", g.s.wolf == 2 and g.s.fleisch == 1)
	g.save_game(); ok("Speichern und Laden mit Wolf", g.load_game() and g.s.wolf == 2 and e.wolf.visible and g.s.kleid and g.s.alt.bilder.size() == 3)
	g.leo_wait = 1e9; g.pos = g.world.ground(e.wolf.position + Vector3(1.6, 0, 0)); step(0.3); satt()
	use(2.4); ok("Er bleibt bei dir", g.s.wolf == 3)
	step(10.0); g.pos = g.world.ground(g.pos + Vector3(14, 0, 0)); step(8.0); satt()
	ok("Er laeuft mit (%.1f m)" % e.wolf.position.distance_to(g.pos), e.wolf.position.distance_to(g.pos) < 7.0)
	# Nacht mit dem Rudel
	g.world.hour = 20.4; g.s.waffe = "hand"; g.s.axt = true; g.s.waffe = "axt"
	var z := 0.0
	while z < 220.0 and v.did("rudel") == 0 and g.playing:
		var near: Node3D = null
		for f in v.foes():
			if f in g.herd: continue
			if not near or f.position.distance_to(g.pos) < near.position.distance_to(g.pos): near = f
		if near and near.position.distance_to(g.pos) < 2.4: face(near.position); g.do("hauen")
		g.tick(0.05); z += 0.05; satt(); g.s.leben = maxf(g.s.leben, 0.4)
	ok("Rudelnacht ueberstanden nach %.0f s, Wolf biss %d mal" % [z, v.did("wolf_biss")], v.did("rudel") == 1 and g.playing)
	step(1.0); ok("Kapitel 14", g.s.kap == 14)
	# ---- Kapitel 14
	g.world.hour = 10.0; g.s.fackel = 1; g.s.waffe = "fackel"; g.s.glut = 200.0
	v.siege = ""; v.hoehle._wechsel = -1; v.hoehle.hinein(); step(0.5); satt()
	ok("In der Hoehle, der Wolf wartet draussen", v.hoehle.drin and not e.wolf.visible and v.did("hoehle") == 1)
	v.hoehle.baer.mode = "tot"; v.hoehle.baer.visible = false
	ok("Alte Bilder haengen da", v.hoehle._pics.has("alt_hand") and v.hoehle._pics.size() == 3)
	g.pos = g.world.ground(v.hoehle.platz("hand") + Vector3(0, 0, 1.2)); step(0.5)
	ok("Die Hand der Ahnen", v.did("ahnen") == 1)
	g.s.funde.append("ocker")
	for k: String in ["hand2", "eisjagd", "woelfe"]:
		satt(); g.s.glut = 200.0
		ok("Malen: " + k, g._find().get("bild", "") == k); use(5.6)
		if k not in g.s.bilder: print("   da ist ", g.s.bilder)
	step(0.5)
	ok("Neue Bilder neben den alten", g.s.bilder.size() == 3 and v.hoehle._pics.size() == 6)
	ok("Kapitel 15", g.s.kap == 15)
	ok("DNA erst am Ende", g.s.dna.size() == 2)
	g.save_game()
	ok("Alles noch da nach dem Laden", g.load_game() and g.s.kap == 15 and v.hoehle._pics.size() == 6 and g.s.epoche == 2)
	v.hoehle.hinaus(); step(0.5)
	ok("Draussen wartet der Wolf", e.wolf.visible and e.wolf.position.distance_to(g.pos) < 8.0)
	# ---- Kapitel 15: Mammut
	var m: Node3D = e.mammut
	ok("Herde lebt", m.herde.size() == 3 and m.bulle.kind == "mammut" and m.bulle.visible)
	g.world.hour = 9.0; satt(); g.s.waffe = "speer"; g.s.speer = 2; g.s.leben = 1.0
	g.pos = g.world.ground(m.bulle.position + Vector3(25, 0, 0)); step(0.3); ok("Mammut gesehen", v.did("mammut_da") == 1)
	var ruhig: float = m.naht(m.bulle, g.pos).length()
	g.pos = g.world.ground(m.bulle.position + Vector3(8, 0, 0)); m.zeit = 0.0; step(0.4); ok("Es droht zuerst (%s)" % m.st, m.st == "droht" and ruhig > 15.0)
	step(4.0); ok("Dann stuermt es an (%s) oder traf (%.2f)" % [m.st, g.s.leben], m.st == "angriff" or g.s.leben < 0.9)
	g.s.leben = 1.0; m.st = "ruhe"; m.zeit = 9.0
	g.s.ast = 12; g.s.gras = 6; g.s.knochen = 4
	v.try_mix(["ast", "gras", "knochen"]); ok("Fallgrube entdeckt", "grube" in g.s.rezepte)
	var bp: Vector3 = m._weide(Vector3(40, 0, -60), 0.0, 60.0)
	m.bulle.position = bp; m.bulle.goal = bp
	var gp: Vector3 = g.world.ground(bp + Vector3(6, 0, 0))
	v.add_build("grube", gp, 0.0, 1.0); v.count("bau_grube")
	g.pos = g.world.ground(bp - Vector3(8, 0, 0)); g.s.fackel = 1; g.s.waffe = "fackel"; g.s.glut = 200.0
	var z2 := 0.0
	while m.st != "grube" and z2 < 20.0:
		g.pos = g.world.ground(m.bulle.position - (gp - m.bulle.position).normalized() * 7.0); g.s.leben = 1.0; g.tick(0.05); z2 += 0.05
	ok("Mit der Fackel in die Grube getrieben nach %.1f s" % z2, m.st == "grube" and v.did("getrieben") > 0)
	step(1.0); ok("Er steckt tief im Boden (%.1f m)" % (m.bulle.position.y - gp.y), m.bulle.position.y < gp.y - 1.0)
	g.s.waffe = "speer"; satt()
	var stiche := 0
	while m.st == "grube" and stiche < 30:
		var hint: Vector3 = Vector3(sin(m.bulle.rotation.y), 0, cos(m.bulle.rotation.y))
		g.pos = g.world.ground(m.bulle.position - hint * 3.2); face(m.bulle.position); g.do("hauen"); step(1.1); stiche += 1; satt(); v.stam = 1.0
	ok("Mammut erlegt nach %d Stichen" % stiche, m.st == "tot" and v.did("mammut") == 1 and stiche > 2)
	step(1.5); g.pos = g.world.ground(m.bulle.position + Vector3(1.8, 0, 0)); step(0.2); g.s.fleisch = 0; g.s.fell = 0; g.s.knochen = 0; g.s.beutel = true
	ok("Zerlegen moeglich", g._find().get("art", "") == "mammut"); g.save_game()
	ok("Es liegt nach dem Laden noch da", g.load_game() and m.st == "tot" and m.portion == 4 and m.bulle.visible); g.leo_wait = 1e9
	for i in 4:
		g.pos = g.world.ground(m.bulle.position + Vector3(1.8, 0, 0)); step(0.1); use(4.4); satt()
	ok("Vier Teile: %d Fleisch %d Felle %d Knochen" % [g.s.fleisch, g.s.fell, g.s.knochen], g.s.fell >= 8 and g.s.knochen >= 12 and not m.bulle.visible)
	step(0.5); ok("Kapitel 16", g.s.kap == 16)
	# ---- Kapitel 16: Sippe
	g.world.hour = 9.0; step(0.5); ok("Drei Gestalten", g.s.sippe == 1 and e.sippe.leute.size() == 3)
	g.s.braten = 0; g.pos = g.world.ground(e.sippe.leute[0].node.position + Vector3(1.4, 0, 0)); step(0.4); ok("Begegnung", v.did("sippe_da") == 1)
	use(0.4); ok("Ohne Braten geht es nicht", g.s.sippe_satt == 0)
	g.s.braten = 3
	for i in 3:
		g.pos = g.world.ground(e.sippe.leute[i].node.position + Vector3(1.2, 0, 0)); step(0.1); use(2.0); satt()
	ok("Alle satt, sie gehen mit", g.s.sippe == 2 and g.s.braten == 0)
	g.save_game(); ok("Laden mit Gefolge", g.load_game() and g.s.sippe == 2 and e.sippe.leute.size() == 3); g.leo_wait = 1e9
	var ziel: Vector3 = m._weide(g.pos, 18.0, 45.0); g.pos = ziel
	step(9.0); satt(); ok("Sie folgen (%.1f m)" % e.sippe.leute[0].node.position.distance_to(g.pos), e.sippe.leute[0].node.position.distance_to(g.pos) < 14.0)
	g.s.ast = 12; v.try_mix(["knochen", "fell", "ast"]); ok("Mammuthuette entdeckt", "mammuthuette" in g.s.rezepte and v.can("mammuthuette"))
	v.add_build("mammuthuette", ziel + Vector3(4, 0, 0), 0.0, 2.0); v.count("bau_mammuthuette"); g._add_fire(g.world.ground(ziel), 240.0); g.pos = g.world.ground(ziel + Vector3(1.6, 0, 1.0)); step(0.5)
	ok("Eine Sippe", g.s.sippe == 3 and v.home().distance_to(ziel) < 5.0)
	g.pos = v.builds[-1].pos; var warm: float = v.warmth(); g.pos = g.world.ground(ziel + Vector3(1.6, 0, 1.0)); ok("Drinnen sehr warm (%.1f)" % warm, warm > 1.8)
	g.s.ast = 0; g.s.gras = 0; g.s.stein = 0; g.s.kraut = 0; g.s.fleisch = 0
	for i in 12:
		step(10.0); satt(); g.world.hour = 10.0; g._find(); 
		for f in g.fires: f.fuel = maxf(f.fuel, 120.0)
	ok("Sie bringen Dinge (%d mal)" % v.did("sippe_bringt"), v.did("sippe_bringt") >= 2)
	g.world.hour = 19.6; g.s.erzaehlt = 0; v._siege_day = g.world.day; step(14.0); satt(); g.pos = g.world.ground(e.sippe.feuer().position + Vector3(1.8, 0, 0.8)); step(0.2)
	ok("Abends sitzen sie am Feuer", e.sippe.leute.filter(func(p: Dictionary) -> bool: return p.tut == "sitzt").size() >= 2)
	var vor: float = 0.0
	for k: String in g.s.koennen: vor += g.s.koennen[k]
	ok("Geschichten moeglich", g._find().get("art", "") == "erzaehlen"); use(5.0)
	var nach: float = 0.0
	for k: String in g.s.koennen: nach += g.s.koennen[k]
	ok("Eine Geschichte lehrt etwas", v.did("erzaehlt") == 1 and nach > vor + 1.0)
	g.world.hour = 20.4; v._siege_day = 0; g.s.waffe = "axt"; z = 0.0
	var alt_r: int = v.did("rudel")
	while z < 220.0 and v.did("rudel") == alt_r and g.playing:
		var near: Node3D = null
		for f in v.foes():
			if f in g.herd or f in m.herde: continue
			if not near or f.position.distance_to(g.pos) < near.position.distance_to(g.pos): near = f
		if near and near.position.distance_to(g.pos) < 2.4: face(near.position); g.do("hauen")
		g.tick(0.05); z += 0.05; satt(); g.s.leben = maxf(g.s.leben, 0.4)
	ok("Gemeinsam die Nacht ueberstanden nach %.0f s, Bero traf %d mal" % [z, v.did("bero_trifft")], v.did("rudel") > alt_r and g.playing)
	step(1.0); ok("Kapitel 17", g.s.kap == 17)
	g.save_game(); ok("Sippe nach dem Laden daheim", g.load_game() and g.s.sippe == 3 and e.sippe.leute.size() == 3 and e.sippe.leute[0].node.position.distance_to(v.home()) < 8.0)
	# ---- zurueck in das alte Leben
	g._store(g.SAVE, alt_stand)
	await welt(1)
	ok("Altes Leben laedt noch", g.load_game() and g.s.kap == 7 and v.builds.size() == 1 and g.world.height(fl.x, fl.z) < -0.3)
	print("Fehler ", fails)
	World.epoche = 1
	get_tree().quit(fails)
