extends Node
## Spielt Kapitel 1 ohne Bild durch und prueft Regeln: godot --headless res://tests/play.tscn
var g: Node
var log_: Array[String] = []
var fails := 0

func ok(name_: String, c: bool) -> void:
	print(("ok    " if c else "FEHLT ") + name_)
	if not c:
		fails += 1

func step(sec: float) -> void:
	for i in int(sec / 0.05):
		if not g.playing: return
		g.tick(0.05)

func go(to: Vector3, near := 1.0, limit := 120.0) -> bool:
	var t := 0.0
	var side := 0.0
	var last: Vector3 = g.pos
	while t < limit and g.playing:
		var d := Vector3(to.x - g.pos.x, 0, to.z - g.pos.z)
		if d.length() < near:
			g.move_in = Vector2.ZERO
			return true
		g.look.x = atan2(-d.x, -d.z) + side
		g.move_in = Vector2(0, -1)
		g.run_in = g.s.kraft > 0.5
		g.tick(0.05)
		t += 0.05
		if int(t * 20) % 20 == 0:
			side = randf_range(-1.6, 1.6) if g.pos.distance_to(last) < 0.5 else 0.0
			last = g.pos
	g.move_in = Vector2.ZERO
	return false

func fetch(kind: String) -> bool:
	var best := {}
	for t in g.things:
		if t.art == kind and t.weg <= 0 and not t.has("bad") and (best.is_empty() or t.pos.distance_to(g.pos) < best.pos.distance_to(g.pos)):
			best = t
	if best.is_empty(): return false
	if not go(best.pos, 1.0, 60):
		best.bad = true
		return false
	var n: int = g.s[kind]
	for k in 3:
		g.do("nehmen")
		step(1.6)
		if g.s[kind] > n: return true
	return false

func drink() -> void:
	var z: float = g.pos.z
	go(Vector3(World.river_x(z) - signf(World.river_x(z) - g.pos.x) * (World.river_w(z) - 3.0), 0, z), 0.8, 90)
	for i in 4:
		if g.s.wasser < 0.8:
			g.do("nehmen")
			step(1.9)

func eat() -> void:
	for i in 3:
		if g.s.nahrung < 0.75 and fetch("beeren"):
			g.do("essen")

func key(k: Key, down := true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k; e.keycode = k; e.pressed = down
	Input.parse_input_event(e)
	for i in 3: await get_tree().process_frame

## Echte Tastendruecke durch das ganze Eingabesystem
func _keys() -> void:
	g.new_game(); g.bot = false; g.set_process(true); Engine.time_scale = 1.0
	var p0: Vector3 = g.pos
	await key(KEY_W)
	for i in 60: await get_tree().process_frame; g._process(0.03)
	await key(KEY_W, false)
	var d: Vector3 = g.pos - p0
	ok("W laeuft in Blickrichtung zum Fluss (%.1f m)" % d.length(), d.length() > 1.5 and d.x > 1.0)
	g.s.beeren = 1; g.s.nahrung = 0.3
	await key(KEY_C); await key(KEY_C, false)
	ok("C isst", g.s.beeren == 0 and g.s.nahrung > 0.45)
	await key(KEY_TAB); await key(KEY_TAB, false)
	ok("Tab zeigt Koerper", g.hud.note.text.begins_with("Du trägst"))
	g.s.ast = 4; g.s.gras = 2
	await key(KEY_F)
	for i in 400:
		g._process(0.03)
		if g.busy == "": break
	await key(KEY_F, false)
	ok("F gehalten macht Feuer", g.fires.size() == 1)
	await key(KEY_ESCAPE); await key(KEY_ESCAPE, false)
	ok("Esc pausiert", not g.playing and g.hud.menu.visible)
	await key(KEY_ESCAPE); await key(KEY_ESCAPE, false)
	ok("Esc setzt fort", g.playing and not g.hud.menu.visible)
	for q in 3: g._next_quality()
	ok("Grafikstufen umschaltbar", g.quality == 1)

func when() -> String:
	return "Tag %d, %02d:%02d" % [g.world.day, int(g.world.hour), int(fmod(g.world.hour, 1) * 60)]

func _ready() -> void:
	seed(5)
	g = load("res://scenes/main.tscn").instantiate()
	g.bot = true
	add_child(g)
	g.set_process(false); g.surv.luck = true
	g.new_game()
	var t0 := Time.get_ticks_msec()
	ok("Start in Stufe 0", g.s.stufe == 0)
	drink()
	step(.1); ok("Trinken -> Stufe 1 (%s)" % when(), g.s.stufe == 1 and g.s.wasser > 0.6)
	eat()
	step(.1); ok("Beeren -> Stufe 2 (%s)" % when(), g.s.stufe == 2)
	for i in 8:
		if g.s.stein < 2: fetch("stein")
	g.do("schlagen"); step(3.6)
	ok("Faustkeil -> Stufe 3 (%s)" % when(), g.s.keil and g.s.stufe == 3)
	for i in 30:
		if g.s.ast < 12: fetch("ast")
	for i in 8:
		if g.s.gras < 3: fetch("gras")
	step(.1); ok("Holz und Gras -> Stufe 4 (%s)" % when(), g.s.stufe == 4)
	eat(); drink(); go(g.pos + Vector3(-14, 0, 0), 1.0, 20)
	for i in 6: # Lagerplatz auf trockenem Boden
		if g.world.height(g.pos.x, g.pos.z) > 0.6: break
		var dry := Vector3.ZERO
		for k in 16: # zum naeheren Ufer, nicht durch die Tiefe
			var q: Vector3 = g.pos + Vector3(cos(TAU * k / 16.0), 0, sin(TAU * k / 16.0)) * (6.0 + i * 3.0)
			if g.world.height(q.x, q.z) > maxf(0.6, g.world.height(dry.x, dry.z) if dry != Vector3.ZERO else 0.6): dry = q
		if dry != Vector3.ZERO: go(dry, 1.0, 15)
	print("Boden vor der Nacht: %.2f m, Fluss %.1f m" % [g.world.height(g.pos.x, g.pos.z), g.world.river_dist(g.pos.x, g.pos.z)])
	print("Zustand vor der Nacht (%s): " % when(), g.s)
	while g.world.hour < 18.2 and g.playing: step(1)
	g.hold = false; g.do("feuer"); step(.2)
	ok("Loslassen bricht Feuer ab", g.busy == "" and g.fires.is_empty())
	g.hold = true; g.do("feuer"); step(10); g.hold = false
	ok("Feuer brennt -> Stufe 5 (%s)" % when(), g.fires.size() == 1 and g.s.stufe == 5)
	ok("Speicherstand da", FileAccess.file_exists("user://tal.json"))
	var minw := 1.0; var saw := false; var hp: float = g.s.leben; var woke := 0
	while g.world.day == 1 or g.world.hour < 7:
		if not g.playing: break
		var f: Campfire = g.near_fire(9)
		if f and f.fuel < 90 and g.s.ast > 0:
			if g.sleeping: g.do("rasten")
			g.do("nehmen"); step(1)
		elif not g.sleeping and g.busy == "":
			g.do("rasten"); woke += int(g.world.hour < 6.0 or g.world.hour > 8.0)
		step(.25)
		minw = minf(minw, g.s.waerme)
		saw = saw or g.leo.visible
	ok("Nacht ueberlebt -> Stufe 6 (%s)" % when(), g.playing and g.s.stufe == 6)
	ok("Schlafen am Feuer klappt (%d mal hingelegt)" % woke, woke < 15)
	ok("Leopard war da, aber kein Angriff am Feuer", saw and g.s.leben >= hp - 0.01)
	ok("Ferner Rauch sichtbar", g.far_smoke.visible)
	print("Kleinste Waerme %.2f, eingeschlafen %d mal, Zustand: " % [minw, woke], g.s)
	# Speichern und Laden
	var a: Dictionary = g.s.duplicate(); var pp: Vector3 = g.pos
	g.save_game(); g.new_game(); ok("Neues Leben ist frisch", g.s.stufe == 0 and g.world.day == 1)
	ok("Laden stellt alles her", g.load_game() and g.s.stufe == 6 and g.pos.distance_to(pp) < .5 and absf(g.s.wasser - a.wasser) < .01 and g.s.keil == true and g.world.day == 2)
	# Nacht ohne Feuer: gefaehrlich
	g.new_game(); g.world.hour = 21; g.leo_wait = 0; g.s.wasser = 1.0; g.s.nahrung = 1.0
	var tt := 0.0
	var bite := false
	while g.playing and tt < 400 and not bite:
		var b4: float = g.s.leben
		step(1); tt += 1
		bite = b4 - g.s.leben > 0.3
	ok("Ohne Feuer greift der Leopard an (nach %d s)" % tt, bite)
	# Durst
	g.new_game(); g.s.wasser = 0.0; tt = 0
	while g.playing and tt < 200: step(1); tt += 1
	ok("Durst toetet (%d s)" % tt, not g.playing)
	# Andere Reihenfolge
	g.new_game(); g.s.stein = 2; g.do("schlagen"); step(4); g.s.wasser = 0.5; g.s.getrunken = true; g.s.gegessen = true; step(.5)
	ok("Reihenfolge egal", g.s.stufe == 3)
	# Fluss: ueberquerbar an der Furt, sonst nicht
	g.new_game(); g.pos = g.world.ground(Vector3(World.river_x(26) - 14, 0, 26)); ok("Furt fuehrt hinueber", go(Vector3(World.river_x(26) + 14, 0, 26), 1.5, 60))
	g.pos = g.world.ground(Vector3(World.river_x(-90) - 14, 0, -90)); g.pos.y = 0
	var z0 := -90.0; var far: Vector3 = Vector3(World.river_x(z0) + 14, 0, z0); g.look.x = atan2(-1, 0); g.move_in = Vector2(0, -1)
	for i in 300: g.tick(.05)
	ok("Tiefes Wasser haelt auf", g.world.river_dist(g.pos.x, g.pos.z) < 2 and g.pos.x < World.river_x(g.pos.z))
	await _keys()
	print("Fehler: ", fails, "  Rechenzeit s: ", (Time.get_ticks_msec() - t0) / 1000.0)
	DirAccess.remove_absolute("user://tal.json")
	get_tree().quit(fails)
