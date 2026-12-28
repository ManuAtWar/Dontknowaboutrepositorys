extends Node
## Spielt die wichtigsten Ansichten durch und speichert Bildschirmfotos (Aufruf: siehe README).
var out := "user://shots"
var n := 0
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out); add_child(load("res://main.tscn").instantiate()); G.META.mute = true; RenderingServer.render_loop_enabled = false; run() # Bild nur für Fotos rendern, braucht --fixed-fps 60
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(k: String) -> void:
	await wait(0.35); RenderingServer.render_loop_enabled = true
	for i in 5: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [out, n, k]); RenderingServer.render_loop_enabled = false; n += 1; print("shot ", k)
func press(a: String) -> void:
	await get_tree().process_frame; await get_tree().process_frame; var b = G.ui.btns.get(a)
	if not is_instance_valid(b) or not b.is_visible_in_tree(): print("FEHLT ", a); return
	tap(b.get_global_rect().get_center()); await wait(0.12)
func tap(p: Vector2, hold := 0.05) -> void:
	p = get_viewport().get_screen_transform() * p
	for d in [true, false]:
		var e := InputEventScreenTouch.new(); e.position = p; e.pressed = d; e.index = 0; Input.parse_input_event(e); await wait(hold)
func run() -> void:
	await wait(1); await snap("titel"); await press("slot:1")
	if G.ui.page == "": print("alter Spielstand"); get_tree().quit(1); return
	await snap("neu"); await press("start"); await wait(0.5); await snap("traum"); await press("opt:0"); await wait(3.6); await snap("kampf_traum")
	while G.in_battle:
		var A = G.battle.alive()
		if A.size() and G.battle.cd <= 0 and G.battle.rel <= 0: var z = A[0]; await tap(G.battle.to_field(Vector2(z.x, G.battle.lane_y(z.l) - 42 * G.battle.zk(z))), 0.03)
		else: await wait(0.05)
	await snap("aufgewacht"); await press("opt:0"); await wait(0.6); await snap("tut1"); var w = G.world
	while G.S.tut < 1:
		await tap(w.w2s(Vector2(324, 96)))
	while not G.cell(4, 2).d or G.modal != null:
		if G.modal != null: await press("opt:0")
		else: await tap(w.w2s(Vector2(324, 160)))
	await wait(0.4); await press("tab:build"); await wait(0.4); await snap("tut_bauen"); await press("room:sleep"); await wait(0.3); await snap("platz"); await tap(w.w2s(Vector2(324, 96))); await wait(0.6)
	await press("tab:map"); await wait(0.3); await press("work"); await wait(0.4); await snap("stadt"); await press("mt:shop"); await wait(0.3); await press("buy:food:10"); await wait(0.4); await press("close"); await wait(0.3); await press("skip")
	var t0 := G.clock
	while G.S.tut < 6 and G.clock - t0 < 30: await wait(0.1)
	print("tutorial fertig: ", G.S.tut, " tag ", G.S.day); await snap("fertig"); await press("opt:0"); G.S.tips = {"crew": 1, "bub": 1, "sus": 1, "dark": 1, "sick": 1, "rp": 1, "soon": 1, "quiet": 1}
	G.S.res.merge({"money": 9000.0, "mat": 900.0, "ammo": 200.0, "med": 30.0, "fuel": 50.0, "food": 90.0, "water": 90.0}, true); G.S.energy = 40.0; G.S.guns = {"pistol": 2, "shotgun": 2, "mg": 1, "sniper": 1}
	for i in 5: G.S.ppl.append(G.person({"at": 4, "x": G.cx(4), "y": G.fy(0)}))
	for x in [[3, 1, "filter"], [5, 1, "hydro"], [4, 2, "bike"], [3, 2, "shroom"], [5, 2, "lab"], [4, 3, "sleep"], [3, 3, "sleep"], [5, 3, "store"]]: var q = G.cell(x[0], x[1]); q.d = 1; q.hp = 0.0; q.f = ""; q.o = {"t": x[2], "l": 2, "hp": 100.0, "p": 1, "off": false, "b": 6.0 if D.ROOMS[x[2]].has("out") else 0.0}
	for k in ["fence", "wire", "lights", "turret"]: G.S.stock = {"grenades": 3, "mines": 2}; G.S.surf[k] = {"l": 2, "hp": 300.0} if D.SURF[k].has("hp") else {"l": 2}
	G.refresh(); G.auto_assign(); w.home_cam(); G.ui.changed(); await wait(2.5); await snap("bunker")
	for s in ["people", "more", "info", "dig", "tech", "coll", "menu"]: G.ui.open_sheet(s); await wait(0.25); await snap("m_" + s)
	for c in ["Tipps", "Waffen", "Verteidigung"]: G.ui.cat = c; G.ui.open_sheet("build"); await wait(0.25); await snap("b_" + c)
	G.ui.open_sheet("person", G.S.ppl[1].id); await snap("person"); G.ui.open_sheet("cell", G.idx(5, 1)); await snap("raum"); G.ui.close_sheet()
	G.S.day = 12; G.S.h = 21.9; await wait(0.8); await snap("nacht12"); G.queue = []; G.modal = null; G.ui.render_modal(); G.S.phase = "after"; G.S.outbreak = 1; G.S.day = 11; G.S.h = 21.0; G.refresh(); await wait(0.6); await snap("abend"); G.start_battle({}); G.S.gun = "mg"; G.battle.gun = "mg"
	for i in 5:
		for j in 26:
			var A = G.battle.alive(); G.battle.firing = 0 if A.size() else -1
			if A.size(): var z = A[0]; G.battle.aim = Vector2(z.x, G.battle.lane_y(z.l) - 40 * G.battle.zk(z))
			await wait(0.08)
		if G.in_battle: await snap("kampf%d" % i); G.battle.use(["shotgun", "gren", "sniper", "lock", "mg"][i])
	var t1 := G.clock
	while G.in_battle and G.clock - t1 < 90:
		var A = G.battle.alive(); G.battle.firing = 0 if A.size() else -1
		if A.size(): var z = A[0]; G.battle.aim = Vector2(z.x, G.battle.lane_y(z.l) - 26 * G.battle.zk(z))
		await wait(0.05)
	await wait(1.2); await snap("belohnung")
	if G.modal and G.modal.has("rew"):
		for k in D.CARDS: if G.ui.btns.has("card:" + k) and is_instance_valid(G.ui.btns["card:" + k]): await press("card:" + k); break
	await wait(0.8); await snap("morgen"); print("karten ", G.S.cards, " tag ", G.S.day); G.save(); get_tree().quit()
