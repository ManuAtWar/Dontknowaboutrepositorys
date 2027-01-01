extends Node
## Hyaenen jagen, fressen, verteidigen; Geier zeigen den Weg: godot --headless res://tests/tiere.tscn
var g: Node
var v: Survival
var w: Node3D
var fails := 0

func ok(n: String, c: bool) -> void:
	print(("ok    " if c else "FEHLT ") + n)
	fails += int(not c)

func step(sec: float) -> void:
	for i in int(sec / 0.05):
		if not g.playing: return
		g.tick(0.05)
		g.s.wasser = 0.9; g.s.nahrung = 0.9; g.s.waerme = 0.9

## Neben der Beute, auf der Seite weg vom Fluss: ins tiefe Wasser folgt kein Tier
func daneben(m: float) -> Vector3:
	var o: Vector3 = w.opfer.position
	return g.world.ground(o + Vector3(m * signf(o.x - g.world.river_x(o.z)), 0, 0))

func hunt() -> bool:
	for k in 6:
		if w.lage == "weg" and not w.start(): step(5.0); continue
		for i in 90:
			step(1.0)
			if w.lage in ["fressen", "abzug", "weg"]: break
		if w.lage == "fressen": return true
		for i in 60:
			step(1.0)
			if w.lage == "weg": break
	return false

func _ready() -> void:
	seed(int(OS.get_environment("SAMEN")) if OS.has_environment("SAMEN") else 3)
	g = load("res://scenes/main.tscn").instantiate()
	g.bot = true
	add_child(g)
	g.set_process(false)
	v = g.surv
	w = v.wild
	g.new_game(); g.world.hour = 9.0; g.leo_wait = 99999; g.s.kap = 2; g.s.stufe = 6; g.s.naechte = 1; g.s.keil = true
	g.pos = g.world.ground(Vector3(-60, 0, 40))
	ok("Jagd gelingt (%.0f s Hetze)" % w._dauer, hunt())
	ok("Gazelle liegt, Beute zaehlt nicht als deine", w.opfer.mode == "tot" and v.did("erlegt") == 0)
	if w.opfer.position.distance_to(g.pos) < 20.0: g.pos = daneben(28.0) # sonst drohen sie, statt zu fressen
	step(18.0)
	ok("Sie fressen", w.trupp.filter(func(b: Beast) -> bool: return b.mode == "frisst").size() >= 2 and w.futter < 0.95)
	ok("Geier kreisen, Wegweiser da", w._geier.size() == 1 and w.zeichen().size() == 1)
	# Ein Baum genau im Weg haelt kein Tier auf
	var h := Beast.new(); add_child(h); h.kind = "hyaene"; h.setup(true, g.world, Vector3(-60, 0, 40))
	h.position = g.world.ground(Vector3(-60, 0, 40)); var ziel: Vector3 = g.world.ground(Vector3(-48, 0, 40))
	h._yaw = PI / 2
	g.world.block(Vector2(-54, 40), 0.8)
	for i in 100: h.toward(ziel, 6.4, 0.05)
	ok("Am Hindernis vorbei (Rest %.1f m)" % h.position.distance_to(ziel), h.position.distance_to(ziel) < 1.0)
	g.world.unblock(Vector2(-54, 40), 0.8); h.queue_free()
	# Mit Feuer verjagen und stehlen
	g.s.waffe = "fackel"; g.s.glut = 500.0; g.s.leben = 1.0
	g.pos = daneben(4.0); step(4.0)
	ok("Feuer haelt sie auf Abstand (Leben %.2f)" % g.s.leben, g.s.leben > 0.95 and w.trupp.all(func(b: Beast) -> bool: return b.position.distance_to(g.pos) > 5.0))
	g.pos = g.world.ground(w.opfer.position + Vector3(1, 0, 0)); g.do("nehmen"); step(3.6)
	ok("Fleisch gestohlen", v.did("geklaut") == 1 and g.s.fleisch >= 2)
	step(40.0); ok("Trupp zieht ab, Geier auch", w.lage == "weg" and w._geier.is_empty())
	# Am tiefen Wasser bleibt ein angreifendes Tier stehen
	var u := Beast.new(); add_child(u); u.kind = "hyaene"; u.setup(true, g.world, Vector3(-60, 0, 40)); u.mode = "angriff"
	var fx: float = g.world.river_x(-25.0); u.position = g.world.ground(Vector3(fx - g.world.river_w(-25.0) - 8.0, 0, -25.0))
	for i in 120: u.toward(Vector3(fx, 0, -25.0), 6.4, 0.05)
	ok("Am Ufer steht es still (Tempo %.1f, %.1f m vom Fluss)" % [u.vel, g.world.river_dist(u.position.x, u.position.z)], u.vel < 0.5 and g.world.height(u.position.x, u.position.z) > -0.6)
	u.mode = "flucht"; var uz := u.position.z
	for i in 200: u.toward(u.position + Vector3(10, 0, 0), 5.5, 0.05)
	ok("Auf der Flucht laeuft es am Ufer entlang (%.0f m)" % absf(u.position.z - uz), absf(u.position.z - uz) > 15.0)
	u.queue_free()
	# Ohne Feuer verteidigen sie
	g.s.waffe = "hand"; g.s.glut = 0.0; g.s.leben = 1.0; g.s.fleisch = 0
	ok("Zweite Jagd", hunt())
	g.pos = daneben(4.0); step(7.0)
	ok("Ohne Feuer beissen sie (Leben %.2f)" % g.s.leben, g.s.leben < 1.0 and g.playing)
	g.pos = g.world.ground(g.pos + Vector3(-60 if g.pos.x > 0 else 60, 0, 0)); g.s.leben = 1.0
	step(125.0); ok("Aufgefressen, dann Ruhe", w.lage in ["weg", "abzug"] and not w.opfer.fresh_kill)
	g.new_game(); ok("Neues Leben: alles zurueck", w.lage == "weg" and w._geier.is_empty() and g.herd.all(func(b: Beast) -> bool: return b.mode != "tot"))
	print("Fehler: ", fails)
	DirAccess.remove_absolute("user://tal.json")
	get_tree().quit(fails)
