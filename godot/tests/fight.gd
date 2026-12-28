extends Node
## Spielt einen Kampf und macht Bilder. Aufruf: res://tests/fight.tscn -- --out=ORDNER --day=11 --mode=night|dream|early (mit --fixed-fps 60)
var a := {"out": "user://fight", "day": "11", "mode": "night"}
func _ready() -> void:
	for q in OS.get_cmdline_user_args(): var p := q.trim_prefix("--").split("="); a[p[0]] = p[1]
	DirAccess.make_dir_recursive_absolute(a.out); seed(int(a.day) + 3); add_child(load("res://main.tscn").instantiate()); G.META.mute = true; RenderingServer.render_loop_enabled = false; run() # nur Fotos rendern, braucht --fixed-fps 60
func fr(n: int) -> void: for i in n: await get_tree().process_frame
func snap(k: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a.out, k]); RenderingServer.render_loop_enabled = false; print("shot ", k)
func run() -> void:
	await fr(20); G.new_game(2, "bau", "normal"); G.ui.start_play(); G.queue = []; G.modal = null; G.S.tut = 99; var S = G.S; S.day = int(a.day)
	if a.mode == "night":
		S.phase = "after"; S.outbreak = 1; S.res.ammo = 400.0; S.res.crystal = 5.0; S.guns = {"pistol": 3, "shotgun": 3, "mg": 3, "sniper": 2, "launcher": 2}; S.stock = {"grenades": 3, "mines": 2}; S.bat = 30.0
		for k in ["fence", "wire", "turret"]: S.surf[k] = {"l": 2, "hp": 900.0} if D.SURF[k].has("hp") else {"l": 2}
		S.surf.door.hp = 900.0
	G.refresh(); G.ui.render_modal(); G.start_battle({"dream": 1} if a.mode == "dream" else {"zero": 1} if a.mode == "zero" else {"early": 8} if a.mode == "early" else {}); var b = G.battle; var n := 0
	if a.has("only"): b.groups = [{"s": 1, "q": a.only.split(",")}]; b.gi = -1; b.qz = []; b.next_group()
	if a.has("hold"): b.set_meta("hold", int(a.hold))
	var T := ["shotgun", "mg", "launcher", "sniper", "pistol"]; var f := 0; var t0 := Time.get_ticks_msec()
	while G.in_battle and f < 60 * 70:
		f += 1; await fr(1); var A: Array = b.alive().filter(func(z): return z.x < 400 and z.up <= 0); A.sort_custom(func(p, q): return p.x < q.x)
		b.firing = 0 if A.size() else -1
		if f < int(a.get("hold", "0")): b.firing = -1
		if A.size(): var z = A[0 if f % 200 < 130 else -1]; b.aim = Vector2(z.x, b.lane_y(z.l) - z.z - (9 if z.s.crawl else 43 if f % 90 < 55 else 9 if f % 90 < 70 else 26) * b.zk(z))
		if f % 240 == 0 and a.mode == "night": b.use(T[f / 240 % 5])
		if f % 300 == 150: b.swing_axe()
		if b.rage >= 100 and f > 1100: b.use("rage")
		if f in [150, 200] or f % 170 == 0 and n < 16 and f > 200: await snap("%02d" % n); n += 1
	print("FERTIG ", a.mode, " Frames ", f, " kills ", b.kills, " intr ", b.intr, " tür ", S.surf.door.hp); get_tree().quit()
