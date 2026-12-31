extends Node3D
## Spielablauf: Eingabe, Koerper, Sammeln, Feuer, Leopard, Geschichte, Speichern.

const SAVE := "user://tal.json"
const SETTINGS := "user://einstellungen.json"
const QN := ["niedrig", "mittel", "hoch"]
const START := Vector3(-49, 0, 59)
const NAMES := {"stein": ["Stein", "Steine"], "ast": ["Ast", "Äste"], "gras": ["Trockengras", "Trockengras"], "beeren": ["Handvoll Beeren", "Handvoll Beeren"]}
const LIMIT := {"stein": 4, "ast": 12, "gras": 6, "beeren": 5}
const GOALS := [
	"Folge dem Hang hinab zum Fluss und trink.",
	"Such Sträucher mit roten Beeren und iss.",
	"Heb zwei Steine auf und schlag sie aneinander.",
	"Bevor es dunkel wird: Sammle 4 Äste und 2 Büschel Trockengras.",
	"Such dir einen Platz und reib ein Feuer.",
	"Bleib am Feuer, bis es hell wird. Leg Holz nach.",
	"Das Tal gehört dir. Überlebe, so lange du kannst."]

var world: World
var hud: Hud
var man: Human
var cam: Camera3D
var leo: Beast
var herd: Array[Beast] = []
var fires: Array[Campfire] = []
var things: Array[Dictionary] = []     ## sammelbare Dinge: art, pos, node, weg
var s := {}
var playing := false
var quality := 1
var sens := 1.0
var pos := START
var vel := Vector3.ZERO
var yaw := 0.0
var look := Vector2(2.2, 0.16)          ## Kamera: Drehung, Neigung
var zoom := 4.3
var move_in := Vector2.ZERO             ## wird vom Test direkt gesetzt
var bot := false
var run_in := false
var hold := false
var busy := ""                          ## laufende Handlung
var busy_t := 0.0
var busy_len := 0.0
var target := {}
var sleeping := false
var fear := 0.0
var leo_wait := 0.0
var ended := false
var far_smoke: Node3D
var snd := {}
var _menu_t := 0.0
var _loot := {}                         ## Meshes fuer abgeschlagene Steine und Aeste
var _blow := {}                         ## was der laufende Schlag trifft
var _hint := {}

static func fresh() -> Dictionary:
	return {"wasser": 0.42, "nahrung": 0.60, "waerme": 0.85, "kraft": 0.90, "leben": 1.0, "stufe": 0, "stein": 0, "ast": 0, "gras": 0, "beeren": 0, "keil": false, "getrunken": false, "gegessen": false, "feuer_gemacht": 0, "naechte": 0}

func _ready() -> void:
	randomize()
	for a: Array in [["vor", KEY_W, KEY_UP], ["zurueck", KEY_S, KEY_DOWN], ["links", KEY_A, KEY_LEFT], ["rechts", KEY_D, KEY_RIGHT], ["rennen", KEY_SHIFT], ["nehmen", KEY_E], ["feuer", KEY_F], ["schlagen", KEY_Q], ["rasten", KEY_R], ["essen", KEY_C], ["koerper", KEY_TAB]]:
		InputMap.add_action(a[0])
		for k: int in a.slice(1):
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a[0], e)
	var o: Variant = _load_json(SETTINGS)
	if o is Dictionary:
		quality = clampi(int(o.get("grafik", 1)), 0, 2)
		sens = clampf(float(o.get("maus", 1.0)), 0.3, 3.0)
	s = fresh()
	hud = Hud.new()
	add_child(hud)
	hud.setup(self)
	world = World.new()
	add_child(world)
	world.build(quality)
	man = Human.new()
	add_child(man)
	man.ground_cb = world.height
	man.step_cb = func() -> void: _play("schritt%d" % (randi() % 4), -13 if vel.length() < 3 else -8)
	cam = Camera3D.new()
	cam.far = 4500
	cam.near = 0.08
	cam.fov = 58
	add_child(cam)
	_make_things()
	_make_audio()
	for g in 3:
		var c: Vector3 = [Vector3(-85, 0, 5), Vector3(95, 0, 70), Vector3(-70, 0, -95)][g]
		for i in 5:
			var b := Beast.new()
			add_child(b)
			b.setup(false, world, c + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)))
			herd.append(b)
	leo = Beast.new()
	add_child(leo)
	leo.setup(true, world, Vector3(150, 0, -150))
	leo.visible = false
	world.breaks.drop_cb = _drop
	world.breaks.noise_cb = _play
	world.breaks.hurt_cb = _struck
	world.breaks.crack_cb = _crack
	world.breaks.bodies.append(man)
	world.breaks.bodies.append(leo)
	world.breaks.bodies.append_array(herd)
	_make_smoke()
	world.hour = 6.6
	pos = world.ground(START)
	yaw = 1.0
	man.position = pos
	man.rotation.y = yaw
	_main_menu()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and playing and not bot:
		_pause()

## Laufende Klaenge vor dem Beenden stoppen; der Tonmischer braucht einen Moment, um sie freizugeben
func _exit_tree() -> void:
	for p: AudioStreamPlayer in snd.values():
		p.stop()
	OS.delay_msec(100)

# ---------------------------------------------------------------- Aufbau
func _make_things() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var stone := MeshTools.rock(61, Color(0.42, 0.42, 0.43), world.vcol, 0.65)
	var st := MeshTools.begin()
	MeshTools.tube(st, Vector3(-0.42, 0.03, 0), Vector3(0.05, 0.05, 0.05), 0.030, 0.026, Color(0.36, 0.27, 0.19), 7)
	MeshTools.tube(st, Vector3(0.04, 0.05, 0.05), Vector3(0.45, 0.04, -0.03), 0.026, 0.014, Color(0.33, 0.24, 0.17), 7)
	MeshTools.tube(st, Vector3(0.05, 0.05, 0.05), Vector3(0.24, 0.10, 0.22), 0.015, 0.007, Color(0.33, 0.24, 0.17), 6)
	var stick := MeshTools.done(st, world.vcol)
	st = MeshTools.begin()
	for i in 46:
		var a := rng.randf() * TAU
		var r := rng.randf() * 0.13
		var h := rng.randf_range(0.30, 0.62)
		var b := Vector3(cos(a) * r, -0.03, sin(a) * r)
		MeshTools.tube(st, b, b + Vector3(cos(a) * (0.08 + r), h, sin(a) * (0.08 + r)), 0.009, 0.003, Color(0.93, 0.80, 0.50) * rng.randf_range(0.78, 1.08), 4)
	var tuft := MeshTools.done(st, world.vcol)
	_loot = {"stein": [stone, 0.105], "ast": [stick, 1.0]}
	var bush := world.bush_mesh(true)
	st = MeshTools.begin()
	for i in 46:
		var d := Vector3(rng.randfn(), rng.randfn() * 0.7 + 0.3, rng.randfn()).normalized()
		MeshTools.ball(st, Vector3(0, 0.74, 0) + d * Vector3(0.86, 0.50, 0.86) * rng.randf_range(0.9, 1.05), Vector3.ONE * 0.034, Color(0.66, 0.06, 0.05), 7, 5)
	var berries := MeshTools.done(st, world.vcol)
	# Beeren wachsen in Flussnaehe, damit der Weg dorthin sich lohnt
	var put := func(kind: String, mesh: Mesh, n: int, lo: float, hi: float, sc: float) -> void:
		var c := 0
		var near_start := 3
		while c < n:
			var p := Vector3(rng.randf_range(-190, 190), 0, rng.randf_range(-190, 190))
			if c < near_start:
				p = START + Vector3(rng.randf_range(5, 45), 0, rng.randf_range(-30, 12))
			var rd := world.river_dist(p.x, p.z)
			if rd < lo or rd > hi or world.normal(p.x, p.z).y < 0.86 or world.push_out(p, 0.6) != p:
				if c < near_start and rng.randf() < 0.02:
					c += 1
				continue
			_add_thing(kind, mesh, p, sc * rng.randf_range(0.85, 1.2), rng.randf() * TAU, berries if kind == "beeren" else null, bush)
			c += 1
	put.call("stein", stone, 90, -1.5, 60.0, 0.105)
	put.call("ast", stick, 170, 4.0, 150.0, 1.0)
	put.call("gras", tuft, 110, 12.0, 150.0, 1.0)
	put.call("beeren", null, 46, 4.0, 48.0, 1.15)

func _add_thing(kind: String, mesh: Mesh, p: Vector3, sc: float, rot: float, fruit: Mesh, bush: Mesh) -> void:
	var n := MeshInstance3D.new()
	n.mesh = fruit if fruit else mesh
	n.position = world.ground(p) + Vector3(0, 0.02, 0)
	n.rotation.y = rot
	n.scale = Vector3.ONE * sc
	n.visibility_range_end = 75
	add_child(n)
	if fruit:
		var b := MeshInstance3D.new()
		b.mesh = bush
		b.transform = n.transform
		b.visibility_range_end = 220
		add_child(b)
	things.append({"art": kind, "pos": n.position, "node": n, "weg": 0.0})

## Abgeschlagenes Holz und Gestein kann man aufheben
func _drop(kind: String, at: Vector3) -> void:
	if things.filter(func(t: Dictionary) -> bool: return t.has("neu") and t.weg <= 0).size() > 40:
		return
	var p := at + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5))
	_add_thing(kind, _loot[kind][0], p, _loot[kind][1], randf() * TAU, null, null)
	things[-1].neu = true

func _make_audio() -> void:
	for n: String in ["wind", "fluss", "voegel", "grillen", "musik"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://assets/audio/%s.ogg" % n)
		p.stream.loop = true
		p.volume_db = -60
		add_child(p)
		p.play()
		snd[n] = p
	for n: String in ["schritt0", "schritt1", "schritt2", "schritt3", "nehmen", "stein", "reiben", "trinken", "knurren", "holz0", "holz1", "holz2", "knarren", "bruch", "aufprall", "laub"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://assets/audio/%s.wav" % n)
		add_child(p)
		snd[n] = p

func _play(n: String, db := 0.0, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = snd[n]
	p.volume_db = db
	p.pitch_scale = pitch * randf_range(0.93, 1.07)
	p.play()

func _mix(dt: float) -> void:
	var rd := maxf(0, world.river_dist(pos.x, pos.z))
	var day := 1.0 - world.night
	var v := {"wind": 0.30 + 0.1 * world.night, "fluss": 0.55 * exp(-rd / 16.0), "voegel": 0.22 * day, "grillen": 0.16 * world.night, "musik": 0.34 if not playing else 0.17 * (1.0 - fear)}
	for n: String in v:
		var p: AudioStreamPlayer = snd[n]
		p.volume_db = linear_to_db(maxf(0.0005, lerpf(db_to_linear(p.volume_db), v[n], 1.0 - exp(-dt * 1.2))))

func _make_smoke() -> void: # ferner Rauch am letzten Morgen
	var f := Campfire.new()
	add_child(f)
	f.setup(world, Vector3(-150, 0, -215), 1e9)
	f.scale = Vector3.ONE * 9
	f.snd.stop()
	far_smoke = f
	f.visible = false
	f.process_mode = Node.PROCESS_MODE_DISABLED

# ---------------------------------------------------------------- Menue und Speichern
func _load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))

func _store(path: String, d: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))

func save_game() -> void:
	var fs := []
	for f in fires:
		if f.burning():
			fs.append([f.position.x, f.position.z, f.fuel])
	_store(SAVE, {"v": 1, "s": s, "x": pos.x, "z": pos.z, "stunde": world.hour, "tag": world.day, "feuer": fs, "bruch": world.breaks.dump()})

func load_game() -> bool:
	var d: Variant = _load_json(SAVE)
	if not (d is Dictionary and d.has("s") and d.s is Dictionary):
		return false
	_reset()
	for k: String in s:
		if d.s.has(k):
			s[k] = bool(d.s[k]) if s[k] is bool else (int(d.s[k]) if s[k] is int else float(d.s[k]))
	s.leben = maxf(s.leben, 0.5)
	pos = world.ground(Vector3(d.x, 0, d.z))
	world.hour = d.stunde
	world.day = int(d.tag)
	for f: Array in d.feuer:
		_add_fire(Vector3(f[0], 0, f[1]), f[2])
	if d.get("bruch") is Dictionary:
		world.breaks.restore(d.bruch)
	_show_smoke()
	return true

func _reset() -> void:
	for f in fires:
		f.queue_free()
	fires.clear()
	s = fresh()
	pos = world.ground(START)
	vel = Vector3.ZERO
	yaw = 1.77
	look = Vector2(-1.37, 0.16)
	world.hour = 6.5
	world.day = 1
	busy = ""
	sleeping = false
	ended = false
	fear = 0
	leo.visible = false
	leo.revive()
	leo.mode = "weg"
	for b in herd:
		if b.mode == "tot":
			b.revive()
	leo_wait = 25
	_hint.clear()
	world.breaks.reset()
	for t in things.filter(func(x: Dictionary) -> bool: return x.has("neu")):
		t.node.queue_free()
		things.erase(t)
	for t in things:
		t.weg = 0.0
		t.node.visible = true
	hud.hush()
	_show_smoke()

func _show_smoke() -> void:
	far_smoke.visible = int(s.stufe) >= 6
	far_smoke.process_mode = Node.PROCESS_MODE_INHERIT if far_smoke.visible else Node.PROCESS_MODE_DISABLED

func _quality_text() -> String:
	return "Grafik: " + QN[quality]

func _next_quality() -> void:
	quality = (quality + 1) % 3
	world.set_quality(quality)
	_store(SETTINGS, {"grafik": quality, "maus": sens})

func _next_sens() -> void:
	sens = {0.5: 0.75, 0.75: 1.0, 1.0: 1.5, 1.5: 2.0}.get(sens, 0.5)
	_store(SETTINGS, {"grafik": quality, "maus": sens})

func _options(back: Callable) -> void:
	hud.open_menu("Einstellungen", "Ruckelt es, stell die Grafik niedriger. „Hoch“ braucht eine gute Grafikkarte.", [
		[_quality_text(), func() -> void: _next_quality(); _options(back)],
		["Maus: %d %%" % int(sens * 100), func() -> void: _next_sens(); _options(back)],
		["Vollbild an/aus", func() -> void: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)],
		["Zurück", back]])

func _controls(back: Callable) -> void:
	hud.open_menu("Steuerung", "W A S D gehen, Maus umsehen, Umschalt rennen, Mausrad Abstand\nE nehmen, trinken, Holz nachlegen     C Beeren essen\nLinke Maustaste: zuschlagen, Bäume fällen, Felsen brechen\nQ Steine schlagen     F Feuer reiben (halten)\nR rasten oder schlafen     Tab Körper spüren", [["Zurück", back]])

func _main_menu() -> void:
	playing = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var it := []
	if FileAccess.file_exists(SAVE):
		it.append(["Weiterleben", func() -> void:
			if load_game(): _start(false)
			else: new_game()])
	it.append(["Neues Leben beginnen", new_game])
	it.append(["Steuerung", _controls.bind(_main_menu)])
	it.append(["Einstellungen", _options.bind(_main_menu)])
	if not OS.has_feature("web"):
		it.append(["Beenden", func() -> void: get_tree().quit()])
	hud.open_menu("Das Tal", "Eine Blutlinie. Ein Tal. Zwei Millionen Jahre.\nKapitel 1: Allein", it)

func new_game() -> void:
	_reset()
	_start(true)

func _start(intro: bool) -> void:
	hud.close_menu()
	playing = true
	if not bot:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.black.color.a = 1.0
	hud.show_all = 6.0
	if intro:
		hud.say(["Du wachst auf. Die anderen sind fort.", "Kein Rauch, keine Stimmen. Nur Wind im Gras.", "Dein Mund ist trocken."])

func _pause() -> void:
	playing = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.open_menu("Rast", "Tag %d im Tal. Gespeichert wird beim Feuermachen und bei jedem Erwachen." % world.day, [
		["Weiter", _resume],
		["Steuerung", _controls.bind(_pause)],
		["Einstellungen", _options.bind(_pause)],
		["Speichern und zum Hauptmenü", func() -> void: save_game(); _reset(); _main_menu()]])

func _resume() -> void:
	hud.close_menu()
	playing = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(e: InputEvent) -> void:
	if not playing:
		if e.is_action_pressed("ui_cancel") and hud.menu_title.text == "Rast":
			_resume()
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look.x = wrapf(look.x - e.relative.x * 0.0026 * sens, -PI, PI)
		look.y = clampf(look.y + e.relative.y * 0.0022 * sens, -0.35, 1.15)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = maxf(1.9, zoom - 0.4)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = minf(8.0, zoom + 0.4)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			do("hauen")
	elif e.is_action_pressed("ui_cancel"):
		_pause()
	elif e is InputEventKey and e.pressed and not e.echo:
		for a: String in ["nehmen", "feuer", "schlagen", "rasten", "essen", "koerper"]:
			if e.is_action(a):
				do(a)

# ---------------------------------------------------------------- Handlungen
func near_fire(r: float, lit := true) -> Campfire:
	var best: Campfire = null
	for f in fires:
		if (f.burning() or not lit) and f.position.distance_to(pos) < r and (not best or f.position.distance_to(pos) < best.position.distance_to(pos)):
			best = f
	return best

func at_water() -> bool:
	return world.river_dist(pos.x, pos.z) < 6 and world.height(pos.x + sin(yaw) * 0.9, pos.z + cos(yaw) * 0.9) < -0.02

func _find() -> Dictionary:
	var best := {}
	var bd := 1.9
	for t in things:
		if t.weg > 0:
			continue
		var d: float = Vector2(t.pos.x - pos.x, t.pos.z - pos.z).length()
		if d < bd:
			bd = d
			best = t
	var f := near_fire(2.3, false)
	if f and s.ast > 0 and (best.is_empty() or f.burning() and f.fuel < Campfire.MAX_FUEL - 50):
		return {"art": "holz", "node": f}
	if best.is_empty() and at_water():
		return {"art": "wasser"}
	return best

func do(a: String) -> void:
	if busy != "":
		return
	if sleeping:
		_wake("")
		return
	match a:
		"nehmen":
			target = _find()
			if target.is_empty():
				return
			match target.art:
				"wasser": _begin("trinken", 1.7)
				"holz": _begin("nachlegen", 0.8)
				_:
					if s[target.art] >= LIMIT[target.art]:
						hud.info("Mehr davon kannst du nicht tragen.")
					else:
						_begin("sammeln", 0.75 if target.art != "beeren" else 1.4)
		"hauen":
			var d := Vector3(-sin(look.x) * cos(look.y), -sin(look.y), -cos(look.x) * cos(look.y))
			_blow = world.breaks.aim(pos + Vector3(0, 1.05, 0), d)
			target = {}
			yaw = atan2(d.x, d.z)
			_begin("hauen", 0.82 if s.keil else 0.95)
			man.swing_u = 0.0
			man.swing_at = world.breaks.mark(_blow)
			man.stuck = s.keil and _blow.get("kind", "") == "holz"
		"schlagen":
			if s.keil:
				hud.info("Dein Faustkeil ist noch scharf.")
			elif s.stein < 2:
				hud.info("Dafür brauchst du zwei Steine.")
			else:
				_begin("schlagen", 3.4)
		"feuer":
			if s.ast < 4 or s.gras < 2:
				hud.info("Für ein Feuer brauchst du 4 Äste und 2 Büschel Trockengras.")
			elif near_fire(4.0):
				hud.info("Hier brennt schon ein Feuer.")
			elif world.height(pos.x, pos.z) < 0.35:
				hud.info("Der Boden ist zu nass.")
			else:
				_begin("reiben", maxf(4.5, 9.0 - s.feuer_gemacht * 1.5))
		"essen":
			if s.beeren < 1:
				hud.info("Du hast nichts zu essen.")
			else:
				s.beeren -= 1
				s.nahrung = minf(1, s.nahrung + 0.2)
				s.wasser = minf(1, s.wasser + 0.03)
				_play("nehmen", -6, 0.8)
				hud.show_all = 3
				s.gegessen = true
		"rasten":
			if world.height(pos.x, pos.z) < 0.1:
				hud.info("Im Wasser kannst du nicht rasten.")
			elif fear > 0.3 and not near_fire(6.0):
				hud.info("Nicht jetzt. Etwas ist in der Nähe.")
			else:
				sleeping = true
				vel = Vector3.ZERO
				hud.info("Du ruhst. Eine Taste weckt dich.")
		"koerper":
			hud.show_all = 5
			var l := []
			for k: String in NAMES:
				if s[k] > 0:
					l.append("%d %s" % [s[k], NAMES[k][0 if s[k] == 1 else 1]])
			if s.keil:
				l.append("Faustkeil")
			hud.info("Du trägst: " + (", ".join(l) if l else "nichts"))

func _begin(what: String, len_: float) -> void:
	busy = what
	busy_t = 0
	busy_len = len_
	vel = Vector3.ZERO
	if target.has("pos"):
		yaw = atan2(target.pos.x - pos.x, target.pos.z - pos.z)
	if what == "trinken":
		_play("trinken", -4)

func _finish() -> void:
	var w := busy
	busy = ""
	match w:
		"trinken":
			s.wasser = minf(1, s.wasser + 0.34)
			hud.show_all = 3
			s.getrunken = true
		"sammeln":
			s[target.art] += 1
			target.weg = 1.0 if target.art != "beeren" else World.DAY_SECONDS
			target.node.visible = false
			_play("nehmen", -4)
			hud.info("%s (%d)" % [NAMES[target.art][0], s[target.art]])
			if s.stufe == 1 and target.art == "beeren" and not _hint.has("c"):
				_hint.c = true
				hud.say(["Die roten sind gut. Das weißt du noch von den anderen."])
		"nachlegen":
			var f: Campfire = target.node
			if s.ast > 0:
				s.ast -= 1
				f.fuel = minf(Campfire.MAX_FUEL, f.fuel + 48) if f.burning() else 0.0
				if not f.burning():
					s.ast += 1
					hud.info("Die Glut ist kalt. Du musst neu reiben.")
				else:
					_play("nehmen", -4, 0.7)
		"schlagen":
			s.stein -= 2
			s.keil = true
			_play("stein", 0, 0.8)
			hud.info("Faustkeil: Er schreckt Raubtiere länger ab.")
		"reiben":
			s.ast -= 4
			s.gras -= 2
			s.feuer_gemacht += 1
			for f in fires.duplicate(): # kalte Stellen aufraeumen
				if not f.burning() and f.position.distance_to(pos) < 4:
					fires.erase(f)
					f.queue_free()
			_add_fire(pos + Vector3(sin(yaw), 0, cos(yaw)) * 0.95, 170)
			save_game()

func _add_fire(at: Vector3, fuel: float) -> void:
	var f := Campfire.new()
	add_child(f)
	f.setup(world, at, fuel)
	fires.append(f)

## Geschichte: eine Stufe ist geschafft, sobald ihre Bedingung gilt, egal in welcher Reihenfolge
func _advance() -> void:
	var fire: bool = s.feuer_gemacht > 0
	var ok := [s.getrunken, s.gegessen, s.keil or fire, fire or (s.ast >= 4 and s.gras >= 2), fire]
	if s.stufe >= ok.size() or not ok[int(s.stufe)]:
		return
	s.stufe += 1
	match int(s.stufe):
		1: hud.say(["Kaltes Wasser. Der Kopf wird klar.", "Der Hunger bleibt."])
		2: hud.say(["Es reicht für heute.", "Am Ufer liegen harte Steine. Stein bricht Stein. Du hast es oft gesehen."])
		3: hud.say(["Eine scharfe Kante. Sie liegt gut in der Hand.", "Die Sonne wandert. Wenn sie geht, kommt die Kälte. Und das, was nachts jagt."])
		4: hud.say(["Trockenes Gras, trockenes Holz.", "Du hast nie selbst Feuer gemacht. Du hast nur zugesehen."])
		5: hud.say(["Rauch. Dann ein Glimmen. Dann Licht.", "Zum ersten Mal hast du keine Angst vor dem Abend."])

func _wake(line: String) -> void:
	sleeping = false
	if line != "":
		hud.say([line])

func _die(why: String) -> void:
	playing = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	man.pose = "liegen"
	sleeping = false
	busy = ""
	var it := []
	if FileAccess.file_exists(SAVE):
		it.append(["Vom letzten Feuer an weiterleben", func() -> void:
			if load_game(): _start(false)
			else: new_game()])
	it.append(["Neu beginnen", new_game])
	it.append(["Hauptmenü", func() -> void: _reset(); _main_menu()])
	hud.open_menu("Das Tal wird still.", why, it)

# ---------------------------------------------------------------- Ablauf
func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	hud.black.color.a = move_toward(hud.black.color.a, 0.0, dt * 0.45)
	if playing:
		if not bot:
			move_in = Input.get_vector("links", "rechts", "vor", "zurueck")
			run_in = Input.is_action_pressed("rennen")
			hold = Input.is_action_pressed("feuer")
		tick(dt)
	else:
		_menu_t += dt
		world.advance(0, cam.position, pos)
		if hud.menu_title.text == "Das Tal":
			look = Vector2(0.25 + sin(_menu_t * 0.05) * 0.25, 0.10)
		man.speed = 0
		world.mood.run = 0.0
		for b in herd:
			b.tick(dt * 0.5)
	_camera(dt)
	_mix(dt)
	hud.update(dt, s, playing)

func tick(dt: float) -> void:
	var sub := 1
	if sleeping: # Schlaf laesst die Zeit schneller laufen, in kleinen Schritten gerechnet
		sub = 16
	for i in sub:
		_body(dt)
		_leopard(dt)
		for f in fires:
			f.tick(dt)
		if not playing:
			return
		if not sleeping and i > 0:
			break
	world.advance(dt * sub, cam.position, pos)
	_move(dt)
	_act(dt)
	for b in herd:
		b.graze(dt, pos, smoothstep(1.5, 5.0, vel.length()))
	for t in things:
		if t.weg > 0 and t.art == "beeren":
			t.weg -= dt * sub
			t.node.visible = t.weg <= 0
	_story()
	_labels()

func _move(dt: float) -> void:
	var want := Vector3.ZERO
	if busy == "" and not sleeping:
		var f := Vector3(-sin(look.x), 0, -cos(look.x))
		var r := Vector3(-f.z, 0, f.x)
		want = (f * -move_in.y + r * move_in.x).limit_length(1)
	var h := world.height(pos.x, pos.z)
	var wade := smoothstep(0.0, -1.0, h)
	var weak := clampf(minf(minf(s.wasser, s.nahrung), minf(s.kraft, s.leben)) / 0.2, 0.55, 1)
	var sp := (5.4 if run_in and s.kraft > 0.06 else 2.1) * (1 - wade * 0.6) * weak
	vel = vel.lerp(want * sp, 1.0 - exp(-dt * 8.0))
	if vel.length() < 0.03:
		vel = Vector3.ZERO
	var p := world.push_out(pos + vel * dt, 0.28)
	# Tiefes Wasser, steile Waende und der Rand des Tals halten auf; an ihnen entlang gleiten
	for q: Vector3 in [p, Vector3(p.x, 0, pos.z), Vector3(pos.x, 0, p.z)]:
		var nh := world.height(q.x, q.z)
		var climb := (nh - h) / maxf(0.001, Vector2(q.x - pos.x, q.z - pos.z).length())
		if (nh > -1.05 or nh > h) and (climb < 1.0) and maxf(absf(q.x), absf(q.z)) < World.PLAY:
			pos = q
			break
	pos = world.ground(pos)
	if vel.length() > 0.2:
		yaw = lerp_angle(yaw, atan2(vel.x, vel.z), 1.0 - exp(-dt * 9.0))
	man.position = pos
	man.rotation.y = yaw
	man.speed = vel.length()
	man.gaze = _gaze()
	world.mood.run = man.speed
	man.hand_axe.visible = s.keil and busy != "reiben"
	man.tired = clampf(1.0 - minf(s.kraft, minf(s.wasser, s.nahrung)) / 0.45, 0, 1)
	man.cold = clampf(1.0 - s.waerme / 0.4, 0, 1)
	man.pose = {"trinken": "trinken", "sammeln": "sammeln", "nachlegen": "sammeln", "reiben": "reiben", "schlagen": "schlagen", "hauen": "hauen"}.get(busy, "")
	if busy == "trinken" and world.height(pos.x, pos.z) < -0.35:
		man.pose = ""
	if sleeping:
		man.pose = "liegen" if world.night > 0.1 or s.kraft < 0.5 else "sitzen"

## Was den Blick auf sich zieht: Gefahr zuerst, dann Tiere, dann Dinge in Reichweite
func _gaze() -> Vector3:
	if leo.visible and leo.position.distance_to(pos) < 32:
		return leo.position + Vector3(0, 0.6, 0)
	for p in world.breaks.pieces:
		if not p.lean.is_empty():
			return p.node.position
	var best := Vector3.INF
	var bd := 20.0
	for b in herd:
		if b.position.distance_to(pos) < bd:
			bd = b.position.distance_to(pos)
			best = b.position + Vector3(0, 0.7, 0)
	if best == Vector3.INF and vel.length() < 2.5:
		var t := _find()
		if t.has("pos"):
			best = t.pos
	return best

func _act(dt: float) -> void:
	hud.progress = -1
	if busy == "":
		return
	var old := busy_t
	busy_t += dt
	if busy == "reiben":
		if not hold:
			busy = ""
			hud.info("Halte F gedrückt, sonst erlischt das Glimmen.")
			return
		if int(old / 0.42) != int(busy_t / 0.42):
			_play("reiben", -9)
		hud.progress = busy_t / busy_len
	elif busy == "hauen":
		man.swing_u = busy_t / busy_len
		if not _blow.is_empty() and busy_t < busy_len * 0.5: # Schritt heran, damit die Hand das Ziel erreicht
			var far := Vector3(_blow.pos.x - pos.x, 0, _blow.pos.z - pos.z)
			if far.length() > 0.62:
				pos = world.ground(world.push_out(pos + far.normalized() * minf(far.length() - 0.62, dt * 1.8), 0.28))
				man.position = pos
		if old < busy_len * 0.54 and busy_t >= busy_len * 0.54:
			s.kraft = maxf(0, s.kraft - 0.003)
			if not _blow.is_empty():
				world.breaks.strike(_blow, 0.26 if s.keil else 0.15)
				match _blow.kind:
					"holz":
						_play("holz%d" % (randi() % 3), 0 if s.keil else -5, 1.0 if s.keil else 0.85)
						_play("laub", -20)
					"busch": _play("laub", -3)
					_: _play("stein", -2)
	elif busy == "schlagen":
		if int(old / 0.78) != int(busy_t / 0.78):
			_play("stein", -3)
		hud.progress = busy_t / busy_len
	if busy_t >= busy_len:
		_finish()

func _body(dt: float) -> void:
	var day := World.DAY_SECONDS
	var hard := smoothstep(2.5, 5.0, vel.length())
	var rest := 0.45 if sleeping else 1.0
	s.wasser = maxf(0, s.wasser - dt / (day * 0.80) * rest * (1 + hard * 1.2))
	s.nahrung = maxf(0, s.nahrung - dt / (day * 1.35) * rest * (1 + hard * 0.8))
	s.kraft = clampf(s.kraft + (dt / (day * 0.32) if sleeping else -dt / (day * 1.15) * (1 + hard * 5.0)), 0, 1)
	var fire := near_fire(6.0)
	var warm := 0.0
	if fire:
		warm += 2.6
	var h := world.height(pos.x, pos.z)
	if h < -0.3:
		warm -= 1.6
	warm -= world.night * (0.55 if Vector2(pos.x, pos.z).distance_to(World.KOPJE) < 7 else 1.0)
	warm += (1 - world.night) * 0.9
	s.waerme = clampf(s.waerme + warm * dt / (day * 0.30), 0, 1)
	var bad := 0
	for k: String in ["wasser", "nahrung", "waerme"]:
		if s[k] <= 0:
			bad += 1
	if bad > 0:
		s.leben -= bad * dt / 75.0
		if sleeping:
			_wake("Du fährst hoch. Der Körper gibt auf.")
	elif s.wasser > 0.3 and s.nahrung > 0.3:
		s.leben = minf(1, s.leben + dt / (170.0 if sleeping else 260.0))
	if s.leben <= 0:
		var why := "Der Leopard war schneller." if fear > 0.5 else ("Die Kälte hat dich geholt." if s.waerme <= 0 else ("Der Durst hat dich geholt." if s.wasser <= 0 else ("Der Hunger hat dich geholt." if s.nahrung <= 0 else "Die Wunden waren zu tief.")))
		_die(why)

## Der Baum gibt nach: Er faellt zur Kerbe hin, also zum Schlagenden
func _crack(_at: Vector3, _dir: Vector3) -> void:
	_play("knarren", 2)
	if not _hint.has("faellt"):
		_hint.faellt = true
		hud.say(["Es knarrt. Er fällt zur Kerbe hin. Geh zur Seite!"])

## Ein fallendes Stueck hat jemanden erwischt
func _struck(who: Node3D, dmg: float) -> void:
	if not playing:
		return
	if who is Beast:
		who.hit(dmg)
		if who == leo:
			_play("knurren", 0, 1.3)
		return
	s.leben -= dmg
	man.stagger(pos + Vector3(sin(yaw), 0, cos(yaw)))
	busy = ""
	_wake("")
	world.breaks.shake = maxf(world.breaks.shake, 1.0)
	_play("stein", 0, 0.5)
	if s.leben <= 0:
		_die("Was du gefällt hast, hat dich begraben.")
	else:
		hud.say(["Holz und Stein sind schwerer als du. Geh aus dem Weg."])

func _leopard(dt: float) -> void:
	leo_wait -= dt
	var dark := world.night > 0.55
	var d := leo.position.distance_to(pos)
	var fire := near_fire(8.5)
	match leo.mode:
		"weg":
			leo.visible = false
			fear = move_toward(fear, 0, dt * 0.3)
			if dark and leo_wait <= 0:
				for i in 12:
					var a := randf() * TAU
					var p := pos + Vector3(cos(a), 0, sin(a)) * 46
					if world.height(p.x, p.z) > 0.2 and maxf(absf(p.x), absf(p.z)) < 230:
						leo.position = world.ground(p)
						leo.mode = "lauern"
						leo.visible = true
						leo_wait = randf_range(22, 34)
						if not _hint.has("leo"):
							_hint.leo = true
							hud.say(["Zwei Lichter im Gras. Sie blinzeln nicht."])
						_play("knurren", -13)
						break
			return
		"lauern":
			fear = move_toward(fear, 0.6, dt * 0.2)
			if sleeping and not fire:
				_wake("Ein Knurren reißt dich aus dem Schlaf.")
				_play("knurren", -3)
			var ring := 17.0 if fire else 14.0
			var side := (leo.position - pos) * Vector3(1, 0, 1)
			leo.toward(pos + side.normalized().rotated(Vector3.UP, 0.35) * ring, 1.7, dt)
			if not dark:
				leo.mode = "flucht"
				leo.timer = 6
			elif fire:
				leo_wait = maxf(leo_wait, 9)
			elif leo_wait <= 0 and d < 24:
				leo.mode = "angriff"
				leo.timer = 7
				_play("knurren", 0)
				_wake("")
		"angriff":
			fear = 1
			leo.toward(pos, 7.4, dt)
			leo.timer -= dt
			if fire and d > 3:
				leo.mode = "flucht"
				leo.timer = 5
			elif d < 1.35:
				s.leben -= 0.26 if s.keil else 0.42
				busy = ""
				vel = (pos - leo.position).normalized() * 5
				man.stagger(leo.position)
				_play("knurren", 2, 1.25)
				hud.say(["Du schlägst mit dem Stein zu. Er weicht zurück." if s.keil else "Krallen. Dann ist er wieder im Dunkel."])
				leo.mode = "flucht"
				leo.timer = 6
			elif leo.timer < 0:
				leo.mode = "lauern"
				leo_wait = 12
		"tot":
			fear = move_toward(fear, 0, dt * 0.3)
			leo.timer -= dt
			if leo.timer < 0 and d > 60: # ein anderer uebernimmt das Revier
				leo.revive()
				leo.mode = "weg"
				leo_wait = 100
		"flucht":
			fear = move_toward(fear, 0.2, dt * 0.2)
			leo.toward(leo.position + (leo.position - pos) * Vector3(1, 0, 1), 8.0, dt)
			leo.timer -= dt
			if leo.timer < 0 and d > 30:
				leo.mode = "weg"
				leo_wait = randf_range(70, 100) if s.keil else randf_range(35, 55)
	leo.tick(dt)

func _story() -> void:
	_advance()
	if s.stufe == 1 and s.nahrung < 0.2 and s.beeren > 0 and not _hint.has("iss"):
		_hint.iss = true
		hud.info("C drücken, um zu essen.")
	if world.hour > 17.2 and world.hour < 18.5 and s.stufe < 5 and not _hint.has("abend"):
		_hint.abend = true
		hud.say(["Die Schatten werden lang. Du brauchst Feuer."])
	var f := near_fire(9.0)
	if f and f.fuel < 40 and not _hint.has("holz%d" % world.day):
		_hint["holz%d" % world.day] = true
		hud.say(["Das Feuer wird klein."])
	if sleeping and f and f.fuel > 0 and f.fuel < 40 and s.ast > 0:
		_wake("Kälte weckt dich. Die Glut braucht Holz.")
	if sleeping and world.hour > 6.3 and world.hour < 7.0 and s.kraft > 0.5:
		_wake("Es wird hell." if s.stufe >= 6 else "")
	if world.day > int(s.naechte) + 1 and world.hour > 6.4 and world.hour < 12:
		s.naechte = world.day - 1
		if s.stufe < 6: # auch wer ohne Feuer durchkam, hat die Nacht ueberlebt
			s.stufe = 6
			sleeping = false
			ended = true
			_show_smoke()
			hud.say(["Die erste Nacht. Du hast sie überlebt.", "Dann siehst du es. Weit im Norden, dünn und gerade: Rauch.", "Rauch, den nicht du gemacht hast.", "Ende von Kapitel 1. Du kannst weiter im Tal leben."])
		save_game()

func _labels() -> void:
	var g: String = GOALS[int(s.stufe)]
	if s.stufe == 1 and s.beeren > 0:
		g = "Iss die Beeren mit C."
	elif s.stufe == 2:
		g += "\nSteine: %d von 2" % mini(s.stein, 2)
	elif s.stufe == 3:
		g += "\nÄste: %d von 4, Trockengras: %d von 2" % [mini(s.ast, 4), mini(s.gras, 2)]
	hud.goal.text = g
	var t := _find() if busy == "" and not sleeping else {}
	var tx := ""
	if not t.is_empty():
		tx = {"wasser": "E  Trinken", "holz": "E  Holz nachlegen", "stein": "E  Stein aufheben", "ast": "E  Ast aufheben", "gras": "E  Trockengras ausreißen", "beeren": "E  Beeren pflücken"}[t.art]
	hud.prompt.text = tx
	var l := []
	if busy == "" and not sleeping:
		if s.stein >= 2 and not s.keil:
			l.append("Q  Steine aneinanderschlagen")
		if s.ast >= 4 and s.gras >= 2 and not near_fire(4.0):
			l.append("F halten  Feuer reiben")
		if s.beeren > 0 and s.nahrung < 0.85:
			l.append("C  Beeren essen (%d)" % s.beeren)
		if near_fire(6.0) and (world.night > 0.2 or s.kraft < 0.5):
			l.append("R  Schlafen")
	hud.acts.text = "\n".join(l)

func _camera(dt: float) -> void:
	var focus := pos + Vector3(0, 1.32 if man.pose == "" else 0.85, 0)
	var off := Vector3(sin(look.x) * cos(look.y), sin(look.y), cos(look.x) * cos(look.y))
	var z := zoom if playing else 5.2
	var right := Vector3(cos(look.x), 0, -sin(look.x))
	focus += right * (0.45 if playing else -1.7)
	var want := focus + off * z
	var gy := world.height(want.x, want.z) + 0.35
	want.y = maxf(want.y, maxf(gy, 0.3))
	if cam.position.distance_to(want) > 25 or cam.position == Vector3.ZERO:
		cam.position = want
	cam.position = cam.position.lerp(want, 1.0 - exp(-dt * 14.0))
	cam.position.y = maxf(cam.position.y, maxf(world.height(cam.position.x, cam.position.z) + 0.25, 0.22))
	if cam.position.distance_to(focus) > 0.3:
		cam.look_at(focus)
	var k: float = world.breaks.shake
	if k > 0.01: # Wucht spueren
		cam.rotation += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.012 * k * k
	for m in world.leaf_mats: # Laub zwischen Kamera und Mensch ausblenden
		m.set_shader_parameter("auge", cam.position)
		m.set_shader_parameter("mensch", focus if playing else cam.position)
	cam.fov = lerpf(cam.fov, 64.0 if vel.length() > 3.5 else 58.0, 1.0 - exp(-dt * 3))
