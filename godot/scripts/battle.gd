extends Node2D
## Nahkampf vor dem Haus: vier Bahnen, vier Waffen, Kopfschüsse, Combos, Angriffe von links und rechts.
var o := {}; var Z := []; var groups := []; var gi := -1; var side := 1; var swing := 0.0; var t := 0.0; var qz := []; var over := false; var end_t := 0.0
var gun := "pistol"; var mag := {}; var cd := 0.0; var rel := 0.0; var aim := Vector2(300, 500); var recoil := 0.0; var firing := -1; var gren_mode := false
var combo := 0; var combo_t := 0.0; var best_combo := 0; var kills := 0; var boss := false; var dead := []; var lock := 0.0; var lock_cd := 0.0; var door0 := 1.0; var intr := 0; var free := 0
var fx := []; var nums := []; var gibs := []; var blood := []; var shots := []; var shells := []; var acid := []; var booms := []; var thrown := []; var shake := 0.0; var slow := 0.0; var flash := 0.0; var banner := ""; var ban_t := 0.0; var hurt_t := 0.0
var gT := 0.0; var tT := 0.0; var wall_hit := 0.0; var btn := {}; var V := Vector2(390, 844); var L_main; var L_glow; var L_hud; var total := 0; var tuned := false
const HX := {"fence": 186.0, "efence": 164.0, "wall": 138.0, "door": 66.0}
func _ready() -> void:
	G.battle = self; L_main = Layer.new(d_main); L_glow = Layer.new(d_glow, true); L_hud = Layer.new(d_hud)
	for l in [L_main, L_glow, L_hud]: add_child(l)
	visible = false
func lane_y(l: float) -> float: return V.y * (0.5 + l * 0.075)
func lane_k(l: float) -> float: return 1.55 + l * 0.24
func begin(opt: Dictionary) -> void:
	o = opt; V = get_viewport_rect().size; Z = []; groups = []; gi = -1; t = 0; qz = []; over = false; end_t = 0; combo = 0; best_combo = 0; kills = 0; boss = false; dead = []; lock = 0; lock_cd = 0; intr = 0; fx = []; nums = []; gibs = []; blood = []; shots = []; shells = []; acid = []; booms = []; thrown = []; firing = -1; gren_mode = false; rel = 0; cd = 0; slow = 0; flash = 0; hurt_t = 0; free = 0
	var S = G.S; gun = "shotgun" if o.has("dream") else S.gun if S.guns.has(S.gun) else "pistol"; mag = {}
	for k in D.WEAPONS: mag[k] = mag_max(k)
	door0 = barr(); var n := maxi(0, G.night()); var c := 0; var T := ["walk", "walk", "walk"]
	if o.has("dream"): c = 9; T.append("run")
	elif o.has("early"):
		c = roundi(o.early * G.C.diff[S.diff].wave)
		if S.day >= 12: T.append_array(["run"])
		if S.day >= 19: T.append_array(["run", "run"])
		if S.day >= 25: T.append_array(["spit"])
	elif o.has("zero"): c = 6; T = ["dig", "walk"]
	else:
		c = roundi(8 * G.C.diff[S.diff].wave) if o.has("first") else G.wave_info()
		if n >= 1: T.append("run")
		if n >= 3: T.append_array(["run", "spit"])
		if n >= 4: T.append("dig")
		if n >= 6: T.append_array(["tank", "scream"])
		if n >= 10: T.append_array(["dig", "spit", "tank"])
	c = maxi(2, c); total = c; var gn := 1 if c < 5 else clampi(ceili(c / 9.0), 2, 6); var s := 1 if randf() < 0.5 else -1
	for i in gn:
		var g := {"s": s, "q": []}; s = -s
		for k in ceili(c / float(gn)) if i < gn - 1 else c - ceili(c / float(gn)) * (gn - 1): g.q.append(T.pick_random())
		groups.append(g)
	groups = groups.filter(func(g): return g.q.size())
	if n > 0 and n % 10 == 0 and not o.has("early") and not o.has("zero"): groups[-1].q.append("boss"); total += 1
	if o.has("zero"): groups[-1].q.append("zero"); total += 1
	visible = true; next_group()
func mag_max(k: String) -> int: return roundi(D.WEAPONS[k].mag * (1 + (gl(k) - 1) * 0.12) * (1 + G.card("mag") * 0.3))
func gl(k: String) -> int: return maxi(1, G.S.guns.get(k, 0))
func dmg_mul() -> float: return (1 + minf(10, G.on_lvl("armory")) * 0.08) * (1 + (G.sf("lights") * 0.1 if G.X.pdef else 0.0)) * (1.3 if G.has("v1") else 1.0) * (1.3 if G.S.ch == "soldat" else 0.9 if G.S.ch == "elektro" else 1.0) * (1 + G.card("dmg") * 0.15) * G.relic_mul()
func next_group() -> void:
	gi += 1; var g = groups[gi]; side = g.s; swing = 1.0; blood = []; acid = []; aim = Vector2(290, lane_y(1.5) - 50); var x := 1.3
	for k in g.q: qz.append({"t": t + x, "k": k}); x += (0.12 if randf() < 0.35 else randf_range(0.3, 1.0)) * maxf(0.35, 1 - maxi(0, G.night()) * 0.02)
	banner = ("Sie kommen von rechts!" if side > 0 else "Sie kommen von links!") if groups.size() > 1 else "Sie kommen!"
	if gi == groups.size() - 1 and groups.size() > 1: banner = "Letzte Gruppe!"
	if g.q.has("boss"): banner = "KOLOSS!"
	if g.q.has("zero"): banner = "PATIENT NULL"
	ban_t = 1.8; Snd.play("siren" if gi == 0 and not o.has("dream") else "groan%d" % randi_range(0, 2))
func spawn(k: String) -> void:
	var T = D.ZT[k]; var nn := maxi(0, G.night()); var hp: float = T.hp * (1 + nn * 0.24) * (1 + nn * nn * 0.0009) * G.C.diff[G.S.diff].get("zhp", 1.0) * (0.75 if o.has("dream") or o.has("early") else 1.0); var l := randi_range(0, 3)
	var z := {"k": k, "T": T, "hp": hp, "max": hp, "x": 430.0 + randf() * 40, "l": float(l), "ph": randf() * 9, "v": T.v * randf_range(0.9, 1.3) * 2.2 * (1 + minf(40, nn) * 0.009), "atk": 0.0, "fl": 0.0, "kb": 0.0, "helm": 3 if k == "tank" else 0, "head": true, "die": -1.0, "up": 0.0, "j": randf_range(-6, 6), "sp": randf_range(1, 2)}
	if k == "dig": z.x = randf_range(92, 116) if G.sf("wall") or G.sf("fence") else 150.0; z.up = 1.0; Snd.play("break")
	if k == "boss" or k == "zero": Snd.play("roar"); shake = 14
	if k == "scream": Snd.play("scream")
	elif randf() < 0.35: Snd.play("groan%d" % randi_range(0, 2), -4)
	Z.append(z)
func alive() -> Array: return Z.filter(func(z): return z.die < 0)
func zk(z) -> float: return lane_k(z.l) * z.T.s * (1.12 if z.k != "boss" else 0.98)
## Treffer: head = Kopfschuss
func hurt(z, d: float, head := false, kb := 0.0, src := true) -> void:
	if z.die >= 0: return
	var y := lane_y(z.l); var k := zk(z)
	if z.helm > 0 and src:
		if head: z.helm -= 1; d *= 0.5; Snd.play("clang", -14, 2); sparks(z.x, y - 40 * k, Color("#cfe4ee"), 6); if z.helm == 0: nums.append({"p": Vector2(z.x, y - 58 * k), "t": "Helm ab!", "c": Color("#cfe4ee"), "l": 0.9, "s": 20}); gib(z, 0, 2)
		else: d *= 0.55
	elif head: d *= 2.2 * (1 + G.card("head") * 0.35)
	if z.k == "boss" and head: d *= 0.7
	z.hp -= d; z.fl = 0.09; z.kb = maxf(z.kb, kb / z.T.s / (2.5 if z.k in ["tank", "boss", "zero"] else 1.0))
	if src:
		nums.append({"p": Vector2(z.x + randf_range(-9, 9), y - (54 if head else 34) * k), "t": str(roundi(d)), "c": Color("#ffd23f") if head else Color("#fff4e0"), "l": 0.7, "s": 25 if head else 18}); splat(z.x, y - (40 if head else 26) * k, 9 if head else 5, 190); Snd.play("head" if head else "hit", -3)
	if z.hp <= 0: kill(z, head and src)
func kill(z, head: bool) -> void:
	z.die = 0.0; kills += 1; var S = G.S; S.stats.kills += 0 if o.has("dream") else 1; combo += 1; combo_t = 2.6; best_combo = maxi(best_combo, combo); S.stats.combo = maxi(S.stats.combo, combo); var k := zk(z); splat(z.x, lane_y(z.l) - 28 * k, 16, 260); blood.append({"p": Vector2(z.x + 14, lane_y(z.l) + 2), "r": randf_range(13, 24) * z.T.s})
	if blood.size() > 40: blood.pop_front()
	if head: z.head = false; gib(z, 0, D.ZROW[z.k] if z.helm > 0 or z.k != "tank" else 0); S.stats.heads += 1; nums.append({"p": Vector2(z.x, lane_y(z.l) - 66 * k), "t": "KOPFSCHUSS", "c": Color("#ff8a3a"), "l": 0.9, "s": 19})
	elif randf() < 0.45: gib(z, 2, D.ZROW[z.k])
	if combo >= 5 and combo % 5 == 0: banner = "%d in Folge!" % combo; ban_t = 1.1; Snd.play("crit", -2, 1 + combo * 0.02)
	if z.k == "boss" or z.k == "zero":
		boss = boss or z.k == "boss"; slow = 1.1; shake = 20; Snd.play("boom"); flash = 0.5; Snd.buzz(150)
		if z.k == "boss": S.stats.boss += 1; G.ach("boss")
	elif randf() < 0.3: Snd.play("groan%d" % randi_range(0, 2), -6, 1.2)
	if alive().is_empty() and qz.is_empty(): slow = maxf(slow, 0.7)
func gib(z, col: int, row: int) -> void: gibs.append({"p": Vector2(z.x, lane_y(z.l) - 40 * zk(z)), "v": Vector2(randf_range(40, 170), randf_range(-330, -180)), "r": 0.0, "w": randf_range(-9, 14), "c": col, "row": row, "k": zk(z), "g": lane_y(z.l), "l": 2.6})
func splat(x: float, y: float, n: int, v: float) -> void:
	for i in n:
		if fx.size() < 300: fx.append({"p": Vector2(x, y), "v": Vector2(randf_range(-v * 0.3, v), randf_range(-v, v * 0.4)), "l": randf_range(0.25, 0.7), "c": Color("#8a2016").darkened(randf() * 0.35), "s": randf_range(2, 5.5)})
func sparks(x: float, y: float, c: Color, n: int) -> void:
	for i in n: fx.append({"p": Vector2(x, y), "v": Vector2(randf_range(-160, 160), randf_range(-200, 60)), "l": randf_range(0.15, 0.4), "c": c, "s": randf_range(1.5, 3.5)})
func me_pos() -> Vector2: return Vector2(34, lane_y(1.35))
func muzzle() -> Vector2: var p := me_pos() + Vector2(6, -45); return p + (aim - p).normalized() * 42
## Feuern auf Punkt (Kampf-Koordinaten, Zombies kommen immer von rechts)
func fire(p: Vector2) -> void:
	aim = Vector2(maxf(80, p.x), p.y)
	if cd > 0 or rel > 0 or swing > 0.35 or over: return
	var w = D.WEAPONS[gun]; var S = G.S
	if mag[gun] <= 0: reload(); return
	if w.ammo > 0 and not o.has("dream"):
		if S.res.ammo < w.ammo: gun = "pistol"; banner = "Keine Munition! Pistole."; ban_t = 1.2; Snd.play("no"); return
		if not (G.card("save") and randf() < 0.25 * G.card("save")): S.res.ammo -= w.ammo
	mag[gun] -= 1; cd = w.rate; recoil = 1.0; flash = maxf(flash, 0.12); Snd.play(gun, 0 if gun != "mg" else -4); Snd.buzz(12 if gun != "mg" else 5); shake = maxf(shake, {"pistol": 2.0, "shotgun": 7.0, "mg": 1.6, "sniper": 8.0}[gun]); var m := muzzle()
	shells.append({"p": m - Vector2(26, 2), "v": Vector2(randf_range(-90, -30), randf_range(-190, -120)), "l": 0.8, "r": randf() * 6}); var d: float = w.d * (1 + (gl(gun) - 1) * 0.25) * dmg_mul() * randf_range(0.9, 1.1) * (1 + minf(0.5, combo * 0.02))
	var A := alive().filter(func(z): return z.up < 0.6); var b = null; var bd := 1e9
	for z in A:
		var k := zk(z); var c := Vector2(z.x, lane_y(z.l) - 27 * k); var q = Vector2(maxf(0, absf(p.x - c.x) - 11 * k), maxf(0, absf(p.y - c.y) - 25 * k)).length() - z.l * 0.5
		if q < bd: bd = q; b = z
	if gun == "shotgun":
		for i in 6: shots.append({"a": m, "b": p + Vector2(randf_range(-34, 34), randf_range(-30, 30)), "l": 0.07})
		for z in A:
			var c := Vector2(z.x, lane_y(z.l) - 27 * zk(z)); var q := Vector2((c.x - p.x) * 0.9, c.y - p.y).length()
			if q < 82: hurt(z, d * (1.15 - q / 110), p.y < lane_y(z.l) - 34 * zk(z) and z == b, 150)
		return
	if gun == "sniper":
		shots.append({"a": m, "b": m + (p - m).normalized() * 500, "l": 0.22, "w": 4.0}); var dir := (p - m).normalized()
		for z in A:
			var k := zk(z); var yy = m.y + dir.y / maxf(0.05, dir.x) * (z.x - m.x); var top := lane_y(z.l) - 52 * k
			if yy > top and yy < lane_y(z.l): hurt(z, d, yy < lane_y(z.l) - 32 * k, 90)
		return
	if b != null and bd < 26:
		var k := zk(b); var hd: bool = p.y < lane_y(b.l) - 31.5 * k; var hp := Vector2(b.x, clampf(p.y, lane_y(b.l) - 48 * k, lane_y(b.l) - 6)); shots.append({"a": m, "b": hp, "l": 0.06}); hurt(b, d, hd, 34)
	else: shots.append({"a": m, "b": p, "l": 0.06}); sparks(p.x, p.y, Color("#a08a6c"), 3)
func reload() -> void:
	if rel <= 0 and mag[gun] < mag_max(gun): rel = D.WEAPONS[gun].rel * pow(0.8, G.card("reload")) * (1 - (gl(gun) - 1) * 0.05)
func boom(p: Vector2, r: float, d: float) -> void:
	shake = 18; flash = 0.35; Snd.play("boom"); Snd.buzz(70); booms.append({"p": p, "r": r, "l": 0.4}); sparks(p.x, p.y - 10, Color("#ffb04a"), 26)
	for z in alive():
		if Vector2(z.x - p.x, (lane_y(z.l) - p.y) * 1.2).length() < r: hurt(z, d, false, 260)
func use(k: String) -> void:
	var S = G.S
	if D.WEAPONS.has(k):
		if (S.guns.has(k) or o.has("dream") and k == "shotgun") and k != gun: gun = k; S.gun = k; rel = 0; cd = 0.15; Snd.play("ui")
		elif k == gun: reload()
	elif k == "gren" and S.stock.grenades > 0: gren_mode = not gren_mode; Snd.play("ui")
	elif k == "mine" and S.stock.mines > 0:
		var A := alive()
		if A.is_empty(): return
		var b = A[0]; var bn := -1
		for z in A:
			var c := A.filter(func(q): return absf(q.x - z.x) < 70).size()
			if c > bn: bn = c; b = z
		S.stock.mines -= 1; boom(Vector2(b.x, lane_y(b.l)), 105, 95 * (1 + maxi(0, G.night()) * 0.03))
	elif k == "lock" and lock_cd <= 0 and S.bat >= 10: S.bat -= 10; lock = 7; lock_cd = 24; Snd.play("clang")
func to_field(p: Vector2) -> Vector2: return p if side > 0 else Vector2(V.x - p.x, p.y)
func touch(e) -> void:
	if over: return
	if e is InputEventScreenDrag:
		if e.index == firing: aim = to_field(e.position)
		return
	if not e.pressed:
		if e.index == firing: firing = -1
		return
	for k in btn:
		if btn[k].has_point(e.position): use(k); return
	if gren_mode: gren_mode = false; G.S.stock.grenades -= 1; var p := to_field(e.position); p.y = clampf(p.y, lane_y(0), lane_y(3)); thrown.append({"a": me_pos() + Vector2(0, -50), "b": p, "t": 0.0}); return
	firing = e.index; aim = to_field(e.position); fire(aim)
func hit_wall(k: String, d: float) -> void:
	if k == "door" and lock > 0: return
	var s = G.S.surf[k]
	if o.has("dream"): return
	var was: float = s.hp; s.hp = maxf(0, s.hp - d); wall_hit = 0.12
	if was > 0 and s.hp <= 0: shake = 16; Snd.play("clang"); sparks(HX[k], lane_y(1.5) - 30, Color("#8b8174"), 24); banner = "Die Panzertür bricht!" if k == "door" else "%s zerstört!" % D.SURF[k].n; ban_t = 1.6
func intrude(z) -> void:
	z.die = 9.0; intr += 1
	if o.has("dream"): return
	hurt_t = 0.5; shake = 10; Snd.play("clang", -6); var P := G.home(); var pk = G.X.rooms.filter(func(q): return q.o.t == "panic" and q.o.hp > 0)
	if pk.size() and randf() < 0.7: pk[0].o.hp = maxf(0, pk[0].o.hp - z.T.d * 1.5); banner = "Der Panikraum hält."; ban_t = 1.0; return
	var R = G.pick(G.X.rooms)
	if R: R.o.hp = maxf(0, R.o.hp - randf_range(15, 35) * z.T.s)
	var v = G.pick(P)
	if v == null: return
	v.hp -= (12 + z.T.d * randf_range(1.5, 3)) * (0.75 if v.st == "zäh" else 1.0) / (1 + v.str * 0.05); v.calm = maxf(0, v.calm - 12); banner = "%s wird verletzt!" % v.n if not v.me else "Du wirst verletzt!"; ban_t = 1.2
	if v.bite <= 0 and randf() < 0.1: v.bite = randf_range(1.5, 3.5)
	if v.hp <= 0: dead.append(v); G.die(v, "von Zombies überrannt")
	if G.S.ppl.is_empty(): finish()
func finish() -> void: over = true; end_t = 0.9; firing = -1
func tick(dt: float) -> void:
	if not visible: return
	V = get_viewport_rect().size
	if slow > 0: slow -= dt; dt *= 0.3
	var S = G.S; t += dt; cd -= dt; recoil = maxf(0, recoil - dt * 8); shake = maxf(0, shake - dt * 34); flash = maxf(0, flash - dt * 1.6); ban_t -= dt; swing = maxf(0, swing - dt * 1.4); lock = maxf(0, lock - dt); lock_cd = maxf(0, lock_cd - dt); wall_hit -= dt; hurt_t -= dt; combo_t -= dt
	if combo_t <= 0: combo = 0
	if rel > 0:
		rel -= dt
		if rel <= 0: mag[gun] = mag_max(gun); Snd.play("dig2", -6, 1.8)
	if firing >= 0: fire(aim)
	while qz.size() and qz[0].t <= t and alive().size() < 24: spawn(qz.pop_front().k)
	var scream: bool = alive().any(func(z): return z.k == "scream"); var nm := maxi(0, G.night())
	for z in Z:
		z.fl -= dt
		if z.die >= 0: z.die += dt; z.x += 60 * dt * maxf(0, 0.4 - z.die); continue
		if z.up > 0: z.up -= dt * 1.1; continue
		var v: float = z.v * (1.3 if scream and z.k != "scream" else 1.0)
		if z.x > 460: v = maxf(v, 90)
		if z.kb > 0: z.x += z.kb * dt * 2.6; z.kb = maxf(0, z.kb - dt * 420); v *= 0.2
		if G.sf("wire") and z.x > 198 and z.x < 262: v *= maxf(0.35, 0.68 - G.sf("wire") * 0.06); hurt(z, G.sf("wire") * 1.8 * dt, false, 0, false)
		if G.sf("spikes") and z.x > 74 and z.x < 134: hurt(z, G.sf("spikes") * 5 * dt, false, 0, false)
		if G.sf("flame") and z.x < 190 and S.res.fuel > 0: hurt(z, G.sf("flame") * 6 * dt, false, 0, false); S.res.fuel = maxf(0, S.res.fuel - dt * 0.02)
		if z.die >= 0: continue
		var bl := ""
		for k in ["fence", "efence", "wall", "door"]:
			if S.surf.has(k) and S.surf[k].get("hp", 0) > 0 and z.x >= HX[k] - 2 and z.x - HX[k] < 14 + absf(z.j) + z.T.get("range", 0) * 1.1 + v * dt: bl = k; break
		if bl == "" and z.x <= HX.door + 10:
			if S.surf.door.hp > 0: bl = "door"
			else:
				z.x -= v * dt
				if z.x < 34: intrude(z)
				if over: break
				continue
		if bl == "": z.x -= v * dt; z.ph += dt * v * 0.13; z.atk = 0.0; continue
		z.atk = maxf(0, sin(t * 7 + z.j)); z.ph += dt * 1.5
		if z.T.has("range") and z.x - HX[bl] > 24:
			z.sp -= dt
			if z.sp <= 0: z.sp = randf_range(1.6, 2.6); acid.append({"a": Vector2(z.x - 10, lane_y(z.l) - 40 * zk(z)), "b": Vector2(HX[bl], lane_y(z.l) - 24), "t": 0.0, "k": bl, "d": z.T.d * 2.6})
			continue
		hit_wall(bl, z.T.d * dt * 1.5 * (1 + nm * 0.04) * (0.6 if o.has("early") else 1.0))
		if bl == "efence" and G.X.pdef: hurt(z, G.sf("efence") * 11 * dt, false, 0, false); if randf() < dt * 6: sparks(z.x - 8, lane_y(z.l) - 30, Color("#bfe6ff"), 3)
	if over and S.ppl.is_empty(): pass
	Z = Z.filter(func(z): return z.die < 2.4)
	allies(dt)
	for a in acid:
		a.t += dt * 1.5
		if a.t >= 1: hit_wall(a.k, a.d); sparks(a.b.x, a.b.y, Color("#b4e04a"), 8)
	acid = acid.filter(func(a): return a.t < 1)
	for a in thrown:
		a.t += dt * 2
		if a.t >= 1: boom(a.b, 130.0 if G.has("v6") else 88.0, 75 * (1 + nm * 0.03))
	thrown = thrown.filter(func(a): return a.t < 1)
	for f in fx: f.l -= dt; f.v.y += 620 * dt; f.p += f.v * dt
	for f in nums: f.l -= dt; f.p.y -= dt * 46
	for f in shots: f.l -= dt
	for f in booms: f.l -= dt
	for f in shells: f.l -= dt; f.v.y += 700 * dt; f.p += f.v * dt; f.r += dt * 14
	for f in gibs:
		f.l -= dt; f.v.y += 760 * dt; f.p += f.v * dt; f.r += f.w * dt
		if f.p.y > f.g - 6: f.p.y = f.g - 6; f.v.y *= -0.35; f.v.x *= 0.6; f.w *= 0.5
	var liv := func(f): return f.l > 0
	fx = fx.filter(liv); nums = nums.filter(liv); shots = shots.filter(liv); booms = booms.filter(liv); shells = shells.filter(liv); gibs = gibs.filter(liv)
	if not over and qz.is_empty() and alive().is_empty() and slow <= 0:
		if gi < groups.size() - 1: next_group()
		else: finish()
	if over:
		end_t -= dt
		if end_t <= 0: done(); return
	position = Vector2(randf_range(-shake, shake), randf_range(-shake, shake)) * 0.5
	L_main.queue_redraw(); L_glow.queue_redraw(); L_hud.queue_redraw()
func guards() -> Array: return [] if o.has("dream") else G.home().filter(func(p): return p.job == "guard" and not p.me).slice(0, 4)
func guard_pos(i: int) -> Vector2: return Vector2(84 - i % 2 * 26, lane_y(0.2 + i * 0.85))
func allies(dt: float) -> void:
	if swing > 0.3 or over: return
	var S = G.S; var A := alive().filter(func(z): return z.x < 385 and z.up <= 0); A.sort_custom(func(a, b): return a.x < b.x); gT -= dt; tT -= dt
	if A.is_empty(): return
	if gT <= 0:
		gT = 0.8; var i := 0
		for p in guards():
			if S.res.ammo >= 0.3: S.res.ammo -= 0.3; var z = A[mini(i, A.size() - 1)]; shots.append({"a": guard_pos(i) + Vector2(28, -44), "b": Vector2(z.x, lane_y(z.l) - 30 * zk(z)), "l": 0.06}); hurt(z, (3 + p.str * 0.7 + p.lvl * 1.6) * (1.4 if p.j == "Kampf" else 1.0) * (1 + G.card("dmg") * 0.15), false, 14); Snd.play("pistol", -12)
			i += 1
		if S.pets.has("hund") and A[0].x < 170: hurt(A[0], 7, false, 20)
	if tT <= 0 and G.sf("turret") and G.X.pdef and S.res.ammo > 0.1: tT = 0.28; S.res.ammo -= 0.1; var z = A[0]; shots.append({"a": Vector2(76, turret_y()), "b": Vector2(z.x, lane_y(z.l) - 30 * zk(z)), "l": 0.05}); hurt(z, G.sf("turret") * 3.0 * (1 + G.card("dmg") * 0.15), false, 8); Snd.play("mg", -14)
func turret_y() -> float: return V.y * 0.475 - 262
func done() -> void:
	visible = false; var S = G.S; var f: float = S.surf.door.hp / maxf(1, G.surf_max("door")); var st := 0 if S.ppl.is_empty() else 3 if intr == 0 and barr() >= door0 * 0.88 else 2 if intr == 0 and f > 0.4 else 1
	G.battle_done({"o": o, "kills": kills, "combo": best_combo, "stars": st, "boss": boss, "dead": dead})

# ---------- Zeichnen ----------
func base() -> Transform2D: var off := swing * swing * 420 * side; return Transform2D(0, Vector2(side, 1), 0, Vector2((0.0 if side > 0 else V.x) + off, 0))
func d_main(ci: CanvasItem) -> void:
	var S = G.S; var H := V.y; var hz := H * 0.45; var B := base(); var red: bool = not o.has("early"); var sc: Array = preload("res://scripts/world.gd").sky_cols(22.5, red, red)
	ci.draw_polygon(PackedVector2Array([Vector2(-30, -30), Vector2(V.x + 30, -30), Vector2(V.x + 30, hz), Vector2(-30, hz)]), PackedColorArray([sc[0], sc[0], sc[1], sc[1]])); ci.draw_circle(Vector2(V.x * 0.72, H * 0.2), 34, Color("#f0a878") if red else Color("#efe8d2"))
	var px := swing * 60 * side
	ci.draw_texture_rect(D.t("s_city"), Rect2(-300 + px, hz - 250, 1000, 250), false, Color("#4a1712") if red else Color("#26343c")); ci.draw_texture_rect(D.t("s_citylit"), Rect2(-300 + px, hz - 250, 1000, 250), false, Color("#ff7a35", 0.6))
	for i in 3:
		for k in 6: ci.draw_circle(Vector2(50 + i * 140 + sin(G.clock * 0.4 + k + i) * 9 + k * 9 + px, hz - 130 - k * 34), 15 + k * 9, Color(0.08, 0.03, 0.03, 0.25))
	ci.draw_texture_rect(D.t("s_hills"), Rect2(-250 + px * 1.6, hz - 74, 900, 90), false, Color("#1f0d0a") if red else Color("#141f1c"))
	var gc := Color("#4a2f22") if red else Color("#39402c"); ci.draw_polygon(PackedVector2Array([Vector2(-30, hz), Vector2(V.x + 30, hz), Vector2(V.x + 30, H + 30), Vector2(-30, H + 30)]), PackedColorArray([gc.darkened(0.45), gc.darkened(0.45), gc.lightened(0.08), gc.lightened(0.08)]))
	for i in 46: var gy := hz + 8 + fposmod(i * 47.3, H * 0.4); var gk := (gy - hz) / (H * 0.4); ci.draw_set_transform_matrix(B); var gx := fposmod(i * 83.7, 460) - 30; for b in 3: ci.draw_line(Vector2(gx + b * 3, gy), Vector2(gx + b * 5 - 3, gy - 6 - gk * 9), gc.lightened(0.07 + gk * 0.08), 1.6 + gk)
	ci.draw_set_transform_matrix(B); var am := Color("#c98a78") if red else Color("#8c9cb4"); var hy := hz + 20
	ci.draw_set_transform_matrix(B * Transform2D(0, Vector2(1.42, 1.42), 0, Vector2(-422, hy))); D.sp(ci, "house1" if S.phase == "after" else "house0", 0, 0, am)
	if S.surf.door.hp > 0 or o.has("dream"): D.sp(ci, "door%d" % S.surf.door.l, 291, -66, am.lightened(0.25) if wall_hit > 0 else am)
	if G.sf("turret"): D.sp(ci, "turret", 330, -228, am); ci.draw_texture_rect(D.t("s_barrel"), Rect2(356, -220, 40, 14), false, am)
	ci.draw_set_transform_matrix(B)
	for b in blood: ci.draw_set_transform_matrix(B * Transform2D(0, Vector2(1, 0.3), 0, b.p)); ci.draw_circle(Vector2.ZERO, b.r, Color(0.32, 0.05, 0.03, 0.75)); ci.draw_circle(Vector2(b.r * 0.8, 4), b.r * 0.45, Color(0.32, 0.05, 0.03, 0.75))
	var order := []
	for l in 4:
		var y := lane_y(l) + 3; var k := lane_k(l) * 0.95
		for q in [["spikes", 104], ["wire", 230], ["fence", HX.fence - 8], ["efence", HX.efence - 6], ["wall", HX.wall - 8]]:
			if S.surf.has(q[0]): order.append({"y": y - 0.5, "s": q[0], "x": q[1], "k": k, "ok": S.surf[q[0]].get("hp", 1.0) > 0})
	for z in Z: order.append({"y": lane_y(z.l) + z.j * 0.3, "z": z})
	var gs := guards()
	for i in gs.size(): order.append({"y": guard_pos(i).y, "p": gs[i], "at": guard_pos(i)})
	if S.ppl.size(): order.append({"y": me_pos().y, "p": S.ppl[0], "at": me_pos(), "me": 1})
	if S.pets.has("hund") and not o.has("dream"): order.append({"y": lane_y(2.6), "dog": 1})
	order.sort_custom(func(a, b): return a.y < b.y)
	for e in order:
		if e.has("z"): d_z(ci, e.z, B, am)
		elif e.has("s"):
			if not e.ok: continue
			ci.draw_set_transform_matrix(B); var n: String = e.s + str(S.surf[e.s].l) if e.s == "wall" else e.s; var s = D.spr[n]; D.sp(ci, n, e.x - s[0] * e.k / 2 + s[2] * e.k, e.y - s[1] * e.k + s[3] * e.k, am.lightened(0.3) if wall_hit > 0 else am, e.k)
		elif e.has("dog"): ci.draw_set_transform_matrix(B); ci.draw_texture_rect(D.t("s_dog"), Rect2(58, e.y - 44 - absf(sin(t * 5)) * 3, 62, 46), false, am)
		else:
			var a = (aim - (e.at + Vector2(6, -45))).angle() if e.has("me") else 0.12; var rc := recoil if e.has("me") else 0.0; ci.draw_set_transform_matrix(B); shadow(ci, e.at, 17); D.human(ci, e.p, B * Transform2D(0, Vector2(1.72, 1.72), 0, e.at - Vector2(rc * 5, 0)), t * 2, false, am.lightened(0.25), a - rc * 0.16)
	ci.draw_set_transform_matrix(B)
	if G.X.pdef and G.sf("efence"):
		for l in 4: ci.draw_line(Vector2(HX.efence - 14, lane_y(l) - 30 - randf() * 30), Vector2(HX.efence + 14, lane_y(l) - 30 - randf() * 30), Color("#bfe6ff"), 1.5)
	for f in gibs: D.part(ci, "zombies", f.c, f.row, B * Transform2D(0, Vector2(-f.k, f.k), 0, f.p), Vector2(16, 16), f.r, Vector2.ZERO, Color(am, minf(1, f.l)))
	ci.draw_set_transform_matrix(B)
	for f in fx: ci.draw_rect(Rect2(f.p - Vector2(f.s, f.s) / 2, Vector2(f.s, f.s)), Color(f.c, minf(1, f.l * 3)))
	for f in shells: ci.draw_set_transform_matrix(B * Transform2D(f.r, f.p)); ci.draw_rect(Rect2(-4, -1.5, 8, 3), Color("#d8a94a"))
	ci.draw_set_transform_matrix(B)
	for a in acid: ci.draw_circle(a.a.lerp(a.b, a.t) - Vector2(0, sin(a.t * PI) * 60), 7, Color("#b4e04a"))
	for a in thrown: ci.draw_circle(a.a.lerp(a.b, a.t) - Vector2(0, sin(a.t * PI) * 120), 7, Color("#4b5a38"))
	if lock > 0: ci.draw_rect(Rect2(0, hy - 96, 84, 98), Color(0.55, 0.85, 0.95, 0.25 + sin(t * 8) * 0.1))
	ci.draw_set_transform_matrix(Transform2D())
func shadow(ci: CanvasItem, p: Vector2, r: float) -> void: ci.draw_texture_rect(D.t("glow"), Rect2(p.x - r * 1.5, p.y - r * 0.4, r * 3, r * 0.8), false, Color(0, 0, 0, 0.7))
func d_z(ci: CanvasItem, z, B: Transform2D, am: Color) -> void:
	var y = lane_y(z.l) + z.j * 0.3; var k := zk(z); var c := am.lightened(0.18 + z.l * 0.05); var rot := 0.0
	if z.fl > 0: c = Color(2.4, 2.0, 1.8)
	var p := Vector2(z.x, y)
	if z.die >= 0: rot = minf(1.5, z.die * 4.2); c.a = clampf(2.4 - z.die, 0, 1); p.y += minf(4, z.die * 9)
	if z.die > 5: return
	ci.draw_set_transform_matrix(B); shadow(ci, p, 13 * k * (1 - 0.3 * rot))
	if z.up > 0: p.y += z.up * 50 * k; ci.draw_circle(Vector2(z.x, y), 20, Color("#1a0f0a")); if randf() < 0.4: sparks(z.x, y, Color("#7a5238"), 2)
	D.zombie(ci, z.k, B * Transform2D(rot, Vector2(-k, k), 0, p), z.ph, z.atk, c, z.head, z.k != "tank" or z.helm > 0); ci.draw_set_transform_matrix(B)
	if z.die < 0 and z.hp < z.max and z.up <= 0: var w := 22 * k; var by = y - 57 * k; ci.draw_rect(Rect2(z.x - w / 2 - 1.5, by - 1.5, w + 3, 7), Color("#140a08")); ci.draw_rect(Rect2(z.x - w / 2, by, w * maxf(0, z.hp / z.max), 4), Color("#ff5a3a"))
func d_glow(ci: CanvasItem) -> void:
	var g := D.t("glow"); var B := base(); ci.draw_set_transform_matrix(B); ci.draw_texture_rect(g, Rect2(-60, V.y * 0.3, 260, 260), false, Color(1, 0.55, 0.25, 0.25))
	if G.sf("lights") and G.X.pdef: ci.draw_polygon(PackedVector2Array([Vector2(70, V.y * 0.36), Vector2(430, lane_y(0) - 40), Vector2(430, lane_y(3) + 30)]), PackedColorArray([Color(1, 0.95, 0.75, 0.4), Color(1, 0.95, 0.75, 0.05), Color(1, 0.95, 0.75, 0.05)]))
	if recoil > 0.45 and rel <= 0: var m := muzzle(); var r := 95.0 if gun in ["shotgun", "sniper"] else 60.0; ci.draw_texture_rect(g, Rect2(m - Vector2(r, r) / 2, Vector2(r, r)), false, Color(1, 0.8, 0.4)); ci.draw_circle(m, r * 0.13, Color(1, 0.95, 0.8))
	for s in shots: ci.draw_line(s.a, s.b, Color(1, 0.85, 0.5, minf(1, s.l * 14)), s.get("w", 2.2))
	for z in Z:
		if z.die < 0 and z.up <= 0: var k := zk(z); ci.draw_texture_rect(g, Rect2(z.x - 7 * k - 9, lane_y(z.l) - 42 * k - 6, 14, 14), false, Color(1, 0.35, 0.15, 0.8) if z.k != "zero" else Color(0.4, 0.9, 1, 0.9))
	for b in booms: var r: float = b.r * 2.4 * (1.3 - b.l); ci.draw_texture_rect(g, Rect2(b.p - Vector2(r, r) / 2, Vector2(r, r)), false, Color(1, 0.65, 0.25, b.l * 2.5))
	if G.sf("flame") and not alive().is_empty() and G.S.res.fuel > 0 and alive().any(func(z): return z.x < 190):
		for i in 14: ci.draw_texture_rect(g, Rect2(60 + i * 9 + randf() * 6, lane_y(1.6) - 40 - i * 1.2 + randf_range(-7, 7), 26 + i * 2, 26 + i * 2), false, Color(1, 0.5, 0.15, 0.5))
	ci.draw_set_transform_matrix(Transform2D())
	if flash > 0: ci.draw_rect(Rect2(-30, -30, V.x + 60, V.y + 60), Color(1, 0.8, 0.5, flash * 0.35))
var _sb := {}
func box(ci: CanvasItem, r: Rect2, c: Color, rad := 9, bd = null) -> void:
	var key := "%s%d%s" % [c, rad, bd]
	if not _sb.has(key):
		var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(rad)
		if bd != null: s.border_color = bd; s.set_border_width_all(3)
		_sb[key] = s
	ci.draw_style_box(_sb[key], r)
func d_hud(ci: CanvasItem) -> void:
	ci.position = -position; var S = G.S; var B := base(); var top: float = G.ui.inset_top if G.ui else 0.0; var cr := Color("#f3e9d3")
	for n in nums: D.txt(ci, n.t, B * n.p, n.s, Color(n.c, minf(1, n.l * 3)), 1, D.F8, 6)
	if firing >= 0 or gren_mode: var a := B * aim; ci.draw_arc(a, 17, 0, TAU, 24, Color(1, 0.95, 0.85, 0.8), 2); ci.draw_circle(a, 2.5, Color("#ff5a3a"))
	if hurt_t > 0: ci.draw_rect(Rect2(0, 0, V.x, V.y), Color(0.7, 0.05, 0.02, hurt_t * 0.6))
	box(ci, Rect2(10, top + 8, V.x - 20, 52), Color(0.09, 0.045, 0.03, 0.85)); var left := qz.size() + alive().size()
	for i in range(gi + 1, groups.size()): left += groups[i].q.size()
	D.txt(ci, "Noch %d Zombie%s" % [left, "" if left == 1 else "s"], Vector2(22, top + 41), 23, cr, 0, D.F8); var w := 118.0; var x := V.x - 26 - w; var mx: float = maxf(1, G.surf_max("door")); D.txt(ci, "Panzertür", Vector2(x, top + 29), 15, cr, 0, D.F5); D.txt(ci, "%d %%" % roundi(S.surf.door.hp / mx * 100), Vector2(x + w, top + 29), 15, cr, 2)
	box(ci, Rect2(x, top + 37, w, 11), Color("#3a1c12"), 5); box(ci, Rect2(x, top + 37, maxf(10, w * minf(1, S.surf.door.hp / mx)), 11), Color("#8fd8e8") if lock > 0 else Color("#efb45a"), 5)
	if combo >= 3: var s := 34 + int(maxf(0, combo_t - 2.3) * 40); D.txt(ci, "%dx" % combo, Vector2(V.x - 22, top + 108), s, Color("#ffd23f"), 2, D.F8, 8); box(ci, Rect2(V.x - 82, top + 116, 60 * maxf(0, combo_t / 2.6), 5), Color("#ffd23f"), 2)
	if ban_t > 0: D.txt(ci, banner, Vector2(V.x / 2, V.y * 0.27), 33, Color(1, 0.93, 0.78, minf(1, ban_t * 3)), 1, D.F8, 10, V.x)
	var bot: float = V.y - (G.ui.inset_bot if G.ui else 0.0); btn = {}; var bw := (V.x - 20 - 24) / 4.0; var y := bot - 84; var i := 0
	for k in D.WEAPONS:
		var r := Rect2(10 + i * (bw + 8), y, bw, 74); btn[k] = r; var has: bool = S.guns.has(k) or (o.has("dream") and k == "shotgun"); var on = k == gun; box(ci, r, Color("#f2e7d0") if on else Color(0.17, 0.095, 0.06, 0.95), 11); var c := Color("#2a170b") if on else cr if has else Color(0.6, 0.5, 0.42, 0.7); D.icon(ci, D.WEAPONS[k].ic, Rect2(r.position + Vector2(bw / 2 - 17, 5), Vector2(34, 34)), c)
		D.txt(ci, ("Lädt" if rel > 0 and on else "%d" % mag[k]) if has else "Gesperrt", r.position + Vector2(bw / 2, 60), 20 if has else 14, c, 1, D.F8)
		if on and rel > 0: box(ci, Rect2(r.position + Vector2(8, 65), Vector2((bw - 16) * clampf(1 - rel / D.WEAPONS[k].rel, 0.05, 1), 5)), Color("#c8642a"), 2)
		i += 1
	var bw3 := (V.x - 20 - 16) / 3.0; var L := [["gren", "gren", "Granate", S.stock.grenades, S.stock.grenades > 0], ["mine", "mine", "Mine", S.stock.mines, S.stock.mines > 0], ["lock", "lock", "Noch %d s" % ceili(lock_cd) if lock_cd > 0 else "Verriegeln", "", lock_cd <= 0 and S.bat >= 10]]
	i = 0
	for q in L:
		var r := Rect2(10 + i * (bw3 + 8), y - 58, bw3, 50); btn[q[0]] = r; var on: bool = q[0] == "gren" and gren_mode; box(ci, r, Color("#f2e7d0") if on else Color(0.17, 0.095, 0.06, 0.9), 11); var c := Color("#2a170b") if on else cr if q[4] else Color(0.6, 0.5, 0.42, 0.65); D.icon(ci, q[1], Rect2(r.position + Vector2(8, 13), Vector2(24, 24)), c); D.txt(ci, q[2] + (" %s" % q[3] if str(q[3]) != "" else ""), r.position + Vector2(36, 32), 17, c, 0); i += 1
	var am := "Munition %s" % G.fmt(S.res.ammo) if D.WEAPONS[gun].ammo > 0 and not o.has("dream") else "Unbegrenzte Munition"; D.txt(ci, am, Vector2(14, y - 68), 16, cr, 0, D.F7, 6)
	if o.has("dream") and t < 9: D.txt(ci, "Tippe auf die Zombies! Ziele auf den Kopf.", Vector2(V.x / 2, V.y * 0.32), 19, Color("#ffe2a0"), 1, D.F7, 7, V.x)
## Haltbarkeit aller Barrikaden zusammen (für die Sterne)
func barr() -> float:
	var h := 0.0
	for k in ["door", "fence", "wall", "efence"]:
		if G.S.surf.has(k): h += G.S.surf[k].hp
	return maxf(1, h)
