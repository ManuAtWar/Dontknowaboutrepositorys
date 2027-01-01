extends Node
## Geht ohne Bild durch die Hoehle: godot --headless res://tests/hoehle.tscn
var g: Node
var v: Survival
var h: Node3D
var fails := 0

func ok(n: String, c: bool) -> void:
	print(("ok    " if c else "FEHLT ") + n)
	fails += int(not c)

func step(sec: float) -> void:
	for i in int(sec / 0.05):
		if not g.playing: return
		g.tick(0.05)

## Laeuft wie ein Mensch mit Blick und Vorwaerts, den Wegen im Berg nach
func walk(ziel: Vector3, limit := 90.0, near := 1.0) -> bool:
	var t := 0.0
	h._fluten(ziel)
	while t < limit and g.playing:
		var to: Vector3 = (h._naechster(g.pos, ziel) if h.drin else ziel) - g.pos
		if Vector2(ziel.x - g.pos.x, ziel.z - g.pos.z).length() < near:
			g.move_in = Vector2.ZERO
			return true
		g.look.x = atan2(-to.x, -to.z)
		g.move_in = Vector2(0, -1)
		g.tick(0.05)
		t += 0.05
		if OS.has_environment("SPUR") and int(t / 0.05) % 60 == 1: print("   spur ", g.pos - h.AB, " vor ", to, " busy ", g.busy, " schlaf ", g.sleeping, " v ", g.vel.length(), " frei ", h.frei(g.pos.x, g.pos.z))
		if h.drin != (ziel.x > 2000): return true
		if h.drin and h.im_fels(g.pos + Vector3(0, 0.9, 0)):
			print("IM FELS ", g.pos - h.AB); fails += 1; break
	g.move_in = Vector2.ZERO
	return false

func _ready() -> void:
	seed(int(OS.get_environment("SAMEN")) if OS.has_environment("SAMEN") else 5)
	g = load("res://scenes/main.tscn").instantiate()
	g.bot = true
	add_child(g)
	g.set_process(false)
	v = g.surv
	h = v.hoehle
	g.new_game()
	g.leo_wait = 9999
	print("Eingang ", h.tor, " Richtung ", h.tor_dir, " Fluss ", g.world.river_dist(h.tor.x, h.tor.z))
	ok("Eingang gefunden", h.tor != Vector3.ZERO)
	g.pos = g.world.ground(h.tor + h.tor_dir * 9.0); step(0.1)
	walk(h.tor - h.tor_dir * 3.0, 14.0)
	ok("Zu Fuss hinein", h.drin and g.pos.x > 2000)
	ok("Tal ist aus", not g.world.visible and g.world.env.background_mode == Environment.BG_COLOR)
	var A: Vector3 = h.AB
	g.s.fackel = 1; g.s.glut = 900.0; g.s.waffe = "fackel"
	v.sneak = true
	h.baer.mode = "schlaf"
	for q: Array in [["erste Halle", Vector3(-4, 0, -25)], ["Kammer mit der roten Erde", v.funde.parts.ocker.pos - A], ["grosse Halle", Vector3(17, 0, -58)], ["Feuerstein", v.funde.parts.feuerstein.pos - A], ["Malwand", Vector3(18, 0, -92.6)]]:
		v.sneak = false
		ok("Weg: " + q[0], walk(g.world.ground(A + q[1]), 100.0))
		if q[0] in ["Kammer mit der roten Erde", "Feuerstein"]:
			g.do("nehmen"); step(4.2)
		if q[0] == "Malwand": break
	ok("Rote Erde und Feuerstein", "ocker" in g.s.funde and "feuerstein" in g.s.funde)
	ok("Baer schlaeft noch", h.baer.mode == "schlaf")
	# Malen
	g.s.feuer_gemacht = 1; v.count("erlegt"); g.s.bruder = false
	for i in 3:
		g.do("nehmen"); step(1.0)
		if i == 0: ok("Malen beginnt", g.busy == "malen")
		step(4.6)
	ok("Drei Bilder (%s)" % [g.s.bilder], g.s.bilder == ["hand", "feuer", "jagd"] and h._pics.size() == 3)
	ok("Nur Erlebtes", h.offen() == "")
	g.save_game(); g.new_game(); ok("Neues Leben draussen, Wand leer", not h.drin and g.world.visible and h._pics.is_empty())
	ok("Laden: drinnen, Bilder da", g.load_game() and h.drin and h._pics.size() == 3)
	# Trinken im Teich
	g.s.wasser = 0.3; g.pos = g.world.ground(A + Vector3(17, 0, -65.2)); ok("Teich", g.at_water()); g.do("nehmen"); step(2.0); ok("Getrunken", g.s.wasser > 0.5)
	# Floete neben dem schlafenden Baeren
	v.sneak = true
	var fl: Vector3 = v.funde.parts.floete.pos
	ok("Zum Lager geschlichen", walk(g.world.ground(fl), 90.0, 1.2)); g.do("nehmen"); step(4.2)
	ok("Floete geholt, Baer schlaeft (%.1f m)" % h.baer.position.distance_to(g.pos), "floete" in g.s.funde and h.baer.mode == "schlaf")
	# Wecken und zurueckweichen
	v.sneak = false; g.s.leben = 1.0; h._wecken(); step(1.0); ok("Er ist wach", h.baer.mode == "wach" and g.fear > 0.9)
	g.do("floete"); step(1.0); ok("Das Lied beruhigt ihn", h.baer.mode in ["heim", "schlaf"])
	step(12.0); ok("Er schlaeft wieder", h.baer.mode == "schlaf")
	# Verfolgung durch die Gaenge
	v.ruhe = 0.0; g.s.waffe = "hand"; g.s.leben = 1.0; g.pos = g.world.ground(A + Vector3(17, 0, -57)); h._wecken(); step(6.0)
	print("Baer nach 6 s: ", h.baer.mode, " Abstand ", h.baer.position.distance_to(g.pos), " Leben ", g.s.leben)
	ok("Er findet dich", h.baer.position.distance_to(g.pos) < 8.0 or g.s.leben < 1.0)
	ok("Er steckt nicht im Fels", not h.im_fels(h.baer.position + Vector3(0, 0.6, 0)))
	# Kampf mit Speer und Fackel im Wechsel
	g.s.leben = 1.0; g.s.speer = 3; g.s.waffe = "speer"; v.learn("kampf", 12.0)
	var t := 0.0
	var blows := 0
	while t < 120.0 and g.playing and h.baer.mode != "tot":
		var d: Vector3 = h.baer.position - g.pos
		g.look = Vector2(atan2(-d.x, -d.z), 0.1)
		if d.length() < 3.0 and g.busy == "" and v.stam > 0.15: g.do("hauen"); blows += 1
		g.tick(0.05); t += 0.05
		if g.s.leben < 0.4: g.s.leben = 0.8; print("  verbunden bei ", snappedf(t, 0.1))
	ok("Baer besiegt nach %.0f s, %d Stiche" % [t, blows], h.baer.mode == "tot" and v.did("baer") == 1)
	step(1.0); g.s.keil = true; g.pos = g.world.ground(g.world.push_out(h.baer.position + Vector3(1, 0, 0), 0.3)); g.do("nehmen"); step(3.6); ok("Grosses Fell", g.s.fell >= 3)
	ok("Baer als Bild moeglich", h.offen() == "baer")
	ok("Hinaus zu Fuss", walk(g.world.ground(A + Vector3(0, 0, 1.0)), 100.0, 0.3) or not h.drin)
	step(0.2); ok("Wieder im Tal", not h.drin and g.world.visible and g.pos.distance_to(h.tor) < 6.0)
	print("Fehler: ", fails)
	DirAccess.remove_absolute("user://tal.json")
	get_tree().quit(fails)
