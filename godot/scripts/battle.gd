extends Node2D
## Nahkampf vor dem Haus: vier Bahnen, vier Waffen, Kopfschüsse, Combos, Angriffe von links und rechts.
var o := {}; var Z := []; var groups := []; var gi := -1; var side := 1; var swing := 0.0; var t := 0.0; var qz := []; var over := false; var end_t := 0.0
var gun := "pistol"; var mag := {}; var cd := 0.0; var rel := 0.0; var aim := Vector2(300, 500); var recoil := 0.0; var firing := -1; var gren_mode := false
var combo := 0; var combo_t := 0.0; var best_combo := 0; var kills := 0; var boss := false; var dead := []; var lock := 0.0; var lock_cd := 0.0; var door0 := 1.0; var intr := 0; var free := 0
var fx := []; var nums := []; var gibs := []; var blood := []; var shots := []; var shells := []; var acid := []; var booms := []; var thrown := []; var shake := 0.0; var slow := 0.0; var flash := 0.0; var banner := ""; var ban_t := 0.0; var hurt_t := 0.0
var gT := 0.0; var tT := 0.0; var wall_hit := 0.0; var btn := {}; var V := Vector2(390, 844); var L_bg; var L_main; var L_glow; var L_front; var L_hud; var post; var lamp := {}; var total := 0; var tuned := false
# Wut, Axt, Nachladefenster, Kulisse
var rage := 0.0; var rage_t := 0.0; var axe_cd := 0.0; var axe_t := 0.0; var stop := 0.0; var relm := 1.0; var rtry := false; var pb := {}; var props := []; var puffs := []; var pend := []; var zoom := 0.0; var zoom_p := Vector2.ZERO; var wave := 0.0; var wave_p := Vector2.ZERO
var rain := false; var bolt := 0.0; var bolt_t := 6.0; var drops := []; var emit := 0.0; var bossz = null; var hitm := 0.0
const HX := {"fence": 186.0, "efence": 164.0, "wall": 138.0, "door": 66.0}
func _ready() -> void:
	G.battle = self; L_bg = Layer.new(d_bg); L_main = Layer.new(d_main); L_glow = Layer.new(d_glow, true); L_front = Layer.new(d_front); L_hud = Layer.new(d_hud); post = Post.new()
	for l in [L_bg, L_main, L_glow, L_front, post, L_hud]: add_child(l); l.light_mask = 0
	L_main.light_mask = 2; L_main.material = null; L_main.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for q in [["gun", "#ffc56a", 1.9, 40.0], ["boom", "#ff9a45", 3.6, 60.0], ["f0", "#ff8a3a", 1.5, 45.0], ["f1", "#ff8a3a", 1.3, 45.0], ["house", "#ffb877", 1.7, 70.0], ["rage", "#ff3a20", 1.8, 50.0]]:
		var l := PointLight2D.new(); l.texture = D.t("light"); l.color = Color(q[1]); l.texture_scale = q[2]; l.height = q[3]; l.range_item_cull_mask = 2; l.energy = 0; add_child(l); lamp[q[0]] = l
	var m := DirectionalLight2D.new(); m.color = Color("#ff9d7a"); m.energy = 0.5; m.height = 0.35; m.range_item_cull_mask = 2; add_child(m); lamp.moon = m
	visible = false
func lane_y(l: float) -> float: return V.y * (0.5 + l * 0.075)
func lane_k(l: float) -> float: return 1.55 + l * 0.24
func begin(opt: Dictionary) -> void:
	o = opt; V = get_viewport_rect().size; Z = []; groups = []; gi = -1; t = 0; qz = []; over = false; end_t = 0; combo = 0; best_combo = 0; kills = 0; boss = false; dead = []; lock = 0; lock_cd = 0; intr = 0; fx = []; nums = []; gibs = []; blood = []; shots = []; shells = []; acid = []; booms = []; thrown = []; firing = -1; gren_mode = false; rel = 0; cd = 0; slow = 0; flash = 0; hurt_t = 0; free = 0; rage = 0; rage_t = 0; axe_cd = 0; axe_t = 0; stop = 0; rtry = false; pb = {}; puffs = []; pend = []; zoom = 0; wave = 0; bolt = 0; bossz = null; hitm = 0; drops = []; rain = opt.has("dream") or posmod(G.S.day, 3) == 2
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
		if n >= 5: T.append("bloat")
		if n >= 12: T.append("bloat")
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
	gi += 1; var g = groups[gi]; side = g.s; swing = 1.0; blood = []; acid = []; puffs = []; pend = []; props = []; aim = Vector2(290, lane_y(1.5) - 50); var x := 1.3
	for k in g.q: qz.append({"t": t + x, "k": k}); x += (0.12 if randf() < 0.35 else randf_range(0.3, 1.0)) * maxf(0.35, 1 - maxi(0, G.night()) * 0.02)
	props.append({"k": "fire", "x": randf_range(292, 330), "l": -0.35, "hp": 1e9})
	if randf() < 0.75: props.append({"k": "barrel", "x": randf_range(250, 345), "l": randf_range(0.6, 2.6), "hp": 2.0})
	if not o.has("dream") and randf() < 0.4: props.append({"k": "barrel", "x": randf_range(270, 350), "l": randf_range(0.2, 3), "hp": 2.0})
	banner = ("Sie kommen von rechts!" if side > 0 else "Sie kommen von links!") if groups.size() > 1 else "Sie kommen!"
	if gi == groups.size() - 1 and groups.size() > 1: banner = "Letzte Gruppe!"
	if g.q.has("boss"): banner = "KOLOSS!"
	if g.q.has("zero"): banner = "PATIENT NULL"
	ban_t = 1.8; Snd.play("siren" if gi == 0 and not o.has("dream") else "groan%d" % randi_range(0, 2))
func spawn(k: String) -> void:
	var T = D.ZT[k]; var nn := maxi(0, G.night()); var hp: float = T.hp * (1 + nn * 0.3) * (1 + nn * nn * 0.0009) * G.C.diff[G.S.diff].get("zhp", 1.0) * (0.75 if o.has("dream") or o.has("early") else 1.0); var l := randi_range(0, 3)
	var z := {"k": k, "T": T, "hp": hp, "max": hp, "x": 430.0 + randf() * 40, "l": float(l), "ph": randf() * 9, "v": T.v * randf_range(0.9, 1.3) * 2.2 * (1 + minf(40, nn) * 0.009), "atk": 0.0, "fl": 0.0, "kb": 0.0, "helm": 3 if k == "tank" else 0, "head": true, "die": -1.0, "up": 0.0, "j": randf_range(-6, 6), "sp": randf_range(1, 2), "v2": randi() % 4, "s": {"v": randi() % 4, "sd": randf() * 2 - 1, "arm": 0, "crawl": false}, "z": 0.0, "ch": 0.0, "chd": false, "jp": -1.0, "jr": randf() < 0.45, "leg": 0.0, "rk": 4.0}
	if k == "dig": z.x = randf_range(92, 116) if G.sf("wall") or G.sf("fence") else 150.0; z.up = 1.0; Snd.play("break")
	if k == "boss" or k == "zero": Snd.play("roar"); shake = 14; bossz = z
	if k == "scream": Snd.play("scream")
	elif randf() < 0.35: Snd.play("groan%d" % randi_range(0, 2), -4)
	Z.append(z)
func alive() -> Array: return Z.filter(func(z): return z.die < 0)
func zk(z) -> float: return lane_k(z.l) * z.T.s * (1.12 if z.k != "boss" else 0.98)
## Trefferfläche: Mitte, halbe Größe; zone = head / leg / ""
func area(z) -> Array:
	var k := zk(z); var y: float = lane_y(z.l) - z.z
	return [Vector2(z.x - 4 * k, y - 8 * k), Vector2(20 * k, 9 * k)] if z.s.crawl else [Vector2(z.x, y - 26 * k), Vector2(11 * k, 25 * k)]
func zone(z, p: Vector2) -> String:
	var k := zk(z); var y: float = lane_y(z.l) - z.z
	if z.s.crawl: return "head" if p.x < z.x - 10 * k else ""
	return "head" if p.y < y - 34.5 * k else "leg" if p.y > y - 15 * k else ""
## Schaden anwenden. zn = getroffene Zone
func hurt(z, d: float, zn := "", kb := 0.0, src := true) -> void:
	if z.die >= 0: return
	var y: float = lane_y(z.l) - z.z; var k := zk(z); var head := zn == "head"; var big: bool = z.k in ["tank", "boss", "zero"]
	if z.helm > 0 and src:
		if head:
			z.helm -= 1; d *= 0.5; Snd.play("clang", -14, 2); sparks(z.x, y - 42 * k, Color("#cfe4ee"), 9)
			if z.helm == 0: nums.append({"p": Vector2(z.x, y - 58 * k), "t": "Helm ab!", "c": Color("#cfe4ee"), "l": 0.9, "s": 20}); gib(z, 0, 2)
		else: d *= 0.55
	elif head: d *= 2.2 * (1 + G.card("head") * 0.35)
	if z.k == "boss" and head: d *= 0.7
	if z.ch > 0 and head: z.ch = 0; z.chd = true; kb += 420; d *= 1.5; nums.append({"p": Vector2(z.x, y - 62 * k), "t": "GESTOPPT!", "c": Color("#7fe0ff"), "l": 1.1, "s": 24}); stop = 0.06; rage = minf(100, rage + 12)
	z.hp -= d; if src: z.fl = 0.08
	z.kb = maxf(z.kb, kb / z.T.s / (2.5 if big else 1.0))
	if src:
		hitm = 0.12; nums.append({"p": Vector2(z.x + randf_range(-9, 9), y - (54 if head else 34) * k * (0.4 if z.s.crawl else 1.0)), "t": str(roundi(d)), "c": Color("#ffd23f") if head else Color("#fff4e0"), "l": 0.7, "s": 26 if head else 18, "vx": randf_range(-22, 30)})
		var hy := y - (42 if head else 9 if zn == "leg" else 26) * k * (0.3 if z.s.crawl else 1.0); splat(z.x, hy, 10 if head else 6, 210); puff(Vector2(z.x, hy), 0, Color(0.5, 0.05, 0.03, 0.75), 16 * k, 0.35, Vector2(50, -14), 1.6); Snd.play("head" if head else "hit", -3)
		if zn == "leg" and not big and not z.s.crawl:
			z.leg += d
			if z.leg > z.max * 0.4 and z.hp > 0: z.s.crawl = true; z.v *= 0.55; gib(z, 6, zrow(z), 10); gib(z, 5, zrow(z), 14); splat(z.x, y - 10 * k, 14, 230); nums.append({"p": Vector2(z.x, y - 30 * k), "t": "Beine weg!", "c": Color("#ffb070"), "l": 0.8, "s": 18})
		elif zn == "" and z.s.arm < 3 and d > z.max * 0.22 and randf() < 0.55 and z.k != "boss": var a := 1 if not z.s.arm & 1 else 2; z.s.arm |= a; gib(z, 4, zrow(z)); splat(z.x, y - 32 * k, 9, 220)
	if z.hp <= 0: kill(z, head and src, kb)
func zrow(z) -> int: return D.ZVAR[z.s.v % 4] if z.k == "walk" else D.ZROW[z.k]
func kill(z, head: bool, kb := 0.0) -> void:
	z.die = 0.0; z.ch = 0; kills += 1; var S = G.S; S.stats.kills += 0 if o.has("dream") else 1; combo += 1; combo_t = 2.6; best_combo = maxi(best_combo, combo); S.stats.combo = maxi(S.stats.combo, combo); var k := zk(z); var y := lane_y(z.l)
	z.s.dt = 2 if kb >= 200 and z.k != "boss" else 1 if z.k == "boss" or not head and randf() < 0.5 else 0; z.kv = clampf(kb * 0.55, 30, 210) if z.s.dt != 1 else 0.0
	splat(z.x, y - 28 * k, 14, 280); blood.append({"p": Vector2(z.x + 14 + z.kv * 0.18, y + 3), "r": randf_range(20, 34) * z.T.s, "i": 2 + randi() % 2, "a": randf() * TAU, "t": 0.0}); rage = minf(100, rage + (8 if head else 4)) if rage_t <= 0 else rage
	if blood.size() > 46: blood.pop_front()
	if head:
		z.head = false; gib(z, 0, zrow(z) if z.helm > 0 or z.k != "tank" else 0); gib(z, 1, zrow(z)); S.stats.heads += 1; stop = maxf(stop, 0.045); puff(Vector2(z.x, y - 42 * k), 0, Color(0.55, 0.05, 0.03, 0.9), 26 * k, 0.5, Vector2(20, -30), 1.8); nums.append({"p": Vector2(z.x, y - 66 * k), "t": "KOPFSCHUSS", "c": Color("#ff8a3a"), "l": 0.9, "s": 20})
	if z.s.dt == 2 and not z.s.crawl:
		for a in [1, 2]: if not z.s.arm & a and randf() < 0.6: z.s.arm |= a; gib(z, 4, zrow(z))
	if combo >= 5 and combo % 5 == 0: banner = "%d in Folge!" % combo; ban_t = 1.1; Snd.play("crit", -2, 1 + combo * 0.02)
	if z.k == "bloat": pend.append({"t": 0.12, "p": Vector2(z.x, y), "r": 86.0, "d": 55 * (1 + maxi(0, G.night()) * 0.12), "g": true}); z.die = 3.0; for c in [0, 3, 4, 5, 6]: gib(z, c, 8)
	if z.k == "boss" or z.k == "zero":
		boss = boss or z.k == "boss"; slow = 1.3; shake = 22; Snd.play("boom"); flash = 0.5; Snd.buzz(150); shock(Vector2(z.x, y - 40 * k)); focus(z)
		if z.k == "boss": S.stats.boss += 1; G.ach("boss")
	elif randf() < 0.3: Snd.play("groan%d" % randi_range(0, 2), -6, 1.2)
	if alive().is_empty() and qz.is_empty(): slow = maxf(slow, 0.8); focus(z)
func focus(z) -> void: zoom = 1.0; zoom_p = base() * Vector2(z.x, lane_y(z.l) - 30 * zk(z))
func shock(p: Vector2) -> void: wave = 1.0; wave_p = base() * p
## Einmaliger Hinweis zu einer Mechanik
var tip := ""; var tip_t := 0.0
func hint(k: String, s: String) -> void:
	if o.has("dream") or tip_t > 0: return
	var H = G.META.get("bh", {})
	if H.has(k): return
	H[k] = 1; G.META["bh"] = H; tip = s; tip_t = 4.5; G.save_meta()
func puff(p: Vector2, i: int, c: Color, sz: float, l: float, v := Vector2.ZERO, gr := 1.0, add := false) -> void:
	if puffs.size() < 170: puffs.append({"p": p, "i": i, "c": c, "s": sz, "l": l, "m": l, "v": v, "g": gr, "a": add, "r": randf() * TAU, "w": randf_range(-1, 1)})
func gib(z, col: int, row: int, h := 40.0) -> void: gibs.append({"p": Vector2(z.x, lane_y(z.l) - z.z - h * zk(z)), "v": Vector2(randf_range(40, 170), randf_range(-330, -180)), "r": 0.0, "w": randf_range(-9, 14), "c": col, "row": row, "k": zk(z), "g": lane_y(z.l), "l": 3.2, "b": 0.0})
func splat(x: float, y: float, n: int, v: float) -> void:
	for i in n:
		if fx.size() < 260: fx.append({"p": Vector2(x, y), "v": Vector2(randf_range(-v * 0.3, v), randf_range(-v, v * 0.4)), "l": randf_range(0.25, 0.7), "c": Color("#8a2016").darkened(randf() * 0.35), "s": randf_range(2, 5), "g": y + 60})
func sparks(x: float, y: float, c: Color, n: int) -> void:
	for i in n: fx.append({"p": Vector2(x, y), "v": Vector2(randf_range(-160, 160), randf_range(-200, 60)), "l": randf_range(0.15, 0.4), "c": c, "s": randf_range(1.5, 3.5)})
func me_pos() -> Vector2: return Vector2(34, lane_y(1.35))
func muzzle() -> Vector2: var p := me_pos() + Vector2(6, -45); return p + (aim - p).normalized() * {"pistol": 26.0, "shotgun": 66.0, "mg": 64.0, "sniper": 78.0, "launcher": 66.0}.get(gun, 42.0)
## Feuern auf Punkt (Kampf-Koordinaten, Zombies kommen immer von rechts)
func fire(p: Vector2) -> void:
	aim = Vector2(maxf(80, p.x), p.y)
	if cd > 0 or rel > 0 or swing > 0.35 or over: return
	var w = D.WEAPONS[gun]; var S = G.S
	if mag[gun] <= 0: reload(); return
	if w.ammo > 0 and not o.has("dream") and rage_t <= 0:
		if S.res.ammo < w.ammo: gun = "pistol"; banner = "Keine Munition! Pistole."; ban_t = 1.2; Snd.play("no"); return
		if not (G.card("save") and randf() < 0.25 * G.card("save")): S.res.ammo -= w.ammo
	mag[gun] -= 1 if rage_t <= 0 else 0; cd = w.rate * (0.75 if rage_t > 0 else 1.0); recoil = 1.0; flash = maxf(flash, 0.12); Snd.play(gun if gun != "launcher" else "shotgun", 0 if gun != "mg" else -4, 1.0 if gun != "launcher" else 0.6); Snd.buzz(12 if gun != "mg" else 5); shake = maxf(shake, {"pistol": 2.0, "shotgun": 7.0, "mg": 1.6, "sniper": 8.0, "launcher": 6.0}[gun]); var m := muzzle()
	shells.append({"p": m - Vector2(26, 2), "v": Vector2(randf_range(-90, -30), randf_range(-190, -120)), "l": 0.8, "r": randf() * 6}); var d: float = w.d * (1 + (gl(gun) - 1) * 0.25) * dmg_mul() * randf_range(0.9, 1.1) * (1 + minf(0.5, combo * 0.02)) * (1.35 if pb.get(gun) else 1.0) * (2.0 if rage_t > 0 else 1.0); puff(m, 0, Color(0.8, 0.75, 0.7, 0.3), 22 if gun != "mg" else 12, 0.5, (aim - m).normalized() * 50 + Vector2(0, -16), 1.5)
	if gun == "launcher": thrown.append({"a": m, "b": Vector2(p.x, clampf(p.y + 30, lane_y(0), lane_y(3))), "t": 0.0, "d": d, "r": 82.0, "h": 34.0}); return
	for a in acid: # Geschosse aus der Luft holen
		if apos(a).distance_to(p) < 36 and a.t < 0.95: sparks(apos(a).x, apos(a).y, Color("#ffe0a0"), 12); a.t = 2.0; a.k = ""; shots.append({"a": m, "b": p, "l": 0.07}); nums.append({"p": p + Vector2(0, -16), "t": "Abgewehrt!", "c": Color("#7fe0ff"), "l": 0.8, "s": 20}); rage = minf(100, rage + 8); Snd.play("crit", -4); return
	var A := alive().filter(func(z): return z.up < 0.6); var b = null; var bd := 1e9
	for z in A:
		var ar := area(z); var c: Vector2 = ar[0]; var hs: Vector2 = ar[1]; var q: float = Vector2(maxf(0, absf(p.x - c.x) - hs.x), maxf(0, absf(p.y - c.y) - hs.y)).length() - z.l * 0.5
		if q < bd: bd = q; b = z
	for q in props:
		if q.k == "barrel" and q.hp > 0 and absf(p.x - q.x) < 20 + (24 if gun == "shotgun" else 0) and absf(p.y - lane_y(q.l) + 24) < 32 and (bd > 2 or b.l < q.l):
			q.hp -= 1 if gun in ["pistol", "mg"] else 2; sparks(q.x, lane_y(q.l) - 26, Color("#ffcf7a"), 8); shots.append({"a": m, "b": p, "l": 0.06}); Snd.play("clang", -12, 1.6)
			if q.hp <= 0: pend.append({"t": 0.05, "p": Vector2(q.x, lane_y(q.l)), "r": 122.0, "d": 90 * (1 + maxi(0, G.night()) * 0.13), "g": false})
			return
	if gun == "shotgun":
		for i in 7: shots.append({"a": m, "b": p + Vector2(randf_range(-34, 34), randf_range(-30, 30)), "l": 0.08})
		for z in A:
			var c: Vector2 = area(z)[0]; var q := Vector2((c.x - p.x) * 0.9, c.y - p.y).length()
			if q < 82: hurt(z, d * (1.15 - q / 110), zone(z, p) if z == b else "", 260 if q < 50 else 150)
		return
	if gun == "sniper":
		shots.append({"a": m, "b": m + (p - m).normalized() * 500, "l": 0.26, "w": 4.0}); var dir := (p - m).normalized()
		for z in A:
			var ar := area(z); var yy = m.y + dir.y / maxf(0.05, dir.x) * (z.x - m.x)
			if absf(yy - ar[0].y) < ar[1].y + 2: hurt(z, d, zone(z, Vector2(z.x, yy)), 210)
		return
	if b != null and bd < 26:
		var ar := area(b); var h := Vector2(clampf(p.x, ar[0].x - ar[1].x, ar[0].x + ar[1].x), clampf(p.y, ar[0].y - ar[1].y + 3, ar[0].y + ar[1].y - 3)); shots.append({"a": m, "b": h, "l": 0.06}); hurt(b, d, zone(b, h), 34)
	else: shots.append({"a": m, "b": p, "l": 0.06}); sparks(p.x, p.y, Color("#a08a6c"), 3); if p.y > lane_y(0): puff(p, 0, Color(0.5, 0.4, 0.3, 0.5), 14, 0.5, Vector2(0, -40), 1.4)
func reload() -> void:
	if rel <= 0 and mag[gun] < mag_max(gun): relm = D.WEAPONS[gun].rel * pow(0.8, G.card("reload")) * (1 - (gl(gun) - 1) * 0.05); rel = relm; rtry = false; pb[gun] = false
## Während des Nachladens im hellen Feld noch einmal tippen: sofort fertig und mehr Schaden
const PERF := Vector2(0.5, 0.74)
func perfect() -> void:
	if rtry: return
	rtry = true; var q := 1 - rel / relm
	if q >= PERF.x and q <= PERF.y: rel = 0; mag[gun] = mag_max(gun); pb[gun] = true; rage = minf(100, rage + 6); banner = "Perfekt! +35 % Schaden"; ban_t = 0.9; Snd.play("crit", -4, 1.3); Snd.buzz(20)
	else: rel += 0.3; relm += 0.3; Snd.play("no", -8)
func swing_axe() -> void:
	if axe_cd > 0 or over: return
	axe_cd = 3.2; axe_t = 0.34; shake = maxf(shake, 5); Snd.play("break", -4, 1.5); var n := 0
	for z in alive():
		if z.x < 172 and z.up < 0.5: hurt(z, 42 * dmg_mul() * (1 + maxi(0, G.night()) * 0.16) * (2.0 if rage_t > 0 else 1.0), "head" if randf() < 0.3 else "", 430); n += 1
	if n: stop = 0.07; shake = 12; Snd.buzz(50)
func apos(a) -> Vector2: return a.a.lerp(a.b, minf(1, a.t)) - Vector2(0, sin(minf(1, a.t) * PI) * a.get("h", 60.0))
func boom(p: Vector2, r: float, d: float, green := false) -> void:
	shake = 18; flash = 0.35 if not green else 0.1; Snd.play("boom", 0 if not green else -5, 1.0 if not green else 1.4); Snd.buzz(70); booms.append({"p": p, "r": r, "l": 0.4, "g": green}); shock(p + Vector2(0, -20)); sparks(p.x, p.y - 10, Color("#ffb04a") if not green else Color("#c9f04a"), 26); blood.append({"p": p, "r": r * 0.55, "i": 4 if not green else 2, "a": 0.0, "t": 0.0, "c": Color.WHITE if not green else Color(0.8, 3.0, 0.4)})
	for i in 12:
		var v := Vector2.from_angle(randf() * TAU) * randf_range(20, r * 1.3) * Vector2(1, 0.7) + Vector2(0, -46)
		if green: puff(p + Vector2(0, -16), 0, Color(0.55, 0.75, 0.15, 0.7), randf_range(30, 60), randf_range(0.5, 1.0), v, 1.5)
		else: puff(p + Vector2(0, -16), 1, Color(1, 0.9, 0.7), randf_range(34, 72), randf_range(0.3, 0.6), v, 1.2, true); puff(p + Vector2(0, -20), 0, Color(0.16, 0.13, 0.12, 0.75), randf_range(40, 84), randf_range(0.9, 1.9), v * 0.6 + Vector2(0, -30), 1.7)
	for z in alive():
		if Vector2(z.x - p.x, (lane_y(z.l) - p.y) * 1.2).length() < r: hurt(z, d, "", 340)
	for q in props: if q.k == "barrel" and q.hp > 0 and Vector2(q.x - p.x, lane_y(q.l) - p.y).length() < r: q.hp = 0; pend.append({"t": 0.16, "p": Vector2(q.x, lane_y(q.l)), "r": 122.0, "d": 90 * (1 + maxi(0, G.night()) * 0.13), "g": false})
func use(k: String) -> void:
	var S = G.S
	if D.WEAPONS.has(k):
		if (S.guns.has(k) or o.has("dream") and k == "shotgun") and k != gun: gun = k; S.gun = k; rel = 0; cd = 0.15; Snd.play("ui")
		elif k == gun:
			if rel > 0: perfect()
			else: reload()
	elif k == "axe": swing_axe()
	elif k == "rage" and rage >= 100 and rage_t <= 0: rage_t = 6.0; rel = 0; mag[gun] = mag_max(gun); banner = "WUT!"; ban_t = 1.2; Snd.play("roar", -2, 1.3); shake = 14; shock(me_pos() + Vector2(0, -40)); Snd.buzz(120)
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
	if gren_mode: gren_mode = false; G.S.stock.grenades -= 1; var p := to_field(e.position); p.y = clampf(p.y, lane_y(0), lane_y(3)); thrown.append({"a": me_pos() + Vector2(0, -50), "b": p, "t": 0.0, "h": 120.0}); return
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
	V = get_viewport_rect().size; var rdt := dt
	if stop > 0: stop -= dt; dt *= 0.06
	elif slow > 0: slow -= dt; dt *= 0.3
	var S = G.S; t += dt; cd -= dt; recoil = maxf(0, recoil - dt * 8); shake = maxf(0, shake - rdt * 34); flash = maxf(0, flash - dt * 1.6); ban_t -= dt; swing = maxf(0, swing - dt * 1.4); lock = maxf(0, lock - dt); lock_cd = maxf(0, lock_cd - dt); wall_hit -= dt; hurt_t -= dt; combo_t -= dt; hitm -= rdt; axe_cd = maxf(0, axe_cd - dt); axe_t = maxf(0, axe_t - dt); zoom = maxf(0, zoom - rdt * 0.8); wave = maxf(0, wave - rdt * 1.7)
	if rage_t > 0:
		rage_t -= dt; rage = maxf(0, rage_t / 6 * 100)
		if rage_t <= 0: rage = 0
	if combo_t <= 0: combo = 0
	if rel > 0:
		rel -= dt
		if rel <= 0: mag[gun] = mag_max(gun); Snd.play("dig2", -6, 1.8)
	if firing >= 0: fire(aim)
	while qz.size() and qz[0].t <= t and alive().size() < 24: spawn(qz.pop_front().k)
	for q in pend.duplicate():
		q.t -= dt
		if q.t <= 0:
			pend.erase(q); boom(q.p, q.r, q.d, q.g)
			if q.g:
				for w in ["fence", "efence", "wall", "door"]:
					if S.surf.has(w) and S.surf[w].get("hp", 0) > 0 and q.p.x - HX[w] < 70: hit_wall(w, 16.0 * (1 + maxi(0, G.night()) * 0.04)); break
	for q in props: if q.k == "barrel" and q.hp <= 0 and not q.has("gone"): q["gone"] = 1
	var zdt := dt * (0.42 if rage_t > 0 else 1.0); move_zombies(zdt)
	Z = Z.filter(func(z): return z.die < 3.0)
	allies(dt)
	for a in acid:
		a.t += zdt * a.get("sp", 1.5)
		if a.t >= 1 and a.k != "": hit_wall(a.k, a.d); sparks(a.b.x, a.b.y, Color("#b4e04a") if not a.has("rock") else Color("#9a8f84"), 12); if a.has("rock"): shake = 14; Snd.play("boom", -6, 1.3)
	acid = acid.filter(func(a): return a.t < 1)
	for a in thrown:
		a.t += dt * (2.0 if not a.has("d") else 2.6)
		if randf() < dt * 40: puff(apos(a), 0, Color(0.7, 0.65, 0.6, 0.35), 12, 0.5, Vector2(0, -12), 1.5)
		if a.t >= 1: boom(a.b, a.r if a.has("r") else 130.0 if G.has("v6") else 88.0, a.d if a.has("d") else 75 * (1 + maxi(0, G.night()) * 0.06))
	thrown = thrown.filter(func(a): return a.t < 1)
	for f in fx:
		f.l -= dt; f.v.y += 620 * dt; f.p += f.v * dt
		if f.has("g") and f.p.y > f.g: f.l = 0
	for f in nums: f.l -= dt; f.p += Vector2(f.get("vx", 0.0), -46) * dt
	for f in shots: f.l -= dt
	for f in booms: f.l -= dt
	for f in blood: f.t += dt
	for f in puffs: f.l -= dt; f.p += f.v * dt; f.v *= maxf(0, 1 - dt * 1.4); f.s += f.s * f.g * dt; f.r += f.w * dt
	for f in shells: f.l -= dt; f.v.y += 700 * dt; f.p += f.v * dt; f.r += dt * 14
	for f in gibs:
		f.l -= dt; f.v.y += 760 * dt; f.p += f.v * dt; f.r += f.w * dt; f.b -= dt
		if f.b <= 0 and f.v.length() > 70: f.b = 0.03; puff(f.p, 0, Color(0.45, 0.04, 0.02, 0.6), 7, 0.3, Vector2(0, 10), 1.0)
		if f.p.y > f.g - 6: f.p.y = f.g - 6; f.v.y *= -0.35; f.v.x *= 0.6; f.w *= 0.5
	var liv := func(f): return f.l > 0
	fx = fx.filter(liv); nums = nums.filter(liv); shots = shots.filter(liv); booms = booms.filter(liv); shells = shells.filter(liv); gibs = gibs.filter(liv); puffs = puffs.filter(liv)
	weather(rdt); tip_t -= dt
	if rage >= 100 and rage_t <= 0: hint("rage", "Deine Wut ist voll: Tippe unten rechts!")
	elif t > 3 and alive().size() and props.any(func(q): return q.k == "barrel" and not q.has("gone")): hint("barrel", "Rote Fässer explodieren, wenn du sie triffst.")
	elif alive().any(func(z): return z.k == "bloat" and z.x < 360): hint("bloat", "Aufgeblähte platzen. Triff sie mitten in der Gruppe!")
	if not over and qz.is_empty() and alive().is_empty() and slow <= 0:
		if gi < groups.size() - 1: next_group()
		else: finish()
	if over:
		end_t -= dt
		if end_t <= 0: done(); return
	var zz := 1 + sin(clampf(zoom, 0, 1) * PI) * 0.22 + (0.03 if rage_t > 0 else 0.0); scale = Vector2(zz, zz); position = Vector2(randf_range(-shake, shake), randf_range(-shake, shake)) * 0.5 + (zoom_p if zoom > 0 else V * 0.5) * (1 - zz)
	light(); post.cover(self, V); post.put("rage", minf(1, rage_t * 2) if rage_t > 0 else 0.0); post.put("ab", clampf(shake / 40 + (0.25 if rage_t > 0 else 0.0), 0, 0.6)); post.put("hurt", clampf(hurt_t * 2, 0, 1) if hurt_t > 0 else 0.0); post.put("wave", Vector3(wave_p.x / V.x, wave_p.y / V.y, wave))
	for l in [L_bg, L_main, L_glow, L_front, L_hud]: l.queue_redraw()
func move_zombies(dt: float) -> void:
	var S = G.S; var scream: bool = alive().any(func(z): return z.k == "scream"); var nm := maxi(0, G.night())
	for z in Z:
		z.fl -= dt
		if z.die >= 0: z.die += dt; z.x += z.get("kv", 60.0) * dt * maxf(0, 0.55 - z.die) * 3; continue
		if z.up > 0: z.up -= dt * 1.1; continue
		var v: float = z.v * (1.3 if scream and z.k != "scream" else 1.0)
		if z.x > 460: v = maxf(v, 90)
		if z.kb > 0: z.x += z.kb * dt * 2.6; z.kb = maxf(0, z.kb - dt * 420); v *= 0.2
		if z.jp > 0: # Sprung über den Zaun
			z.jp -= dt; z.x -= 150 * dt; z.z = sin(clampf(z.jp / 0.6, 0, 1) * PI) * 62
			if z.jp <= 0: z.z = 0.0; puff(Vector2(z.x, lane_y(z.l)), 0, Color(0.5, 0.4, 0.3, 0.6), 26, 0.5, Vector2(0, -12), 1.5)
			continue
		if z.k == "tank" and not z.chd and z.ch == 0 and z.x < 345 and z.x > 240 and swing <= 0: z.ch = 1.0; Snd.play("roar", -5, 1.3); hint("tank", "Ein Kopfschuss stoppt seinen Ansturm!")
		if z.ch > 0:
			z.ch -= dt; z.ph += dt * 9
			if randf() < dt * 14: puff(Vector2(z.x + 14, lane_y(z.l)), 0, Color(0.5, 0.4, 0.3, 0.55), 20, 0.5, Vector2(40, -12), 1.6)
			if z.ch <= 0: z.ch = -1.0; z.chd = true
			continue
		if z.ch < 0: v = maxf(v, 60) * 3.4; if randf() < dt * 20: puff(Vector2(z.x + 10, lane_y(z.l)), 0, Color(0.5, 0.4, 0.3, 0.5), 22, 0.6, Vector2(40, -14), 1.6)
		if z.k == "boss" and z.x < 400:
			z.rk -= dt
			if z.rk <= 0 and z.x > 150:
				z.rk = randf_range(4, 5.5)
				for w in ["fence", "efence", "wall", "door"]:
					if S.surf.has(w) and S.surf[w].get("hp", 0) > 0: acid.append({"a": Vector2(z.x - 16, lane_y(z.l) - 60 * zk(z)), "b": Vector2(HX[w], lane_y(z.l) - 30), "t": 0.0, "k": w, "d": z.T.d * 1.6, "rock": 1, "sp": 0.6, "h": 90.0}); z.atk = 1.0; Snd.play("roar", -6, 1.2); hint("rock", "Schieß den Brocken aus der Luft!"); break
		if G.sf("wire") and z.x > 198 and z.x < 262: v *= maxf(0.35, 0.68 - G.sf("wire") * 0.06); hurt(z, G.sf("wire") * 1.8 * dt, "", 0, false)
		if G.sf("spikes") and z.x > 74 and z.x < 134: hurt(z, G.sf("spikes") * 5 * dt, "", 0, false)
		if G.sf("flame") and z.x < 190 and S.res.fuel > 0:
			hurt(z, G.sf("flame") * 6 * dt, "", 0, false); S.res.fuel = maxf(0, S.res.fuel - dt * 0.02)
			if randf() < dt * 9: puff(Vector2(z.x + randf_range(-8, 8), lane_y(z.l) - randf_range(5, 60)), 1, Color(1, 0.8, 0.6), 22, 0.4, Vector2(0, -50), 0.6, true)
		if z.die >= 0: continue
		var bl := ""
		for k in ["fence", "efence", "wall", "door"]:
			if S.surf.has(k) and S.surf[k].get("hp", 0) > 0 and z.x >= HX[k] - 2 and z.x - HX[k] < 14 + absf(z.j) + z.T.get("range", 0) * 1.1 + v * dt: bl = k; break
		if bl == "fence" and z.k == "run" and z.jr and not z.s.crawl: z.jr = false; z.jp = 0.6; hint("jump", "Renner springen über den Zaun. Nimm die Axt!"); Snd.play("groan1", -4, 1.5); continue
		if bl == "" and z.x <= HX.door + 10:
			if S.surf.door.hp > 0: bl = "door"
			else:
				z.x -= v * dt
				if z.x < 34: intrude(z)
				if over: break
				continue
		if bl == "": z.x -= v * dt; z.ph += dt * v * (0.1 if z.k == "run" else 0.13) / zk(z) * 1.5; z.atk = 0.0; continue
		if z.ch < 0: z.ch = 0; hit_wall(bl, z.T.d * 2.2 * (1 + nm * 0.04)); shake = 16; Snd.play("clang"); puff(Vector2(z.x - 14, lane_y(z.l) - 30), 0, Color(0.6, 0.5, 0.4, 0.7), 44, 0.7, Vector2(0, -20), 1.4); z.kb = 60
		z.atk = maxf(0, sin(t * 7 + z.j)); z.ph += dt * 1.5
		if z.T.has("range") and z.x - HX[bl] > 24:
			z.sp -= dt; z.atk = 0.0
			if z.sp <= 0: z.sp = randf_range(1.6, 2.6); acid.append({"a": Vector2(z.x - 10, lane_y(z.l) - 40 * zk(z)), "b": Vector2(HX[bl], lane_y(z.l) - 24), "t": 0.0, "k": bl, "d": z.T.d * 2.6, "sp": 1.1})
			continue
		hit_wall(bl, z.T.d * dt * 1.5 * (1 + nm * 0.04) * (0.6 if o.has("early") else 1.0) * (0.6 if z.s.arm else 1.0) * (0.6 if z.s.crawl else 1.0))
		if randf() < dt * 2.5: sparks(HX[bl] + 6, lane_y(z.l) - randf_range(20, 50), Color("#8a6a48"), 3)
		if bl == "efence" and G.X.pdef: hurt(z, G.sf("efence") * 11 * dt, "", 0, false); if randf() < dt * 6: sparks(z.x - 8, lane_y(z.l) - 30, Color("#bfe6ff"), 3)
## Feuer, Rauch, Regen, Blitze
func weather(dt: float) -> void:
	emit -= dt; bolt = maxf(0, bolt - dt * 2.6)
	if emit <= 0 and not G.silent:
		emit = 0.07
		for q in props:
			if q.k == "fire": var c := Vector2(q.x + randf_range(-9, 9), lane_y(q.l) - 50); puff(c, 1, Color(1, 0.85, 0.7), randf_range(20, 32), randf_range(0.35, 0.6), Vector2(randf_range(-8, 8), -70), 0.2, true); if randf() < 0.3: puff(c + Vector2(0, -26), 0, Color(0.1, 0.08, 0.08, 0.4), 26, 1.8, Vector2(randf_range(4, 18), -58), 0.8)
	if rain:
		bolt_t -= dt
		if bolt_t <= 0: bolt_t = randf_range(5, 12); bolt = 1.0; Snd.play("boom", -14, 0.45)
func light() -> void:
	var B := base(); var red: bool = not o.has("early"); var fl := func(i): return 0.85 + sin(t * 13 + i * 5) * 0.1 + sin(t * 23.7 + i) * 0.08
	lamp.gun.position = B * (muzzle() + Vector2(10, 0)); lamp.gun.energy = 2.1 * recoil if recoil > 0.2 and rel <= 0 else 0.0
	lamp.house.position = B * Vector2(96, V.y * 0.42); lamp.house.energy = 1.15 * fl.call(3.0) + (0.5 if G.sf("lights") and G.X.pdef else 0.0)
	var f = props.filter(func(q): return q.k == "fire"); lamp.f0.energy = 1.9 * fl.call(0.0) if f.size() else 0.0
	if f.size(): lamp.f0.position = B * Vector2(f[0].x, lane_y(f[0].l) - 46)
	lamp.f1.energy = 1.1 * fl.call(1.0); lamp.f1.position = B * Vector2(400, lane_y(3.4)); lamp.rage.energy = 1.6 if rage_t > 0 else 0.0; lamp.rage.position = B * (me_pos() + Vector2(0, -40)); lamp.boom.energy = 0.0
	if booms.size(): var b = booms[-1]; lamp.boom.position = B * (b.p + Vector2(0, -26)); lamp.boom.energy = b.l * 6.5; lamp.boom.color = Color("#ff9a45") if not b.g else Color("#b8ff4a")
	lamp.moon.rotation = 0.7 * side; lamp.moon.color = Color("#93a0dc").lerp(Color("#dfe8ff"), bolt) if red else Color("#a8bcff").lerp(Color.WHITE, bolt); lamp.moon.energy = 0.5 + bolt * bolt * 1.3
func guards() -> Array: return [] if o.has("dream") else G.home().filter(func(p): return p.job == "guard" and not p.me).slice(0, 4)
func guard_pos(i: int) -> Vector2: return Vector2(84 - i % 2 * 26, lane_y(0.2 + i * 0.85))
func allies(dt: float) -> void:
	if swing > 0.3 or over: return
	var S = G.S; var A := alive().filter(func(z): return z.x < 385 and z.up <= 0); A.sort_custom(func(a, b): return a.x < b.x); gT -= dt; tT -= dt
	if A.is_empty(): return
	if gT <= 0:
		gT = 0.8; var i := 0
		for p in guards():
			if S.res.ammo >= 0.3: S.res.ammo -= 0.3; var z = A[mini(i, A.size() - 1)]; shots.append({"a": guard_pos(i) + Vector2(28, -44), "b": Vector2(z.x, lane_y(z.l) - 30 * zk(z)), "l": 0.06}); hurt(z, (3 + p.str * 0.7 + p.lvl * 1.6) * (1.4 if p.j == "Kampf" else 1.0) * (1 + G.card("dmg") * 0.15), "", 14); Snd.play("pistol", -12)
			i += 1
		if S.pets.has("hund") and A[0].x < 170: hurt(A[0], 7, "", 20)
	if tT <= 0 and G.sf("turret") and G.X.pdef and S.res.ammo > 0.1: tT = 0.28; S.res.ammo -= 0.1; var z = A[0]; shots.append({"a": Vector2(76, turret_y()), "b": Vector2(z.x, lane_y(z.l) - 30 * zk(z)), "l": 0.05}); hurt(z, G.sf("turret") * 3.0 * (1 + G.card("dmg") * 0.15), "", 8); Snd.play("mg", -14)
func turret_y() -> float: return V.y * 0.475 - 262
func done() -> void:
	visible = false; var S = G.S; var f: float = S.surf.door.hp / maxf(1, G.surf_max("door")); var st := 0 if S.ppl.is_empty() else 3 if intr == 0 and barr() >= door0 * 0.88 else 2 if intr == 0 and f > 0.4 else 1
	G.battle_done({"o": o, "kills": kills, "combo": best_combo, "stars": st, "boss": boss, "dead": dead})

# ---------- Zeichnen ----------
func base() -> Transform2D: var off := swing * swing * 420 * side; return Transform2D(0, Vector2(side, 1), 0, Vector2((0.0 if side > 0 else V.x) + off, 0))
func amb() -> Color: return (Color("#66525e") if not o.has("early") else Color("#525f78")).lerp(Color("#b8c4dc"), bolt * 0.5)
func fxa(ci: CanvasItem, i: int, p: Vector2, sz: float, rot: float, c: Color, B: Transform2D, sq := 1.0) -> void:
	ci.draw_set_transform_matrix(B * Transform2D(0, Vector2(1, sq), 0, p) * Transform2D(rot, Vector2.ZERO)); ci.draw_texture_rect_region(D.t("fxa"), Rect2(-sz / 2, -sz / 2, sz, sz), Rect2(i % 4 * 256 + 1, int(i / 4.0) * 256 + 1, 254, 254), c)
func d_bg(ci: CanvasItem) -> void:
	var H := V.y; var hz := H * 0.45; var red: bool = not o.has("early"); var g := D.t("glow"); var top := Color("#1a0a10") if red else Color("#080d18"); var low := Color("#b8432a") if red else Color("#33465c")
	if rain: low = low.lerp(Color("#4a3438") if red else Color("#2a3644"), 0.45)
	top = top.lerp(Color("#6a7290"), bolt * 0.5); low = low.lerp(Color("#a4a8c4"), bolt * 0.5); var mid := top.lerp(low, 0.42)
	for q in [[-60.0, hz * 0.5, top, mid], [hz * 0.5, hz + 4, mid, low]]: ci.draw_polygon(PackedVector2Array([Vector2(-60, q[0]), Vector2(V.x + 60, q[0]), Vector2(V.x + 60, q[1]), Vector2(-60, q[1])]), PackedColorArray([q[2], q[2], q[3], q[3]]))
	var px := swing * 60 * side; var mo := Vector2(V.x * (0.72 if side > 0 else 0.28), H * 0.19); var mc := Color("#ffc9a4") if red else Color("#e8ecff")
	for i in 30: var a := 0.25 + 0.25 * sin(G.clock * 1.5 + i * 2.1); ci.draw_rect(Rect2(fposmod(i * 97.3, V.x), fposmod(i * 53.9, hz * 0.6), 1.6, 1.6), Color(1, 0.9, 0.85, a if not rain else 0.0))
	ci.draw_texture_rect(g, Rect2(mo - Vector2(150, 150), Vector2(300, 300)), false, Color(mc, 0.4)); ci.draw_circle(mo, 34, mc, true, -1, true)
	for q in [[-11, -8, 8], [9, 6, 10], [-6, 14, 5], [13, -13, 5]]: ci.draw_circle(mo + Vector2(q[0], q[1]), q[2], Color(mc.darkened(0.2), 0.55), true, -1, true)
	var fg := D.t("fog")
	for i in 3: var w := 900.0 + i * 200; var x := -fposmod(G.clock * (7 + i * 5) + i * 300, w); var fc := Color(top.lerp(low, 0.3).darkened(0.35), 0.75 - i * 0.12); for k in 2: ci.draw_texture_rect(fg, Rect2(x + k * w - 40, hz * (0.12 + i * 0.2), w, 170), false, fc)
	ci.draw_texture_rect(D.t("s_city"), Rect2(-420 + px * 0.6, hz - 200, 1100, 200), false, low.darkened(0.42)); ci.draw_texture_rect(g, Rect2(-120, hz - 150, V.x + 240, 260), false, Color(1, 0.4, 0.15, 0.4 if red else 0.12))
	ci.draw_texture_rect(D.t("s_city"), Rect2(-300 + px, hz - 250, 1000, 250), false, Color("#33110f") if red else Color("#141d28")); ci.draw_texture_rect(D.t("s_citylit"), Rect2(-300 + px, hz - 250, 1000, 250), false, Color("#ff8a45", 0.55 + 0.08 * sin(G.clock * 9)))
	for i in 3:
		var fx0 := fposmod(60 + i * 150 + px, V.x + 120) - 40; var fy0 := hz - 40 - i % 2 * 34
		if red: ci.draw_texture_rect(g, Rect2(fx0 - 45, fy0 - 45, 90, 90), false, Color(1, 0.5, 0.15, 0.75 + 0.2 * sin(G.clock * 11 + i * 4)))
		for k in 7: var a := fposmod(G.clock * 0.12 + k / 7.0 + i * 0.3, 1.0); fxa(ci, 0, Vector2(fx0 + a * 60 + sin(a * 5 + i) * 10, fy0 - a * 210), 34 + a * 120, a * 2 + k, Color(0.07, 0.04, 0.05, 0.6 * sin(a * PI)), Transform2D())
	ci.draw_set_transform_matrix(Transform2D()); ci.draw_texture_rect(D.t("s_hills"), Rect2(-250 + px * 1.6, hz - 74, 900, 90), false, Color("#170a0a") if red else Color("#0c1315"))
	for i in 3: var x := fposmod(150 + i * 190 + px * 2.2, V.x + 260) - 130; var tk := 0.5 + (i % 2) * 0.22; ci.draw_texture_rect(D.t("p_tree"), Rect2(x, hz + 8 - 300 * tk, 150 * tk * (1 if i % 2 else -1), 300 * tk), false, Color(1, 1, 1, 0.95))
	if bolt > 0.55: # Blitz
		var q := Vector2(V.x * fposmod(bolt_t * 7.7, 1.0), -10); var rs := int(bolt_t * 100)
		for i in 9: rs = (rs * 1103 + 77) % 10007; var n := q + Vector2(rs % 60 - 30, hz / 9); ci.draw_line(q, n, Color(0.9, 0.94, 1, 0.9), 3.0 - i * 0.2, true); q = n
func d_main(ci: CanvasItem) -> void:
	var S = G.S; var H := V.y; var hz := H * 0.45; var B := base(); var am := amb(); var hq: bool = not G.META.get("lowfx", false)
	ci.draw_set_transform_matrix(B); ci.draw_texture_rect(D.lit("ground", 0.55 if rain else 0.08), Rect2(-60, hz, 540, H * 0.62), false, am * Color(0.92, 0.88, 0.88))
	for i in 5: ci.draw_line(Vector2(-60, hz + i * 2), Vector2(490, hz + i * 2), Color(0.06, 0.03, 0.03, 0.7 - i * 0.14), 2.2)
	var hy := hz + 20
	ci.draw_texture_rect(D.lit("p_car"), Rect2(268 if side > 0 else 236, hz - 34, 150, 64), false, am.darkened(0.25))
	ci.draw_set_transform_matrix(B * Transform2D(0, Vector2(1.42, 1.42), 0, Vector2(-422, hy))); D.spl(ci, "house1" if S.phase == "after" else "house0", 0, 0, am)
	if S.surf.door.hp > 0 or o.has("dream"): D.spl(ci, "door%d" % S.surf.door.l, 291, -66, am.lightened(0.25) if wall_hit > 0 else am)
	if G.sf("turret"): D.spl(ci, "turret", 330, -228, am); ci.draw_texture_rect(D.t("s_barrel"), Rect2(356 - maxf(0, tT - 0.18) * 40, -220, 40, 14), false, am)
	ci.draw_set_transform_matrix(B)
	for b in blood: var g := minf(1, 0.35 + b.t * 1.6); fxa(ci, b.i, b.p, b.r * 3.1 * g, b.a, Color(am.lightened(0.35) * b.get("c", Color.WHITE), 0.92), B, 0.36)
	ci.draw_set_transform_matrix(B); var order := []
	for l in 4:
		var y := lane_y(l) + 3; var k := lane_k(l) * 0.95
		for q in [["spikes", 104], ["wire", 230], ["fence", HX.fence - 8], ["efence", HX.efence - 6], ["wall", HX.wall - 8]]:
			if S.surf.has(q[0]): order.append({"y": y - 0.5, "s": q[0], "x": q[1], "k": k, "ok": S.surf[q[0]].get("hp", 1.0) > 0})
	for z in Z: order.append({"y": lane_y(z.l) + z.j * 0.3, "z": z})
	for q in props: if not q.has("gone"): order.append({"y": lane_y(q.l), "prop": q})
	var gs := guards()
	for i in gs.size(): order.append({"y": guard_pos(i).y, "p": gs[i], "at": guard_pos(i)})
	if S.ppl.size(): order.append({"y": me_pos().y, "p": S.ppl[0], "at": me_pos(), "me": 1})
	if S.pets.has("hund") and not o.has("dream"): order.append({"y": lane_y(2.6), "dog": 1})
	order.sort_custom(func(a, b): return a.y < b.y)
	if hq: # Schlagschatten vom Mond
		for e in order: if e.has("z") and e.z.die < 0 and e.z.up <= 0: var k := zk(e.z); D.zombie(ci, e.z.k, B * Transform2D(Vector2(-k, 0), Vector2(k * 0.55, k * -0.3 * -1), Vector2(e.z.x, e.y)) * Transform2D(0, Vector2(1, 1), 0, Vector2.ZERO), e.z.ph, e.z.atk, Color(0, 0, 0, 0.34), e.z.head, e.z.k != "tank" or e.z.helm > 0, e.z.s.duplicate())
	for e in order:
		if e.has("z"): d_z(ci, e.z, B, am)
		elif e.has("prop"):
			var k := lane_k(e.prop.l) * 0.62; ci.draw_set_transform_matrix(B); shadow(ci, Vector2(e.prop.x, e.y), 22); ci.draw_texture_rect(D.lit("p_" + e.prop.k, 0.3), Rect2(e.prop.x - 17 * k, e.y - 42 * k, 34 * k, 44 * k), false, am.lightened(0.12) if e.prop.hp > 1 else Color(1.5, 1.0, 0.8))
		elif e.has("s"):
			if not e.ok: continue
			ci.draw_set_transform_matrix(B); var n: String = e.s + str(S.surf[e.s].l) if e.s == "wall" else e.s; var s = D.spr[n]; var jx := randf_range(-2, 2) if wall_hit > 0 else 0.0; D.spl(ci, n, e.x - s[0] * e.k / 2 + s[2] * e.k + jx, e.y - s[1] * e.k + s[3] * e.k, am.lightened(0.2) if wall_hit > 0 else am, e.k)
		elif e.has("dog"): ci.draw_set_transform_matrix(B); ci.draw_texture_rect(D.t("s_dog"), Rect2(58, e.y - 44 - absf(sin(t * 5)) * 3, 62, 46), false, am)
		else:
			var me: bool = e.has("me"); var a = (aim - (e.at + Vector2(6, -45))).angle() if me else 0.12; var rc := recoil if me else 0.0; var ax := axe_t / 0.34 if me else 0.0; var at: Vector2 = e.at + Vector2(sin(ax * PI) * 46 - rc * 5, 0); var gn := gun if me else "mg" if G.S.guns.has("mg") else "pistol"
			if ax > 0: a = lerpf(1.1, -1.9, ax); gn = "axe"
			elif me and rel > 0: a = 0.75 + sin(t * 9) * 0.06
			ci.draw_set_transform_matrix(B); shadow(ci, at, 17); D.human(ci, e.p, B * Transform2D(0, Vector2(1.72, 1.72), 0, at), t * 2, false, am.lightened(0.2), a - rc * 0.16, gn)
	ci.draw_set_transform_matrix(B)
	for f in gibs: D.zp(ci, f.c, f.row, B * Transform2D(0, Vector2(-f.k, f.k) * 0.8, 0, f.p) * Transform2D(f.r, Vector2.ZERO), Vector2(18, 13), Color(am.lightened(0.15), minf(1, f.l)))
	ci.draw_set_transform_matrix(B)
	if lock > 0: ci.draw_rect(Rect2(0, hy - 96, 84, 98), Color(0.55, 0.85, 0.95, 0.25 + sin(t * 8) * 0.1))
	ci.draw_set_transform_matrix(Transform2D())
func shadow(ci: CanvasItem, p: Vector2, r: float) -> void: ci.draw_texture_rect(D.t("glow"), Rect2(p.x - r * 1.5, p.y - r * 0.4, r * 3, r * 0.8), false, Color(0, 0, 0, 0.7))
func d_z(ci: CanvasItem, z, B: Transform2D, am: Color) -> void:
	var y = lane_y(z.l) + z.j * 0.3; var k := zk(z); var c := am.lightened(0.1 + z.l * 0.04)
	if z.k == "bloat" and z.die > 2.9: return
	if z.fl > 0: c = Color(1.7, 1.35, 1.2)
	elif z.ch > 0: c = c.lerp(Color(2.2, 0.5, 0.3), 0.5 + 0.4 * sin(t * 30))
	elif z.k == "bloat": c = c.lerp(Color(1.3, 1.5, 0.6), 0.2 + 0.2 * sin(t * 6 + z.j))
	var p := Vector2(z.x, y - z.z)
	if z.die >= 0: c.a = clampf((3.0 - z.die) * 1.4, 0, 1)
	if z.die > 5: return
	ci.draw_set_transform_matrix(B); shadow(ci, Vector2(z.x, y), 13 * k)
	if z.up > 0: p.y += z.up * 50 * k; ci.draw_circle(Vector2(z.x, y), 20, Color("#1a0f0a")); if randf() < 0.4: sparks(z.x, y, Color("#7a5238"), 2)
	z.s.die = z.die; z.s.ch = z.ch; var sq := 1.0 + (0.05 * sin(t * 6 + z.j) if z.k == "bloat" else 0.0)
	D.zombie(ci, z.k, B * Transform2D(0, Vector2(-k * sq, k), 0, p), z.ph, z.atk, c, z.head, z.k != "tank" or z.helm > 0, z.s); ci.draw_set_transform_matrix(B)
## Schein von Lampen, Feuer, Schüssen (additiv)
func d_glow(ci: CanvasItem) -> void:
	var g := D.t("glow"); var B := base(); ci.draw_set_transform_matrix(B); ci.draw_texture_rect(g, Rect2(-60, V.y * 0.3, 260, 260), false, Color(1, 0.5, 0.2, 0.16))
	if G.sf("lights") and G.X.pdef:
		for i in 6: var u := i / 6.0 * 0.5; var y0 := lane_y(0) - 80; var y1 := lane_y(3) + 40; ci.draw_polygon(PackedVector2Array([Vector2(70, V.y * 0.36), Vector2(440, lerpf(y0, y1, u)), Vector2(440, lerpf(y1, y0, u))]), PackedColorArray([Color(1, 0.95, 0.75, 0.085), Color(1, 0.95, 0.75, 0.01), Color(1, 0.95, 0.75, 0.01)]))
	for q in props: if q.k == "fire": var r := 210 + sin(t * 17) * 12; ci.draw_texture_rect(g, Rect2(q.x - r / 2, lane_y(q.l) - 46 - r / 2, r, r), false, Color(1, 0.45, 0.12, 0.42))
	if recoil > 0.45 and rel <= 0 and axe_t <= 0:
		var m := muzzle(); var r := 100.0 if gun in ["shotgun", "sniper", "launcher"] else 66.0; ci.draw_texture_rect(g, Rect2(m - Vector2(r, r), Vector2(r, r) * 2), false, Color(1, 0.6, 0.25, 0.6)); fxa(ci, 5, m + (aim - m).normalized() * r * 0.2, r, randf() * TAU, Color.WHITE, B); ci.draw_set_transform_matrix(B)
	for s in shots: var a := minf(1, s.l * 14); ci.draw_line(s.a, s.b, Color(1, 0.55, 0.2, a * 0.35), s.get("w", 2.2) * 3.4, true); ci.draw_line(s.a, s.b, Color(1, 0.9, 0.65, a), s.get("w", 2.0) * 0.8, true)
	if axe_t > 0: var q := axe_t / 0.34; var c := me_pos() + Vector2(36, -50); ci.draw_arc(c, 78, lerpf(1.0, -1.5, q), lerpf(1.0, -1.5, q) - 1.1, 18, Color(1, 0.9, 0.8, q * 0.7), 16 * q, true)
	ci.draw_set_transform_matrix(Transform2D())
	for z in Z:
		if z.die < 0 and z.up <= 0 and z.head and z.s.has("eye") and not (z.k == "tank" and z.helm > 0): var e: Vector2 = z.s.eye; var r := 6.0 * zk(z); var ec := Color(1, 0.4, 0.12) if z.k != "zero" else Color(0.3, 0.8, 1); ci.draw_texture_rect(g, Rect2(e - Vector2(r, r), Vector2(r, r) * 2), false, Color(ec, 0.42)); ci.draw_circle(e, 1.1 * zk(z), Color(1, 0.85, 0.6, 0.9))
	for f in puffs: if f.a: fxa(ci, f.i, f.p, f.s, f.r, Color(f.c, minf(1, f.l / f.m * 1.6)), B)
	for b in booms:
		var q: float = 1 - b.l / 0.4; var r: float = b.r * (1.6 + q); ci.draw_set_transform_matrix(B); ci.draw_texture_rect(g, Rect2(b.p - Vector2(r, r), Vector2(r, r) * 2), false, Color(1, 0.55, 0.2, (1 - q) * 0.7) if not b.g else Color(0.5, 0.9, 0.2, 1 - q)); fxa(ci, 6, b.p, b.r * 2.4 * q, 0, Color(1, 1, 1, (1 - q) * 0.8), B, 0.45)
	ci.draw_set_transform_matrix(B)
	if G.sf("flame") and not alive().is_empty() and G.S.res.fuel > 0 and alive().any(func(z): return z.x < 190):
		for i in 12: fxa(ci, 1, Vector2(60 + i * 11 + randf() * 6, lane_y(1.6) - 40 - i * 1.2 + randf_range(-7, 7)), 30 + i * 4, randf() * TAU, Color(1, 0.8, 0.6, 0.6), B)
	ci.draw_set_transform_matrix(Transform2D())
	if flash > 0: ci.draw_rect(Rect2(-60, -60, V.x + 120, V.y + 120), Color(1, 0.8, 0.5, flash * 0.25))
## Rauch, Funken, Geschosse, Nebel, Regen und Gras vor der Szene
func d_front(ci: CanvasItem) -> void:
	var B := base(); var red: bool = not o.has("early")
	for f in puffs: if not f.a: fxa(ci, f.i, f.p, f.s, f.r, Color(f.c, f.c.a * minf(1, f.l / f.m * 1.5)), B)
	ci.draw_set_transform_matrix(B)
	for f in fx: ci.draw_line(f.p, f.p - f.v * 0.022, Color(f.c, minf(1, f.l * 3)), f.s, false)
	for f in shells: ci.draw_set_transform_matrix(B * Transform2D(f.r, f.p)); ci.draw_rect(Rect2(-4, -1.5, 8, 3), Color("#e8b850"))
	ci.draw_set_transform_matrix(B)
	if G.X.pdef and G.sf("efence"):
		for l in 4: ci.draw_line(Vector2(HX.efence - 14, lane_y(l) - 30 - randf() * 30), Vector2(HX.efence + 14, lane_y(l) - 30 - randf() * 30), Color(0.8, 1.3, 1.8), 1.8, true)
	for a in acid:
		var p := apos(a)
		if a.has("rock"): ci.draw_circle(p, 17, Color("#1a1210")); ci.draw_circle(p, 14.5, Color("#7d7068")); ci.draw_circle(p + Vector2(4, -4), 6, Color("#a3968c"))
		else: ci.draw_circle(p, 9, Color("#3c5210")); ci.draw_circle(p, 7, Color("#c4f050")); ci.draw_circle(p + Vector2(2, -2), 2.4, Color("#f8ffd0"))
		ci.draw_arc(p, 24 + sin(t * 12) * 2, t * 3, t * 3 + 4.6, 20, Color(0.5, 0.9, 1, 0.8), 2.5, true)
	for a in thrown: var p := apos(a); ci.draw_circle(p, 8, Color("#14160f")); ci.draw_circle(p, 6, Color("#5f7148"))
	ci.draw_set_transform_matrix(Transform2D())
	for z in Z:
		if z.die >= 0 or z.up > 0: continue
		var k := zk(z); var c: Vector2 = B * Vector2(z.x, lane_y(z.l) - z.z - (24 if z.s.crawl else 57) * k)
		if z.hp < z.max and not is_same(z, bossz): var w := 22 * k; ci.draw_rect(Rect2(c.x - w / 2 - 1.5, c.y - 1.5, w + 3, 7), Color("#140a08")); ci.draw_rect(Rect2(c.x - w / 2, c.y, w * maxf(0, z.hp / z.max), 4), Color("#ff5a3a"))
		if z.ch > 0: D.txt(ci, "!", c + Vector2(0, -2), 40, Color("#ff4a2a"), 1, D.F8, 9); var e: Vector2 = z.s.get("eye", c); ci.draw_arc(e, 16 + z.ch * 22, 0, TAU, 26, Color(0.5, 0.9, 1, 0.9), 3, true)
	var fg := D.t("fog")
	for i in 2: var w := 1000.0; var x := -fposmod(G.clock * (14 + i * 11) + i * 400, w); for k in 2: ci.draw_texture_rect(fg, Rect2(x + k * w, V.y * (0.4 + i * 0.12), w, 150 + i * 60), false, Color(0.62, 0.36, 0.3, 0.2) if red else Color(0.45, 0.55, 0.7, 0.2))
	if rain:
		for i in 60: var sp := 900 + i % 5 * 120; var q := Vector2(fposmod(i * 71.3 - G.clock * 130 + i * i, V.x + 60) - 30, fposmod(i * 137.7 + G.clock * sp, V.y + 60) - 30); ci.draw_line(q, q + Vector2(-3.4, 22), Color(0.8, 0.85, 1, 0.2 + bolt * 0.3), 1.3)
		for i in 14: var a := fposmod(G.clock * 2.4 + i * 0.37, 1.0); var q := Vector2(fposmod(i * 91.7 + floorf(G.clock * 2.4 + i * 0.37) * 61, V.x), V.y * 0.48 + fposmod(i * 53.3 + floorf(G.clock * 2.4 + i * 0.37) * 37, V.y * 0.3)); ci.draw_set_transform_matrix(Transform2D(0, Vector2(1, 0.35), 0, q)); ci.draw_arc(Vector2.ZERO, 2 + a * 9, 0, TAU, 10, Color(0.85, 0.88, 1, 0.35 * (1 - a)), 1.4)
		ci.draw_set_transform_matrix(Transform2D())
	var gy := V.y - 128
	for i in 3: ci.draw_texture_rect(D.t("p_grass"), Rect2(-70 + i * 180 - swing * 160 * side, gy - 30 - i % 2 * 12, 240, 60), false, Color(0.75, 0.7, 0.7))
	for i in 9: var a := fposmod(G.clock * (0.13 + i * 0.013) + i * 0.31, 1.0); ci.draw_circle(Vector2(fposmod(i * 67.0 + sin(G.clock + i) * 22 + a * 60, V.x), V.y * (0.8 - a * 0.6)), 1.3, Color(2.0, 0.9, 0.35, sin(a * PI) * (0.9 if red and not rain else 0.0)))
var _sb := {}
func box(ci: CanvasItem, r: Rect2, c: Color, rad := 9, bd = null) -> void:
	var key := "%s%d%s" % [c, rad, bd]
	if not _sb.has(key):
		var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(rad)
		if bd != null: s.border_color = bd; s.set_border_width_all(3)
		_sb[key] = s
	ci.draw_style_box(_sb[key], r)
func d_hud(ci: CanvasItem) -> void:
	ci.transform = transform.affine_inverse(); var S = G.S; var B := base(); var top: float = G.ui.inset_top if G.ui else 0.0; var cr := Color("#f3e9d3")
	for n in nums: D.txt(ci, n.t, B * n.p, n.s, Color(n.c, minf(1, n.l * 3)), 1, D.F8, 6)
	if firing >= 0 or gren_mode:
		var a := B * aim; var r := 15.0 + recoil * 9; var cc := Color("#ffd23f") if hitm > 0 else Color(1, 0.95, 0.85, 0.9)
		for i in 4: var d := Vector2.from_angle(i * PI / 2); ci.draw_line(a + d * r, a + d * (r + 9), cc, 2.6, true)
		if hitm > 0: for i in 4: var d := Vector2.from_angle(i * PI / 2 + PI / 4); ci.draw_line(a + d * 7, a + d * 15, Color.WHITE, 2.6, true)
		ci.draw_circle(a, 2.2, Color("#ff5a3a"))
	if hurt_t > 0: ci.draw_rect(Rect2(0, 0, V.x, V.y), Color(0.7, 0.05, 0.02, hurt_t * 0.4))
	box(ci, Rect2(10, top + 8, V.x - 20, 52), Color(0.09, 0.045, 0.03, 0.85)); var left := qz.size() + alive().size()
	for i in range(gi + 1, groups.size()): left += groups[i].q.size()
	D.txt(ci, "Noch %d Zombie%s" % [left, "" if left == 1 else "s"], Vector2(22, top + 41), 23, cr, 0, D.F8); var w := 118.0; var x := V.x - 26 - w; var mx: float = maxf(1, G.surf_max("door")); D.txt(ci, "Panzertür", Vector2(x, top + 29), 15, cr, 0, D.F5); D.txt(ci, "%d %%" % roundi(S.surf.door.hp / mx * 100), Vector2(x + w, top + 29), 15, cr, 2)
	box(ci, Rect2(x, top + 37, w, 11), Color("#3a1c12"), 5); box(ci, Rect2(x, top + 37, maxf(10, w * minf(1, S.surf.door.hp / mx)), 11), Color("#8fd8e8") if lock > 0 else Color("#efb45a"), 5)
	if bossz != null and bossz.die < 0: # Lebensbalken für den Koloss
		box(ci, Rect2(10, top + 66, V.x - 110, 36), Color(0.09, 0.045, 0.03, 0.85)); D.txt(ci, bossz.T.n, Vector2(22, top + 82), 15, cr, 0, D.F8); box(ci, Rect2(22, top + 87, V.x - 134, 9), Color("#3a1c12"), 4); box(ci, Rect2(22, top + 87, maxf(8, (V.x - 134) * bossz.hp / bossz.max), 9), Color("#e0402a"), 4)
	if combo >= 3: var s := 34 + int(maxf(0, combo_t - 2.3) * 40); D.txt(ci, "%dx" % combo, Vector2(V.x - 22, top + 108), s, Color("#ffd23f"), 2, D.F8, 8); box(ci, Rect2(V.x - 82, top + 116, 60 * maxf(0, combo_t / 2.6), 5), Color("#ffd23f"), 2)
	if ban_t > 0: D.txt(ci, banner, Vector2(V.x / 2, V.y * 0.27), 33, Color(1, 0.93, 0.78, minf(1, ban_t * 3)), 1, D.F8, 10, V.x)
	var bot: float = V.y - (G.ui.inset_bot if G.ui else 0.0); btn = {}; var bw := (V.x - 20 - 24) / 5.0; var y := bot - 84; var i := 0
	for k in D.WEAPONS:
		var r := Rect2(10 + i * (bw + 6), y, bw, 74); btn[k] = r; var has: bool = S.guns.has(k) or (o.has("dream") and k == "shotgun"); var on = k == gun; box(ci, r, Color("#f2e7d0") if on else Color(0.17, 0.095, 0.06, 0.95), 11); var c := Color("#2a170b") if on else cr if has else Color(0.6, 0.5, 0.42, 0.7); D.icon(ci, D.WEAPONS[k].ic, Rect2(r.position + Vector2(bw / 2 - 17, 5), Vector2(34, 34)), c)
		D.txt(ci, ("Lädt" if rel > 0 and on else "%d" % mag[k]) if has else "Gesperrt", r.position + Vector2(bw / 2, 60), 20 if has else 13, c, 1, D.F8)
		if on and rel > 0: # Nachladebalken mit hellem Trefferfeld
			var bx := Rect2(10, y - 78, V.x - 20, 14); var q := clampf(1 - rel / relm, 0, 1); box(ci, bx, Color(0.09, 0.045, 0.03, 0.92), 7)
			if not rtry: box(ci, Rect2(bx.position.x + bx.size.x * PERF.x, bx.position.y + 2, bx.size.x * (PERF.y - PERF.x), 10), Color("#ffd23f"), 5)
			ci.draw_rect(Rect2(bx.position.x + 4 + (bx.size.x - 12) * q, bx.position.y - 3, 5, 20), Color.WHITE if not rtry else Color("#ff6a4a")); D.txt(ci, "Im gelben Feld noch mal auf die Waffe tippen" if not rtry else "Verpasst", Vector2(V.x / 2, bx.position.y - 9), 16, cr, 1, D.F7, 6)
		elif has and pb.get(k): box(ci, Rect2(r.position + Vector2(8, 65), Vector2(bw - 16, 5)), Color("#ffb02a"), 2)
		i += 1
	var L := [["axe", "", "Axt", axe_cd <= 0, 1 - axe_cd / 3.2], ["gren", "gren", "Granate %d" % S.stock.grenades, S.stock.grenades > 0, 1.0], ["mine", "mine", "Mine %d" % S.stock.mines, S.stock.mines > 0, 1.0], ["lock", "lock", "Noch %d s" % ceili(lock_cd) if lock_cd > 0 else "Verriegeln", lock_cd <= 0 and S.bat >= 10, 1.0], ["rage", "skull", "Wut", rage >= 100 or rage_t > 0, rage / 100]]
	i = 0
	for q in L:
		var r := Rect2(10 + i * (bw + 6), y - 60, bw, 54); btn[q[0]] = r; var on: bool = q[0] == "gren" and gren_mode or q[0] == "rage" and q[3]; var c := Color("#2a170b") if on else cr if q[3] else Color(0.6, 0.5, 0.42, 0.75); box(ci, r, Color("#f2e7d0") if q[0] == "gren" and on else Color("#ff7a2a") if on and sin(G.clock * 9) > -0.3 else Color("#e0602a") if on else Color(0.17, 0.095, 0.06, 0.9), 11)
		if q[4] < 1 and not on: box(ci, Rect2(r.position + Vector2(7, 46), Vector2(maxf(4, (bw - 14) * q[4]), 4)), Color("#ff7a2a") if q[0] == "rage" else Color("#efb45a"), 2)
		if q[1] == "": ci.draw_texture_rect_region(D.t("guns"), Rect2(r.position + Vector2(bw / 2 - 24, 5), Vector2(48, 20)), Rect2(0, 600, 320, 120), Color(1.5, 1.4, 1.3, 1.0 if q[3] else 0.5))
		else: D.icon(ci, q[1], Rect2(r.position + Vector2(bw / 2 - 12, 4), Vector2(24, 24)), c)
		D.txt(ci, q[2], r.position + Vector2(bw / 2, 42), 14, c, 1); i += 1
	var am := "Munition %s" % G.fmt(S.res.ammo) if D.WEAPONS[gun].ammo > 0 and not o.has("dream") else "Unbegrenzte Munition"; D.txt(ci, am, Vector2(14, y - 68), 16, cr if rel <= 0 else Color(1, 1, 1, 0), 0, D.F7, 6 if rel <= 0 else 0)
	if tip_t > 0: D.txt(ci, tip, Vector2(V.x / 2, V.y * 0.32), 19, Color(1, 0.89, 0.63, minf(1, tip_t * 2)), 1, D.F7, 7, V.x)
	if o.has("dream") and t < 9: D.txt(ci, "Tippe auf die Zombies! Ziele auf den Kopf.", Vector2(V.x / 2, V.y * 0.32), 19, Color("#ffe2a0"), 1, D.F7, 7, V.x)
## Haltbarkeit aller Barrikaden zusammen (für die Sterne)
func barr() -> float:
	var h := 0.0
	for k in ["door", "fence", "wall", "efence"]:
		if G.S.surf.has(k): h += G.S.surf[k].hp
	return maxf(1, h)
