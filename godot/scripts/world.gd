extends Node2D
## Haus, Himmel, Bunker. Statisches (Erde, Räume) wird nur bei Änderungen neu gezeichnet.
var zoom := 0.6; var cam := Vector2(324, 60); var target = null; var shake := 0.0; var dirty := true
var mode := {}  # {t:Raum} {sup:1} {assign:id} {bomb:1} {mark:1}
var parts := []; var pops := []; var touches := {}; var pin = null; var drag_p = null; var vel := 0.0
var post; var L_sky; var L_under; var L_dyn; var L_glow; var L_top; var last_rows := Vector2i(-9, -9); var stars := []; var drops := []; var thoughts := {}; var tht := 4.0
var view := Vector2(390, 844)
func _ready() -> void:
	G.world = self
	L_sky = Layer.new(d_sky); L_under = Layer.new(d_under); L_dyn = Layer.new(d_dyn); L_glow = Layer.new(d_glow, true); L_top = Layer.new(d_top)
	post = Post.new(); post.put("vig", 0.42); post.put("bloom", 0.5); post.put("low", Vector3(0.97, 0.98, 1.04)); post.put("high", Vector3(1.03, 1.0, 0.95))
	for l in [L_sky, L_under, L_dyn, L_glow, post, L_top]: add_child(l)
	var r := RandomNumberGenerator.new(); r.seed = 5
	for i in 70: stars.append(Vector3(r.randf_range(-80, 730), -r.randf_range(90, 560), r.randf_range(0.8, 2.2)))
	for i in 80: drops.append(Vector3(r.randf_range(-60, 710), r.randf_range(0, 460), r.randf()))
func fit() -> float: return view.x / G.WW
func w2s(p: Vector2) -> Vector2: return (p - cam) * zoom + view / 2
func s2w(p: Vector2) -> Vector2: return (p - view / 2) / zoom + cam
func focus(y) -> void: target = y; zoom = fit()
func home_cam() -> void: zoom = fit(); cam = Vector2(324, 230); target = null; mode = {}; dirty = true; touches = {}; parts = []; pops = []; thoughts = {}
func clamp_cam() -> void:
	zoom = clampf(zoom, fit(), 2.8); var hw := view.x / 2 / zoom; var hh := view.y / 2 / zoom
	cam.x = clampf(cam.x, hw, G.WW - hw) if hw * 2 < G.WW else G.WW / 2
	var top := -330.0 - 60 / zoom; cam.y = clampf(cam.y, top + hh, maxf(top + hh, G.ROWS * G.CH + 90 / zoom - hh))
func burst(x: float, y: float, n: int, c: Color, v: float) -> void:
	for i in n:
		if parts.size() > 260: return
		parts.append({"p": Vector2(x, y), "v": Vector2(randf_range(-v, v), randf_range(-v, v * 0.3)), "l": randf_range(0.3, 0.85), "c": c, "s": randf_range(1.5, 5)})
func pop(x: float, y: float, t: String, c: Color) -> void: pops.append({"p": Vector2(x, y), "t": t, "c": c, "l": 1.5})
func tick(dt: float) -> void:
	view = get_viewport_rect().size
	if G.S.is_empty() or G.in_battle: visible = false; return
	visible = true
	if G.demo: cam = Vector2(324, 150 + sin(G.clock * 0.12) * 60); zoom = fit() * 1.15
	if target != null:
		cam.y = lerpf(cam.y, target, minf(1, dt * 5))
		if absf(cam.y - target) < 2: target = null
	if touches.is_empty() and absf(vel) > 4: cam.y -= vel * dt / zoom; vel *= pow(0.02, dt)
	if not G.demo: clamp_cam()
	hold(); shake = maxf(0, shake - dt * 30)
	position = view / 2 - cam * zoom + Vector2(randf_range(-shake, shake), randf_range(-shake, shake)) * 0.6; scale = Vector2(zoom, zoom); post.cover(self, view)
	var i := parts.size() - 1
	while i >= 0:
		var f = parts[i]; f.l -= dt; f.v.y += 300 * dt; f.p += f.v * dt
		if f.l <= 0: parts.remove_at(i)
		i -= 1
	for q in pops: q.l -= dt; q.p.y -= dt * 28
	pops = pops.filter(func(q): return q.l > 0)
	think(dt)
	var y0 := s2w(Vector2.ZERO).y; var y1 := s2w(view).y; var rw := Vector2i(clampi(floori(y0 / G.CH), 0, 39), clampi(floori(y1 / G.CH), 0, 39))
	if rw != last_rows: last_rows = rw; dirty = true
	L_sky.visible = y0 < 60
	if L_sky.visible: L_sky.queue_redraw()
	if dirty: dirty = false; L_under.queue_redraw()
	L_dyn.queue_redraw(); L_glow.queue_redraw(); L_top.queue_redraw()
func think(dt: float) -> void:
	tht -= dt
	for k in thoughts.keys():
		thoughts[k].l -= dt
		if thoughts[k].l <= 0: thoughts.erase(k)
	if tht > 0 or G.demo or G.modal != null or G.S.tut < 6: return
	tht = randf_range(5, 10); var p = G.pick(G.home())
	if p == null: return
	var S = G.S; var o := []
	if p.food < 35: o = ["Ich habe Hunger.", "Gibt es noch was zu essen?"]
	elif p.water < 35: o = ["So durstig ..."]
	elif p.sick: o = ["*hust*", "Mir ist so heiß."]
	elif p.hp < 50: o = ["Das heilt schon. Oder?"]
	elif G.X.dark > 0: o = ["Wer hat das Licht ausgemacht?", "Es ist so dunkel hier."]
	elif G.X.beds < G.S.ppl.size(): o = ["Wo schlafe ich eigentlich?"]
	elif p.moral < 35: o = ["Ich will nach Hause.", "Wozu das alles?"]
	elif S.phase == "after" and S.h > 18: o = ["Hört ihr das auch?", "Tür zu? Sicher?", "Gleich kommen sie."]
	elif p.moral > 75: o = ["Eigentlich ganz gemütlich.", "Wir schaffen das.", "Heute koche ich!"]
	else: o = ["Noch ein Raum mehr wäre gut.", "Was klopft da unten?", "Ich träume von Sonne.", "Wer schnarcht hier so?", "Meine Hände sind voller Erde."]
	thoughts[p.id] = {"t": G.pick(o), "l": 3.6}

# ---------- Zeichnen ----------
func lights() -> float: var h := fmod(G.S.h, 24); return clampf((h - 5) / 2.5 if h < 12 else (20.5 - h) / 2.5, 0, 1)
static func sky_cols(h: float, after: bool, red: bool) -> Array:
	var l := clampf((h - 5) / 2.5 if h < 12 else (20.5 - h) / 2.5, 0, 1); var du := maxf(0, maxf(1 - absf(h - 19) / 2, 1 - absf(h - 6.3) / 1.6))
	var d := [Color("#5d5a4e"), Color("#b08f62")] if after else [Color("#6f9fa6"), Color("#ecd9b0")]; var n := [Color("#150f14"), Color("#54261f")] if after else [Color("#0f1a26"), Color("#33505a")]
	var a: Color = n[0].lerp(d[0], l).lerp(Color("#3a3350"), du * 0.5); var b: Color = n[1].lerp(d[1], l).lerp(Color("#e8824a"), du * 0.7)
	if red: a = a.lerp(Color("#3a0d0a"), 0.7); b = b.lerp(Color("#c0341c"), 0.75)
	return [a, b, l]
func d_sky(ci: CanvasItem) -> void:
	var S = G.S; var A: bool = S.phase == "after" or G.seq != null; var h := fmod(S.h, 24); var sc := sky_cols(h, A, G.seq != null); var l: float = sc[2]
	ci.draw_polygon(PackedVector2Array([Vector2(-200, -620), Vector2(850, -620), Vector2(850, 0), Vector2(-200, 0)]), PackedColorArray([sc[0], sc[0], sc[1], sc[1]])); ci.draw_rect(Rect2(-200, -1500, 1050, 881), sc[0])
	if l < 0.6:
		for s in stars: ci.draw_circle(Vector2(s.x, s.y), s.z * (0.7 + sin(G.clock * 2 + s.x) * 0.3), Color(1, 0.95, 0.85, (1 - l) * 0.75))
	var t := (h - 6) / 13
	if l > 0.05: var c := Vector2(-40 + t * 730, -120 - sin(clampf(t, 0, 1) * PI) * 190); ci.draw_texture_rect(D.t("glow"), Rect2(c - Vector2(110, 110), Vector2(220, 220)), false, Color(1, 0.85, 0.55, 0.45)); ci.draw_circle(c, 22, Color("#ffeebb"))
	else: ci.draw_texture_rect(D.t("glow"), Rect2(390, -390, 180, 180), false, Color(0.9, 0.85, 0.75, 0.35)); ci.draw_circle(Vector2(480, -300), 19, Color("#e58f68") if A else Color("#efe8d2"))
	for i in 5:
		var x := fposmod(G.clock * (5 + i * 2) + i * 230, 1100) - 330; ci.draw_texture_rect(D.t("s_cloud"), Rect2(x, -380 + i * 52, 260, 80), false, Color(sc[1].lightened(0.25), 0.3))
	var city: Color = Color("#22292e").lerp(Color("#7d928f"), l) if not A else Color("#1d1512").lerp(Color("#6b5644"), l)
	ci.draw_texture_rect(D.t("s_city"), Rect2(-230, -238, 1100, 240), false, city.lerp(sc[1], 0.45)); ci.draw_texture_rect(D.t("s_city"), Rect2(-420, -200, 1200, 200), false, city.lerp(sc[1], 0.15))
	if l < 0.5: ci.draw_texture_rect(D.t("s_citylit"), Rect2(-420, -200, 1200, 200), false, Color("#e06a35", 0.35) if A else Color("#f2c66d", 0.9 * (1 - l)))
	if A:
		for i in 4:
			for k in 6: ci.draw_circle(Vector2(60 + i * 170 + sin(G.clock * 0.3 + k + i) * 8 + k * 7, -150 - k * 32), 12 + k * 7, Color(0.12, 0.09, 0.08, 0.22))
	var hill: Color = Color("#141b1a").lerp(Color("#5c7550"), l) if not A else Color("#17120d").lerp(Color("#5a5038"), l)
	ci.draw_texture_rect(D.t("s_hills"), Rect2(-250, -100, 1150, 104), false, hill)
	ci.draw_polygon(PackedVector2Array([Vector2(-200, -170), Vector2(850, -170), Vector2(850, 0), Vector2(-200, 0)]), PackedColorArray([Color(sc[1], 0), Color(sc[1], 0), Color(sc[1], 0.7 if S.weather == "Nebel" else 0.35), Color(sc[1], 0.7 if S.weather == "Nebel" else 0.35)]))
	var am := Color("#52607c").lerp(Color.WHITE, l) if not A else Color("#7c5a58").lerp(Color("#fff0dc"), l); surface(ci, am, A, l)
func surface(ci: CanvasItem, am: Color, A: bool, l: float) -> void:
	var S = G.S; var a := 1 if A else 0; D.sp(ci, "neigh%d" % a, 0, 0, am); D.sp(ci, "tree%d" % a, 0, 0, am); D.sp(ci, "lamp", 572, 0, am)
	if S.surf.has("wind"):
		D.sp(ci, "mast", 142, 0, am)
		for i in 3: ci.draw_set_transform(Vector2(150, -155), G.clock * (1 + S.wind * 5) + i * TAU / 3); ci.draw_texture_rect(D.t("s_blade"), Rect2(-7, -46, 14, 48), false, am)
		ci.draw_set_transform(Vector2.ZERO)
	if S.dirt > 0: var k := minf(1.1, 0.35 + S.dirt / 16.0); D.sp(ci, "heap", 460 - 0, -48 * k, am, k)
	D.sp(ci, "house%d" % a, 0, 0, am)
	if l < 0.5 and not S.quiet:
		for x in [250, 398]: ci.draw_rect(Rect2(x - 17, -112, 34, 30), Color(1, 0.75, 0.4, 0.75 * (1 - l * 2)))
	for i in S.surf.solar.l if S.surf.has("solar") else 0: D.sp(ci, "solar", 252 + i * 27, -186, am)
	if S.surf.has("turret"): D.sp(ci, "turret", 304, -228, am); ci.draw_set_transform(Vector2(324, -214), 0, Vector2(-1 if sin(G.clock * 0.5) < 0 else 1, 1)); ci.draw_texture_rect(D.t("s_barrel"), Rect2(6, -6, 40, 14), false, am); ci.draw_set_transform(Vector2.ZERO)
	var dh: float = S.surf.door.hp / G.surf_max("door")
	if A and dh > 0: D.sp(ci, "door%d" % S.surf.door.l, 291, -66, am)
	for s in [-1, 1]:
		var at := func(d: float) -> float: return 324 + s * d
		for k in S.surf:
			var o = S.surf[k]; var okk: bool = o.get("hp", 1.0) > 0; var c: Color = am if okk else Color(am, 0.35)
			match k:
				"fence": D.sp(ci, "fence", at.call(268) - 16, -46, c)
				"wall": D.sp(ci, "wall%d" % o.l, at.call(200) - 14, -64, c)
				"wire": D.sp(ci, "wire", at.call(232) - 28, -20, c)
				"spikes": D.sp(ci, "spikes", at.call(160) - 38, -20, c)
				"efence": D.sp(ci, "efence", at.call(246) - 13, -52, c)
				"flame": D.sp(ci, "flame", at.call(112) - 17, -38, c)
				"lights": D.sp(ci, "spot", at.call(118) - 12, -40, c)
		for i in mini(6, S.bags): D.sp(ci, "bag", at.call(136) - 20 + (i % 3) * 14, -12 - int(i / 3.0) * 9, am)
	ci.draw_rect(Rect2(-100, -3, 850, 9), Color("#4c4a2c") * am if A else Color("#5f7d3c") * am)
	for i in 70: var x := i * 11.7 - 70; ci.draw_colored_polygon(PackedVector2Array([Vector2(x, -1), Vector2(x + 2 + sin(G.clock * 1.5 + i) * 1.4, -8 - (i * 7) % 5), Vector2(x + 4, -1)]), (Color("#6b6538") if A else Color("#86a64e")) * am)
	if S.weather == "Schnee" or G.season() == "Winter": ci.draw_rect(Rect2(-100, -4, 850, 6), Color("#e6ebe4") * am); ci.draw_colored_polygon(PackedVector2Array([Vector2(196, -122), Vector2(250, -200), Vector2(398, -200), Vector2(452, -122), Vector2(440, -124), Vector2(394, -190), Vector2(254, -190), Vector2(208, -124)]), Color("#e6ebe4") * am)
	if G.demo:
		for i in 6: var zs := -1 if i % 2 else 1; D.zombie(ci, ["walk", "run", "tank", "walk", "spit", "scream"][i], Transform2D(0, Vector2(-zs, 1), 0, Vector2(324 + zs * (290 - fposmod(G.clock * (7 + i) + i * 31, 150)), 0)), G.clock * 3 + i, 0, am.lightened(0.35), true, true, {"v": i, "sd": i * 0.3 - 0.8})
	if not A or dh <= 0: ci.draw_rect(Rect2(290, -3, 68, 10), Color("#1c110b"))
	if S.weather == "Regen" or S.weather == "Sturm":
		for d in drops: var y := -fposmod(d.y - G.clock * 560 * (1 + d.z * 0.3), 460); ci.draw_line(Vector2(d.x, y), Vector2(d.x - (9 if S.weather == "Sturm" else 3), y + 14), Color(0.8, 0.88, 0.9, 0.35), 1)
	if S.weather == "Schnee":
		for d in drops: ci.draw_circle(Vector2(d.x + sin(G.clock + d.y) * 9, -fposmod(d.y - G.clock * 42 * (1 + d.z), 460)), 1.5, Color("#f4f4ea"))
func soil(ci: CanvasItem, k: int, v: int, x: float, y: float, c := Color.WHITE) -> void: ci.draw_texture_rect_region(D.t("soil"), Rect2(x, y, G.CW + 0.6, G.CH + 0.6), Rect2(v * 144 + 1, k * 128 + 1, 142, 126), c)
func d_under(ci: CanvasItem) -> void:
	var S = G.S; ci.draw_rect(Rect2(-300, 0, 1250, 3100), Color("#24160e"))
	for r in range(maxi(0, last_rows.x - 1), mini(G.ROWS, last_rows.y + 2)):
		var k: int = G.layer_of(r); var y: float = r * G.CH
		for c in [-2, -1, 9, 10]: soil(ci, k, posmod(c + r * 3, 4), c * G.CW, y, Color(0.42, 0.38, 0.38))
		for c in G.COLS:
			var q = S.cells[r * G.COLS + c]; var x: float = c * G.CW
			if not q.d:
				var nd := G.near_dug(c, r); var near := nd
				if not near:
					for n in [[2, 0], [-2, 0], [0, 2], [0, -2], [1, 1], [1, -1], [-1, 1], [-1, -1]]:
						var z = G.cell(c + n[0], r + n[1])
						if z != null and z.d: near = true; break
				soil(ci, k, (c * 5 + r * 3) % 4, x, y, Color.WHITE if nd else Color(0.62, 0.58, 0.58) if near else Color(0.38, 0.35, 0.36))
				var dd: float = 1 - q.hp / D.LAYERS[k].hp
				for i in ceili(dd * 5) if dd > 0 else 0: var a := i * 2.1 + c * 1.7; ci.draw_polyline(PackedVector2Array([Vector2(x + 36, y + 32), Vector2(x + 36 + cos(a) * 14, y + 32 + sin(a) * 12), Vector2(x + 36 + cos(a + 0.3) * 30, y + 32 + sin(a + 0.3) * 26)]), Color(0.05, 0.02, 0.01, 0.8), 2.2)
				if nd: # Schattenkanten zur Höhle
					for n in G.NB:
						var z = G.cell(c + n[0], r + n[1])
						if z != null and z.d: ci.draw_rect(Rect2(x if n[0] <= 0 else x + 69, y if n[1] <= 0 else y + 61, 3 if n[0] else 72, 3 if n[1] else 64), Color(D.LAYERS[k].c[1]).lightened(0.18))
				if q.m: ci.draw_rect(Rect2(x + 5, y + 5, 62, 54), Color("#f0b95a"), false, 2.5)
				continue
			if q.o:
				var o = q.o; var Lc = G.cell(c - 1, r); var Rc = G.cell(c + 1, r); var m := (1 if Lc != null and Lc.o and Lc.o.t == o.t else 0) + (2 if Rc != null and Rc.o and Rc.o.t == o.t else 0)
				var off: bool = o.hp <= 0 or o.off or S.quiet or (D.ROOMS[o.t].get("use", 0) > 0 and not o.p); var cc := Color(0.33, 0.3, 0.36) if off else Color.WHITE; var R := Rect2(x, y, G.CW, G.CH)
				ci.draw_texture_rect_region(D.t("walls"), R, D.wall_rect(o.l, m).grow(-0.5), cc); ladders(ci, q, x, y, cc); ci.draw_texture_rect_region(D.t("rooms"), R, D.room_rect(o.t, o.l).grow(-0.5), cc)
				if o.hp <= 0: ci.draw_line(Vector2(x + 14, y + 14), Vector2(x + 54, y + 48), Color("#8a6240"), 7); ci.draw_line(Vector2(x + 56, y + 12), Vector2(x + 18, y + 50), Color("#6b4730"), 7)
				elif o.hp < 100: ci.draw_rect(Rect2(x + 14, y + 55, 44, 4), Color("#1a1210")); ci.draw_rect(Rect2(x + 14, y + 55, 44 * o.hp / 100, 4), Color("#e8a04a"))
				continue
			soil(ci, k, (c + r) % 4, x, y, Color(0.27, 0.23, 0.22)); ci.draw_rect(Rect2(x, y + 57, 72.6, 7), Color(D.LAYERS[k].c[2])); ci.draw_rect(Rect2(x, y + 57, 72.6, 1.8), Color(D.LAYERS[k].c[1]))
			match q.k:
				"metro": ci.draw_rect(Rect2(x, y + 54, 72, 2.5), Color("#a5a59a")); ci.draw_rect(Rect2(x, y + 14, 72, 3), Color("#c9b36a"))
				"sewer": ci.draw_rect(Rect2(x, y + 50, 72, 8), Color("#4f6b45")); ci.draw_rect(Rect2(x, y + 10, 72, 5), Color("#6d7a66"))
				"ww2": ci.draw_rect(Rect2(x, y, 72, 57), Color("#5b5d4c")); ci.draw_rect(Rect2(x, y + 20, 72, 2), Color("#474936"))
				"cave":
					for i in 4: ci.draw_rect(Rect2(x + 12 + i * 16, y + 50, 2, 7), Color("#d9f0e0")); ci.draw_circle(Vector2(x + 13 + i * 16, y + 49), 4, Color("#7ef0b8"))
			if q.g: ci.draw_rect(Rect2(x, y + 45, 72, 13), Color(0.29, 0.6, 0.7, 0.85)); ci.draw_rect(Rect2(x, y + 45, 72, 1.6), Color("#a6dbe6"))
			if q.s and q.k != "ww2" and not (c == 4 and r == 0): ci.draw_rect(Rect2(x + 4, y + 4, 5, 53), Color("#8a6240")); ci.draw_rect(Rect2(x + 63, y + 4, 5, 53), Color("#6d4c30")); ci.draw_rect(Rect2(x + 1, y + 2, 70, 5), Color("#9c7048"))
			ladders(ci, q, x, y, Color.WHITE)
func ladders(ci: CanvasItem, q, x: float, y: float, cc: Color) -> void:
	var u = G.cell(q.c, q.r - 1); var d = G.cell(q.c, q.r + 1); var up: bool = (u != null and u.d) or (q.r == 0 and q.c == 4); var dn: bool = d != null and d.d
	var a := y if up else y + 55; var b := y + 64 if up or dn else 0.0
	if not up and not dn: return
	if G.S.lift:
		for o in [25, 44]: ci.draw_rect(Rect2(x + o, a, 3, b - a), Color("#8d9793") * cc)
		ci.draw_rect(Rect2(x + 35, a, 1.5, b - a), Color("#3a3f3c") * cc); return
	ci.draw_rect(Rect2(x + 27, a, 2.6, b - a), Color("#a37a4e") * cc); ci.draw_rect(Rect2(x + 43, a, 2.6, b - a), Color("#8a6440") * cc); var i := a + 4
	while i < b: ci.draw_rect(Rect2(x + 27, i, 18, 2.2), Color("#b98d5d") * cc); i += 9
func vis_cells() -> Array: return G.S.cells.slice(maxi(0, last_rows.x) * 9, mini(40, last_rows.y + 1) * 9)
func d_dyn(ci: CanvasItem) -> void:
	var S = G.S; var ck: float = G.clock
	for q in vis_cells():
		var x: float = q.c * G.CW; var y: float = q.r * G.CH
		if not q.d:
			if q.f != "" and (G.near_dug(q.c, q.r) or G.has("g3") and next2(q)):
				var F = D.FINDS[q.f]; var c := Color("#c9b98f") if F.has("bad") and not G.has("g3") else Color(F.c)
				for i in 5: var a: float = i * 1.26 + q.c + q.r; var p := Vector2(x + 36 + cos(a) * 16, y + 32 + sin(a) * 12); var s := 5.5; ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-s, 0), p + Vector2(0, -s), p + Vector2(s, 0), p + Vector2(0, s)]), c.darkened(0.1 + 0.25 * sin(ck * 3 + i))); ci.draw_line(p + Vector2(-s, 0), p + Vector2(0, -s), Color(1, 1, 1, 0.5), 1.2)
			continue
		if q.o and G.on(q):
			match q.o.t:
				"air", "turbine":
					var cc := Vector2(x + (26 if q.o.t == "air" else 30), y + 39)
					for i in 5: var a := ck * 7 + i * TAU / 5; ci.draw_line(cc, cc + Vector2(cos(a), sin(a)) * 11, Color("#b8c4bd"), 3.4)
				"diesel":
					if randf() < 0.05: parts.append({"p": Vector2(x + 40, y + 12), "v": Vector2(randf_range(-5, 5), -50), "l": 0.9, "c": Color(0.3, 0.26, 0.24, 0.6), "s": 6.0})
				"work":
					if randf() < 0.06 and G.staff(q).size(): burst(x + 57, y + 47, 2, Color("#ffd27a"), 60)
				"cinema": ci.draw_rect(Rect2(x + 14, y + 12, 44, 21), Color(0.62, 0.76, 0.82, 0.25 + sin(ck * 9) * 0.1))
	for p in S.ppl:
		if p.away: continue
		var c = G.PC.get(p.id, {"walk": false, "dir": 1, "drag": false}); D.human(ci, p, Transform2D(0, Vector2(c.dir, 1), 0, Vector2(p.x, p.y)), p.ph if c.walk else ck * 2 + p.id, c.walk)
		if p.hp < 60: ci.draw_rect(Rect2(p.x - 11, p.y - 54, 22, 4), Color("#1a1210")); ci.draw_rect(Rect2(p.x - 10, p.y - 53, 20 * p.hp / 100, 2), Color("#e8492f") if p.hp < 35 else Color("#8fc26a"))
	if S.pets.has("hund"): var dx := sin(ck * 0.4) * 22; ci.draw_set_transform(Vector2(G.cx(4) + dx, G.fy(1 if S.cells[13].d else 0)), 0, Vector2(1 if cos(ck * 0.4) > 0 else -1, 1)); ci.draw_texture_rect(D.t("s_dog"), Rect2(-18, -27 - absf(sin(ck * 6)), 40, 30), false); ci.draw_set_transform(Vector2.ZERO)
	for f in parts: ci.draw_rect(Rect2(f.p - Vector2(f.s, f.s) / 2, Vector2(f.s, f.s)), Color(f.c, minf(f.c.a, f.l * 2.5)))
func next2(q) -> bool:
	for n in [[2, 0], [-2, 0], [0, 2], [0, -2], [1, 1], [1, -1], [-1, 1], [-1, -1]]:
		var z = G.cell(q.c + n[0], q.r + n[1])
		if z != null and z.d: return true
	return false
const GC := {"hydro": "#d86ad0", "reactor": "#4ac8e8", "lab": "#7ad0e8", "shroom": "#7ef0b8", "filter": "#6ac0e0", "medbay": "#d8f0e8", "bar": "#ff7a4a", "chapel": "#ffd890", "cinema": "#8ab0e0"}
func gl(ci: CanvasItem, x: float, y: float, w: float, h: float, c: Color) -> void: ci.draw_texture_rect(D.t("glow"), Rect2(x - w / 2, y - h / 2, w, h), false, c)
func d_glow(ci: CanvasItem) -> void:
	var S = G.S; var ck: float = G.clock
	for q in vis_cells():
		var x: float = q.c * G.CW + 36; var y: float = q.r * G.CH + 30
		if q.k == "cave": gl(ci, x, y + 14, 130, 90, Color(0.3, 0.9, 0.6, 0.35))
		if not q.d and q.f in ["relic", "page", "crystal", "chest"] and G.near_dug(q.c, q.r): gl(ci, x, y, 90, 80, Color(1, 0.8, 0.4, 0.35 + sin(ck * 3) * 0.12))
		if not q.o or q.o.hp <= 0: continue
		var o = q.o
		if D.ROOMS[o.t].get("use", 0) > 0 and not o.p and not o.off and not S.quiet: gl(ci, x, y - 12, 80, 70, Color(1, 0.2, 0.1, 0.3 + sin(ck * 4) * 0.25)); continue
		if o.off or S.quiet: continue
		var fl := 0.85 + 0.15 * sin(ck * 23 + x) if G.X.gen < G.X.want and S.bat < G.X.batCap * 0.15 else 1.0; var c := Color(GC.get(o.t, "#ffb866")); gl(ci, x, y - 6, 118, 104, Color(c, 0.3 * fl))
	if last_rows.x < 1 and lights() < 0.5 and not S.quiet:
		var k := 1 - lights() * 2
		for x in [250, 398]: gl(ci, x, -96, 130, 110, Color(1, 0.65, 0.3, 0.5 * k))
		if S.phase == "prep": gl(ci, 583, -70, 170, 170, Color(1, 0.8, 0.45, 0.5 * k)); gl(ci, 324, -30, 120, 110, Color(1, 0.6, 0.3, 0.4 * k))
func d_top(ci: CanvasItem) -> void:
	var S = G.S; var ck: float = G.clock; var iz := 1 / zoom
	if G.demo: return
	for q in vis_cells():
		var x: float = q.c * G.CW; var y: float = q.r * G.CH
		if q.o and q.o.get("b", 0.0) >= 1.5 and mode.is_empty() and S.tut >= 6:
			var p := Vector2(x + 36, y + 13 + sin(ck * 3 + q.c) * 2.5); var full := minf(1, q.o.b / (12 + q.o.l * 4)); var r := 12.5 + full * 4; ci.draw_circle(p, r + 2, Color("#3a2114")); ci.draw_circle(p, r, Color("#f6d596") if full < 1 else Color("#ffb347")); D.icon(ci, G.OUT_IC[D.ROOMS[q.o.t].out.keys()[0]], Rect2(p - Vector2(r, r) * 0.72, Vector2(r, r) * 1.44), Color("#3a2114"))
		if not mode.is_empty():
			var ok: bool = (mode.has("t") or mode.has("sup")) and G.can_place(q, mode) or mode.has("assign") and q.o != null or mode.has("bomb") and not q.d and G.near_dug(q.c, q.r)
			if ok: ci.draw_rect(Rect2(x + 3, y + 3, 66, 58), Color(0.6, 0.95, 0.75, 0.3 + sin(ck * 5) * 0.15)); ci.draw_rect(Rect2(x + 3, y + 3, 66, 58), Color("#e4fff0"), false, 2.5)
	if S.tut < 2 and G.modal == null:
		var y = (S.tut + 1) * 64.0; var p := sin(ck * 5) * 3; ci.draw_rect(Rect2(292 - p / 2, y + 4 - p / 2, 64 + p, 56 + p), Color("#ffd27a"), false, 3.5); ci.draw_colored_polygon(PackedVector2Array([Vector2(324, y + 44 + p), Vector2(313, y + 30 + p), Vector2(335, y + 30 + p)]), Color("#ffd27a")); ci.draw_rect(Rect2(320, y + 14 + p, 8, 18), Color("#ffd27a"))
	for id in thoughts:
		for p in S.ppl:
			if p.id == id and not p.away:
				var t = thoughts[id]; var sz := int(15 * iz); var w := D.F5.get_string_size(t.t, 0, -1, sz).x + 14 * iz; var b := Rect2(clampf(p.x - w / 2, 4, G.WW - w - 4), p.y - 58 - 24 * iz, w, 23 * iz); var al: float = minf(1, t.l * 2)
				ci.draw_style_box(bub(al), b); ci.draw_colored_polygon(PackedVector2Array([Vector2(p.x - 5, b.end.y - 1), Vector2(p.x + 5, b.end.y - 1), Vector2(p.x, b.end.y + 7)]), Color(0.96, 0.92, 0.82, al)); ci.draw_string(D.F5, b.position + Vector2(7 * iz, 17 * iz), t.t, 0, -1, sz, Color(0.17, 0.09, 0.04, al))
	for q in pops: D.txt(ci, q.t, q.p, int(17 * iz), Color(q.c, minf(1, q.l)), 1, D.F8, int(5 * iz))
	var last := -1
	for r in range(last_rows.x, last_rows.y + 1):
		var k: int = G.layer_of(r)
		if k != last and w2s(Vector2(0, r * 64)).y > 190 and w2s(Vector2(0, r * 64)).y < view.y - 90: last = k; var s := "%s, Ebene %d" % [D.LAYERS[k].n, r + 1]; ci.draw_rect(Rect2(s2w(Vector2(6, 0)).x, r * 64 + 3, (D.F7.get_string_size(s, 0, -1, 14).x + 12) * iz, 20 * iz), Color(0.08, 0.045, 0.03, 0.7)); ci.draw_string(D.F7, Vector2(s2w(Vector2(12, 0)).x, r * 64 + 3 + 15 * iz), s, 0, -1, int(14 * iz), Color("#eadfc6"))
var _bub := StyleBoxFlat.new()
func bub(al: float) -> StyleBoxFlat: _bub.bg_color = Color(0.96, 0.92, 0.82, al); _bub.set_corner_radius_all(int(7 / zoom)); return _bub

# ---------- Eingabe ----------
func cell_at(p: Vector2): var w := s2w(p); return G.cell(floori(w.x / G.CW), floori(w.y / G.CH))
func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouseButton): return
	if G.demo or G.modal != null or G.seq != null or G.over or G.S.is_empty(): touches = {}; return
	if G.in_battle:
		if e is InputEventScreenTouch or e is InputEventScreenDrag: G.battle.touch(e)
		return
	if e is InputEventMouseButton:
		if e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: cam.y += 60 / zoom
		if e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: cam.y -= 60 / zoom
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			target = null; vel = 0; touches[e.index] = {"p": e.position, "o": e.position, "t": Time.get_ticks_msec(), "mv": 0.0, "dug": false, "pin": false}
			if touches.size() == 2:
				var T := touches.values(); pin = {"d": T[0].p.distance_to(T[1].p), "z": zoom}
				for t in T: t.pin = true
				if drag_p: end_drag(null)
			elif mode.is_empty() and not G.ui.sheet:
				for p in G.S.ppl:
					if not p.away and not p.jail and w2s(Vector2(p.x, p.y - 22)).distance_to(e.position) < 24: touches[e.index]["who"] = p
		elif touches.has(e.index):
			var t = touches[e.index]; touches.erase(e.index)
			if drag_p: end_drag(cell_at(e.position)); return
			if not t.pin and t.mv < 10 and not t.dug: tap(e.position, t.get("who"))
		return
	if not touches.has(e.index): return
	var t = touches[e.index]; var d: Vector2 = e.position - t.p; t.p = e.position; t.mv = maxf(t.mv, e.position.distance_to(t.o))
	if touches.size() == 2 and pin:
		var T := touches.values(); var mid: Vector2 = (T[0].p + T[1].p) / 2; var w := s2w(mid); zoom = clampf(pin.z * T[0].p.distance_to(T[1].p) / maxf(20, pin.d), fit(), 2.8); cam += w - s2w(mid) - d / 2 / zoom; clamp_cam(); return
	if t.dug or t.mv < 10: return
	if t.get("who") and not drag_p: drag_p = t.who; G.PC[drag_p.id].drag = true
	if drag_p: var w := s2w(e.position); drag_p.x = w.x; drag_p.y = w.y + 16; return
	cam -= d / zoom; vel = lerpf(vel, d.y * 60, 0.4); clamp_cam()
func end_drag(q) -> void:
	var p = drag_p; drag_p = null; var c = G.PC[p.id]; c.drag = false; c.nx = -1; c.tt = 0.0
	if q != null and q.d:
		p.at = G.idx(q.c, q.r); p.y = G.fy(q.r); p.x = clampf(p.x, q.c * G.CW + 10, q.c * G.CW + 62)
		if q.o: p.room = p.at; p.job = ""; p.man = 1; G.toast("%s: %s" % [p.n, D.ROOMS[q.o.t].n]); Snd.play("ui"); G.refresh()
	else: p.x = G.cx(S_at(p).c); p.y = G.fy(S_at(p).r)
func S_at(p): return G.S.cells[p.at]
func set_mode(m: Dictionary) -> void: mode = m; G.ui.changed()
func tap(pos: Vector2, who = null) -> void:
	var q = cell_at(pos)
	if G.ui.sheet: G.ui.close_sheet(); return
	if mode.has("t") or mode.has("sup"):
		if q == null or not G.can_place(q, mode): G.toast("Hier geht es nicht. Freie Felder leuchten."); return
		if mode.has("sup"):
			if G.pay({"mat": 4}): q.s = 1; Snd.play("build"); burst(G.cx(q.c), q.r * 64 + 20, 8, Color("#b98d5d"), 60); dirty = true
			if G.S.res.mat < 4: set_mode({})
		else: G.build_room(q, mode.t); set_mode({})
		return
	if mode.has("assign"):
		if q != null and q.o:
			for p in G.S.ppl:
				if p.id == mode.assign: p.room = G.idx(q.c, q.r); p.job = ""; p.man = 1; G.toast("%s: %s" % [p.n, D.ROOMS[q.o.t].n])
			G.refresh(); set_mode({})
		return
	if mode.has("bomb"):
		if q != null and not q.d and G.near_dug(q.c, q.r): G.blast(q); set_mode({})
		return
	if mode.has("mark"):
		if q != null and not q.d: q.m = 0 if q.m else 1; dirty = true; Snd.play("ui")
		return
	if q != null and q.d and G.S.tut >= 6 and G.collect(q): G.ui.changed(); return
	if who and q != null and q.d and G.S.tut >= 2: G.ui.open_sheet("person", who.id); return
	if q == null:
		if s2w(pos).y < 0 and s2w(pos).y > -240: G.ui.cat = "Verteidigung"; G.ui.open_sheet("build")
		return
	if q.d:
		if not (q.c == 4 and q.r == 0) and G.S.tut >= 2: G.ui.open_sheet("cell", G.idx(q.c, q.r))
		return
	if not G.near_dug(q.c, q.r): G.toast("Da kommst du noch nicht hin.")
	else: G.hit(q, G.dig_power(q.r))
	G.ui.changed()
func hold() -> void:
	if touches.size() != 1 or not mode.is_empty() or G.ui.sheet or G.modal != null or G.paused or drag_p: return
	var t = touches.values()[0]
	if t.pin or t.mv > 10 or t.get("who") and not t.dug: return
	var n := Time.get_ticks_msec()
	if n - t.t > (130 if t.dug else 260):
		var q = cell_at(t.p)
		if q != null and not q.d and G.near_dug(q.c, q.r):
			t.t = n; t.dug = true
			if not G.hit(q, G.dig_power(q.r)): touches = {}
			G.ui.changed()
