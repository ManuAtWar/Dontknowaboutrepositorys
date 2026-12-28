extends Node
## Spielt ganze Durchläufe ohne Bild und meldet Abstürze und Spielbalance. --skill=0..1 --runs=n --diff=normal
var skill := 0.6; var runs := 3; var diff := "normal"; var main; var bt := 0.0; var res := []; var hour := -1; var stats := []; var seen := {}; var st0 := 0
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--skill="): skill = float(a.substr(8))
		if a.begins_with("--runs="): runs = int(a.substr(7))
		if a.begins_with("--diff="): diff = a.substr(7)
	main = load("res://main.tscn").instantiate(); add_child(main); main.set_process(false); go()
func go() -> void:
	for r in runs:
		G.new_game(3, D.CHARS.keys().pick_random(), diff); G.ui.start_play(); G.modal = null; G.queue = []; G.S.tut = 99; stats = []; st0 = 0; hour = -1; var ot := 0; var steps := 0
		while not G.over and G.S.day < 75 and steps < 3000000:
			steps += 1
			if steps % 500 == 0: await get_tree().process_frame
			if G.modal != null: pick_modal(); continue
			if G.in_battle: fight(); G.battle.tick(0.05); G.clock += 0.05; continue
			if G.seq == null and floori(G.S.h) != hour: hour = floori(G.S.h); think()
			if G.modal != null: continue
			G.ui.sheet = null; G.clock += 0.1; G.sim(0.1)
			if G.S.phase == "after": ot = 1
		var S = G.S; print("LAUF %d: %s Tag %d Phase %s Nacht %d Kills %d Leute %d Raeume %d Sterne %d won %d Relikte %d | %s" % [r, S.ch, S.day, S.phase, G.night(), S.stats.kills, S.ppl.size(), G.X.rooms.size(), S.stars, S.won, G.META.relics.size(), " ".join(stats)])
		G.over = false
	print("Dialoge gesehen: ", seen.keys().size()); G.drop_slot(3); get_tree().quit()
func pick_modal() -> void:
	var m = G.modal
	if m.has("rew"): stats.append("%d:%d/%d%%" % [G.S.day, G.S.stars - st0, int(100 * G.S.surf.door.hp / G.surf_max("door"))]); st0 = G.S.stars; G.take_card(D.CARDS.keys().pick_random()); return
	seen[m.t] = 1
	if m.has("bomb"): G.bomb_done(m.bomb, randf() < skill); return
	var L = range(m.o.size()).filter(func(i): return G.can(m.o[i].get("c"))); G.modal_pick(L.pick_random() if L.size() else 0)
func fight() -> void:
	var b = G.battle; bt -= 0.05; b.firing = -1
	if bt > 0: return
	var A = b.alive().filter(func(z): return z.x < 400 and z.up <= 0)
	if A.is_empty(): return
	A.sort_custom(func(p, q): return p.x < q.x); var z = A[0]
	if b.mag[b.gun] <= 0 or b.rel > 0: b.reload(); return
	var want := "mg" if G.S.guns.has("mg") else "shotgun" if G.S.guns.has("shotgun") else "pistol"
	if D.WEAPONS[want].ammo > 0 and G.S.res.ammo < 4: want = "pistol"
	if b.gun != want: b.use(want)
	if G.S.stock.grenades > 0 and A.size() > 5 and randf() < 0.1: b.gren_mode = true; b.use("gren"); G.S.stock.grenades -= 1; b.boom(Vector2(z.x, b.lane_y(z.l)), 88, 75); return
	if b.rage >= 100: b.use("rage")
	if z.x < 165 and b.axe_cd <= 0 and randf() < skill: b.use("axe")
	if G.S.surf.door.hp < 300 and b.lock_cd <= 0 and G.S.bat >= 10: b.use("lock")
	var k: float = b.zk(z); var e := (1 - skill) * 45; b.fire(Vector2(z.x + randfn(0, e), b.lane_y(z.l) - (40 if randf() < skill * 0.7 else 24) * k * (0.35 if z.s.crawl else 1.0) + randfn(0, e))); bt = D.WEAPONS[b.gun].rate + (1 - skill) * 0.3
func act(a: String, sh := "", ar = null) -> void:
	if sh != "": G.ui.sheet = sh; G.ui.sarg = ar
	G.ui.act(a)
func think() -> void:
	var S = G.S; var P: bool = S.phase == "prep"; var n: int = S.ppl.size(); G.ui.sheet = null
	for q in G.X.rooms: G.collect(q)
	for k in ["build", "people", "map", "tech", "more", "info", "dig", "coll", "menu"]: if randf() < 0.01: G.ui.open_sheet(k); G.ui.render_sheet(); G.ui.close_sheet(); G.ui.render_sheet()
	if hour == 7 or hour == 12:
		if P:
			while S.energy >= 12 and S.res.money < 400: act("work", "map")
			for k in ["food", "water"]:
				while S.res[k] < minf(n * 9 + 12 + S.day * 2, G.X.cap - 10) and S.res.money > G.price(k) * 10 + 5: act("buy:%s:10" % k, "map")
			while S.res.mat < 60 and S.res.money > 300: act("buy:mat:15", "map")
			if n < 4 + S.day / 5 and S.energy >= 8: G.ui.mtab = "folk"; G.ui.sheet = "map"; G.ui.render_sheet(); if S.cands.size(): act("rec:0", "map")
			if S.day > 6 and not S.guns.has("shotgun"): if G.can(G.gun_cost("shotgun")): act("gun:shotgun", "build")
			if S.day > 18 and not S.guns.has("mg"): if G.can(G.gun_cost("mg")): act("gun:mg", "build")
			if S.day > 20 and S.res.ammo < 70 and S.res.money > 90: act("bm:ammo", "map")
			if S.tool < 1 and G.can(G.late(D.TOOLS[1].cost)): act("tool", "dig")
		var bl = G.S.cells.filter(func(q): return G.can_place(q, {"t": "sleep"}))
		for a in Guide.advice():
			if bl.is_empty() or G.X.rooms.size() >= 28: break
			if G.can(G.room_cost(a[0], 0)): act("room:" + a[0], "build"); if G.world.mode.has("t"): G.build_room(bl.pop_front(), a[0]); G.world.mode = {}
		for k in ["door", "fence", "wall", "wire", "spikes", "turret", "lights"]:
			if D.SURF[k].has("need") and not G.has(D.SURF[k].need): continue
			if (S.day > 10 or k == "door") and G.can(G.surf_cost(k)) and (not S.surf.has(k) or S.surf[k].l < 5) and randf() < 0.4: act("surf:" + k, "build")
		for k in S.surf: if S.surf[k].has("hp") and S.surf[k].hp < G.surf_max(k) * 0.9 and S.res.mat > 5: act("rep:" + k, "build")
		for k in S.guns.keys(): if S.guns[k] < 5 and G.can(G.gun_cost(k)) and S.res.mat > 80: act("gun:" + k, "build")
		for q in G.X.rooms: if q.o.l < 5 and S.res.mat > 90 and G.can(G.room_cost(q.o.t, q.o.l)): act("uproom", "cell", G.idx(q.c, q.r)); break
		for t in D.TECH: if not G.has(t) and (t[1] == "1" or G.has(t[0] + str(int(t[1]) - 1))) and S.rp >= G.C.researchCost[int(t[1]) - 1]: act("tech:" + t, "tech")
		for p in S.ppl: if (p.sick or p.hp < 45) and S.res.med >= 2: act("heal", "person", p.id)
		if not P and S.exps.size() < 1 and n > 2 and hour == 7:
			var ok = S.ppl.filter(func(p): return p.hp > 70 and not p.me); var need := "market" if S.res.food < 40 or S.res.water < 40 else "police" if S.res.ammo < 50 else "hard"
			if ok.size(): G.ui.exp_sel = {"loc": need, "ids": ok.slice(0, 2).map(func(p): return p.id)}; act("go", "map")
		var g = 0
		while S.energy > 1.5 and g < 200 and G.modal == null:
			g += 1; var L = G.S.cells.filter(func(q): return not q.d and G.near_dug(q.c, q.r) and (q.c == 4 or q.r % 2 == 1)); L.sort_custom(func(a, b): return a.r * 10 + absi(a.c - 4) < b.r * 10 + absi(b.c - 4))
			if L.is_empty() or not G.hit(L[0], G.dig_power(L[0].r)): break
	G.ui.sheet = null; G.ui.exp_sel = null
