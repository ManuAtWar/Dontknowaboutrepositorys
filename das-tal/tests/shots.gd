extends Node
## Bilder aus dem Spiel: godot res://tests/shots.tscn -- <Zielordner> [Nummern]
var g: Node
var out := ""
func snap(n: String, frames := 6) -> void:
	for i in frames: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/s_%s.png" % [out, n])
func settle(sec := 1.5) -> void:
	for i in int(sec / 0.05):
		g.tick(0.05); g.man.animate(0.05); g._camera(0.05); g.hud.update(0.05, g.s, true)
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	var want := a[1] if a.size() > 1 else "abcdefgh"
	g = load("res://scenes/main.tscn").instantiate()
	g.bot = true
	g.quality = 2
	add_child(g)
	g.world.set_quality(2)
	if "a" in want:
		g._menu_t = 1; g._process(0.05); g.hud.black.color.a = 0; g._process(0.05); await snap("a")
	g.new_game(); g.hud.black.color.a = 0; g.set_process(false); g.hud.black.visible = false
	if "b" in want:
		settle(3); g.look = Vector2(2.6, 0.12); settle(1); await snap("b")
	if "c" in want: # Gesicht
		g.look = Vector2(g.yaw + 0.5, 0.05); g.zoom = 1.9; settle(1); g.cam.position = g.pos + Vector3(sin(g.yaw + .45), 0, cos(g.yaw + .45)) * 1.25 + Vector3(0, 1.45, 0); g.cam.look_at(g.pos + Vector3(0, 1.25, 0)); await snap("c")
		g.zoom = 4.3
	if "d" in want: # Lauf am Fluss
		g.pos = g.world.ground(Vector3(World.river_x(10) - 13, 0, 10)); g.world.hour = 9; g.look = Vector2(3.6, .12); g.run_in = true; g.move_in = Vector2(0, -1); settle(1.1); g.move_in = Vector2.ZERO; await snap("d")
	if "e" in want: # Trinken
		g.pos = g.world.ground(Vector3(World.river_x(4) - World.river_w(4) + 1.3, 0, 4)); g.vel = Vector3.ZERO; g.yaw = PI / 2; g.look = Vector2(0.4, .2); g.world.hour = 16.8; settle(.1); g.do("nehmen"); settle(1.2); await snap("e"); settle(2)
	if "f" in want: # Feuer in der Nacht mit Leopard
		g.pos = g.world.ground(Vector3(-30, 0, 30)); g.world.hour = 21.5; g.s.stufe = 5; g.s.keil = true; g.s.ast = 5; g._add_fire(g.pos + Vector3(1.2, 0, 0.3), 250); g.yaw = 1.3; g.look = Vector2(-0.9, .14); g.leo.position = g.world.ground(g.pos + Vector3(9, 0, -9.5)); g.leo.visible = true; g.leo.mode = "lauern"; settle(.3); g.s.kraft = .3; g.sleeping = true
		g.man.pose = "sitzen"
		for i in 60: g.man.pose = "sitzen"; g.man.animate(.05); g._camera(.05); g.hud.update(.05, g.s, true)
		g.man.set_process(false); await snap("f", 40); g.man.set_process(true); g.sleeping = false; g.leo.visible = false
	if "g" in want: # Gazellen, Morgen, Kopje
		g.pos = g.world.ground(Vector3(40, 0, -40)); g.world.hour = 17.7; g.leo.mode = "weg"; g.leo.visible = false; g.vel = Vector3.ZERO; g.look = Vector2(.35, .1)
		for i in 5: g.herd[i].position = g.world.ground(Vector3(43 + i * 2.2, 0, -46 - (i * 7 % 5)))
		settle(.1); await snap("g")
	if "h" in want: # Tiere nah
		g.world.hour = 10; g.world.advance(0, g.pos, g.pos); g.herd[0].position = g.world.ground(Vector3(40, 0, -30)); g.leo.position = g.world.ground(Vector3(42.5, 0, -30)); g.leo.visible = true; g.herd[0]._yaw = 1.2; g.leo._yaw = -1.0; g.leo.vel = 1.0
		for i in 9: g.leo.tick(.05); g.herd[0].tick(.05)
		g.cam.position = g.world.ground(Vector3(41, 0, -26.6)) + Vector3(0, 1.3, 0); g.cam.look_at(g.world.ground(Vector3(41.2, 0, -30)) + Vector3(0, .6, 0)); await snap("h")
	get_tree().quit()
