extends Node
## Fische im Fluss: fliehen, kommen zurueck, lassen sich mit dem Speer fangen. godot --headless res://tests/fisch.tscn
var g: Node
var fails := 0

func ok(n: String, c: bool) -> void:
	print(("ok    " if c else "FEHLT ") + n)
	fails += int(not c)

func step(sec: float) -> void:
	for i in int(sec / 0.05):
		g.tick(0.05)

func _ready() -> void:
	World.epoche = 1
	g = load("res://scenes/main.tscn").instantiate()
	g.bot = true
	add_child(g)
	await get_tree().process_frame
	g.new_game()
	g.set_process(false)
	g.leo_wait = 9999
	var m: Node = g.world.mood
	var nass := 0
	for k in 1200: # eine Minute frei schwimmen
		m._schwimmen(0.05, Vector3(0, 5, float(k % 7) * 25.0 - 75.0))
	for f in m._fische:
		if g.world.height(f.p.x, f.p.z) < -0.15 and f.y > g.world.height(f.p.x, f.p.z) and f.y < 0.0:
			nass += 1
	ok("Alle Fische bleiben im Wasser (%d von %d)" % [nass, m._fische.size()], nass == m._fische.size())
	# ans Ufer neben einen Fisch stellen
	var ort := Vector3.INF
	for f in m._fische:
		for r in 40:
			var q: Vector3 = f.p + Vector3(r * 0.25, 0, 0)
			var h: float = g.world.height(q.x, q.z)
			if h > -0.45 and h < -0.1 and (ort == Vector3.INF or r * 0.25 < ort.distance_to(f.p)):
				ort = q
	ok("Flache Stelle gefunden", ort != Vector3.INF)
	g.pos = g.world.ground(ort)
	g.s.speer = 1
	g.surv.wield("speer")
	g.s.waffe = "speer"
	g.surv.luck = true
	m.fische_scheuchen(g.pos)
	step(1.5)
	var vorher: int = g.s.fleisch
	var i := -1
	var t := 0.0
	while t < 60.0 and i < 0:
		g.tick(0.05)
		t += 0.05
		i = m.fisch_nahe(g.pos, Vector3.FORWARD, 2.6)
	print("Gewartet: %.1f s" % t)
	ok("Wer still steht, lockt Fische an", i >= 0)
	if i >= 0:
		var d: Vector3 = m.fisch_ort(i) - g.pos
		g.look = Vector2(atan2(-d.x, -d.z), 0.6)
		g.do("hauen")
		ok("Der Speer zielt auf den Fisch", g.surv.fisch >= 0)
		step(1.0)
		ok("Fisch gefangen", g.s.fleisch == vorher + 1 and g.surv.did("fisch") == 1)
		ok("Die anderen fliehen", m._still < 1.5)
	print("Fehler: ", fails)
	get_tree().quit(fails)
