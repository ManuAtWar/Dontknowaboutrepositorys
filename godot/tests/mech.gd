extends Node
## Prüft die Kampfregeln einzeln. Aufruf: godot --headless --path godot res://tests/mech.tscn
var bad := 0
var b
func ok(n: String, v: bool) -> void:
	print("ok      " if v else "FEHLER  ", n); if not v: bad += 1
func fresh(k: String, x: float, l := 1.0):
	b.mag.pistol = 12; b.Z = []; b.acid = []; b.pend = []; b.props = []; b.stop = 0; b.slow = 0; b.cd = 0; b.rel = 0; b.swing = 0; b.over = false; b.qz = [{"t": 1e9, "k": "walk"}]
	b.spawn(k); var z = b.Z[0]; z.x = x; z.l = l; z.up = 0.0; z.hp = 1000.0; z.max = 1000.0; return z
func run(s: float) -> void: for i in int(s / 0.02): b.tick(0.02)
func _ready() -> void:
	add_child(load("res://main.tscn").instantiate()); G.new_game(2, "bau", "normal"); G.S.tut = 99; G.S.phase = "after"; G.S.outbreak = 1; G.S.day = 12; G.S.res.ammo = 200.0; G.S.guns = {"pistol": 1, "launcher": 1}; G.S.surf["fence"] = {"l": 1, "hp": 5000.0}; G.S.surf.door.hp = 500.0; G.refresh(); b = G.battle; G.start_battle({}); b.gun = "pistol"
	var z = fresh("walk", 300.0); var k: float = b.zk(z); var y: float = b.lane_y(z.l)
	b.fire(Vector2(300, y - 43 * k)); var hd: float = 1000 - z.hp; z.hp = 1000.0; b.cd = 0; b.combo = 0; b.fire(Vector2(300, y - 26 * k)); ok("Kopfschuss stärker als Körpertreffer", hd > (1000 - z.hp) * 1.6 and z.hp < 1000)
	z = fresh("walk", 300.0); z.max = 30.0; z.hp = 30.0; b.hurt(z, 14, "leg"); ok("Beine weg, Zombie kriecht", z.s.crawl and z.die < 0); b.cd = 0; var h0: float = z.hp; b.fire(b.area(z)[0]); ok("Kriecher ist treffbar", z.hp < h0)
	b.mag.pistol = 0; b.rel = 0; b.reload(); b.rel = b.relm * 0.4; b.use("pistol"); ok("Perfektes Nachladen", b.rel == 0 and b.pb.pistol and b.mag.pistol == b.mag_max("pistol"))
	b.mag.pistol = 0; b.reload(); b.rel = b.relm * 0.9; b.use("pistol"); ok("Zu früh getippt kostet Zeit", b.rel > 0 and b.rtry); b.rel = 0
	z = fresh("tank", 330.0); run(0.2); ok("Panzer holt Schwung", z.ch > 0); b.hurt(z, 5, "head"); ok("Kopfschuss stoppt ihn", z.ch == 0 and z.chd)
	z = fresh("tank", 330.0); var w0: float = G.S.surf.fence.hp; run(3.5); ok("Sonst rammt er den Zaun", w0 - G.S.surf.fence.hp > 20)
	z = fresh("run", 260.0); z.jr = true; run(2.5); ok("Renner springt über den Zaun", z.x < b.HX.fence - 20)
	z = fresh("boss", 330.0); z.rk = 0.0; run(0.4); ok("Koloss wirft", b.acid.size() == 1)
	if b.acid.size(): b.cd = 0; b.stop = 0; b.fire(b.apos(b.acid[0])); run(0.1); ok("Brocken abgeschossen", b.acid.is_empty())
	z = fresh("walk", 300.0); b.props = [{"k": "barrel", "x": 330.0, "l": 1.0, "hp": 1.0}]; b.cd = 0; b.fire(Vector2(335, b.lane_y(1.0) - 24)); run(0.3); ok("Fass explodiert und trifft", z.hp < 1000)
	z = fresh("walk", 120.0); b.axe_cd = 0; b.use("axe"); ok("Axt trifft im Nahbereich", z.hp < 1000)
	z = fresh("walk", 300.0); b.rage = 100; b.use("rage"); var a0: float = G.S.res.ammo; b.use("launcher"); b.cd = 0; b.fire(Vector2(300, y)); ok("Wut: Schüsse gratis", b.rage_t > 0 and G.S.res.ammo == a0); run(0.8); ok("Granatwerfer trifft", z.hp < 1000); run(8); ok("Wut endet", b.rage_t <= 0)
	var q = fresh("bloat", 300.0); b.spawn("walk"); z = b.Z[1]; z.x = 320.0; z.l = 1.0; z.hp = 1000.0; b.hurt(q, 5000); run(0.4); ok("Aufgeblähter platzt und trifft andere", z.hp < 1000)
	print("KAMPFREGELN: ", "alle ok" if bad == 0 else "%d FEHLER" % bad); get_tree().quit(bad)
