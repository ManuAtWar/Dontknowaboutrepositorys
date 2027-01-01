extends Node
## Prueft die Zerstoerung: godot --headless res://tests/break.tscn
var g: Node
var fails := 0
func ok(n: String, c: bool) -> void:
	print(("ok    " if c else "FEHLT ") + n)
	fails += int(not c)
func find(kind: String, big := 0.0) -> Dictionary:
	for o: Dictionary in g.world.breaks.objects:
		if o.form.kind == kind and not o.part and o.xf.basis.x.length() > big and absf(o.xf.origin.x) < 150 and absf(o.xf.origin.z) < 150:
			return o
	return {}
## Stellt den Menschen davor und schlaegt ueber die echte Handlung zu
func beat(o: Dictionary, n: int, done: Callable, walk := false) -> int:
	var from := Vector3(0.0, 0, 1.0).normalized()
	g.pos = g.world.ground(o.xf.origin + from * (0.75 + o.block))
	var worst := 0.0
	for i in n:
		g.look = Vector2(atan2(from.x, from.z), 0.16)
		g.s.kraft = 1.0; g.s.wasser = 1.0; g.s.nahrung = 1.0
		if walk: # wie ein Spieler: zwischen den Schlaegen an die Bruchstelle heranlaufen
			g.move_in = Vector2(0, -1)
			for k in 12: g.tick(0.05)
			g.move_in = Vector2.ZERO
		g.do("hauen")
		for k in 21:
			var t := Time.get_ticks_usec()
			g.tick(0.05)
			worst = maxf(worst, (Time.get_ticks_usec() - t) / 1000.0)
			if k % 4 == 0: await get_tree().physics_frame
		if done.call():
			print("      laengster Rechenschritt %.1f ms" % worst)
			return i + 1
	print("      laengster Rechenschritt %.1f ms" % worst)
	return -1
func _ready() -> void:
	seed(3)
	var t0 := Time.get_ticks_msec()
	g = load("res://scenes/main.tscn").instantiate()
	g.bot = true
	add_child(g)
	g.set_process(false)
	print("Aufbau ms: ", Time.get_ticks_msec() - t0)
	g.new_game(); g.s.keil = true
	var b: Node3D = g.world.breaks
	ok("Zerstoerbares angemeldet (%d)" % b.objects.size(), b.objects.size() > 500)
	for f in b._forms.values():
		var left: PackedByteArray = f.base.duplicate()
		var c: PackedInt32Array = b._flood(f, left, PackedInt32Array([f.cells[0]]))
		ok("Form %s haengt zusammen (%d Wuerfel)" % [f.kind, f.cells.size()], c.size() >= f.cells.size() * 0.97)
	var tree := find("holz", 0.8)
	var top := func() -> bool: return b.pieces.any(func(p: Variant) -> bool: return p.obj.id == tree.id and p.own.size() > 300)
	var n: int = await beat(tree, 40, top)
	ok("Baum faellt nach %d Schlaegen" % n, n > 3 and n < 14)
	ok("Er neigt sich erst, bevor er kippt", not b.pieces.is_empty() and not b.pieces[0].lean.is_empty() and b.pieces[0].node.freeze)
	g.pos += Vector3(6, 0, 0)
	var y0: float = b.pieces[0].node.global_position.y if b.pieces else 0.0
	for i in 420: await get_tree().physics_frame
	var y1 := -99.0
	var low := 99.0
	for p in b.pieces:
		y1 = maxf(y1, p.node.global_position.y)
		low = minf(low, p.node.global_position.y - g.world.height(p.node.global_position.x, p.node.global_position.z))
	ok("Krone liegt am Boden (%.1f -> %.1f), %d Stuecke" % [y0, y1, b.pieces.size()], b.pieces.size() > 0 and y1 < y0 - 0.8)
	ok("Nichts faellt durch den Boden (%.2f)" % low, low > -1.0)
	ok("Holz zum Aufheben liegt da", g.things.any(func(t: Dictionary) -> bool: return t.has("neu") and t.art == "ast"))
	# Liegender Stamm haelt auf
	var into := 0
	var held := 0
	var log_: Variant = null
	for p in b.pieces:
		if p.own.size() < 40: continue
		if log_ == null or p.own.size() > log_.own.size(): log_ = p
		for i: int in p.own:
			var q: Vector3 = p.node.global_transform * p.local * p.form.at(i)
			var up: float = q.y - g.world.height(q.x, q.z)
			if not [0.45, 0.95, 1.45].any(func(y: float) -> bool: return absf(up - y) < 0.04): continue
			into += 1
			held += int(b.push(g.world.ground(q + Vector3(0.2, 0, 0)), 0.28).distance_to(g.world.ground(q + Vector3(0.2, 0, 0))) > 0.04)
	ok("Liegender Stamm haelt auf (%d von %d Stellen)" % [held, into], into > 0 and held > into * 0.8)
	# Fallendes trifft Mensch, Gazelle und Leopard
	for who: Node3D in [g.man, g.herd[0], g.leo]:
		g.s.leben = 1.0
		who.visible = true
		if who == g.leo: who.position = g.world.ground(Vector3(20, 0, 20))
		var before: float = g.s.leben if who == g.man else who.life
		b._safe.clear()
		var part: Variant = log_
		# Waagrecht legen: sonst setzt manchmal ein Ende zuerst auf, und der Stamm kippt am Ziel vorbei
		var tip := Vector3.ZERO
		for i: int in part.own:
			var q: Vector3 = part.node.global_transform.basis * (part.local * part.form.at(i) - part.node.center_of_mass)
			if q.length() > tip.length(): tip = q
		part.node.global_basis = Basis(Quaternion(tip.normalized(), Vector3(tip.x, 0, tip.z).normalized())) * part.node.global_basis
		# Der tiefste Wuerfel kommt genau ueber das Ziel. Sonst setzt manchmal ein Ast daneben auf und haelt den Stamm hoch
		var near := Vector3.INF
		for i: int in part.own:
			var q: Vector3 = part.node.global_transform * part.local * part.form.at(i)
			if q.y < near.y: near = q
		part.node.global_position += who.position + Vector3(0, 5.0, 0) - near
		part.node.angular_velocity = Vector3.ZERO
		part.node.linear_velocity = Vector3(0, -3, 0)
		part.node.sleeping = false
		for i in 120: await get_tree().physics_frame
		var after: float = g.s.leben if who == g.man else who.life
		print("      Leben %.2f -> %.2f" % [before, after])
		ok("Fallender Stamm verletzt " + ("Mensch" if who == g.man else ("Leopard" if who.cat else "Gazelle")), after < before)
		if not b.pieces.has(log_):
			for p in b.pieces:
				if not b.pieces.has(log_) or p.own.size() > log_.own.size(): log_ = p
	g.herd[0].hit(1.0)
	for i in 20: g.herd[0].tick(0.05)
	ok("Totes Tier liegt auf der Seite", absf(g.herd[0].rotation.z) > 1.5)
	g.s.leben = 1.0
	g.leo.visible = false
	g.leo.revive()
	g.leo.mode = "weg"
	var rock := find("stein", 0.6)
	await beat(rock, 14, func() -> bool: return false, true)
	print("      Fels: ", rock.part.own.size() if rock.part else -1, " von ", rock.form.cells.size(), " Wuerfeln, Groesse ", rock.xf.basis.x.length())
	ok("Fels verliert Stuecke", rock.part != null and rock.form.cells.size() - rock.part.own.size() >= 28) # im Schnitt 2 Wuerfel je Schlag
	var hole: Vector3 = g.pos
	ok("Man kann in den Bruch hineingehen, aber nicht durch den Fels", hole.z < rock.xf.origin.z + rock.block + 0.27 and hole.z > rock.xf.origin.z)
	var bush := find("busch")
	await beat(bush, 6, func() -> bool: return false)
	ok("Busch geht kaputt", bush.part != null and bush.part.blobs.size() < 5)
	var had: int = tree.part.own.size()
	g.save_game(); g.new_game()
	ok("Neues Leben bringt die Tiere zurueck", g.herd[0].mode != "tot")
	ok("Neues Leben heilt alles", tree.part == null and b.pieces.is_empty() and not g.things.any(func(t: Dictionary) -> bool: return t.has("neu")))
	ok("Laden stellt den Stumpf wieder her", g.load_game() and tree.part != null and absi(tree.part.own.size() - had) < 5)
	# Halbe Kerbe ueberlebt Speichern, alte Spielstaende (Kugeln mit 4 Zahlen) laden weiter
	g.new_game()
	var oak: Dictionary = b.objects[33]
	var from: Vector3 = g.world.ground(oak.xf.origin + Vector3(0, 0, 0.75 + oak.block)) + Vector3(0, 1.05, 0)
	for k in 3: b.strike(b.aim(from, Vector3(0, -0.16, -0.98)), 0.26)
	var was := str(b._notches(oak))
	var data: Variant = JSON.parse_string(JSON.stringify(b.dump(), "", true, true))
	b.reset(); b.restore(data)
	ok("Halbe Kerbe bleibt nach dem Laden", was != "[]" and was == str(b._notches(oak)) and b.pieces.is_empty())
	for k in 12:
		if b.pieces.is_empty(): b.strike(b.aim(from, Vector3(0, -0.16, -0.98)), 0.26)
	ok("Und der Baum faellt dann", not b.pieces.is_empty())
	b.reset()
	var mid: Vector3 = b._trunk(oak.form, 0.7)[0]
	b.restore({"33": [[mid.x, 0.7, mid.z + 0.1, 0.25], [mid.x, 0.7, mid.z - 0.1, 0.25]]})
	ok("Alter Spielstand: Stumpf steht", oak.part != null and oak.part.own.size() > 20 and oak.part.own.size() < oak.form.cells.size() * 0.5)
	for k in 5:
		var h: Dictionary = b.aim(from, Vector3(0, -0.4, -0.9))
		if not h.is_empty(): b.strike(h, 0.26)
	ok("Alter Stumpf laesst sich weiter hacken", oak.part != null)
	# Das Ziel zerfaellt, waehrend der Schlag noch in der Luft ist
	var weg := find("stein")
	var stueck = g.world.breaks._wake(weg)
	var zahl: int = weg.hits.size()
	stueck.node.free()
	g.world.breaks.strike({"part": stueck, "obj": weg, "pos": weg.xf.origin, "dir": Vector3.FORWARD, "kind": "stein"}, 0.2)
	ok("Schlag auf ein verschwundenes Stueck geht ins Leere", weg.hits.size() == zahl)
	weg.part = null
	print("Fehler: ", fails)
	DirAccess.remove_absolute("user://tal.json")
	get_tree().quit(fails)
