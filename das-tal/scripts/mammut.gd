extends Node3D
## Mammutherde der Eiszeit: Bulle, Kuh und Kalb. Der Bulle droht, stuermt an, fuerchtet Feuer und faellt in Gruben.

var v: Survival
var g: Node
var w: World
var herde: Array[Beast] = []
var bulle: Beast
var st := "ruhe"                  ## ruhe, droht, angriff, flucht, grube, tot
var zeit := 0.0
var _zorn := 0.0
var _leben := 0.0
var _stoss := 0.0
var _mitte := Vector3.ZERO
var _wander := 0.0
var _tritt := 0.0
var _ton: Array[AudioStreamPlayer3D] = []
var _loch: Dictionary = {}
var _tief := 0.0
var portion := 0

func setup(s: Survival) -> void:
	v = s
	g = s.g
	w = g.world
	for q: Array in [["mammut", 3.7], ["mammut", 3.1], ["mammut", 1.75]]:
		var b := Beast.new()
		add_child(b)
		b.kind = q[0]
		b.setup(true, w, Vector3(60, 0, -120))
		b.groesse(q[1])
		herde.append(b)
		w.breaks.bodies.append(b)
	bulle = herde[0]
	for n: String in ["mammut0", "mammut1", "stampf"]:
		var a := AudioStreamPlayer3D.new()
		a.stream = load("res://assets/audio/%s.wav" % n)
		a.unit_size = 16.0
		a.max_distance = 170.0
		add_child(a)
		_ton.append(a)

func _schall(i: int, wo: Vector3, db := 0.0, hoch := 1.0) -> void:
	_ton[i].position = wo + Vector3(0, 2, 0)
	_ton[i].volume_db = db
	_ton[i].pitch_scale = hoch * randf_range(0.95, 1.05)
	if _ton[i].is_inside_tree():
		_ton[i].play()

func _weide(nah: Vector3, r0: float, r1: float) -> Vector3:
	for i in 200:
		var a := randf() * TAU
		var q := nah + Vector3(cos(a), 0, sin(a)) * randf_range(r0, r1)
		if w.river_dist(q.x, q.z) > 9.0 and w.inside(q, 185.0) and w.normal(q.x, q.z).y > 0.92 and w.push_out(q, 2.0) == q:
			return w.ground(q)
	return w.ground(nah)

func reset() -> void:
	st = "ruhe"
	zeit = 0.0
	_zorn = 0.0
	_tief = 0.0
	_loch = {}
	portion = 0
	_mitte = _weide(Vector3(60, 0, -110), 0.0, 45.0)
	for i in herde.size():
		herde[i].revive()
		herde[i].position = w.ground(_mitte + Vector3(i * 5.0, 0, -i * 4.0))
		herde[i].goal = herde[i].position
	_leben = bulle.life

## Nach dem Laden: erlegt und noch nicht zerlegt, dann liegt er dort
func aufstellen() -> void:
	var s: Dictionary = v.s
	if v.did("mammut") == 0:
		return
	st = "tot"
	bulle.life = 0.0
	bulle.mode = "tot"
	portion = 4 - v.did("mammut_teil")
	bulle.visible = portion > 0
	if s.mammut_ort.size() == 2:
		bulle.position = w.ground(Vector3(s.mammut_ort[0], 0, s.mammut_ort[1]))

## Vom Punkt p zur Haut des Tieres (waagrecht); so lang ist der Luftraum dazwischen
func naht(b: Beast, p: Vector3) -> Vector3:
	var f := Vector3(sin(b.rotation.y), 0, cos(b.rotation.y))
	var gr: float = b.mass()
	var d := (b.position - p) * Vector3(1, 0, 1)
	var u := clampf(-d.dot(f), -0.42 * gr, 0.55 * gr)
	var k := d + f * u
	var n := k.length()
	return k.normalized() * maxf(0.0, n - 0.25 * gr) if n > 0.01 else Vector3.ZERO

## So viel mehr oder weniger Schaden macht ein Treffer
func faktor(b: Beast) -> float:
	if b == bulle:
		return 1.25 if st == "grube" else 0.55
	return 0.6

func tot() -> void:
	st = "tot"
	portion = 4
	v.count("mammut")
	v.s.mammut_ort = [bulle.position.x, bulle.position.z]
	_schall(1, bulle.position, 4.0, 0.8)
	w.breaks.shake = maxf(w.breaks.shake, 1.0)
	g.hud.banner("Der Berg ist gefallen")
	g.hud.say(["Der Boden bebt noch einmal. Dann ist es still.", "Die Kuh ruft lange. Du senkst den Kopf. Dieses Tier trägt euch durch den Winter."])
	g.save_game()

func find() -> Dictionary:
	if st == "tot" and portion > 0 and bulle.visible and naht(bulle, g.pos).length() < 1.9:
		return {"art": "mammut", "pos": bulle.position}
	return {}

func zerlegt() -> void:
	portion -= 1
	v.count("mammut_teil")
	v.give("fleisch", 3)
	v.give("fell", 2)
	v.give("knochen", 3)
	v.learn("sammeln", 2.0)
	g._play("nehmen", -2, 0.6)
	g.hud.info("3 Fleisch, 2 Felle, 3 Knochen. " + ("Noch %d Stück." % portion if portion > 0 else "Mehr kannst du nicht tragen, den Rest holen die Raben."))
	if portion <= 0:
		bulle.visible = false
		w.breaks._puff(bulle.position + Vector3(0, 0.8, 0), 18, 1.4, 1.5, Color(0.9, 0.92, 0.97, 0.4), preload("res://assets/textures/weich.png"), 0.2, 1.4)
	g.save_game()

## Naechste Fallgrube unter dem Tier
func _grube(p: Vector3) -> Dictionary:
	for b in v.builds:
		if b.art == "grube" and b.pos.distance_to(p) < 2.1:
			return b
	return {}

func _fackel() -> bool:
	return v.s.waffe == "fackel" and v.s.glut > 0

func _faellt(q: Dictionary) -> void:
	st = "grube"
	zeit = 48.0
	_loch = q
	_tief = 0.0
	v.count("grube")
	v.learn("bauen", 3.0)
	q.node.get_node("decke").visible = false
	bulle.life = maxf(0.4, bulle.life - 1.1)
	_leben = bulle.life
	bulle.vel = 0.0
	w.breaks.shake = 1.0
	w.breaks._puff(q.pos + Vector3(0, 0.6, 0), 26, 1.5, 2.6, Color(0.88, 0.90, 0.95, 0.5), preload("res://assets/textures/weich.png"), 0.3, 1.8)
	_schall(2, q.pos, 6.0, 0.7)
	_schall(0, q.pos, 5.0, 0.9)
	g._play("bruch", 0, 0.7)
	g.hud.banner("Er steckt fest!")
	g.hud.say(["Jetzt! Er kommt da nicht lange nicht heraus. Bleib von den Stoßzähnen weg."])

func _bulle(dt: float) -> void:
	var b := bulle
	if st == "tot":
		if b.visible:
			b.tick(dt)
		return
	if b.life < _leben - 0.001: # getroffen
		_zorn = 9.0
		if st != "grube":
			if st != "angriff":
				_schall(0, b.position, 3.0)
			st = "angriff"
			zeit = 6.0
	_leben = b.life
	_zorn -= dt
	_stoss -= dt
	zeit -= dt
	var p: Vector3 = g.pos
	var drin: bool = v.hoehle.drin
	var luft := 999.0 if drin else naht(b, p).length()
	var vorn := Vector3(sin(b.rotation.y), 0, cos(b.rotation.y))
	var zu := (p - b.position) * Vector3(1, 0, 1)
	b.look = p + Vector3(0, 1.2, 0) if luft < 26.0 else Vector3.INF
	b.bleed = 0.0
	if st != "grube" and not drin:
		var q := _grube(b.position)
		if not q.is_empty() and b.vel > 0.6:
			_faellt(q)
		elif st != "angriff" and luft < 11.0 and _fackel() and _zorn < 4.0:
			if st != "flucht":
				_schall(0, b.position, 0.0, 1.1)
				v.count("getrieben")
			st = "flucht"
			zeit = 2.4
	match st:
		"grube":
			_tief = move_toward(_tief, 1.0, dt * 3.4)
			b.mode = "grube"
			b.vel = 0.0
			b.position = Vector3(_loch.pos.x, _loch.pos.y - 0.42 * b.mass() * _tief + sin(zeit * 5.0) * 0.05, _loch.pos.z)
			if luft < 2.6 and zu.normalized().dot(vorn) > 0.62 and _stoss < 0.0:
				_stoss = 2.3
				_schall(1, b.position, 0.0, 1.2)
				g.leo_wait = maxf(g.leo_wait, 60.0)
				v.wound(0.24, b.position)
			if fmod(zeit, 7.0) < dt:
				_schall(0 if randf() < 0.5 else 1, b.position, 1.0)
			if zeit < 0.0:
				st = "angriff"
				zeit = 7.0
				_zorn = 10.0
				b.position = w.ground(b.position + vorn * 3.2)
				if v.builds.has(_loch):
					v.ruin(_loch)
				g.hud.say(["Er hat sich herausgewühlt!"])
		"angriff":
			b.mode = "angriff"
			b.toward(p if zu.dot(vorn) > 0.0 or luft > 9.0 else b.position + vorn * 12.0, 7.4, dt)
			if luft < 0.9 and _stoss < 0.0 and zu.normalized().dot(vorn) > 0.2 and b.vel > 2.0:
				_stoss = 2.5
				if v.wound(0.46, b.position) > 0.0:
					g.pos = w.ground(w.push_out(p + (zu.normalized() + vorn).normalized() * 1.6, 0.35))
					g.hud.info("Weich zur Seite aus (Leertaste), er kann nicht schnell wenden.")
			if zeit < 0.0 or drin or luft > 60.0:
				st = "ruhe"
				zeit = 8.0
				_mitte = _weide(b.position, 15.0, 40.0)
		"flucht":
			b.mode = "flucht"
			var weg := -zu.normalized()
			b.toward(b.position + weg * 14.0, 5.6, dt)
			if zeit < 0.0:
				st = "ruhe"
				zeit = 6.0
				_mitte = b.position
		"droht":
			b.mode = "droht"
			b.toward(b.position + zu.normalized() * 1.0, 0.25, dt)
			if luft > 17.0:
				st = "ruhe"
				zeit = 5.0
			elif zeit < 0.0:
				st = "angriff"
				zeit = 5.0
				_schall(0, b.position, 4.0)
		_:
			var laut: float = v.loud(clampf(g.vel.length() / 4.0, 0.3, 1.2))
			if luft < 8.5 + laut * 4.0 and zeit < 2.0 and not drin:
				st = "droht"
				zeit = 3.2
				_schall(0, b.position, 2.0)
				if v.did("mammut_droht") == 0:
					v.count("mammut_droht")
					g.hud.say(["Er hebt den Rüssel und stellt die Ohren auf. Das ist eine Warnung."])
			else:
				b.mode = "frisst" if b.vel < 0.2 else "ruhe"
				b.toward(b.goal, 1.3, dt)
	b.tick(dt)
	if st == "grube":
		b.position.y = _loch.pos.y - 0.42 * b.mass() * _tief + sin(zeit * 5.0) * 0.04

func _andere(dt: float) -> void:
	_wander -= dt
	if _wander < 0.0:
		_wander = randf_range(22.0, 40.0)
		if st in ["ruhe", "tot"]:
			_mitte = _weide(_mitte, 12.0, 34.0)
		for i in herde.size():
			herde[i].goal = w.ground(_mitte + Vector3(cos(i * 2.2), 0, sin(i * 2.2)) * (3.0 + 2.2 * i))
	for i in [1, 2]:
		var b: Beast = herde[i]
		if b.mode == "tot":
			b.visible = false
			continue
		var nah: float = 99.0 if v.hoehle.drin else naht(b, g.pos).length()
		b.look = g.pos + Vector3(0, 1, 0) if nah < 20.0 else Vector3.INF
		if nah < 9.0 or st in ["angriff", "grube"] and b.position.distance_to(bulle.position) < 25.0 or b.mode == "flucht" and nah < 24.0:
			b.mode = "flucht"
			var weg: Vector3 = ((b.position - g.pos) * Vector3(1, 0, 1)).normalized()
			b.toward(b.position + weg * 12.0, 5.4, dt)
			b.goal = b.position
		else:
			b.mode = "frisst" if b.vel < 0.2 else "ruhe"
			b.toward(b.goal if i == 1 else herde[1].position + Vector3(2.6, 0, 1.2), 1.4 if b.position.distance_to(b.goal) < 14.0 else 2.6, dt)
		b.tick(dt)

func tick(dt: float) -> void:
	_bulle(dt)
	_andere(dt)
	if v.hoehle.drin:
		return
	for b in herde: # durch ein Mammut laeuft niemand hindurch
		if not b.visible:
			continue
		var n := naht(b, g.pos)
		if n.length() < 0.30:
			var f := Vector3(sin(b.rotation.y), 0, cos(b.rotation.y))
			var d := ((g.pos - b.position) as Vector3) * Vector3(1, 0, 1)
			var quer := d - f * clampf(d.dot(f), -0.42 * b.mass(), 0.55 * b.mass())
			g.pos = w.ground(w.push_out(g.pos + (quer.normalized() if quer.length() > 0.01 else f) * minf(0.30 - n.length(), dt * 6.0), 0.3))
	# Schritte spuert man im Boden
	var d := bulle.position.distance_to(g.pos)
	if st in ["ruhe", "droht", "angriff", "flucht"] and bulle.vel > 0.5:
		_tritt -= dt * clampf(bulle.vel / 2.0, 0.7, 2.6)
		if _tritt < 0.0:
			_tritt = 0.55
			_schall(2, bulle.position, -8.0 + minf(7.0, bulle.vel), 1.0)
			if d < 24.0:
				w.breaks.shake = maxf(w.breaks.shake, (1.0 - d / 24.0) * clampf(bulle.vel / 9.0, 0.10, 0.6))

func zeichen() -> Array:
	if v.s.kap != 15 or v.hoehle.drin:
		return []
	if st == "tot":
		return [[bulle.position + Vector3(0, 2.4, 0), "Beute", bulle.position.distance_to(g.pos)]] if portion > 0 else []
	return [[bulle.position + Vector3(0, 4.0, 0), "Etwas Riesiges", bulle.position.distance_to(g.pos)]] if bulle.position.distance_to(g.pos) > 30.0 else []
