extends Node
## Spielt den Sprung zu den ersten Bauern und die Kapitel 21 bis 27 ohne Bild durch: godot --headless res://tests/epoche3.tscn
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
	g.s.wasser = 0.9; g.s.nahrung = 0.9; g.s.waerme = 0.9; g.s.kraft = 0.9; g.s.leben = 1.0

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
	e = v.bauern
	g.leo_wait = 1e9

func hin(p: Vector3) -> void:
	g.pos = g.world.ground(p); g.vel = Vector3.ZERO

func uhr(h: float, tag := 0) -> void: ## Zeit vorstellen, das Feld waechst in kleinen Schritten mit
	while true:
		g.world.hour += 1.0
		if g.world.hour >= 24.0:
			g.world.hour -= 24.0
			g.world.day += 1
		e._wachsen()
		if absf(g.world.hour - h) < 0.51 and tag <= 0:
			break
		if absf(g.world.hour - h) < 0.51:
			tag -= 1

func frei(um: Vector3, r: float) -> Vector3:
	return e._platz(um, r)

func bauen(k: String, p: Vector3, rot: float) -> bool: ## ueber den echten Weg: Vorschau, dann setzen
	for i: String in Survival.REZEPTE[k][1]:
		g.s[i] = maxi(int(g.s[i]), int(Survival.REZEPTE[k][1][i]))
	var n := v.builds.size()
	v.start_build(k)
	v.ghost_rot = rot
	var weit: float = {"bauernhaus": 4.6, "acker": 4.0, "zaun": 2.3, "tor": 2.3, "mahlstein": 2.0}[k]
	g.look.x = 0.0
	hin(p + Vector3(0, 0, weit))
	v.place()
	v.stop_build()
	return v.builds.size() == n + 1

func zaun_um(c: Vector3) -> int: ## 2 je Kurzseite, 3 je Langseite, vorn das Tor in der Mitte
	var n := 0
	for s: float in [-1.0, 1.0]:
		for i in 3:
			if s > 0 and i == 1:
				n += int(bauen("tor", c + Vector3(0, 0, 2.5 * s), 0.0))
			else:
				n += int(bauen("zaun", c + Vector3((i - 1) * 2.4, 0, 2.5 * s), 0.0))
		for i in 2:
			n += int(bauen("zaun", c + Vector3(3.6 * s, 0, (i - 0.5) * 2.4), PI / 2))
	return n

func _ready() -> void:
	seed(int(OS.get_environment("SAMEN")) if OS.has_environment("SAMEN") else 5)
	await welt(2)
	g.new_game()
	g.s.kap = 17; g.s.bilder = ["hand2", "eisjagd", "mammut"]; g.s.koennen = {"bauen": 40.0, "wurf": 12.0}
	var neu: Dictionary = g.erbe(["bauen"], false, 3)
	ok("Erbe: alle Bilder beider Leben", "mammut" in neu.s.alt.bilder and "hand" in neu.s.alt.bilder and neu.s.epoche == 3 and neu.s.dna == ["bauen"])
	g.save_game()
	g._store(g.SAVE, neu)
	ok("Eiszeit laedt keinen Bauernstand", not g.load_game())
	await welt(3)
	ok("Laden bei den Bauern", g.load_game())
	g._start(false); g.leo_wait = 1e9
	v.luck = true
	ok("Kapitel 21, kein Eis, kein Schnee", g.s.kap == 21 and v.eis == null and v.ep == e and not g.world.eis)
	ok("Hirsche, Woelfe, Schafe", g.herd[0].kind == "hirsch" and v.wild.trupp[0].kind == "wolf" and e.schafe[0].node.kind == "schaf")
	ok("Rezepte der Epoche", v.gibt("zaun") and not v.gibt("dornenwand") and not v.gibt("nadel") and v.gibt("huette"))
	var korn_da: int = g.things.filter(func(t: Dictionary) -> bool: return t.art == "korn").size()
	ok("Wildes Korn im Tal (%d)" % korn_da, korn_da > 50)
	# ---- 21
	satt(); step(0.5)
	hin(e.leute[0].node.position + Vector3(0.9, 0, 0.9)); use(1.6)
	ok("Die drei begruesst", v.did("dorf") == 1)
	var n := 0
	for t: Dictionary in g.things.filter(func(x: Dictionary) -> bool: return x.art == "korn"):
		if n >= 7: break
		hin(t.pos + Vector3(0.5, 0, 0)); g.do("nehmen"); n += 1; step(0.1)
	ok("Korn gepflueckt (%d)" % g.s.korn, v.did("korn") >= 6)
	g.s.ast = 2; g.s.stein = 2; g.s.gras = 2
	v.try_mix(["gras"]); v.craft("schnur"); v.try_mix(["ast", "stein", "schnur"]); v.craft("axt")
	ok("Axt", g.s.axt)
	g._crack(Vector3.ZERO, Vector3.ZERO); g._crack(Vector3.ZERO, Vector3.ZERO); step(0.3)
	ok("Kapitel 22", g.s.kap == 22)
	# ---- 22
	g.s.korn = 9
	v.try_mix(["korn", "ast"]); ok("Acker entdeckt", "acker" in g.s.rezepte)
	v.try_mix(["ast", "schnur"]); ok("Ast und Schnur wird Zaun", "zaun" in g.s.rezepte and "dornenwand" not in g.s.rezepte)
	v.try_mix(["ast", "fell"]); ok("Tor entdeckt", "tor" in g.s.rezepte)
	var c := frei(e.ort + Vector3(14, 0, 8), 5.0)
	ok("Acker gebaut", bauen("acker", c, 0.0))
	c = v.builds[-1].pos
	ok("Kein Gras auf dem Acker", g.world.kahl.size() == 1)
	n = zaun_um(c)
	ok("Zaun ringsum (%d von 10)" % n, n >= 9)
	var innen: Vector3 = g.world.ground(c)
	var feld: Dictionary = v.builds.filter(func(b: Dictionary) -> bool: return b.art == "acker")[0]
	var drin := true
	for a: float in [0.0, 0.9, 1.8, 2.7, 3.6, 4.5, 5.4]: # in alle Richtungen dagegen laufen
		hin(innen); g.look.x = a; g.move_in = Vector2(0, -1); g.run_in = true; step(3.0)
		var wo: Vector3 = g.pos - innen
		drin = drin and absf(wo.x) < 3.7 and absf(wo.z) < 2.7
	g.move_in = Vector2.ZERO; g.run_in = false; satt(); v.stam = 1.0
	ok("Der Zaun haelt ringsum auf", drin)
	var tore: Array = v.builds.filter(func(b: Dictionary) -> bool: return b.art == "tor")
	if tore.is_empty():
		print("Kein Tor, Abbruch"); get_tree().quit(99); return
	var tor: Dictionary = tore[0]
	hin(tor.pos + Vector3(0, 0, 0.9)); step(0.1); g.do("nehmen"); step(1.0)
	ok("Tor offen, Durchgang frei", tor.offen and g.world.push_out(tor.pos + Vector3(0, 0, 0.01), 0.28).distance_to(tor.pos) < 0.2)
	g.do("nehmen"); step(1.0)
	ok("Tor zu", not tor.offen)
	uhr(19.0)
	ok("Unkraut kommt (Wuchs %.2f)" % feld.wuchs, e.unkraut(feld))
	hin(innen); satt(); step(0.1); use(3.6)
	ok("Gejaetet", feld.rein)
	step(0.3)
	ok("Kapitel 23", g.s.kap == 23)
	# ---- Brechen und Flicken von Hand
	var z: Dictionary = v.builds.filter(func(b: Dictionary) -> bool: return b.art == "zaun")[0]
	var t0: Dictionary = z.teile[3]
	g.s.waffe = "axt"
	hin(t0.pos + Vector3(0, 0, -1.0)); g.look = Vector2(PI, 0.1)
	for i in 6:
		if t0.hp > 0: g.do("hauen"); step(1.0); v.stam = 1.0
	ok("Ein Feld zerschlagen, der Rest steht", t0.hp <= 0.0 and z.teile[0].hp > 0.0 and z.teile[1].hp > 0.0)
	ok("Truemmer liegen da", e.stueck._schutt.size() >= 5)
	ok("Durch das Loch kann man gehen", g.world.push_out(Vector3(t0.pos.x, 0, t0.pos.z + 0.01), 0.2).distance_to(Vector3(t0.pos.x, 0, t0.pos.z)) < 0.2)
	g.save_game(); g.load_game(); g._start(false); g.leo_wait = 1e9
	feld = v.builds.filter(func(b: Dictionary) -> bool: return b.art == "acker")[0]
	z = v.builds.filter(func(b: Dictionary) -> bool: return b.art == "zaun")[0]
	t0 = z.teile[3]
	ok("Loch und Feld bleiben gespeichert", e.loecher() == 1 and t0.hp <= 0.0 and feld.rein and feld.wuchs > 0.3)
	g.s.ast = 3
	hin(t0.pos + Vector3(0, 0, -0.9)); step(0.1); use(2.0)
	ok("Geflickt fuer einen Ast", e.loecher() == 0 and g.s.ast == 2)
	ok("Wieder dicht", g.world.push_out(t0.pos + Vector3(0, 0, 0.05), 0.28).distance_to(t0.pos) > 0.2)
	# ---- 23 Wildschweine
	uhr(21.0); satt(); hin(c + Vector3(0, 0, 1.0)); g.s.waffe = "hand"; g.s.wasser = 1.0
	step(1.0)
	ok("Sie kommen", e.ueberfall and e.schweine[0].visible)
	g.s.waffe = "fackel"; g.s.fackel = 1; g.s.glut = 500.0 # mit der Fackel hinterher
	var dauer := 0.0
	while e.ueberfall and dauer < 150.0:
		var nah: Beast = null
		for b: Beast in e.schweine:
			if b.visible and b.mode in ["lauern", "frisst"] and (nah == null or b.position.distance_to(g.pos) < nah.position.distance_to(g.pos)): nah = b
		if nah: hin(nah.position + (g.pos - nah.position).limit_length(2.5))
		satt(); step(0.5); dauer += 0.5
	ok("Die Fackel vertreibt sie, aber nicht im Handumdrehen (%.0f s)" % dauer, not e.ueberfall and dauer > 6.0 and dauer < 150.0)
	flicken_alles(); v.s.zahl.erase("schweine"); g.s.waffe = "hand"; e.kommen()
	for i in 50:
		satt(); step(1.0)
		if v.did("gerammt") > 2 and e.loecher() > 0: break
	ok("Sie rammen den Zaun (%d Stoesse, %d Loecher)" % [v.did("gerammt"), e.loecher()], v.did("gerammt") > 0)
	for i in 120:
		for b: Beast in e.schweine:
			if b.visible and b.mode != "tot" and i % 4 == 0: v.hurt(b, 0.5, true)
		satt(); step(0.5)
		if not e.ueberfall: break
	ok("Ueberfall vorbei", not e.ueberfall and v.did("schweine") == 1)
	flicken_alles()
	step(0.3)
	ok("Alles geflickt, Kapitel 24", e.loecher() == 0 and g.s.kap == 24)
	# ---- 24 Hund und Schafe
	uhr(9.0); satt(); g.s.fleisch = 3; step(0.5)
	ok("Der Hund ist da", g.s.hund == 1 and e.hund.visible)
	for i in 2:
		hin(e.hund.position + Vector3(1.2, 0, 0)); step(0.1); use(2.4)
		step(9.0)
	ok("Der Hund gehoert dazu", g.s.hund == 3)
	g.do("befehl"); ok("Hund wacht", g.s.hund == 4); g.do("befehl")
	g.s.korn = 6
	var weide: Vector3 = c + Vector3(0, 0, 3.6)
	for i in 2:
		var q: Dictionary = e.schafe.filter(func(x: Dictionary) -> bool: return x.st == "wild")[0]
		q.node.mode = "ruhe"; hin(q.node.position + Vector3(1.4, 0, 0)); g.vel = Vector3.ZERO
		use(2.0)
		ok("Schaf %d folgt" % (i + 1), q.st == "folgt")
		q.node.position = g.world.ground(weide + Vector3(i, 0, 0)); hin(weide + Vector3(i, 0, 1.2)); step(0.2); use(0.3)
		ok("Schaf %d bleibt" % (i + 1), q.st == "daheim")
	ok("Zwei zahme Schafe gespeichert", e.zahm() == 2 and g.s.schafe.size() == 2)
	uhr(9.0, 1); satt()
	var schaf: Dictionary = e.schafe.filter(func(x: Dictionary) -> bool: return x.st == "daheim")[0]
	hin(schaf.node.position + Vector3(1.2, 0, 0)); use(3.0)
	ok("Wolle", v.did("wolle") > 0); step(0.3)
	ok("Kapitel 25", g.s.kap == 25)
	# ---- 25 Brot
	uhr(10.0, 1); satt()
	ok("Feld reif", feld.wuchs >= 1.0)
	hin(feld.pos); step(0.1); use(5.2)
	ok("Geerntet (%d Korn)" % g.s.korn, v.did("geerntet") == 1 and feld.wuchs < 0.0)
	g.s.stein = 4; v.try_mix(["stein"])
	var mp := frei(e.ort + Vector3(-5, 0, 6), 1.0)
	ok("Mahlstein", bauen("mahlstein", mp, 0.0))
	mp = v.builds[-1].pos
	g.s.korn = 8
	for i in 3:
		hin(mp + Vector3(0.9, 0, 0)); step(0.1); use(3.6)
	ok("Mehl", g.s.mehl == 3)
	var fp := frei(mp + Vector3(4, 0, 2), 1.0)
	g._add_fire(fp, 300.0)
	g.s.fleisch = 0
	for i in 6: # steht jemand am Feuer, bekommt er sein Brot schon zwischendurch
		if g.s.mehl > 0: hin(fp + Vector3(1.1, 0, 0)); step(0.1); use(3.4)
	ok("Brot", g.s.mehl == 0 and g.s.brot + g.s.gegeben.size() == 3)
	for i in 3:
		hin(e.leute[i].node.position + Vector3(0.8, 0, 0)); use(1.8)
	ok("Geteilt, Kapitel 26", g.s.gegeben.size() == 3 and g.s.kap == 26)
	hin(feld.pos); g.s.korn = 4; step(0.1); use(3.4)
	ok("Neu gesaet", feld.wuchs >= 0.0)
	# ---- 26 Haus und Sturm
	v.try_mix(["ast", "gras", "fell"])
	var hp := frei(e.ort + Vector3(-10, 0, 2), 3.2)
	ok("Haus gebaut", bauen("bauernhaus", hp, 0.0))
	var haus: Dictionary = v.builds[-1]
	hin(haus.pos); satt(); step(0.5)
	ok("Drinnen", v.hut().get("art", "") == "bauernhaus" and v.warmth() > 1.2)
	ok("Waende halten auf", g.world.push_out(haus.pos + Vector3(0, 0, -1.7), 0.28).distance_to(haus.pos + Vector3(0, 0, -1.7)) > 0.1)
	ok("Die Tuer ist frei", g.world.push_out(haus.pos + Vector3(0, 0, 1.7), 0.28).distance_to(haus.pos + Vector3(0, 0, 1.7)) < 0.05)
	step(1.0)
	ok("Der Sturm kommt", e.sturm > 0.0)
	for i in 90:
		satt(); step(1.0)
		if v.did("sturm") > 0: break
	ok("Er hat Stellen zerbrochen (%d)" % e.loecher(), v.did("sturm") == 1 and e.loecher() > 2)
	g.save_game(); var kaputt: int = e.loecher(); g.load_game(); g._start(false); g.leo_wait = 1e9
	ok("Schaeden gespeichert", e.loecher() == kaputt)
	flicken_alles()
	g.s.ast = 5; step(0.5)
	ok("Kapitel 27", g.s.kap == 27 and e.loecher() == 0)
	ok("Zieltext", "Felder 1" in v.goal_text())
	# ---- Loch im Gehege laesst Schafe laufen
	for b in v.builds:
		if b.art == "zaun": e.stueck.treffen(b, b.teile[2], 9.0, Vector3.RIGHT); break
	var vorher: int = e.zahm()
	satt(); uhr(11.0); step(0.5)
	ok("Nicht sofort", e.zahm() == vorher and vorher > 0)
	e._loch_t = 149.9; step(0.5)
	ok("Ein Schaf entwischt durch das Loch (%d)" % vorher, e.zahm() == vorher - 1)
	g._reset(); g._main_menu()
	ok("Zuruecksetzen raeumt auf", v.builds.is_empty() and g.world.kahl.is_empty() and e.stueck._schutt.is_empty())
	print("FERTIG, Fehler: ", fails)
	get_tree().quit(fails)

func flicken_alles() -> void:
	for i in 60:
		var q: Array = e.stueck.luecke(g.pos, 200.0)
		if q.is_empty(): return
		g.s.ast = 5; g.s.gras = 5; satt()
		var p: Vector3 = q[1].pos
		var b: Vector3 = q[0].pos
		var weg := ((p - b) * Vector3(1, 0, 1)).normalized()
		hin(p + (weg if q[0].art == "bauernhaus" else Vector3(0, 0, 0.9).rotated(Vector3.UP, i * 1.3)) * 0.9) # steht ein Busch im Weg, von der anderen Seite
		step(0.1); use(1.8)
