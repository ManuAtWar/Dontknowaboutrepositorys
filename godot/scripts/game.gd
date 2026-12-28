extends Node
## Spielzustand und Simulation. S wird gespeichert, X ist daraus abgeleitet.
const COLS := 9; const ROWS := 40; const CW := 72.0; const CH := 64.0; const WW := 648.0
const NB := [[1, 0], [-1, 0], [0, 1], [0, -1]]
var S := {}; var X := {}
var META := {"pts": 0, "boons": {}, "ach": {}, "runs": 0, "best": 0, "mute": false, "vib": true, "relics": {}, "pages": {}, "stars": 0}
var ui; var world; var battle
var queue := []; var modal = null
var paused := false; var ff := false; var over := false; var demo := true; var in_battle := false; var silent := false
var seq = null; var clock := 0.0; var pid := 1; var PC := {}
@onready var C = D.CONFIG

func _ready() -> void:
	silent = DisplayServer.get_name() == "headless"
	var m = read("user://meta.save")
	if m is Dictionary: META.merge(m, true)

# ---------- Hilfen ----------
func rnd(a: float, b: float) -> float: return randf_range(a, b)
func ri(a: int, b: int) -> int: return randi_range(a, b)
func pick(a: Array) -> Variant: return a.pick_random() if a.size() else null
func chance(p: float) -> bool: return randf() < p
func read(p: String) -> Variant:
	if not FileAccess.file_exists(p): return null
	var f := FileAccess.open(p, FileAccess.READ); return f.get_var() if f else null
func write(p: String, v) -> void:
	var f := FileAccess.open(p + ".tmp", FileAccess.WRITE)
	if f == null: return
	f.store_var(v); f.close(); DirAccess.rename_absolute(p + ".tmp", p)
func save_meta() -> void: write("user://meta.save", META)
func slot_path(i: int) -> String: return "user://slot%d.save" % i
func save() -> void:
	if S.is_empty() or demo or in_battle or seq != null or over: return
	S.pid = pid; write(slot_path(S.slot), S)
func load_slot(i: int) -> bool:
	var d = read(slot_path(i))
	if not d is Dictionary: return false
	S = d; pid = S.pid; PC = {}; demo = false; over = false; in_battle = false; seq = null; queue = []; modal = null; refresh(); return true
func drop_slot(i: int) -> void: DirAccess.remove_absolute(slot_path(i))
func idx(c: int, r: int) -> int: return r * COLS + c
func cell(c: int, r: int) -> Variant: return null if c < 0 or r < 0 or c >= COLS or r >= ROWS else S.cells[r * COLS + c]
func cx(c: int) -> float: return c * CW + CW / 2
func fy(r: int) -> float: return (r + 1) * CH - 7
func layer_of(r: int) -> int:
	for i in D.LAYERS.size():
		if r <= D.LAYERS[i].to: return i
	return 5
func fl(k: String) -> bool: return bool(S.flags.get(k, 0))
func has(k: String) -> bool: return S.tech.has(k)
func card(k: String) -> int: return S.cards.get(k, 0)
func relic_mul() -> float: return 1 + META.relics.size() * 0.02
func fmt(n) -> String:
	n = floori(n + 0.000001); return ("%.1fk" % (n / 1000.0)).replace(".", ",") if n >= 10000 else str(n)
func num(v: float) -> String: return ("%.1f" % v).replace(".", ",")

# ---------- Neues Spiel ----------
func make_world() -> Array:
	var a := []
	for r in ROWS:
		for c in COLS: a.append({"c": c, "r": r, "hp": float(D.LAYERS[layer_of(r)].hp), "d": 0, "m": 0, "s": 0, "g": 0, "f": "", "o": null, "k": ""})
	var free := func(r0: int, r1: int):
		for i in 90:
			var x = a[idx(ri(0, 8), ri(r0, r1))]
			if x.f == "" and not (x.c == 4 and x.r < 4): return x
		return a[idx(0, r1)]
	var put := func(f: String, n: int, r0: int, r1: int):
		for i in n: free.call(r0, r1).f = f
	for q in [["iron", 7, 2, 18], ["iron", 6, 19, 34], ["copper", 8, 3, 26], ["coal", 8, 3, 24], ["crystal", 4, 12, 20], ["crystal", 12, 24, 39], ["fossil", 4, 6, 26], ["chest", 5, 3, 30], ["water", 2, 7, 14], ["water", 2, 18, 30], ["gas", 5, 8, 36], ["bomb", 3, 5, 16], ["rats", 4, 3, 20], ["relic", 1, 3, 6], ["relic", 2, 8, 18], ["relic", 2, 20, 38], ["page", 1, 3, 7], ["page", 2, 9, 20], ["page", 1, 22, 36]]: put.call(q[0], q[1], q[2], q[3])
	for q in [["metro", 1, 2, 13, 16], ["sewer", 5, 7, 8, 10], ["ww2", 1, 7, 17, 19], ["cave", 2, 6, 22, 25], ["lab", 2, 6, 31, 31]]: a[idx(ri(q[1], q[2]), ri(q[3], q[4]))].f = q[0]
	var z = a[idx(4, 0)]; z.d = 1; z.hp = 0.0; z.s = 1
	a[idx(4, 1)].f = ""; a[idx(4, 2)].f = "chest"; a[idx(3, 1)].f = ""; a[idx(5, 1)].f = ""
	return a

func person(o := {}) -> Dictionary:
	var used := []
	if S.has("ppl"): used = S.ppl.map(func(p): return p.n)
	var names: Array = D.NAMES.filter(func(n): return not used.has(n))
	var p := {"id": pid, "n": pick(names if names.size() else D.NAMES), "j": pick(D.JOBS), "st": pick(D.STRONG), "wk": pick(D.WEAK), "story": pick(D.STORY), "lvl": 1, "xp": 0.0, "str": ri(3, 7), "food": 90.0, "water": 90.0, "sleep": 90.0, "hp": 100.0, "moral": 65.0, "calm": 75.0, "room": -1, "job": "", "man": 0, "sick": 0, "bite": 0.0, "known": 0, "away": 0, "jail": 0, "grief": 0.0, "me": 0, "sec": "verrat" if chance(0.14) else pick(["", "", "schatz", "talent"]), "look": [ri(0, 4), ri(0, 5), ri(0, 6), ri(0, 2)], "x": cx(4), "y": fy(0), "at": 4, "ph": randf() * 9}
	pid += 1; p.merge(o, true); return p

func new_game(slot: int, ch: String, diff: String) -> void:
	pid = 1; S = {}; PC = {}
	var b = META.boons; var r: Dictionary = C.start.duplicate()
	for k in r: r[k] = float(r[k])
	r.money = r.money * C.diff[diff].money + b.get("geld", 0) * 250; r.mat += b.get("mat", 0) * 25; r.food += b.get("vorrat", 0) * 12; r.water += b.get("vorrat", 0) * 12
	if ch == "bau": r.money -= 200
	if ch == "soldat": r.ammo = 50.0
	if ch == "prepper":
		for k in ["food", "water", "med", "fuel"]: r[k] *= 2
	S = {"v": 1, "slot": slot, "ch": ch, "diff": diff, "day": 1, "h": 7.0, "phase": "prep", "outbreak": C.outbreakDay + ri(-2, 2), "spd": 1, "energy": 0.0, "res": r, "bat": 8.0, "sus": 18.0 if ch == "soldat" else 0.0, "dirt": 0, "bags": 0, "tool": 0, "lift": 0, "charges": 0, "noise": 0.0,
		"cells": make_world(), "surf": {"door": {"l": 1, "hp": float(D.SURF.door.hp)}}, "stock": {"mines": 0, "grenades": 0}, "ppl": [], "tech": {}, "rp": b.get("wissen", 0) * 4.0, "deco": {}, "loan": 0, "exps": [], "car": 0, "pets": {}, "weather": "klar", "wind": 0.5, "quiet": 0,
		"prio": ["Versorgung", "Verteidigung", "Technik", "Leben"], "rel": {}, "rivals": [{"n": "Nordstern", "rel": 40, "k": "freundlich", "day": 0, "gd": 0}, {"n": "Die Eisernen", "rel": -20, "k": "aggressiv", "day": 0, "gd": 0}, {"n": "Kolonie 7", "rel": 10, "k": "vorsichtig", "day": 0, "gd": 0}],
		"flags": {}, "log": [], "stats": {"dug": 0, "kills": 0, "lost": 0, "boss": 0, "nights": 0, "heads": 0, "combo": 0}, "cands": [], "candd": 0, "tut": 0, "goal": 0, "tips": {}, "auto": 1, "won": 0, "evac": 0, "last": {}, "cards": {}, "guns": {"pistol": 1}, "gun": "pistol", "stars": 0}
	S.energy = float(max_energy())
	S.ppl.append(person({"me": 1, "n": "Du", "j": D.CHARS[ch].j, "str": 9 if ch == "soldat" else 3 if ch == "elektro" else 6, "sec": "", "look": [1, 1, 0, 0], "shirt": D.CHARS[ch].c}))
	demo = false; over = false; in_battle = false; seq = null; queue = []; modal = null; refresh()
func max_energy() -> int: return C.energy + META.boons.get("kraft", 0) * 4 + (card("energy") * 6 if S.has("cards") else 0)

# ---------- Abgeleitete Werte ----------
func lvl_of(t: String) -> int: return X.lv.get(t, 0)
func sf(k: String) -> int:
	var s = S.surf.get(k); return 0 if s == null or s.get("hp", 1.0) <= 0 else s.l
func home() -> Array: return S.ppl.filter(func(p): return p.hp > 0 and not p.away)
func near_dug(c: int, r: int) -> bool:
	for n in NB:
		var q = cell(c + n[0], r + n[1])
		if q != null and q.d: return true
	return false
func next_to(q, f: Callable) -> bool:
	for n in NB:
		var z = cell(q.c + n[0], q.r + n[1])
		if z != null and f.call(z): return true
	return false
func run_len(q) -> int:
	var n := 1
	for s in [1, -1]:
		var c: int = q.c + s
		while c >= 0 and c < COLS:
			var z = cell(c, q.r)
			if z.o and z.o.t == q.o.t: n += 1; c += s
			else: break
	return n
func refresh() -> void:
	var R: Array = S.cells.filter(func(q): return q.o != null); var lv := {}; var deep := 0
	for q in R:
		if q.o.hp > 0: lv[q.o.t] = lv.get(q.o.t, 0) + q.o.l
	for q in S.cells:
		if q.d: deep = maxi(deep, q.r)
	var cap: float = C.capBase + lv.get("store", 0) * C.capStore
	if has("s5"): cap *= 1.5
	X = {"rooms": R, "lv": lv, "cap": cap, "foodCap": cap + lv.get("cold", 0) * 120, "batCap": (C.batBase + lv.get("battery", 0) * C.batRoom) * (1.5 if has("e3") else 1.0), "beds": lv.get("sleep", 0) * 2, "air": C.airBase + lv.get("air", 0) * 4, "deep": deep, "gen": 0.0, "want": 0.0, "dark": 0, "pdef": false, "grid": 0.0}
	power(0)
	if world: world.dirty = true
func cap_of(k: String) -> float: return 1e9 if k == "money" or k == "crystal" else X.foodCap if k == "food" else X.cap
func add(k: String, n: float) -> void:
	if k == "rp": S.rp += n; return
	if k == "grenades" or k == "mines": S.stock[k] += int(n); return
	S.res[k] = maxf(0, S.res[k] + n) if n < 0 else maxf(S.res[k], minf(S.res[k] + n, cap_of(k)))
func gain(o: Dictionary) -> void:
	for k in o: add(k, o[k])
func can(c) -> bool:
	if c == null: return true
	for k in c:
		if S.res.get(k, 0) < c[k]: return false
	return true
func pay(c) -> bool:
	if not can(c): return false
	if c != null:
		for k in c: S.res[k] -= c[k]
	return true
func late(c: Dictionary) -> Dictionary:
	if S.phase == "prep" or not c.has("money"): return c
	var o := c.duplicate(); o.mat = roundi(c.get("mat", 0) + c.money * 0.05); o.erase("money"); return o
func room_cost(t: String, l: int) -> Dictionary:
	var f := 1.0 if l == 0 else pow(1.55, l) * 0.9; var d = D.ROOMS[t]
	if S.ch == "elektro" and d.c == "Energie": f *= 0.65
	if S.ch == "call": f *= 1.12
	var o := {"mat": roundi(d.t * f)}
	if S.phase == "prep": o["money"] = roundi(d.m * f / 5) * 5
	else: o.mat = roundi(d.t * f * 1.5 + d.m * f * 0.06)
	if l >= 3: o["crystal"] = l * 2 - 4
	return o
func surf_cost(k: String) -> Dictionary:
	var d = D.SURF[k]; var f := pow(1.55, 0 if d.has("stock") else S.surf[k].l if S.surf.has(k) else 0)
	if S.ch == "call": f *= 1.12
	var o := {"mat": roundi(d.t * f)}
	if S.phase == "prep": o["money"] = roundi(d.m * f / 5) * 5
	else:
		o.mat = roundi(d.t * f * 1.3 + d.m * f * 0.06)
		if d.has("stock"): o["ammo"] = 6
	return o
func gun_cost(k: String) -> Dictionary:
	var l: int = S.guns.get(k, 0)
	if l == 0: return late(D.WEAPONS[k].cost)
	var f := pow(1.6, l - 1); var o := {"money": roundi(160 * f / 5) * 5, "mat": roundi(18 * f)}
	if l >= 3: o["crystal"] = l * 2 - 4
	return late(o)
func surf_max(k: String) -> float:
	if not S.surf.has(k): return 0.0
	return round(D.SURF[k].hp * S.surf[k].l * (1.4 if has("v5") else 1.0) * (1 + card("door") * 0.2) * (1 + lvl_of("lock") * 0.08 if k == "door" else 1.0))
func rep_cost(k: String) -> int: return ceili((1 - S.surf[k].hp / surf_max(k)) * D.SURF[k].t * S.surf[k].l * 0.4)
func price(k: String) -> float: return maxf(1, C.price[k] * (1 + S.day * C.priceRise) * (1.5 if S.day >= 20 else 1.0) * (0.8 if S.ch == "call" else 1.0))
func daylight() -> float:
	var h := fmod(S.h, 24); return sin((h - 7) / 12 * PI) if h > 7 and h < 19 else 0.0
func season() -> String: return "Herbst" if S.day < 20 else "Winter" if S.day < 50 else "Frühling" if S.day < 80 else "Sommer"
func eff(p, job) -> float: return (0.55 + p.lvl * 0.15) * (0.5 + p.moral / 130.0) * (1.5 if p.j == job else 1.0) * (0.5 if p.sick else 1.0) * (1.1 if p.st == "geschickt" else 1.0)
func staff(q) -> Array:
	var i := idx(q.c, q.r); return S.ppl.filter(func(p): return p.room == i and p.hp > 0 and not p.away and not p.jail)
func staff_of(t: String) -> int:
	var n := 0
	for q in X.rooms:
		if q.o.t == t: n += staff(q).size()
	return n
func work_pay() -> int: return roundi(C.workPay * (1 + S.day * 0.02) * (0.6 if S.day >= 24 else 1.0))
func rec_chance() -> int: return clampi(25 + S.day * 2 + (30 if S.ch == "call" else 0) - (20 if S.ch == "prepper" else 0) + (15 if S.day >= 20 else 0), 5, 95)
func night() -> int: return S.day - S.outbreak

# ---------- Strom ----------
func gen_of(q) -> float:
	var t: String = q.o.t; var d = D.ROOMS[t]
	if not d.has("gen") or q.o.off or q.o.hp <= 0: return 0.0
	var st := staff(q); var g: float = d.gen * q.o.l
	if t == "bike":
		var s := 0.0
		for p in st: s += 2.2 * eff(p, "Graben")
		g = q.o.l * 0.5 + s * (1 + q.o.l * 0.15)
	if t == "diesel" and S.res.fuel <= 0: return 0.0
	if t == "bio": g = minf(g, 1 + home().size() * 1.4)
	if st.size() and t != "bike": g *= 1.15
	return g * (1 + 0.12 * (run_len(q) - 1))
func power(dt: float) -> void:
	var gen := 0.0
	for q in X.rooms: gen += gen_of(q)
	gen += sf("solar") * 3 * daylight() * (1.0 if S.weather == "klar" else 0.4) * (0.6 if season() == "Winter" else 1.0) + sf("wind") * 4 * S.wind
	X.grid = float(C.grid) if S.phase == "prep" else 0.0
	gen *= 1 + (0.1 if has("e1") else 0.0) + (0.25 if has("e6") else 0.0) + card("gen") * 0.15; gen += X.grid
	var f := 0.8 if has("e2") else 1.0; var avail: float = gen * dt + S.bat if dt else 1e9 if S.bat > 0.5 else gen; var used := 0.0; var want := 0.0; var dark := 0
	var L: Array = X.rooms.filter(func(q): return D.ROOMS[q.o.t].get("use", 0) > 0)
	L.sort_custom(func(a, b): return S.prio.find(D.ROOMS[a.o.t].c) * 100 + a.r < S.prio.find(D.ROOMS[b.o.t].c) * 100 + b.r)
	var df: bool = S.prio.find("Verteidigung") < S.prio.find("Leben"); var dn := (sf("turret") * 0.6 + sf("efence") * 0.5 + sf("lights") * 0.3) * f
	for pass_i in 3:
		if pass_i == 1:
			for q in L:
				var o = q.o; var was = o.p
				if o.off or o.hp <= 0 or S.quiet: o.p = 0
				else:
					var n: float = D.ROOMS[o.t].use * (1 + (o.l - 1) * 0.45) * f; want += n; var e := n * (dt if dt else 1.0)
					if avail >= e: avail -= e; used += e; o.p = 1
					else: o.p = 0; dark += 1
				if was != o.p and world: world.dirty = true
		elif (pass_i == 0) == df:
			X.pdef = false
			if not S.quiet:
				want += dn; var e := dn * (dt if dt else 1.0)
				if avail >= e: avail -= e; used += e; X.pdef = true
	if dt: S.bat = clampf(S.bat + gen * dt - used, 0, X.batCap)
	X.gen = gen; X.want = want; X.dark = dark
func on(q) -> bool: return q.o.hp > 0 and not q.o.off and (bool(q.o.p) if D.ROOMS[q.o.t].get("use", 0) > 0 else not S.quiet or q.o.t != "diesel")
func on_lvl(t: String) -> int:
	var n := 0
	for q in X.rooms:
		if q.o.t == t and on(q): n += q.o.l
	return n

# ---------- Meldungen ----------
const DU := {"hat": "hast", "ist": "bist", "wird": "wirst", "wurde": "wurdest", "kommt": "kommst", "steht": "stehst", "schleppt": "schleppst", "wirkt": "wirkst", "meldet sich": "meldest dich", "flüstert": "flüsterst", "hört": "hörst", "bekommt": "bekommst", "löst": "löst"}
func gr(t: String) -> String:
	if t.contains("Du "):
		for k in DU: t = t.replace("Du " + k + " ", "Du " + DU[k] + " ")
	return t
func say(t: String, bad := false) -> void:
	t = gr(t); S.log.push_front({"d": S.day, "h": int(S.h) % 24, "t": t, "b": bad})
	if S.log.size() > 40: S.log.pop_back()
	if ui: ui.ticker(t, bad)
func toast(t: String) -> void:
	if ui and not demo: ui.toast(gr(t))
func ach(id: String) -> void:
	if demo or META.ach.has(id): return
	META.ach[id] = 1; META.pts += 3; save_meta(); toast("Erfolg: %s (+3 Punkte)" % D.ACH[id][0]); Snd.play("win")
func ask(o: Dictionary) -> void:
	o.x = gr(o.x); queue.append(o); next_modal()
func next_modal() -> void:
	if modal != null or queue.is_empty() or in_battle: return
	modal = queue.pop_front(); ff = false
	if ui: ui.render_modal()
func modal_pick(i: int) -> void:
	var m = modal
	if m == null: return
	var o = m.o[i]
	if not pay(o.get("c")): return
	modal = null; var r = null
	if o.has("f"): r = o.f.call()
	if r is String and r != "": queue.push_front({"t": m.t, "x": gr(r), "o": [{"t": "Weiter"}]})
	if not S.is_empty() and not demo:
		S.sus = clampf(S.sus, 0, 100)
		for p in S.ppl: p.moral = clampf(p.moral, 0, 100); p.calm = clampf(p.calm, 0, 100); p.hp = minf(100, p.hp)
		refresh()
	if ui: ui.render_modal(); ui.changed()
	next_modal()
func shake(n: float) -> void:
	if world: world.shake = maxf(world.shake, n)
func burst(x: float, y: float, n: int, c, v: float) -> void:
	if world: world.burst(x, y, n, Color(c), v)
func pop(x: float, y: float, t: String, c = "#f3e9d3") -> void:
	if world: world.pop(x, y, t, Color(c))

# ---------- Graben ----------
func dig_power(r: int) -> float: return D.TOOLS[S.tool].p * (1.5 if S.ch == "bau" else 0.8 if S.ch == "arzt" else 1.0) * (1.3 if has("g1") else 1.0) * (1.6 if has("g6") and r >= 20 else 1.0) * (1 + card("dig") * 0.25)
func dig_cost(r: int) -> float: return maxf(0.5, 1 + r * 0.035 * D.LIFTS[S.lift].f)
func dirt_cap() -> int: return C.dirtCap + S.lift * 8
func hit(q, pw: float, auto := false) -> bool:
	if q.d or not near_dug(q.c, q.r): return false
	if S.dirt >= dirt_cap():
		if not auto: dirt_ask(); Snd.buzz(30)
		return false
	var k := layer_of(q.r); var x := cx(q.c); var y: float = q.r * CH + CH / 2
	if not auto:
		if S.energy < dig_cost(q.r): toast("Keine Energie mehr. Beende den Tag."); Snd.play("no"); return false
		S.energy -= dig_cost(q.r)
		if chance(0.1): pw *= 3; pop(x, y - 10, "Volltreffer!", "#ffd27a"); Snd.play("crit"); shake(6); burst(x, y, 10, "#ffd27a", 170)
	q.hp -= pw; burst(x, y, 3 if auto else 8, D.LAYERS[k].c[1], 90)
	if not auto: shake(2); Snd.play("dig%d" % mini(2, int(k / 2.0))); Snd.buzz(8)
	if S.phase == "prep": S.sus = clampf(S.sus + D.TOOLS[S.tool].noise * 0.12, 0, 100)
	if q.hp <= 0: open(q)
	if world: world.dirty = true
	return true
func open(q) -> void:
	q.d = 1; q.hp = 0.0; q.m = 0; S.dirt += 1; S.stats.dug += 1; burst(cx(q.c), q.r * CH + 32, 18, D.LAYERS[layer_of(q.r)].c[1], 140); Snd.play("break")
	var f: String = q.f; q.f = ""; X.deep = maxi(X.deep, q.r)
	if world: world.dirty = true
	if S.stats.dug >= 30: ach("dig10")
	if q.r >= 28:
		ach("deep")
		if not fl("knock") and S.cells.any(func(z): return z.f == "lab"): S.flags["knock"] = 1; ask({"t": "Klopfen", "x": "Aus der Tiefe kommt ein dumpfes Klopfen. Drei Schläge. Pause. Drei Schläge. Etwas unter dir weiß, dass du gräbst.", "o": [{"t": "Weitergraben"}]})
	if f != "": found(q, f)
func open_row(q, n: int, mark: String) -> void:
	for i in n:
		for s in [1, -1]:
			var z = cell(q.c + i * s, q.r)
			if z != null and z.f == "": z.d = 1; z.hp = 0.0; z.s = 1; z.k = mark
func found(q, f: String) -> void:
	var F = D.FINDS[f]; var x := cx(q.c); var y: float = q.r * CH + 20
	if F.has("r"):
		gain(F.r); var L := []
		for k in F.r: L.append("+%d %s" % [F.r[k], "€" if k == "money" else D.RES[k]])
		pop(x, y, "%s +%d" % [F.n, F.r.values()[0]], "#e8dcc0" if f == "coal" else F.c); Snd.play("find"); burst(x, y, 16, F.c, 150); say("%s gefunden: %s" % [F.n, ", ".join(L)])
	match f:
		"relic":
			var i = META.relics.size(); Snd.play("find"); burst(x, y, 24, "#ffd27a", 170)
			if i >= D.RELICS.size(): S.res.money += 300; say("Noch ein Relikt. Ein Sammler zahlt 300 €.")
			else: META.relics[i] = 1; META.pts += 2; save_meta(); ask({"t": D.RELICS[i][0], "x": D.RELICS[i][1] + "\n\nRelikt %d von %d. Jedes gibt dir für immer +2 %% Schaden und +2 %% Produktion, auch in späteren Durchläufen." % [i + 1, D.RELICS.size()], "ic": "relic", "o": [{"t": "Einstecken"}]})
		"page":
			var i = META.pages.size(); Snd.play("find")
			if i >= D.PAGES.size(): S.rp += 3; say("Eine Seite, die du schon kennst. +3 Forschung.")
			else: META.pages[i] = 1; S.rp += 3; save_meta(); ask({"t": "Tagebuch, Seite %d von %d" % [i + 1, D.PAGES.size()], "x": D.PAGES[i] + "\n\n+3 Forschung.", "ic": "book", "o": [{"t": "Weitergraben"}]})
		"water":
			q.g = 1; add("water", 25)
			for n in NB:
				var z = cell(q.c + n[0], q.r + n[1])
				if z != null and z.o: z.o.hp = maxf(0, z.o.hp - 35)
			say("Wassereinbruch! Hier sprudelt Grundwasser. Turbine und Filter lohnen sich hier.", true); Snd.play("water"); burst(x, y, 24, "#5fb4c9", 150)
		"gas":
			var H := home()
			if lvl_of("air"): say("Gasblase angebohrt. Der Luftfilter hat sie abgesaugt."); add("fuel", 6)
			elif H.size(): H[0].hp = maxf(5, H[0].hp - 30); say("Gasblase! Verletzung beim Graben (−30 Gesundheit). Ein Luftfilter hätte geholfen.", true); shake(10); Snd.play("boom")
		"rats":
			if S.pets.has("katze"): say("Rattennest! Die Katze hat sich darum gekümmert.")
			else: var n := mini(8, int(S.res.food * 0.3)); add("food", -n); say("Riesenratten fressen %d Nahrung." % n, true)
		"bomb": ask({"t": "Blindgänger!", "x": "Ein alter Zünder. Tippe dreimal genau dann, wenn der Zeiger im hellen Bereich steht.", "bomb": q, "o": []})
		"metro": open_row(q, 4, "metro"); add("mat", 45); ask({"t": "Alte U-Bahn", "x": "Du brichst in einen vergessenen Tunnel durch. Mehrere Felder sind frei und abgestützt, dazu 45 Material aus den Gleisen. Aber wer weiß, was sonst noch diese Tunnel benutzt.", "o": [{"t": "Tunnel übernehmen"}]})
		"sewer": open_row(q, 3, "sewer"); S.flags["sewer"] = 1; ask({"t": "Kanalisation", "x": "Ein alter Kanal. Ein geheimer Weg nach draußen: Expeditionen sind ab jetzt sicherer.", "o": [{"t": "Gut zu wissen"}]})
		"ww2": open_row(q, 2, "ww2"); gain({"ammo": 40, "grenades": 3}); ask({"t": "Weltkriegsbunker", "x": "Staub, Feldbetten und eine verschlossene Kiste: 40 Munition und 3 Granaten, noch brauchbar.", "o": [{"t": "Einpacken"}]})
		"cave": open_row(q, 3, "cave"); S.flags["cave"] = 1; add("food", 20); ask({"t": "Tropfsteinhöhle", "x": "Leuchtpilze tauchen die Höhle in grünes Licht. +20 Nahrung, und jede Pilzzucht bringt ab jetzt 60 % mehr.", "o": [{"t": "Wunderschön"}]})
		"lab":
			var op := func():
				S.flags["lab"] = 1; gain({"crystal": 15, "rp": 20, "med": 10}); ach("lab"); S.flags["zero"] = 1
				return "Akten, Proben, Kristalle. Jemand hat Patient Null hier unten vergessen. Das Heilmittel ist jetzt viel leichter zu entwickeln. Dann bewegt sich etwas im Dunkeln."
			var sh := func(): gain({"mat": 30}); return "Du schweißt die Tür zu. Das Klopfen beginnt wieder. Leiser."
			ask({"t": "Das versiegelte Labor", "x": "Eine Stahltür, Jahrzehnte alt. Dahinter hört das Klopfen auf. An der Wand steht: „PROJEKT NULL. Nicht öffnen. Er schläft nicht.“", "o": [{"t": "Öffnen", "s": "Starke Technik, aber etwas ist da drin", "f": op}, {"t": "Zuschweißen", "s": "Sicher ist sicher", "f": sh}]})
	refresh()
func bomb_done(q, ok: bool) -> void:
	modal = null
	if ok: add("ammo", 10); S.stock.grenades += 2; S.charges += 1; ach("bomb"); queue.push_front({"t": "Entschärft", "x": "Stille. Dann atmest du wieder. Aus dem Sprengstoff werden 2 Granaten, 1 Sprengladung und 10 Munition.", "o": [{"t": "Puh"}]})
	else:
		shake(22); Snd.play("boom"); Snd.buzz(200); burst(cx(q.c), q.r * CH + 30, 50, "#e8a04a", 260)
		for n in NB:
			var z = cell(q.c + n[0], q.r + n[1])
			if z != null and z.o: z.o.hp = maxf(0, z.o.hp - 60)
		if S.ppl.size(): S.ppl[0].hp = maxf(5, S.ppl[0].hp - 40)
		queue.push_front({"t": "Explosion", "x": "Es wird sehr hell und sehr laut. Du lebst, aber die Räume nebenan sind schwer beschädigt.", "o": [{"t": "Aufstehen"}]}); refresh()
	if ui: ui.render_modal()
	next_modal()
func dirt_ask() -> void:
	if modal != null: return
	var P: bool = S.phase == "prep"
	ask({"t": "Wohin mit der Erde?", "x": "Der Haufen neben dem Haus ist voll. Er muss weg, bevor du weitergräbst.", "o": [
		{"t": "Im Garten verteilen", "s": "Gratis, aber +7 Verdacht" if P else "Gratis", "f": func(): dump("garden")},
		{"t": "Wegfahren", "s": "Unauffällig", "c": {"money": 25} if P else {"fuel": 2}, "f": func(): dump("truck")},
		{"t": "In Sandsäcke füllen", "s": "Stärkt Tür und Mauer", "c": {"mat": 5}, "f": func(): dump("bags")}]})
func dump(k: String) -> void:
	if k == "garden" and S.phase == "prep": S.sus = clampf(S.sus + 7, 0, 100)
	if k == "bags":
		S.bags += 1
		for s in ["wall", "door", "fence"]:
			if S.surf.has(s): S.surf[s].hp = minf(surf_max(s) * 1.3, S.surf[s].hp + 90)
	S.dirt = 0; Snd.play("break")
func blast(q) -> void:
	var rad := 2 if has("g5") else 1; S.charges -= 1; shake(16); Snd.play("boom"); Snd.buzz(80)
	for z in S.cells:
		if not z.d and absi(z.c - q.c) + absi(z.r - q.r) <= rad:
			z.hp -= 40; burst(cx(z.c), z.r * CH + 30, 6, "#e8a04a", 160)
			if z.hp <= 0: open(z)
	if S.phase == "prep": S.sus = clampf(S.sus + 6, 0, 100)
	refresh()
func auto_dig() -> void:
	var pw := 2.0 if has("g4") else 0.0
	for p in home():
		if p.job == "dig": pw += 1.3 * eff(p, "Graben")
	if pw <= 0: return
	for q in S.cells:
		if q.m and not q.d and near_dug(q.c, q.r): hit(q, pw * dig_power(q.r) * 0.6, true); return
func collapse() -> void:
	var p := 0.004 if has("g2") else 0.02
	for q in S.cells:
		if not q.d or q.o or q.s: continue
		var n := 1
		for s in [1, -1]:
			var c: int = q.c + s
			while c >= 0 and c < COLS:
				var z = cell(c, q.r)
				if z.d and not z.o and not z.s: n += 1; c += s
				else: break
		if n >= 3 and chance(p * (n - 2)):
			q.d = 0; q.hp = ceilf(D.LAYERS[layer_of(q.r)].hp * 0.6); shake(12); Snd.play("boom"); burst(cx(q.c), q.r * CH + 20, 22, "#8a6a4c", 130)
			for v in home():
				if v.at == idx(q.c, q.r): v.hp = maxf(1, v.hp - 35); v.at = 4; v.x = cx(4); v.y = fy(0)
			say("Einsturz auf Ebene %d! Breite Gänge brauchen Stützbalken oder Räume." % (q.r + 1), true); refresh(); return

# ---------- Bauen ----------
func can_place(q, p: Dictionary) -> bool:
	if not q.d or q.o or (q.c == 4 and q.r == 0): return false
	if p.has("sup"): return not q.s
	if p.t == "geo": return q.r >= 27
	if p.t == "turbine": return bool(q.g) or next_to(q, func(n): return n.g)
	return true
func build_room(q, t: String) -> bool:
	if not pay(room_cost(t, 0)): toast("Dafür reicht es nicht."); Snd.play("no"); return false
	q.o = {"t": t, "l": 1, "hp": 100.0, "p": 1, "off": false, "b": 0.0}; Snd.play("build"); Snd.buzz(20); shake(5); burst(cx(q.c), q.r * CH + 40, 22, "#d9b98a", 110); pop(cx(q.c), q.r * CH + 10, D.ROOMS[t].n)
	if S.phase == "prep": S.sus = clampf(S.sus + 1, 0, 100)
	refresh(); auto_assign(); save(); return true
func buy_surf(k: String) -> void:
	if not pay(surf_cost(k)): return
	var d = D.SURF[k]
	if d.has("stock"): S.stock[k] += 3
	else:
		if not S.surf.has(k): S.surf[k] = {"l": 0}
		S.surf[k].l += 1
		if d.has("hp"): S.surf[k]["hp"] = surf_max(k)
	Snd.play("build"); shake(4)
	if S.phase == "prep" and k != "door": S.sus = clampf(S.sus + 4, 0, 100)
	refresh()
const OUT_IC := {"food": "food", "water": "water", "mat": "mat", "rp": "tech", "ammo": "ammo"}
func collect(q) -> bool:
	if not q.o or q.o.get("b", 0.0) < 1: return false
	var k: String = D.ROOMS[q.o.t].out.keys()[0]; var n := floori(q.o.b); add(k, n); q.o.b = 0.0
	pop(cx(q.c), q.r * CH + 6, "+%d %s" % [n, "Forschung" if k == "rp" else D.RES[k]], "#ffe2a0"); burst(cx(q.c), q.r * CH + 12, 8, "#ffd27a", 90); Snd.play("collect"); return true

# ---------- Stundentakt ----------
func hour_tick() -> void:
	auto_assign(); var df = C.diff[S.diff]; var ppl := home(); power(1)
	var noise: float = D.TOOLS[S.tool].noise; var mor := card("mood") * 5.0; var calm := 0.0
	for q in X.rooms:
		var o = q.o; var d = D.ROOMS[o.t]
		if o.hp <= 0 or o.off: continue
		var st := staff(q); var live := on(q)
		if d.has("noise") and live: noise += d.noise * (1 + 0.3 * (o.l - 1))
		if o.t == "diesel" and not S.quiet: add("fuel", -0.14 * o.l)
		if o.t == "reactor" and st.is_empty() and chance(0.004):
			o.hp = 0.0; shake(20); Snd.play("boom"); say("Kernschmelze! Der Reaktor ist zerstört, alle sind verstrahlt.", true)
			for p in home(): p.hp -= 35
			continue
		for p in st:
			p.xp += 1 + lvl_of("train") * 0.25
			if p.xp > 45 * p.lvl and p.lvl < 5: p.xp = 0.0; p.lvl += 1; toast("%s ist jetzt Stufe %d" % [p.n, p.lvl])
		if not live: continue
		mor += d.get("moral", 0) * (1 + 0.4 * (o.l - 1)); calm += d.get("calm", 0) * (1 + 0.4 * (o.l - 1))
		if d.has("out"):
			var m: float = o.l * (1 + 0.12 * (run_len(q) - 1)) * relic_mul(); var e := 0.0
			for p in st: e += eff(p, d.get("job", ""))
			m *= (0.4 + e * 0.7 if st.size() else 0.0) if d.has("needs") else 1 + e * 0.55
			if o.t == "filter" and (q.g or next_to(q, func(n): return n.g)): m *= 2
			if d.out.has("food"):
				m *= (1.3 if has("s2") else 1.0) * (1.5 if has("s6") else 1.0) * (1 + card("food") * 0.18) * (1.6 if o.t == "shroom" and fl("cave") else 1.0)
				if next_to(q, func(n): return n.o != null and n.o.t == "kitchen"): m *= 1.15
			if d.out.has("water"): m *= 1 + card("water") * 0.18
			if d.out.has("rp"): m *= 1 + card("rp") * 0.3
			for k in d.out: add(k, d.out[k] * m)
			o.b = minf(o.get("b", 0.0) + d.out.values()[0] * m * 0.35, 12 + o.l * 4)
	S.noise = 0.0 if S.quiet else noise; add("rp", 0.05)
	mor += S.deco.size() * 2 + (4 if S.pets.has("hund") else 0) + (2 if S.pets.has("katze") else 0)
	var eat: float = C.eat * df.eat * (1 - minf(0.5, on_lvl("kitchen") * 0.09)) * (0.85 if has("s1") else 1.0); var drk: float = C.drink * df.eat * (0.75 if has("s3") else 1.0)
	var nt: bool = S.h >= 22; var air: int = X.air - ppl.size(); var beds: int = X.beds; var mb := on_lvl("medbay")
	for p in ppl:
		var e := eat * (1.4 if p.wk == "verfressen" else 1.0)
		if S.res.food >= e: add("food", -e); p.food = minf(100, p.food + 7)
		else: p.food = maxf(0, p.food - 4)
		if S.res.water >= drk: add("water", -drk); p.water = minf(100, p.water + 8)
		else: p.water = maxf(0, p.water - 6)
		if nt: p.sleep = clampf(p.sleep + (13 if beds > 0 else 8), 0, 100); beds -= 1
		else: p.sleep = clampf(p.sleep - (5 if p.wk == "Langschläfer" else 4), 0, 100)
		var dh := 0.0
		if p.food <= 0: dh -= 2.5
		if p.water <= 0: dh -= 4
		if p.sick:
			dh -= (1.4 if p.wk == "kränklich" else 0.9) * (0 if S.phase == "prep" and p.hp < 35 else 1)
			if chance(0.02): p.sick = 0; toast(p.n + " ist wieder gesund")
		if S.phase == "after" and air < 0: dh -= 0.8; p.calm -= 1
		if dh == 0 and p.food > 40 and p.water > 40: dh += 0.5 + lvl_of("gym") * 0.15 + card("heal") * 0.6
		if mb and (p.sick or p.hp < 70) and S.res.med >= 0.12:
			add("med", -0.12); dh += 2.2 * mini(3, mb) * (2 if S.ch == "arzt" else 1)
			if p.sick and chance(0.12 * mb): p.sick = 0; toast(p.n + " ist wieder gesund")
		p.hp = clampf(p.hp + dh, 0, 100)
		var tm := clampf(46 + mor * 1.5 + (-25 if p.food < 30 else 0) + (-25 if p.water < 30 else 0) + (-15 if p.sleep < 30 else 0) + (-8 if X.dark > 2 else 0) + (6 if p.st == "humorvoll" else 0) - p.grief, 0, 100)
		p.moral = clampf(p.moral + clampf(tm - p.moral, -1.6, 1.2), 0, 100); p.grief = maxf(0, p.grief - 0.3 - lvl_of("chapel") * 0.2)
		p.calm = clampf(p.calm + 0.35 + calm * 0.12 - (0.35 if S.phase == "after" else 0.0) - (0.15 if p.wk == "ängstlich" else 0.0), 0, 100)
		if p.hp <= 0: die(p, "Krankheit" if p.sick else "Hunger, Durst oder Erschöpfung")
		elif p.bite > 0:
			p.bite -= 1 / 24.0
			if p.bite <= 0: turn(p)
	if not lvl_of("cold") and S.res.food > 60: add("food", -S.res.food * 0.0008)
	if S.h < 21: auto_dig()
	collapse(); exp_tick()
	if staff_of("work") and chance(0.5): repair_one(0.06)
	if S.ppl.size() >= 10: ach("crew")
	if X.rooms.size() >= 10: ach("room10")
	if S.stats.kills >= 100: ach("kill100")
	if S.stats.kills >= 500: ach("kill500")
	if S.ppl.is_empty(): game_over()
func repair_one(f: float) -> void:
	for k in S.surf:
		var s = S.surf[k]
		if s.has("hp") and s.hp < surf_max(k) and S.res.mat >= 1: s.hp = minf(surf_max(k), s.hp + surf_max(k) * f); add("mat", -1); return
	for q in X.rooms:
		if q.o.hp < 100 and S.res.mat >= 1: q.o.hp = minf(100, q.o.hp + 12); add("mat", -1); refresh(); return
func rel_key(a, b) -> String: return "%d-%d" % [mini(a.id, b.id), maxi(a.id, b.id)]
func rel_of(a, b) -> int: return S.rel.get(rel_key(a, b), 0)
func die(p, why: String) -> void:
	p.hp = 0.0; S.stats.lost += 1; S.ppl.erase(p); say("%s ist gestorben: %s." % [p.n, why], true); Snd.play("death")
	for z in S.ppl:
		var r := rel_of(p, z); z.moral = clampf(z.moral - (28 if r > 50 else 10), 0, 100); z.grief = 25.0 if r > 50 else 8.0
	if p.me and S.ppl.size(): ask({"t": "Du bist tot", "x": "%s übernimmt das Kommando. Der Bunker lebt weiter, solange noch jemand atmet." % S.ppl[0].n, "o": [{"t": "Weiterkämpfen"}]})
func turn(p) -> void:
	S.ppl.erase(p); S.stats.lost += 1; var v := home(); var t: String = "Der Biss war tiefer, als du zugegeben hast. In der Nacht hast du dich verwandelt." if p.me else "%s hatte einen Biss verheimlicht und hat sich in der Nacht verwandelt." % p.n
	if v.size():
		var z = pick(v); z.hp = maxf(1, z.hp - 45); t += " %s wurde schwer verletzt, bevor es vorbei war." % z.n
		for a in v: a.calm = clampf(a.calm - 25, 0, 100); a.moral = clampf(a.moral - 10, 0, 100)
	ask({"t": "Verwandelt", "x": t, "o": [{"t": "Nie wieder ohne Schleuse"}]})
	if S.ppl.is_empty(): game_over()

func new_day() -> void:
	S.day += 1; S.energy = float(max_energy()); S.quiet = 0; S.flags["horn"] = 0; S.flags["evac"] = 0; S.stock.grenades += card("gren"); var se := season()
	S.weather = pick(["Schnee", "Schnee", "Nebel", "klar"] if se == "Winter" else ["klar", "klar", "Regen", "Nebel", "Sturm"]); S.wind = 1.0 if S.weather == "Sturm" else 0.15 if S.weather == "Nebel" else rnd(0.3, 0.8)
	if S.weather == "Sturm" and S.surf.has("solar") and chance(0.25):
		S.surf.solar.l -= 1
		if S.surf.solar.l < 1: S.surf.erase("solar")
		say("Der Sturm hat Solarmodule beschädigt.", true)
	var h := home()
	if S.phase == "prep":
		S.sus = clampf(S.sus - 3 * (1 + META.boons.get("ruhe", 0) * 0.35), 0, 100)
		if S.res.food < h.size() * 3: say("Die Nahrung reicht keinen Tag mehr!", true)
		if S.res.water < h.size() * 3: say("Das Wasser reicht keinen Tag mehr!", true)
		for n in D.NEWS:
			if n[0] == S.day: say(n[1])
		if S.day == 20: toast("Panik in der Stadt: Preise steigen stark!")
	if h.size() > 1:
		var a = pick(h); var b = pick(h.filter(func(z): return z != a)); var k := rel_key(a, b); var o: int = S.rel.get(k, 0)
		S.rel[k] = clampi(o + ri(-8, 14) + lvl_of("common") * 3 - (12 if a.wk == "streitsüchtig" else 0), -100, 100)
		if o < 60 and S.rel[k] >= 60: say("%s und %s sind sich sehr nah gekommen." % [a.n, b.n]); a.moral += 10; b.moral += 10
		if o > -50 and S.rel[k] <= -50: ask(Events.quarrel(a, b))
	if h.size() and chance(0.05 * (0.5 if lvl_of("bath") else 1.0) * (1 + h.size() * 0.08) * (1.4 if S.phase == "after" else 0.6)):
		var p = pick(h)
		if not p.sick: p.sick = 1; say("%s hat Fieber. Eine Krankenstation hilft." % p.n, true)
	for p in h:
		if p.sec == "verrat" and S.day > 10 and not p.jail and chance(0.4):
			var k = pick(["food", "water", "mat", "ammo"]); var n := int(minf(S.res[k] * 0.15, 20))
			if n > 2:
				add(k, -n); var o = pick(h.filter(func(z): return z != p and not z.me)); var L := [p.n]
				if o and not lvl_of("watch"): L.append(o.n); L.shuffle()
				say("%d %s fehlen! Verdächtig: %s." % [n, D.RES[k], " oder ".join(L)], true)
			break
		if p.moral > 72 and p.sec in ["schatz", "talent"] and chance(0.25):
			if p.sec == "schatz": add("mat", 30); S.res.money += 300; say("%s vertraut dir und verrät ein Versteck: +30 Material, +300 €." % p.n)
			else: p.lvl = mini(5, p.lvl + 1); say("%s zeigt ein verborgenes Talent und steigt eine Stufe auf." % p.n)
			p.sec = ""; break
	if S.phase == "after":
		S.stats.nights += 1
		if S.day >= 40: ach("d40")
		if S.day >= C.surviveGoal:
			ach("d60")
			if not S.won: win("Tag 60", "Du hast überlebt, was niemand überleben sollte. Im Funk nennt man euch „die Letzten“.")
	S.res.crystal = floorf(S.res.crystal); refresh(); save()

# ---------- Ablauf ----------
func sim(dt: float) -> void:
	if seq != null: seq_tick(dt); return
	move_people(dt)
	if fl("zero") and modal == null: S.flags.zero = 0; start_battle({"zero": 1}); return
	var o := floori(S.h); S.h += dt / C.hourSec
	if floori(S.h) != o:
		hour_tick()
		if over: return
		var h := floori(S.h)
		if S.phase == "prep" and S.day >= S.outbreak and h >= 19: start_outbreak(); return
		if h == 9 or h == 13 or h == 17: Events.roll(h)
		if S.phase == "prep" and h == 22 and D.EARLY.has(S.day) and S.day < S.outbreak and S.flags.get("early", 0) != S.day:
			S.flags["early"] = S.day; var n: int = D.EARLY[S.day]
			ask({"t": "Etwas ist im Garten", "x": ["Es knurrt. Es läuft gegen den Zaun. Es ist deine Postbotin, und sie blinzelt nicht.", "Sie sind zu fünft. Einer trägt noch sein Krankenhausband.", "Diesmal rennen sie.", "Die Straßenlaternen gehen aus. Dann hörst du die Schritte."][D.EARLY.keys().find(S.day)], "ic": "skull", "o": [{"t": "Waffe nehmen", "f": func(): start_battle({"early": n})}]}); return
		if S.phase == "after" and h == 20 and night() > 0: toast("Heute Nacht: ein Koloss!" if night() % 10 == 0 else "Heute Nacht: große Horde!" if night() % 5 == 0 else "Es wird dunkel. Macht euch bereit.")
		if S.phase == "after" and h == 22: nightfall(); return
		if S.h >= 30: S.h = 6.0; new_day(); ff = false
		if ui: ui.changed()
func skip_night() -> void:
	while S.h < 30 and not over: S.h = floorf(S.h) + 1; hour_tick()
	if over: return
	S.h = 6.0; new_day()
	if ui: ui.changed()
func nightfall() -> void:
	if S.quiet and night() % 5 != 0 and chance(0.55): say("Alles dunkel, alles still. Die Horde zieht über euch hinweg."); skip_night(); return
	start_battle({})
func wave_info() -> int:
	var n := night(); var c: float = (C.waveBase + n * C.waveGrow) * C.diff[S.diff].wave * (1 + minf(0.8, (S.noise + (25 if fl("horn") else 0)) * 0.018))
	if n % 5 == 0 and n > 0: c *= C.hordeMul
	if S.quiet: c *= 0.65
	if S.rivals.any(func(r): return r.rel >= 60): c *= 0.8
	if S.weather == "Schnee": c *= 0.9
	return mini(90, roundi(c))
func start_battle(o: Dictionary) -> void:
	in_battle = true; ff = false; S.spd = 1
	if ui: ui.close_sheet(); ui.changed()
	battle.begin(o)
const SEQ := [[0.0, "19:04 Uhr. Alle Sirenen der Stadt heulen gleichzeitig."], [3.0, "Der Himmel wird rot. Im Radio nur noch Rauschen."], [6.0, "Die Nachbarn rennen. Hinter ihnen rennt noch etwas."], [9.0, "Du ziehst die Luke zu."]]
func start_outbreak() -> void:
	S.spd = 1; ff = false; seq = {"t": 0.0, "i": -1}
	if ui: ui.close_sheet(); ui.changed()
	if world: world.focus(-60)
	if S.loan: S.loan = 0; say("Die Bank gibt es nicht mehr. Deine Schulden auch nicht.")
func seq_tick(dt: float) -> void:
	seq.t += dt; var i := -1
	for s in SEQ:
		if seq.t >= s[0]: i += 1
	if i != seq.i:
		seq.i = i; Snd.play("clang" if i == 3 else "siren")
		if i == 3: shake(18); Snd.buzz(200)
		if ui: ui.changed()
	if chance(dt * 3): shake(3)
	if seq.t > 12:
		seq = null; S.phase = "after"; S.sus = 0.0; S.h = 22.0; S.outbreak = S.day; ach("outbreak"); say("Der Ausbruch hat begonnen. Ab jetzt zählt nur noch euer eigener Strom.", true); refresh(); start_battle({"first": 1})
## Ergebnis eines Kampfes übernehmen
func battle_done(r: Dictionary) -> void:
	in_battle = false; var o: Dictionary = r.o
	if o.has("dream"):
		S.h = 7.0; ask({"t": "Du wachst auf", "x": "Schweiß, Herzklopfen, 7 Uhr morgens. Derselbe Traum wie jede Nacht. Nur steht diesmal ein Datum im Kalender: Es passiert in etwa 30 Tagen. Niemand glaubt dir. Aber unter deinem Haus ist Platz für einen Bunker.", "o": [{"t": "Anfangen zu graben"}]})
		if ui: ui.changed()
		return
	if S.ppl.is_empty(): game_over(r.dead); return
	S.stars += r.stars; META.stars += r.stars; var m := roundi((r.kills * 0.7 + r.combo * 0.4) * (1 + card("loot") * 0.35)); var a := roundi(r.kills * 0.4 * (1 + card("loot") * 0.35)); var got := {"mat": m, "ammo": a}
	if o.has("early"): got = {"money": roundi(r.kills * 22.0), "mat": m, "ammo": roundi(r.kills * 1.5)}
	if o.has("zero"): got = {"crystal": 10, "med": 5}
	if r.boss: got["crystal"] = got.get("crystal", 0) + 5
	gain(got)
	for p in S.ppl:
		if not p.away: p.moral = clampf(p.moral + 2 + r.stars * 2, 0, 100); p.xp += 12.0 if p.job == "guard" else 0.0
	say("%s: %d Zombies ausgeschaltet." % ["Patient Null ist besiegt" if o.has("zero") else "Nacht überstanden", r.kills]); Snd.play("win")
	var keys: Array = D.CARDS.keys(); keys.shuffle(); refresh()
	if ui: ui.show_reward(r, got, keys.slice(0, 3)); ui.changed()
func take_card(k: String) -> void:
	modal = null; S.cards[k] = S.cards.get(k, 0) + 1; Snd.play("find"); refresh()
	if S.h >= 21.9: skip_night()
	else: save()
	next_modal()
func game_over(dead := []) -> void:
	if over: return
	if S.surf.has("exit") and dead.size():
		S.surf.erase("exit"); var back: Array = dead.slice(-maxi(1, ceili(dead.size() / 2.0)))
		for p in back: p.hp = 35.0; p.at = 4; p.x = cx(4); p.y = fy(0); S.ppl.append(p); S.stats.lost -= 1
		for k in ["food", "water", "mat", "ammo"]: S.res[k] *= 0.5
		for q in X.rooms: q.o.hp = maxf(0, q.o.hp - 40)
		S.surf.door.hp = surf_max("door") * 0.4; refresh(); ask({"t": "Notausgang", "x": "Im letzten Moment kriechen %s durch den Notausgang. Am Morgen kehrt ihr zurück. Die Hälfte der Vorräte ist weg." % ", ".join(back.map(func(p): return p.n)), "o": [{"t": "Neu aufbauen"}]}); skip_night(); return
	over = true; in_battle = false; queue = []; modal = null; drop_slot(S.slot)
	var pts := roundi(S.day * 0.5 + S.stats.kills * 0.05 + X.rooms.size() + S.stats.boss * 4 + S.stars * 0.5 + (25 if S.won else 0)); META.pts += pts; META.runs += 1; META.best = maxi(META.best, S.day); save_meta(); Snd.play("death")
	if ui: ui.show_end(pts)
func win(t: String, x: String) -> void:
	S.won = 1; META.pts += 25; META.best = maxi(META.best, S.day); save_meta(); Snd.play("win"); ask({"t": t, "x": x + " (+25 Punkte für dauerhafte Boni)", "ic": "star", "o": [{"t": "Im Endlosmodus weiterspielen"}]})

# ---------- Wege der Bewohner ----------
func flow(t: int) -> PackedInt32Array:
	var A := PackedInt32Array(); A.resize(COLS * ROWS); A.fill(-1); var q := [t]; A[t] = 0; var i := 0
	while i < q.size():
		var x = S.cells[q[i]]
		for n in NB:
			var z = cell(x.c + n[0], x.r + n[1])
			if z != null and z.d:
				var j := idx(z.c, z.r)
				if A[j] < 0: A[j] = A[q[i]] + 1; q.append(j)
		i += 1
	return A
func target_cell(p) -> int:
	if p.jail:
		for q in X.rooms:
			if q.o.t == "jail": return idx(q.c, q.r)
	if S.h >= 22 or S.h < 6.5:
		var b: Array = X.rooms.filter(func(q): return q.o.t == "sleep")
		if b.size(): var q = b[p.id % b.size()]; return idx(q.c, q.r)
	if p.room >= 0 and S.cells[p.room].o: return p.room
	if p.job == "dig":
		for q in S.cells:
			if q.m and not q.d and near_dug(q.c, q.r):
				for n in NB:
					var z = cell(q.c + n[0], q.r + n[1])
					if z != null and z.d: return idx(z.c, z.r)
	if p.job == "guard": return 4
	var c = PC[p.id]
	if clock > c.wt:
		c.wt = clock + rnd(5, 12); var L: Array = X.rooms.filter(func(q): return q.o.t in ["common", "bar", "kitchen", "cinema", "library"] and not q.o.off)
		var q = pick(L) if L.size() else pick(S.cells.filter(func(q): return q.d)); c.wd = idx(q.c, q.r)
	return c.wd
func move_people(dt: float) -> void:
	for p in S.ppl:
		if not PC.has(p.id): PC[p.id] = {"wt": -1.0, "wd": 4, "t": -1, "v": -1, "D": null, "nx": -1, "walk": false, "dir": 1, "drag": false, "tt": 0.0, "to": 4}
		var c = PC[p.id]; c.walk = false
		if p.away or c.drag: continue
		var v := 58 * dt; c.tt -= dt
		if c.tt <= 0: c.tt = 0.3; c.to = target_cell(p)
		var t: int = c.to
		if not S.cells[p.at].d: p.at = 4; p.x = cx(4); p.y = fy(0); c.nx = -1
		if t < 0 or not S.cells[t].d: t = 4
		if p.at != t and c.nx < 0:
			if c.t != t or c.v != S.stats.dug: c.t = t; c.v = S.stats.dug; c.D = flow(t)
			var x = S.cells[p.at]; var best: int = c.D[p.at]
			for n in NB:
				var z = cell(x.c + n[0], x.r + n[1])
				if z != null and z.d:
					var j := idx(z.c, z.r)
					if c.D[j] >= 0 and c.D[j] < best: best = c.D[j]; c.nx = j
		if c.nx >= 0:
			var q = S.cells[c.nx]; var a = S.cells[p.at]
			if q.r != a.r and absf(p.x - cx(a.c)) > 1: move_to(p, c, cx(a.c), p.y, v)
			elif not move_to(p, c, cx(a.c) if q.r != a.r else cx(q.c), fy(q.r), v): p.at = c.nx; c.nx = -1
		else: move_to(p, c, cx(S.cells[p.at].c) + ((p.id * 37) % 5 - 2) * 9, fy(S.cells[p.at].r), v * 0.6)
func move_to(p, c, x: float, y: float, v: float) -> bool:
	var w := Vector2(x - p.x, y - p.y); var l := w.length()
	if l <= v or l < 0.5: p.x = x; p.y = y; return false
	p.x += w.x / l * v; p.y += w.y / l * v; c.walk = true; p.ph += v * 0.16
	if absf(w.x) > 0.5: c.dir = signf(w.x)
	return true
func job_txt(p) -> String:
	if p.away: return "auf Expedition"
	if p.jail: return "sitzt in der Zelle"
	if p.job == "guard": return "hält Wache"
	if p.job == "dig": return "gräbt"
	return "arbeitet: " + D.ROOMS[S.cells[p.room].o.t].n if p.room >= 0 and S.cells[p.room].o else "hat frei"
func auto_assign() -> void:
	if not S.auto or in_battle: return
	var st := {"L": S.ppl.filter(func(p): return not p.away and not p.jail and not p.man)}
	var take := func(f: Callable):
		var b = null
		for p in st.L:
			if b == null or f.call(p) > f.call(b): b = p
		st.L.erase(b); return b
	if S.phase == "after":
		var g: int = maxi(1, ceili(home().size() / 3.0)) - S.ppl.filter(func(p): return p.man and p.job == "guard").size()
		while g > 0 and st.L.size(): var p = take.call(func(x): return x.str + x.lvl * 2 + (5 if x.j == "Kampf" else 0) - x.id * 0.001); p.job = "guard"; p.room = -1; g -= 1
	var O := ["filter", "hydro"] if S.res.water < S.res.food else ["hydro", "filter"]
	O.append_array(["work", "lab", "bike", "coop", "shroom", "armory", "medbay", "diesel", "kitchen", "reactor"])
	for t in O:
		for q in X.rooms:
			if q.o.t != t or q.o.hp <= 0 or q.o.off: continue
			if st.L.is_empty(): return
			if staff(q).any(func(p): return p.man): continue
			var j: String = D.ROOMS[t].get("job", ""); var p = take.call(func(x): return x.lvl + (6 if x.j == j else 0) - x.id * 0.001); p.room = idx(q.c, q.r); p.job = ""
	for p in st.L: p.room = -1; p.job = "dig" if S.cells.any(func(q): return q.m) else ""

# ---------- Expeditionen ----------
func exp_risk(loc: String, ids: Array, car: int) -> int:
	var r: float = D.LOCS[loc].risk + minf(25, maxi(0, night()) * 0.45)
	for p in S.ppl:
		if ids.has(p.id): r -= p.str * 0.6 + p.lvl * 1.4 + (4 if p.j == "Kampf" else 0)
	r -= D.CARS[car].r + (5 if fl("sewer") else 0) + (5 if S.res.ammo >= 5 * ids.size() else 0) - (6 if S.weather in ["Sturm", "Schnee"] else 0); return roundi(clampf(r, 3, 85))
func send_exp(loc: String, ids: Array, car: int) -> void:
	if D.CARS[car].has("fuel") and not pay({"fuel": D.CARS[car].fuel}): toast("Zu wenig Treibstoff."); return
	var risk := exp_risk(loc, ids, car); S.res.ammo -= minf(S.res.ammo, 5 * ids.size())
	for p in S.ppl:
		if ids.has(p.id): p.away = 1
	S.exps.append({"loc": loc, "ids": ids, "left": D.LOCS[loc].h, "mid": int(D.LOCS[loc].h / 2.0), "risk": risk, "car": car, "bonus": 1.0, "kid": 0}); S.flags["expd"] = 1; say("Aufbruch zu: %s. Risiko %d %%." % [D.LOCS[loc].n, risk]); refresh()
func exp_tick() -> void:
	for e in S.exps.duplicate():
		e.left -= 1; var P: Array = S.ppl.filter(func(p): return e.ids.has(p.id))
		if P.is_empty(): S.exps.erase(e); continue
		if e.left == e.mid and chance(0.65): Events.radio(e, P)
		if e.left > 0: continue
		S.exps.erase(e); var L = D.LOCS[e.loc]; var bad := chance(e.risk / 100.0); var got := {}; var T := []
		for k in L.l: got[k] = roundi(rnd(L.l[k][0], L.l[k][1]) * e.bonus * D.CARS[e.car].m * (1 + (P.size() - 1) * 0.35) * (0.5 if bad else 1.0)); T.append("+%d %s" % [got[k], {"rp": "Forschung", "grenades": "Granaten"}.get(k, D.RES.get(k, k))])
		gain(got); var x := "Beute: %s." % ", ".join(T)
		for p in P: p.away = 0; p.at = 4; p.x = cx(4); p.y = fy(0); p.xp += 25
		if bad:
			var v = pick(P)
			if chance(0.22): die(v, "auf Expedition gefallen"); x += " %s hat es nicht zurück geschafft." % v.n
			else:
				v.hp = maxf(8, v.hp - ri(25, 55)); x += " %s ist verletzt." % v.n
				if chance(0.4): v.bite = rnd(1.5, 3); v.known = 1 if lvl_of("lock") else 0; x += " Die Schleuse hat einen Biss entdeckt." if v.known else " %s wirkt seltsam still." % v.n
		if e.kid and S.ppl.size() < C.maxPeople and not bad: var k := person({"sec": "", "str": 2, "story": "wurde auf einer Expedition gerettet"}); S.ppl.append(k); x += " Und jemand Neues ist dabei: %s." % k.n
		ask({"t": "Zurück von: " + L.n, "x": x, "o": [{"t": "Willkommen daheim"}]}); refresh()
	if S.ppl.is_empty(): game_over()

## Schöner Bunker als Hintergrund für das Hauptmenü
func demo_state() -> void:
	var sl = S.get("slot", 1); new_game(sl, "bau", "normal"); demo = true; S.phase = "after"; S.day = 31; S.outbreak = 30; S.h = 21.2; S.tut = 99; S.weather = "klar"; S.dirt = 6
	for r in range(1, 8):
		for c in 9:
			if c == 4 or (r % 2 == 0 and c > 0 and c < 8): var q = cell(c, r); q.d = 1; q.hp = 0.0; q.s = 1; q.f = ""
	var L := [[2, 1, "hydro", 2], [2, 2, "hydro", 2], [2, 3, "kitchen", 3], [2, 5, "common", 2], [2, 6, "sleep", 3], [2, 7, "sleep", 3], [4, 1, "medbay", 2], [4, 2, "lab", 3], [4, 3, "lab", 3], [4, 5, "armory", 2], [4, 6, "bar", 2], [4, 7, "cinema", 1], [6, 1, "reactor", 4], [6, 2, "battery", 2], [6, 3, "work", 2], [6, 5, "filter", 3], [6, 6, "shroom", 2], [6, 7, "chapel", 2]]
	for x in L: cell(x[1], x[0]).o = {"t": x[2], "l": x[3], "hp": 100.0, "p": 1, "off": false, "b": 0.0}
	for i in 7: var q = L[i * 2]; S.ppl.append(person({"at": idx(q[1], q[0]), "x": cx(q[1]), "y": fy(q[0]), "room": idx(q[1], q[0])}))
	S.surf["fence"] = {"l": 1, "hp": 100.0}; S.surf["turret"] = {"l": 1}; refresh()
	for q in X.rooms: q.o.p = 1
