extends CanvasLayer
## Gesamte Oberfläche. Knöpfe tragen eine Aktion wie "room:sleep", act() führt sie aus.
const CR := Color("#f3e9d3"); const DK := Color("#2a170b"); const AM := Color("#efb45a"); const BG := Color("#23140c"); const MUT := Color("#cbb698")
var sheet = null; var sarg = null; var cat := "Tipps"; var mtab := "work"; var btns := {}; var inset_top := 0.0; var inset_bot := 0.0
var R: Control; var hud; var goal; var side; var tabs; var panel; var modal_box; var mode_bar; var toast_box; var tick_box; var title_box; var seq_lab; var sus_box
var toast_t := 0.0; var tick_t := 0.0; var gt := 0.0; var goal_key := ""; var pulse := ""; var exp_sel = null; var nw := {"slot": 1, "ch": "bau", "d": "normal"}; var bomb = null; var hud_key := ""; var pulse_box: Panel; var page := ""; var dirty := true; var sheet_key := ""

class Pic extends Control:
	var fn: Callable
	func _init(s: Vector2, f: Callable) -> void: custom_minimum_size = s; fn = f; mouse_filter = MOUSE_FILTER_IGNORE; clip_contents = true; size_flags_vertical = SIZE_SHRINK_CENTER
	func _draw() -> void: fn.call(self)

func _ready() -> void:
	G.ui = self; layer = 5; R = Control.new(); R.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); R.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(R)
	var th := Theme.new(); th.default_font = D.F7; th.default_font_size = 18; R.theme = th
	hud = box(BG, 12, 8); goal = Control.new(); side = HBoxContainer.new(); tabs = box(Color("#180d07"), 0, 5); panel = box(BG, 16, 0); mode_bar = box(BG, 12, 8); toast_box = box(CR, 12, 11); tick_box = box(Color(0.09, 0.05, 0.03, 0.85), 10, 8); sus_box = box(Color(0.09, 0.05, 0.03, 0.85), 10, 7); title_box = Control.new(); modal_box = Control.new(); seq_lab = lab("", 27, CR, D.F8); seq_lab.horizontal_alignment = 1; seq_lab.add_theme_constant_override("outline_size", 10); seq_lab.add_theme_color_override("font_outline_color", Color("#1a0a06"))
	pulse_box = Panel.new(); var ps := StyleBoxFlat.new(); ps.bg_color = Color(1, 0.8, 0.4, 0.12); ps.border_color = Color("#ffd27a"); ps.set_border_width_all(4); ps.set_corner_radius_all(13); pulse_box.add_theme_stylebox_override("panel", ps)
	for c in [hud, sus_box, tick_box, side, tabs, panel, goal, mode_bar, toast_box, seq_lab, title_box, modal_box, pulse_box]: R.add_child(c)
	for c in [goal, side, title_box, modal_box, pulse_box, toast_box, tick_box, sus_box, seq_lab]: c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); modal_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); modal_box.visible = false
func box(c: Color, rad := 11, pad := 10, bd = null) -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", sbox(c, rad, pad, bd)); return p
func sbox(c: Color, rad := 11, pad := 10, bd = null) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(rad); s.set_content_margin_all(pad)
	if bd != null: s.border_color = bd; s.set_border_width_all(2)
	return s
func lab(t: String, sz := 17, c := CR, f: Font = null, wrap := true) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", sz); l.add_theme_color_override("font_color", c); l.add_theme_font_override("font", f if f else D.F5); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.add_theme_constant_override("line_spacing", 0)
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l
func ico(k: String, s: float, c := CR) -> TextureRect:
	var t := TextureRect.new(); t.texture = D.icon_tex(k); t.custom_minimum_size = Vector2(s, s); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.modulate = c; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.size_flags_vertical = Control.SIZE_SHRINK_CENTER; t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; return t
func vb(sep := 0) -> VBoxContainer: var v := VBoxContainer.new(); v.add_theme_constant_override("separation", sep); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return v
func hb(sep := 8) -> HBoxContainer: var v := HBoxContainer.new(); v.add_theme_constant_override("separation", sep); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return v
func clear(n: Node) -> void:
	for c in n.get_children(): n.remove_child(c); c.queue_free()
## o: s Untertitel, c Art (buy/on/bad/card/chip), off, ic Symbol, body eigener Inhalt
func btn(a: String, t: String, o := {}) -> Control:
	var c: String = o.get("c", ""); var off: bool = o.get("off", false); var bg := Color("#46301f"); var fg := CR; var sf := MUT
	if c == "buy": bg = Color("#e59a3c"); fg = DK; sf = Color("#4a2a10")
	if c == "on": bg = CR; fg = DK; sf = Color("#6b4a2e")
	if c == "bad": bg = Color("#6b2a1c")
	if c == "card": bg = Color("#33200f").lerp(Color("#3b2618"), 0.8)
	if off: bg = Color("#33231a"); fg = Color("#a08c76"); sf = Color("#8f7c68")
	var m := MarginContainer.new(); var b := Button.new(); var pad: int = o.get("pad", 9); m.mouse_filter = Control.MOUSE_FILTER_PASS; b.disabled = off; b.mouse_filter = Control.MOUSE_FILTER_PASS; b.focus_mode = Control.FOCUS_NONE
	for q in [["normal", bg], ["hover", bg], ["pressed", bg.darkened(0.2)], ["disabled", bg]]: b.add_theme_stylebox_override(q[0], sbox(q[1], 11, 0))
	b.pressed.connect(func(): Snd.play("ui"); act(a), CONNECT_DEFERRED); m.add_child(b); var p := MarginContainer.new(); p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s in ["left", "right"]: p.add_theme_constant_override("margin_" + s, pad)
	for s in ["top", "bottom"]: p.add_theme_constant_override("margin_" + s, mini(pad, 6))
	m.add_child(p); m.custom_minimum_size.y = 48; m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if o.has("body"): p.add_child(o.body)
	else:
		var h: BoxContainer = vb() if o.get("col") else hb(8); h.alignment = BoxContainer.ALIGNMENT_CENTER; p.add_child(h)
		if o.has("ic"): h.add_child(ico(o.ic, o.get("is", 24), fg))
		if t != "":
			var v := vb(); v.alignment = BoxContainer.ALIGNMENT_CENTER; var l := lab(t, o.get("fs", 18), fg, D.F7); var al: int = o.get("al", 1); l.horizontal_alignment = al; v.add_child(l)
			if o.get("s", "") != "": var s := lab(o.s, 15, sf); s.horizontal_alignment = al; v.add_child(s)
			h.add_child(v)
	btns[a] = m; return m
func small(c: Control, w := 104.0) -> Control: c.size_flags_horizontal = Control.SIZE_SHRINK_END; c.custom_minimum_size.x = w; c.size_flags_vertical = Control.SIZE_SHRINK_CENTER; return c
func card(t: String, s: String, right: Array = [], pic: Control = null, why := "") -> Control:
	var p := box(Color("#3b2618"), 12, 9); p.mouse_filter = Control.MOUSE_FILTER_PASS; p.add_child(card_in(t, s, right, pic, why)); return p
func card_in(t: String, s: String, right: Array = [], pic: Control = null, why := "") -> Control:
	var h := hb(10)
	if pic: h.add_child(pic)
	var v := vb(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(lab(t, 19, CR, D.F7))
	if why != "": v.add_child(lab(why, 16, AM, D.F7))
	if s != "": v.add_child(lab(s, 16, MUT))
	h.add_child(v)
	if right.size() == 1: h.add_child(right[0])
	elif right.size(): var c := vb(6); c.size_flags_horizontal = Control.SIZE_SHRINK_END; h.add_child(c); for r in right: c.add_child(r)
	return h
func wide(t: String, x: String, pic: Control = null) -> Control: var c := card(t, x, [], pic); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return c
func pts(n: int) -> String: return "1 Punkt" if n == 1 else "%d Punkte" % n
func room_pic(t: String, l := 1, w := 76.0) -> Pic: return Pic.new(Vector2(w, w * 64 / 72), func(c): var r := Rect2(Vector2.ZERO, c.size); c.draw_texture_rect_region(D.t("walls"), r, D.wall_rect(l, 0)); c.draw_texture_rect_region(D.t("rooms"), r, D.room_rect(t, l)))
func icon_pic(k: String, c := AM) -> Pic: return Pic.new(Vector2(54, 54), func(n): n.draw_style_box(sbox(Color("#22130a"), 10, 0), Rect2(0, 0, 54, 54)); D.icon(n, k, Rect2(9, 9, 36, 36), c))
func face(p: Dictionary, w := 52.0) -> Pic: return Pic.new(Vector2(w, w), func(c): c.draw_style_box(sbox(Color("#5b4230"), 10, 0), Rect2(0, 0, w, w)); D.human(c, p, Transform2D(0, Vector2(w / 24, w / 24), 0, Vector2(w * 0.48, w * 2.05)), 0, false))
func bar(v: float, c: Color, w := 0.0, h := 8.0) -> Pic:
	var p := Pic.new(Vector2(w, h), func(n): n.draw_style_box(sbox(Color("#1a0e08"), 4, 0), Rect2(Vector2.ZERO, n.size)); if v > 1: n.draw_style_box(sbox(c, 4, 0), Rect2(0, 0, maxf(h, n.size.x * clampf(v, 0, 100) / 100), n.size.y)))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return p
func grid(n: int, a: Array) -> GridContainer:
	var g := GridContainer.new(); g.columns = n; g.add_theme_constant_override("h_separation", 7); g.add_theme_constant_override("v_separation", 7); g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in a:
		if c: c.size_flags_vertical = Control.SIZE_EXPAND_FILL; g.add_child(c)
	return g
func chips(a: Array) -> Control:
	var f := HFlowContainer.new(); f.add_theme_constant_override("h_separation", 6); f.add_theme_constant_override("v_separation", 6); f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for x in a: var b := btn(x[0], "", {"c": "on" if x[2] else "", "body": lab(x[1], 17, DK if x[2] else CR, D.F7, false), "pad": 11}); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; (b.get_child(1).get_child(0) as Label).horizontal_alignment = 1; (b.get_child(1).get_child(0) as Label).vertical_alignment = 1; f.add_child(b)
	return f
func h3(t: String) -> Label: return lab(t, 20, AM, D.F8)
func note(t: String) -> Label: return lab(t, 16, MUT)
func cost(c) -> String:
	var L := []
	if c != null:
		for k in c: L.append("%d\u00a0%s" % [c[k], "€" if k == "money" else D.RES[k]])
	return ", ".join(L)
static func n1(v: float) -> String: return G.num(v)

# ---------- Menüs ----------
func open_sheet(k: String, arg = null) -> void:
	if G.in_battle or G.seq != null: return
	sheet = k; sarg = arg; G.world.mode = {}; changed()
func close_sheet() -> void: sheet = null; sarg = null; exp_sel = null; changed()
func changed() -> void: dirty = true
func render_sheet() -> void:
	var sv: float = 0; var key := "%s%s%s%s%s" % [sheet, sarg, cat, mtab, exp_sel == null]
	if panel.get_child_count() and sheet_key == key: sv = panel.get_child(0).get_child(1).scroll_vertical
	sheet_key = key; clear(panel); panel.visible = sheet != null
	if sheet == null: return
	var d: Array = call("sh_" + sheet); var v := vb(0); panel.add_child(v); var hd := MarginContainer.new(); for s in ["left", "right", "top"]: hd.add_theme_constant_override("margin_" + s, 12)
	hd.add_theme_constant_override("margin_bottom", 8); var h := hb(); hd.add_child(h); h.add_child(lab(d[0], 26, CR, D.F8)); h.add_child(small(btn("close", "", {"ic": "x"}), 50)); v.add_child(hd)
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER; sc.scroll_deadzone = 14; v.add_child(sc)
	var m := MarginContainer.new(); m.size_flags_horizontal = Control.SIZE_EXPAND_FILL; m.mouse_filter = Control.MOUSE_FILTER_PASS
	for s in ["left", "right", "bottom"]: m.add_theme_constant_override("margin_" + s, 12)
	sc.add_child(m); var L := vb(9); m.add_child(L)
	for c in d[1]:
		if c: L.add_child(c)
	if sv > 0: (func(): if is_instance_valid(sc): sc.scroll_vertical = int(sv)).call_deferred()
func room_card(t: String, why := "") -> Control:
	var d = D.ROOMS[t]; var c := G.room_cost(t, 0); var lock: bool = d.has("need") and not G.has(d.need); var x: String = d.d
	if d.has("gen"): x += " Liefert %s kW." % n1(d.gen)
	if lock: x += " Forschung nötig: %s." % D.TECH[d.need][0]
	return card(d.n, x, [small(lab("Gesperrt", 16, MUT, null, false), 70) if lock else small(btn("room:" + t, "Bauen", {"s": cost(c), "off": not G.can(c), "c": "buy"}))], room_pic(t), why)
func surf_card(k: String) -> Control:
	var S = G.S; var d = D.SURF[k]; var s = S.surf.get(k); var l: int = s.l if s else 0; var lock: bool = d.has("need") and not G.has(d.need); var mx: bool = not d.has("stock") and l >= d.get("max", 5); var c := G.surf_cost(k); var x: String = d.d; var r := []
	if s and s.has("hp"): x += " Zustand %d %%." % roundi(s.hp / G.surf_max(k) * 100)
	if lock: x += " Forschung nötig: %s." % D.TECH[d.need][0]
	if s and s.has("hp") and s.hp < G.surf_max(k) * 0.98: r.append(small(btn("rep:" + k, "Reparieren", {"s": "%d Material" % G.rep_cost(k), "off": S.res.mat < 1, "c": "buy"})))
	r.append(small(lab("Maximal" if mx else "Gesperrt", 16, MUT, null, false), 70) if lock or mx else small(btn("surf:" + k, "Kaufen" if d.has("stock") else "Stufe %d" % (l + 1) if l else "Bauen", {"s": cost(c), "off": not G.can(c), "c": "buy"})))
	return card(d.n + (" (%d)" % S.stock[k] if d.has("stock") else " Stufe %d" % l if l else ""), x, r)
func gun_card(k: String) -> Control:
	var w = D.WEAPONS[k]; var l: int = G.S.guns.get(k, 0); var c := G.gun_cost(k); var dm: float = w.d * (1 + maxi(0, l - 1) * 0.25)
	return card(w.n + (" Stufe %d" % l if l else ""), "%s Schaden %d%s." % [w.t, roundi(dm), " je Treffer" if k == "shotgun" else ""], [small(lab("Maximal", 16, MUT, null, false), 70) if l >= 5 else small(btn("gun:" + k, "Stufe %d" % (l + 1) if l else "Kaufen", {"s": cost(c), "off": not G.can(c), "c": "buy"}))], icon_pic(w.ic, AM if l else Color("#8a7560")))
func sh_build() -> Array:
	var L := [chips(["Tipps", "Waffen", "Verteidigung", "Versorgung", "Energie", "Leben", "Technik"].map(func(c): return ["cat:" + c, c, c == cat]))]
	if sarg != null: L.append(note("Wird auf Ebene %d gebaut." % (G.S.cells[sarg].r + 1)))
	var of := func(c: String) -> Array:
		var K: Array = D.ROOMS.keys().filter(func(t): return D.ROOMS[t].c == c); var lk := func(t): return 99999 if D.ROOMS[t].has("need") and not G.has(D.ROOMS[t].need) else 0
		K.sort_custom(func(a, b): return lk.call(a) + D.ROOMS[a].m < lk.call(b) + D.ROOMS[b].m); return K.map(func(t): return room_card(t))
	match cat:
		"Tipps": L.append(note("Das hilft deinem Bunker gerade am meisten.")); L.append_array(Guide.advice().map(func(x): return room_card(x[0], x[1])))
		"Waffen": L.append(note("Du wechselst Waffen mitten im Kampf. Kopfschüsse machen mehr als doppelten Schaden.")); L.append_array(D.WEAPONS.keys().map(gun_card)); L.append_array([h3("Sprengstoff"), surf_card("grenades"), surf_card("mines")])
		"Verteidigung": L.append(h3("Rund ums Haus")); L.append_array(D.SURF.keys().filter(func(k): return not k in ["solar", "wind", "mines", "grenades"]).map(surf_card)); L.append(h3("Im Bunker")); L.append_array(of.call(cat))
		"Energie": L.append_array(of.call(cat)); L.append_array([h3("Auf dem Dach und im Garten"), surf_card("solar"), surf_card("wind")])
		_:
			L.append_array(of.call(cat))
			if cat == "Leben":
				L.append(h3("Dekoration"))
				for d in D.DECO: var c = {"money": d.m} if G.S.phase == "prep" else {"mat": ceili(d.m / 5.0)}; L.append(card(d.n, "Bessere Stimmung für alle, dauerhaft", [small(lab("Vorhanden", 16, MUT, null, false), 70) if G.S.deco.has(d.id) else small(btn("deco:" + d.id, "Kaufen", {"s": cost(c), "off": not G.can(c), "c": "buy"}))]))
	return ["Bauen", L]
func sh_dig() -> Array:
	var S = G.S; var P: bool = S.phase == "prep"; var T: Variant = D.TOOLS[S.tool + 1] if S.tool < 4 else null; var F: Variant = D.LIFTS[S.lift + 1] if S.lift < 2 else null; var e: bool = S.dirt <= 0
	return ["Graben", [note("Halte Gänge schmaler als 3 Felder oder stütze sie ab, sonst stürzen sie ein."), lab("Aushub %d von %d" % [S.dirt, G.dirt_cap()], 18, CR, D.F7), bar(S.dirt * 100.0 / G.dirt_cap(), Color("#c98a4b")),
		grid(3, [btn("dump:garden", "Garten", {"s": "gratis, +7 Verdacht" if P else "gratis", "off": e}), btn("dump:truck", "Wegfahren", {"s": "25 €" if P else "2 Treibstoff", "off": e or not G.can({"money": 25} if P else {"fuel": 2})}), btn("dump:bags", "Sandsäcke", {"s": "5 Material", "off": e or S.res.mat < 5})]), h3("Werkzeug und Transport"),
		card(D.TOOLS[S.tool].n, "Grabkraft %s%s" % [n1(G.dig_power(0)), ". Nächstes: %s (%d-fach)" % [T.n, T.p] if T else ". Besser geht nicht."], [small(btn("tool", "Kaufen", {"s": cost(G.late(T.cost)), "off": not G.can(G.late(T.cost)), "c": "buy"}))] if T else [], icon_pic("dig")),
		card(D.LIFTS[S.lift].n, "Tiefes Graben kostet weniger Energie, mehr Platz für Aushub%s" % (". Nächstes: " + F.n if F else "."), [small(btn("lift", "Kaufen", {"s": cost(G.late(F.cost)), "off": not G.can(G.late(F.cost)), "c": "buy"}))] if F else [], icon_pic("up")), h3("Aufträge"),
		grid(3, [btn("mark", "Markieren", {"s": "Bewohner graben das ab"}), btn("support", "Abstützen", {"s": "4 Material je Feld", "off": S.res.mat < 4}), btn("charge", "Sprengen (%d)" % S.charges, {"s": "Feld wählen" if S.charges else "Kauf: Schwarzmarkt" if P else "25 Material, 4 Treibstoff", "off": S.charges < 1 and (P or not G.can({"mat": 25, "fuel": 4}))})])]]
func sh_cell() -> Array:
	var S = G.S; var q = S.cells[sarg]; var o = q.o
	if o == null: return ["Freies Feld", [note("%s, Ebene %d.%s%s" % [D.LAYERS[G.layer_of(q.r)].n, q.r + 1, " Hier sprudelt Grundwasser." if q.g else "", " Abgestützt." if q.s else ""]), grid(2, [btn("here", "Raum bauen", {"s": "Auswahl öffnen", "c": "buy"}), null if q.s else btn("sup1", "Abstützen", {"s": "4 Material", "off": S.res.mat < 4})])]]
	var d = D.ROOMS[o.t]; var c := G.room_cost(o.t, o.l); var st := G.staff(q); var n := G.run_len(q); var x: String = d.d
	if d.has("gen"): x += " Erzeugt gerade %s kW." % n1(G.gen_of(q))
	elif d.get("use", 0) > 0: x += " Verbraucht %s kW. %s" % [n1(d.use * (1 + (o.l - 1) * 0.45)), "Abgeschaltet." if o.off else "Läuft." if o.p else "Kein Strom!"]
	if n > 1: x += " Verbund aus %d Räumen: +%d %%." % [n, (n - 1) * 12]
	if d.has("job"): x += " Passende Fähigkeit: %s." % D.JOBN[d.job]
	if o.hp < 100: x += " Zustand %d %%." % roundi(o.hp)
	var h := hb(12); h.add_child(room_pic(o.t, o.l, 126)); h.add_child(lab(x, 17)); var pc := st.map(func(p): return ["p:%d" % p.id, p.n, false])
	if S.ppl.any(func(p): return p.room != sarg and not p.away and not p.jail): pc.append(["staff", "+ Zuweisen", true])
	var rc := ceili((100 - o.hp) / 8.0); var L := [h, grid(2, [btn("uproom", "Stufe %d" % (o.l + 1), {"s": cost(c), "off": not G.can(c) or o.hp <= 0, "c": "buy"}) if o.l < 5 else btn("x", "Höchste Stufe", {"off": true}), btn("reproom", "Reparieren", {"s": "%d Material" % rc, "off": S.res.mat < rc}) if o.hp < 100 else null, btn("toggle", "Einschalten" if o.off else "Abschalten", {"s": "spart Lärm" if d.has("gen") else "spart Strom"}) if d.get("use", 0) > 0 or d.has("gen") else null, btn("demolish", "Abreißen", {"s": "Halbes Material zurück", "c": "bad"})]), h3("Personal")]
	if st.is_empty(): L.append(note("Niemand zugewiesen."))
	if pc.size(): L.append(chips(pc))
	if o.t == "radio" and S.phase == "after": L.append_array([h3("Evakuierung"), note("Fünf Notrufe an fünf verschiedenen Tagen rufen den Hubschrauber. Gesendet: %d von 5." % S.evac), btn("evac", "Notruf senden", {"s": "Funkraum Stufe 5 nötig" if G.lvl_of("radio") < 5 else "40 kWh aus den Batterien", "off": G.lvl_of("radio") < 5 or S.bat < 40 or G.fl("evac") or S.evac >= 5, "c": "buy"})])
	return ["%s, Stufe %d" % [d.n, o.l], L]
func sh_staff() -> Array:
	var j: String = D.ROOMS[G.S.cells[sarg].o.t].get("job", "-"); return ["Wer arbeitet hier?", G.S.ppl.filter(func(p): return not p.away and not p.jail).map(func(p): return btn("put:%d" % p.id, "", {"c": "card", "body": card_in(p.n, "%s, Stufe %d%s. Jetzt: %s" % [D.JOBN[p.j], p.lvl, " (passt perfekt)" if p.j == j else "", G.job_txt(p)], [], face(p))}))]
func sh_people() -> Array:
	var S = G.S; var X = G.X; var n: int = S.ppl.size(); var L := [card("Aufgaben automatisch", "Alle suchen sich passende Arbeit. Wen du selbst zuteilst, der bleibt dort." if S.auto else "Du teilst alle selbst ein. Tipp: einfach in einen Raum ziehen.", [small(btn("auto", "An" if S.auto else "Aus", {"c": "on" if S.auto else ""}), 64)])]
	var w := ""
	if X.beds < n: w = "Es fehlen %d Betten. " % (n - X.beds)
	if S.phase == "after" and X.air < n: w += "Die Luft reicht nur für %d Personen." % X.air
	if w != "": L.append(lab(w, 17, Color("#ff9a6b"), D.F7))
	for p in S.ppl:
		var h := card_in(p.n + (", krank" if p.sick else "") + (", gebissen" if p.bite > 0 and p.known else ""), "%s, Stufe %d. %s" % [D.JOBN[p.j], p.lvl, up1(G.job_txt(p))], [], face(p, 62)); var bs := hb(8)
		for b in [["Gesund", p.hp, "#d5564b"], ["Versorgt", minf(p.food, minf(p.water, p.sleep)), "#d9a24a"], ["Stimmung", p.moral, "#86b45e"]]: var v := vb(2); v.add_child(lab(b[0], 14, MUT)); v.add_child(bar(b[1], Color(b[2]))); bs.add_child(v)
		h.get_child(1).add_child(bs); L.append(btn("p:%d" % p.id, "", {"c": "card", "body": h}))
	return ["Bewohner %d/%d" % [n, G.C.maxPeople], L]
func up1(s: String) -> String: return s.substr(0, 1).to_upper() + s.substr(1)
func who() -> Variant:
	for p in G.S.ppl:
		if p.id == sarg: return p
	return null
func sh_person() -> Array:
	var S = G.S; var p: Variant = who()
	if p == null: return ["Nicht mehr da", [note("Diese Person ist nicht mehr im Bunker.")]]
	var h := hb(12); h.add_child(face(p, 84)); var ch = D.CHARS[S.ch]
	h.add_child(lab("%s, Stufe %d, Kampfkraft %d. %s Gerade: %s." % [D.JOBN[p.j], p.lvl, p.str, "%s. %s." % [ch.plus, ch.minus] if p.me else "Ist %s, aber auch %s. %s %s." % [p.st, p.wk, p.n, p.story], G.job_txt(p)], 17)); var bs := []
	for b in [["Gesundheit", "hp", "#d5564b"], ["Satt", "food", "#d9a24a"], ["Durst gestillt", "water", "#5fa9bd"], ["Schlaf", "sleep", "#8a7bb0"], ["Moral", "moral", "#86b45e"], ["Ruhe", "calm", "#c7b79a"]]: var v := vb(3); v.add_child(lab(b[0], 15, MUT)); v.add_child(bar(p[b[1]], Color(b[2]))); bs.append(v)
	var L := [h, grid(2, bs)]
	if not p.away and not p.jail: L.append_array([h3("Aufgabe"), grid(2, [btn("assign", "Raum", {"s": "danach Raum antippen"}), btn("job:guard", "Wache", {"s": "schießt nachts mit", "c": "on" if p.job == "guard" else ""}), btn("job:dig", "Graben", {"s": "arbeitet Markierungen ab", "c": "on" if p.job == "dig" else ""}), btn("job:auto", "Automatisch", {"s": "sucht selbst Arbeit", "c": "" if p.man else "on"}) if S.auto else null, btn("job:", "Frei", {"s": "erholt sich", "c": "on" if p.man and p.job == "" and p.room < 0 else ""})])])
	var rl := []
	for z in S.ppl:
		var v := G.rel_of(p, z)
		if z != p and absi(v) > 15: rl.append("%s: %s" % [z.n, "unzertrennlich" if v >= 60 else "befreundet" if v > 25 else "kommen klar" if v > 0 else "angespannt" if v > -50 else "verfeindet"])
	if rl.size(): L.append_array([h3("Beziehungen"), lab("\n".join(rl.slice(0, 5)), 17)])
	var ex := []
	if p.bite > 0 and p.known: ex.append(btn("cure1", "Antiserum", {"s": "8 Medizin" if G.has("s4") else "Forschung nötig", "off": not G.has("s4") or S.res.med < 8, "c": "buy"}))
	if p.sick or p.hp < 60: ex.append(btn("heal", "Behandeln", {"s": "2 Medizin", "off": S.res.med < 2, "c": "buy"}))
	if not p.me and not p.away: ex.append(btn("free", "Freilassen") if p.jail else btn("accuse", "Zur Rede stellen", {"s": "Verdacht auf Verrat", "c": "bad"})); ex.append(btn("banish", "Verbannen", {"s": "Moral sinkt", "c": "bad"}))
	if ex.size(): L.append(grid(2, ex))
	return [p.n, L]
func cure_cost() -> Dictionary: return {"rp": 60, "crystal": 18, "med": 10} if G.fl("lab") else {"rp": 120, "crystal": 36, "med": 20}
func sh_tech() -> Array:
	var S = G.S; var L := [note("Punkte kommen aus Labor, Bibliothek und Tagebuchseiten.")]
	for b in D.BRANCH:
		L.append(h3(D.BRANCH[b])); var g := []
		for i in range(1, 7): var k := "%s%d" % [b, i]; var c: int = G.C.researchCost[i - 1]; var d := G.has(k); var ok := i == 1 or G.has("%s%d" % [b, i - 1]); g.append(btn("tech:" + k, D.TECH[k][0], {"s": "%s\n%s" % [D.TECH[k][1], "Erforscht" if d else "%d Punkte" % c if ok else "Erst Vorstufe"], "off": not d and (not ok or S.rp < c), "c": "on" if d else "buy"}))
		L.append(grid(2, g))
	var cc := cure_cost(); L.append_array([h3("Projekt Hoffnung"), card("Heilmittel", "Labor-Stufen gesamt mindestens 3.%s %d Punkte, %d Kristalle, %d Medizin." % [" Die Akten aus dem Labor halbieren die Kosten." if G.fl("lab") else " In der Tiefe liegt vielleicht eine Abkürzung.", cc.rp, cc.crystal, cc.med], [small(lab("Entwickelt", 16, MUT, null, false), 70) if G.fl("cure") else small(btn("cure", "Entwickeln", {"off": G.lvl_of("lab") < 3 or S.rp < cc.rp or S.res.crystal < cc.crystal or S.res.med < cc.med, "c": "buy"}))])])
	return ["Forschung: " + pts(int(S.rp)), L]
func bm(n: int) -> int: return roundi(n * (0.8 if G.S.ch == "call" else 1.0))
func sh_map() -> Array:
	var S = G.S
	if S.phase == "after": return map_after()
	if not mtab in ["work", "shop", "folk", "black"]: mtab = "work"
	var op: bool = S.h >= 7 and S.h < 21; var dk: bool = S.h >= 20; var L := [chips([["mt:work", "Arbeit", mtab == "work"], ["mt:shop", "Einkaufen", mtab == "shop"], ["mt:folk", "Leute", mtab == "folk"], ["mt:black", "Schwarzmarkt", mtab == "black"]])]; var C = G.C
	match mtab:
		"work": L.append_array([card("Arbeiten gehen", "Kostet %d Energie. Du hast %d." % [C.workEnergy, int(S.energy)], [small(btn("work", "+%d €" % G.work_pay(), {"off": S.energy < C.workEnergy, "c": "buy"}))], icon_pic("money")), card("Schrottplatz plündern", "8 Energie. Bringt Material, manchmal mehr.", [small(btn("scrap", "Suchen", {"off": S.energy < 8, "c": "buy"}))], icon_pic("mat")),
			card("Kredit läuft" if S.loan else "Kredit aufnehmen", "%d € fällig an Tag %d. Wer nicht zahlt, bekommt Besuch." % [C.loanBack, C.loanDay] if S.loan else "%d € sofort, %d € zurück bis Tag %d." % [C.loan, C.loanBack, C.loanDay], [small(btn("repay", "Zahlen", {"off": S.res.money < C.loanBack, "c": "buy"}) if S.loan else btn("loan", "Holen", {"off": G.fl("loaned") or S.day >= C.loanDay, "c": "buy"}))], icon_pic("book"))])
		"shop":
			L.append(note("Preise steigen jeden Tag. Großeinkäufe fallen auf." if op else "Geschlossen. Öffnet um 7 Uhr.")); var g := []
			for x in [["food", 10], ["water", 10], ["food", 30], ["water", 30], ["mat", 15], ["mat", 40], ["med", 2], ["fuel", 5]]: var c := roundi(G.price(x[0]) * x[1]); g.append(btn("buy:%s:%d" % x, "%d %s" % [x[1], D.RES[x[0]]], {"s": "%d €" % c, "off": not op or S.res.money < c or S.res[x[0]] >= G.cap_of(x[0]), "ic": x[0]}))
			L.append(grid(2, g))
		"black":
			L.append(note(("" if dk else "Öffnet um 20 Uhr. ") + "Bei jedem Kauf 7 % Risiko einer Razzia."))
			L.append(grid(2, [["ammo", "20 Munition", 90, "ammo"], ["gren", "2 Granaten", 120, "gren"], ["charge", "Sprengladung", 150, "mine"], ["crys", "3 Kristalle", 240, "crystal"]].map(func(b): return btn("bm:" + b[0], b[1], {"s": "%d €" % bm(b[2]), "off": not dk or S.res.money < bm(b[2]), "ic": b[3]}))))
			if not dk: L.append(btn("wait20", "Bis 20 Uhr warten", {"c": "buy"}))
		"folk":
			if S.candd != S.day: S.candd = S.day; S.cands = [G.person(), G.person()]
			L.append(note("Mehr Leute heißt mehr Hände, aber auch mehr Hunger. Ein Gespräch kostet 8 Energie."))
			for i in S.cands.size(): var p = S.cands[i]; L.append(card(p.n, "Kann: %s. %s, %s. Chance %d %%" % [D.JOBN[p.j], up1(p.st), p.wk, G.rec_chance()], [small(btn("rec:%d" % i, "Ansprechen", {"off": S.energy < 8 or S.ppl.size() >= C.maxPeople, "c": "buy"}))], face(p)))
			if S.cands.is_empty(): L.append(note("Heute glaubt dir niemand mehr. Morgen wieder."))
	return ["Stadt", L]
func map_after() -> Array:
	var S = G.S
	if not mtab in ["exp", "bunk"]: mtab = "exp"
	var gr := G.lvl_of("garage"); var cm := mini(3, 1 + int((gr + 1) / 2.0) if gr else 0); var N: Variant = D.CARS[S.car + 1] if S.car < 3 else null; var L := []
	for e in S.exps: L.append(card("Unterwegs: " + D.LOCS[e.loc].n, "Zurück in %d Stunden. Risiko %d %%." % [e.left, e.risk]))
	if exp_sel:
		var Z = D.LOCS[exp_sel.loc]; L.append_array([h3(Z.n + ": Wer geht?"), note("1 bis 3 Personen. Dauer %d Stunden, %s. Fähige Leute senken das Risiko." % [Z.h, D.CARS[S.car].n]), chips(S.ppl.filter(func(p): return not p.away and not p.jail and p.hp > 25).map(func(p): return ["sel:%d" % p.id, "%s (Kampf %d)" % [p.n, p.str + p.lvl], exp_sel.ids.has(p.id)]))])
		if exp_sel.ids.size(): var r := G.exp_risk(exp_sel.loc, exp_sel.ids, S.car); L.append_array([lab("Risiko %d %%" % r, 19, CR, D.F7), bar(r, Color("#e8492f") if r > 45 else Color("#d9a24a") if r > 25 else Color("#86b45e"))])
		if exp_sel.ids.size() >= G.home().size(): L.append(lab("Achtung: Der Bunker ist dann unbesetzt!", 17, Color("#ff9a6b"), D.F7))
		L.append(grid(2, [btn("nogo", "Abbrechen"), btn("go", "Losschicken", {"off": exp_sel.ids.is_empty() or S.h >= 20, "c": "buy"})])); return ["Expedition", L]
	L.push_front(chips([["mt:exp", "Expeditionen", mtab == "exp"], ["mt:bunk", "Andere Bunker", mtab == "bunk"]]))
	if mtab == "exp":
		if S.h >= 20: L.append(note("Zu dunkel. Expeditionen starten vor 20 Uhr."))
		for k in D.LOCS: var Z = D.LOCS[k]; L.append(card(Z.n, "%s. Grundrisiko %d %%, %d Stunden" % [", ".join(Z.l.keys().map(func(x): return "Forschung" if x == "rp" else "Granaten" if x == "grenades" else D.RES[x])), Z.risk, Z.h], [small(btn("exp:" + k, "Planen", {"off": S.h >= 20 or S.exps.size() >= 2, "c": "buy"}))]))
		L.append(h3("Fahrzeug: " + D.CARS[S.car].n))
		if N: L.append(card(N.n + " bauen", "Mehr Beute, weniger Risiko%s.%s" % [", %d Treibstoff pro Fahrt" % N.fuel if N.has("fuel") else "", " Größere Garage nötig." if S.car >= cm else ""], [small(btn("car", "Bauen", {"s": cost(N.cost), "off": S.car >= cm or not G.can(N.cost), "c": "buy"}))]))
	elif G.lvl_of("radio"):
		for i in S.rivals.size(): var r = S.rivals[i]; L.append(card(r.n, "%s. Verhältnis %d%s" % [up1(r.k), r.rel, " (verbündet, hilft nachts)" if r.rel >= 60 else ""])); L.append(grid(2, [btn("trade:%d" % i, "Tauschen", {"s": "25 Material gegen 15 Nahrung", "off": S.res.mat < 25 or r.rel < -10 or r.day == S.day}), btn("gift:%d" % i, "Schenken", {"s": "10 Nahrung", "off": S.res.food < 10 or r.gd == S.day})]))
	else: L.append(note("Baue einen Funkraum, um andere Bunker zu erreichen."))
	return ["Draußen", L]
func sh_info() -> Array:
	var S = G.S; var X = G.X; var g := []; var n: float = G.home().size() * 24.0
	for k in ["money", "mat", "food", "water", "ammo", "med", "fuel", "crystal"]: g.append(wide(G.fmt(S.res[k]) + (" €" if k == "money" else " / %d" % roundi(G.cap_of(k)) if G.cap_of(k) < 1e8 else ""), D.RES[k], ico(k, 28, AM)))
	var L := [grid(2, g), note("Der Bunker isst etwa %d Nahrung und trinkt etwa %d Wasser am Tag, ohne Boni." % [roundi(n * G.C.eat), roundi(n * G.C.drink)]), h3("Strom"), lab("Erzeugung %s kW, Bedarf %s kW%s. Speicher %d von %d kWh.%s" % [n1(X.gen), n1(X.want), ", davon %d kW aus dem Stadtnetz (fällt beim Ausbruch aus)" % int(X.grid) if X.grid else "", int(S.bat), roundi(X.batCap), " %d Räume ohne Strom!" % X.dark if X.dark else ""], 17), note("Reihenfolge bei Strommangel. Was oben steht, bleibt am längsten an.")]
	for i in S.prio.size(): L.append(card("%d. %s" % [i + 1, S.prio[i]], "", [small(btn("prio:%d" % i, "", {"ic": "up"}), 50)] if i else []))
	return ["Vorräte und Strom", L]
func sh_more() -> Array:
	var S = G.S; var av: bool = D.TECH.keys().any(func(k): return not G.has(k) and (k[1] == "1" or G.has("%s%d" % [k[0], int(k[1]) - 1])) and S.rp >= G.C.researchCost[int(k[1]) - 1])
	return ["Mehr", [["dig", "dig", "Graben und Werkzeug", "Aushub %d von %d" % [S.dirt, G.dirt_cap()] if S.dirt else "Besser graben, sprengen, abstützen"], ["tech", "tech", "Forschung", "Neue Verbesserung möglich!" if av else pts(int(S.rp))], ["info", "mat", "Vorräte und Strom", "%d Räume ohne Strom!" % G.X.dark if G.X.dark else "Alles im Überblick"], ["coll", "relic", "Sammlung", "%d von %d Relikten, %d von %d Seiten" % [G.META.relics.size(), D.RELICS.size(), G.META.pages.size(), D.PAGES.size()]], ["help", "help", "Hilfe", "So funktioniert der Bunker"], ["menu", "book", "Tagebuch und Einstellungen", "Ton, Musik, Vibration, Hauptmenü"]].map(func(m): return btn("go2:" + m[0], "", {"c": "card", "body": card_in(m[2], m[3], [], ico(m[1], 34, AM))}))]
func coll() -> Array:
	var L := []
	if not G.S.is_empty() and not G.demo and G.S.cards.size():
		L.append(h3("Deine Karten")); for k in G.S.cards: L.append(card("%s%s" % [D.CARDS[k][0], " x%d" % G.S.cards[k] if G.S.cards[k] > 1 else ""], D.CARDS[k][1], [], icon_pic(D.CARDS[k][2])))
	L.append(h3("Relikte")); L.append(note("Vergraben in der Erde. Jedes gibt für immer +2 % Schaden und Produktion."))
	for i in D.RELICS.size(): var h: bool = G.META.relics.has(i); L.append(card(D.RELICS[i][0] if h else "Noch nicht gefunden", D.RELICS[i][1] if h else "", [], icon_pic("relic", AM if h else Color("#57432f"))))
	L.append(h3("Das Tagebuch aus der Tiefe"))
	for i in D.PAGES.size(): var h: bool = G.META.pages.has(i); L.append(card("Seite %d" % (i + 1), D.PAGES[i] if h else "Fehlt noch.", [], icon_pic("book", AM if h else Color("#57432f"))))
	return L
func sh_coll() -> Array: return ["Sammlung", coll()]
func sh_help() -> Array:
	var L := []
	for x in [["Ablauf", "Jeden Morgen ist deine Energie voll. Damit gräbst, arbeitest und suchst du. Ist sie leer, beende den Tag."], ["Graben", "Feld antippen oder gedrückt halten. Drei leere Felder nebeneinander stürzen ein, wenn du sie nicht bebaust oder abstützt. In der Tiefe liegen Kristalle, Relikte und Tagebuchseiten."], ["Räume", "Raum antippen, um ihn zu verbessern. Gleiche Räume nebeneinander bekommen einen Bonus. Blasen antippen bringt Extra-Vorräte. Rotes Licht heißt: kein Strom."], ["Leute", "Sie suchen sich selbst Arbeit. Zum Umsetzen einfach in einen Raum ziehen."], ["Kampf", "Zombies antippen zum Schießen, gedrückt halten für Dauerfeuer. Ziele auf den Kopf. Unten wechselst du die Waffe, ein zweiter Tipp darauf lädt nach. Schnelle Abschüsse hintereinander geben mehr Schaden."], ["Sterne", "Drei Sterne gibt es, wenn Tür, Zaun und Mauer fast heil bleiben. Nach jeder Nacht wählst du eine von drei Karten."], ["Gewinnen", "Bis Tag 60 überleben, das Heilmittel entwickeln oder mit Funkraum Stufe 5 fünf Notrufe senden."]]: L.append(h3(x[0])); L.append(lab(x[1], 18))
	return ["Hilfe", L]
func sh_menu() -> Array:
	var M = G.META; var L := [grid(2, [btn("mute", "Ton aus" if M.mute else "Ton an", {"c": "" if M.mute else "on"}), btn("music", "Musik aus" if M.get("nomusic") else "Musik an", {"c": "" if M.get("nomusic") else "on"}), btn("vib", "Vibration an" if M.vib else "Vibration aus", {"c": "on" if M.vib else ""}), btn("lowfx", "Grafik sparsam" if M.get("lowfx") else "Grafik schön", {"s": "Sparsam läuft auf alten Handys flüssiger", "c": "" if M.get("lowfx") else "on"}), btn("quit", "Hauptmenü", {"s": "Spiel wird gespeichert"})]), h3("Tagebuch")]
	for l in G.S.log.slice(0, 25): L.append(lab("Tag %d, %d Uhr: %s" % [l.d, l.h, l.t], 17, Color("#ffb08a") if l.b else CR))
	return ["Einstellungen", L]

# ---------- Aktionen ----------
func fly(t: String, k := "find") -> void: G.toast(t); Snd.play(k)
func act(a: String) -> void:
	var i := a.find(":"); var k := a if i < 0 else a.left(i); var v := "" if i < 0 else a.substr(i + 1); var S = G.S; var w = G.world; var q = S.cells[sarg] if sheet in ["cell", "staff", "build"] and sarg != null else null
	match k:
		"close": close_sheet()
		"tab":
			if sheet == v: close_sheet()
			else:
				exp_sel = null
				if v == "build": cat = "Tipps"
				open_sheet(v)
		"go2": open_sheet(v)
		"cat": cat = v
		"mt": mtab = v
		"tutskip": S.tut = 99; close_sheet(); G.save()
		"goalgo":
			var g: String = Guide.GOALS[S.goal][3]
			if g.begins_with("b:"): cat = g.substr(2); open_sheet("build")
			elif g.begins_with("m:"): mtab = g.substr(2); open_sheet("map")
			elif g != "": open_sheet(g)
		"speed":
			G.ff = false
			if G.paused: G.paused = false; S.spd = 1
			elif S.spd == 1: S.spd = 2
			else: G.paused = true
		"skip": G.ff = not G.ff; G.paused = false
		"wait20": close_sheet(); G.ff = true; set_meta("until", 20.0)
		"quiet": S.quiet = 0 if S.quiet else 1; G.toast("Stiller Modus: Alles aus. Kein Ton, kein Licht." if S.quiet else "Der Bunker läuft wieder."); G.refresh()
		"auto":
			S.auto = 0 if S.auto else 1
			if S.auto:
				for p in S.ppl: p.man = 0
				G.auto_assign(); G.refresh()
		"room":
			if q != null and sheet == "build" and G.can_place(q, {"t": v}): close_sheet(); G.build_room(q, v)
			else:
				close_sheet()
				if S.cells.any(func(z): return G.can_place(z, {"t": v})): w.set_mode({"t": v})
				else: G.toast("Geothermie braucht ein freies Feld ab Ebene 28." if v == "geo" else "Die Turbine braucht Grundwasser." if v == "turbine" else "Kein freies Feld. Grabe erst Platz frei.")
		"here": cat = "Tipps"; open_sheet("build", sarg)
		"sup1": if G.pay({"mat": 4}): q.s = 1; Snd.play("build"); w.dirty = true
		"support": close_sheet(); w.set_mode({"sup": 1})
		"mark": close_sheet(); w.set_mode({"mark": 1})
		"cancel": w.set_mode({})
		"charge":
			if S.charges < 1:
				if G.pay({"mat": 25, "fuel": 4}): S.charges += 1; Snd.play("build")
			else: close_sheet(); w.set_mode({"bomb": 1})
		"tool": if G.pay(G.late(D.TOOLS[S.tool + 1].cost)): S.tool += 1; fly("Neu: " + D.TOOLS[S.tool].n, "build")
		"lift": if G.pay(G.late(D.LIFTS[S.lift + 1].cost)): S.lift += 1; w.dirty = true; fly("Neu: " + D.LIFTS[S.lift].n, "build")
		"dump": if G.pay({"garden": {}, "truck": {"money": 25} if S.phase == "prep" else {"fuel": 2}, "bags": {"mat": 5}}[v]): G.dump(v)
		"surf": G.buy_surf(v)
		"gun":
			if G.pay(G.gun_cost(v)): S.guns[v] = S.guns.get(v, 0) + 1; S.gun = v; fly("%s Stufe %d" % [D.WEAPONS[v].n, S.guns[v]], "build")
		"rep": var n := G.rep_cost(v); var m := mini(n, int(S.res.mat)); S.res.mat -= m; S.surf[v].hp = minf(G.surf_max(v), S.surf[v].hp + (G.surf_max(v) - S.surf[v].hp) * m / maxf(1, n)); Snd.play("build")
		"deco":
			for d in D.DECO:
				if d.id == v and G.pay({"money": d.m} if S.phase == "prep" else {"mat": ceili(d.m / 5.0)}): S.deco[v] = 1; Events.mood(4); Snd.play("build")
		"uproom":
			if G.pay(G.room_cost(q.o.t, q.o.l)):
				q.o.l += 1; q.o.hp = 100.0; Snd.play("build"); G.shake(5); G.burst(G.cx(q.c), q.r * 64 + 30, 24, "#ffd27a", 120); G.refresh()
				if q.o.l == 5: G.ach("max")
		"reproom": if G.pay({"mat": ceili((100 - q.o.hp) / 8.0)}): q.o.hp = 100.0; Snd.play("build"); G.refresh()
		"toggle": q.o.off = not q.o.off; G.refresh()
		"demolish":
			var at: int = sarg; var rm := func():
				G.add("mat", roundi(D.ROOMS[q.o.t].t * q.o.l * 0.5)); q.o = null
				for p in S.ppl:
					if p.room == at: p.room = -1
				G.refresh(); close_sheet()
			G.ask({"t": "Wirklich abreißen?", "x": "%s Stufe %d wird entfernt." % [D.ROOMS[q.o.t].n, q.o.l], "o": [{"t": "Abreißen", "f": rm}, {"t": "Behalten"}]})
		"staff": open_sheet("staff", sarg)
		"put":
			for p in S.ppl:
				if p.id == int(v): p.room = sarg; p.job = ""; p.man = 1
			G.refresh(); open_sheet("cell", sarg)
		"p": open_sheet("person", int(v))
		"assign": var id = sarg; close_sheet(); w.set_mode({"assign": id})
		"job":
			var p: Variant = who()
			if v == "auto": p.man = 0; G.auto_assign()
			else: p.job = v; p.room = -1; p.man = 1
			G.refresh()
		"heal": var p: Variant = who(); if G.pay({"med": 2}): p.sick = 0; p.hp = clampf(p.hp + (60 if S.ch == "arzt" else 35), 0, 100); Snd.play("find")
		"cure1": var p: Variant = who(); if G.pay({"med": 8}): p.bite = 0.0; p.known = 0; G.say(p.n + " ist geheilt."); Snd.play("win")
		"free": who().jail = 0
		"accuse": accuse(who())
		"banish":
			var p: Variant = who(); var f := func():
				S.ppl.erase(p)
				for z in G.home(): z.moral = clampf(z.moral - (25 if G.rel_of(p, z) > 40 else 8), 0, 100)
				G.refresh(); close_sheet()
			G.ask({"t": "Verbannen?", "x": p.n + " müsste sofort gehen.", "o": [{"t": "Ja, raus", "f": f}, {"t": "Nein"}]})
		"tech": var c: int = G.C.researchCost[int(v[1]) - 1]; if S.rp >= c and not G.has(v): S.rp -= c; S.tech[v] = 1; fly("Erforscht: " + D.TECH[v][0], "win"); G.refresh()
		"cure":
			var c := cure_cost(); S.rp -= c.rp; S.res.crystal -= c.crystal; S.res.med -= c.med; S.flags["cure"] = 1; G.ach("cure")
			for p in S.ppl: p.bite = 0.0; p.sick = 0
			close_sheet(); G.win("Das Heilmittel", "Die Probe wird klar. Einmal, zweimal, zehnmal. Über Funk gibst du die Formel an jeden durch, der noch zuhört. Es sind mehr, als du dachtest.")
		"evac":
			S.bat -= 40; S.flags["evac"] = 1; S.evac += 1; Snd.play("siren")
			if S.evac >= 5: G.ach("evac"); close_sheet(); G.win("Evakuiert", "Rotorblätter über dem Garten. Zum ersten Mal seit Wochen macht jemand die Luke auf, ohne vorher zu lauschen.")
			else: G.toast("Notruf %d von 5 gesendet." % S.evac)
		"prio": var j := int(v); var t = S.prio[j - 1]; S.prio[j - 1] = S.prio[j]; S.prio[j] = t; G.refresh()
		"work": S.energy -= G.C.workEnergy; S.res.money += G.work_pay(); S.flags["job"] = 1; fly("+%d €" % G.work_pay(), "collect")
		"scrap":
			S.energy -= 8; var n := randi_range(9, 18); G.add("mat", n); var t := "+%d Material" % n
			if G.chance(0.2): G.add("ammo", 8); t += ", +8 Munition"
			elif G.chance(0.2): G.add("fuel", 4); t += ", +4 Treibstoff"
			fly(t)
		"buy": var z := v.split(":"); var n := int(z[1]); var c := roundi(G.price(z[0]) * n); if S.res.money >= c: S.res.money -= c; G.add(z[0], n); S.flags["shop"] = 1; S.sus = clampf(S.sus + (5 if n >= 30 else 1.2), 0, 100); Snd.play("collect")
		"bm":
			S.res.money -= bm({"ammo": 90, "charge": 150, "gren": 120, "crys": 240}[v])
			if G.chance(0.07): S.sus = clampf(S.sus + 25, 0, 100); fly("Razzia! Ware weg, Verdacht steigt.", "siren")
			else:
				match v:
					"ammo": G.add("ammo", 20)
					"charge": S.charges += 1
					"gren": S.stock.grenades += 2
					"crys": S.res.crystal += 3
				Snd.play("find")
		"rec":
			S.energy -= 8; var p = S.cands[int(v)]; S.cands.remove_at(int(v))
			if G.chance(G.rec_chance() / 100.0): p.at = 4; p.x = G.cx(4); p.y = G.fy(0); S.ppl.append(p); G.auto_assign(); fly(p.n + " glaubt dir und zieht ein.", "win"); S.sus = clampf(S.sus + 3, 0, 100)
			else: S.sus = clampf(S.sus + 6, 0, 100); fly(p.n + " hält dich für verrückt.", "no")
			G.refresh()
		"loan": S.loan = 1; S.flags["loaned"] = 1; S.res.money += G.C.loan; Snd.play("collect")
		"repay": S.res.money -= G.C.loanBack; S.loan = 0
		"exp": exp_sel = {"loc": v, "ids": []}
		"sel":
			if exp_sel.ids.has(int(v)): exp_sel.ids.erase(int(v))
			elif exp_sel.ids.size() < 3: exp_sel.ids.append(int(v))
		"nogo": exp_sel = null
		"go": G.send_exp(exp_sel.loc, exp_sel.ids, S.car); close_sheet()
		"car": if G.pay(D.CARS[S.car + 1].cost): S.car += 1; Snd.play("build")
		"trade": var r = S.rivals[int(v)]; if G.pay({"mat": 25}): G.add("food", 15); r.rel = clampi(r.rel + 5, -100, 100); r.day = S.day
		"gift": var r = S.rivals[int(v)]; if G.pay({"food": 10}): r.rel = clampi(r.rel + 12, -100, 100); r.gd = S.day
		"mute": G.META.mute = not G.META.mute; G.save_meta()
		"lowfx": G.META["lowfx"] = not G.META.get("lowfx", false); G.META["fxset"] = true; G.save_meta()
		"music": G.META["nomusic"] = not G.META.get("nomusic", false); G.save_meta()
		"vib": G.META.vib = not G.META.vib; G.save_meta()
		"quit": G.save(); show_title()
		"opt": G.modal_pick(int(v)); return
		"card": G.take_card(v); render_modal()
		"bomb": bomb_tap(); return
		"slot":
			if FileAccess.file_exists(G.slot_path(int(v))) and G.load_slot(int(v)): start_play()
			else: nw.slot = int(v); title_page("new")
		"del": var n := int(v); G.ask({"t": "Spielstand löschen?", "x": "Dieser Durchlauf ist dann endgültig weg.", "o": [{"t": "Löschen", "f": func(): G.drop_slot(n); title_page("main")}, {"t": "Behalten"}]}); return
		"ch": nw.ch = v; title_page("new")
		"df": nw.d = v; title_page("new")
		"start": G.new_game(nw.slot, nw.ch, nw.d); start_play()
		"back": show_title()
		"page": title_page(v)
		"boon":
			var l: int = G.META.boons.get(v, 0)
			if l < 5 and G.META.pts >= 8 + l * 8: G.META.pts -= 8 + l * 8; G.META.boons[v] = l + 1; G.save_meta(); Snd.play("win")
			title_page("boons")
	changed()
func accuse(p) -> void:
	if p.sec != "verrat":
		var f := func():
			p.moral = clampf(p.moral - 20, 0, 100); Events.mood(-5)
		G.ask({"t": "Falscher Verdacht", "x": "%s sieht dich lange an. „Nach allem, was wir durchgemacht haben?“ Die anderen haben es gehört." % p.n, "o": [{"t": "Entschuldigen", "f": f}]}); return
	var ban := func(): G.S.ppl.erase(p); G.refresh(); close_sheet()
	var fg := func():
		if G.chance(0.6): p.sec = ""; p.moral += 20; return p.n + " weint und meint es diesmal ernst."
		return p.n + " nickt. Etwas zu schnell."
	var o := [{"t": "Verbannen", "f": ban}, {"t": "Verzeihen", "s": "Vielleicht ändert sich etwas", "f": fg}]
	if G.lvl_of("jail"): o.push_front({"t": "Einsperren", "f": func(): p.jail = 1; p.room = -1; p.job = ""})
	G.ask({"t": "Ertappt!", "x": p.n + " bricht zusammen und gesteht: Die fehlenden Vorräte gingen nach draußen.", "o": o})

# ---------- Dialoge ----------
func dialog(body: Array) -> void:
	clear(modal_box); var bg := ColorRect.new(); bg.color = Color(0.05, 0.02, 0.01, 0.72); bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); modal_box.add_child(bg); var cc := CenterContainer.new(); cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); cc.mouse_filter = Control.MOUSE_FILTER_IGNORE; modal_box.add_child(cc); var p := box(BG, 18, 18); p.custom_minimum_size.x = minf(R.size.x - 28, 420); cc.add_child(p); var v := vb(9); p.add_child(v)
	for c in body: v.add_child(c)
	p.pivot_offset = Vector2(p.custom_minimum_size.x / 2, 150); p.scale = Vector2(0.92, 0.92); create_tween().tween_property(p, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func render_modal() -> void:
	var m = G.modal; modal_box.visible = m != null
	if m == null: clear(modal_box); return
	if m.has("rew"): return
	var L := []
	if m.has("ic"): L.append(ico(m.ic, 58, AM))
	L.append(lab(m.t, 28, CR, D.F8)); L.append(lab(m.x, 19)); L.append(Control.new())
	if m.has("bomb"):
		if bomb == null or bomb.q != m.bomb: bomb = {"q": m.bomb, "n": 0, "a": 0.0, "w": 0.24, "z": 0.4, "v": 0.85, "p": 0.0}
		var b := Pic.new(Vector2(0, 56), func(c): var z: Vector2 = c.size; c.draw_style_box(sbox(Color("#140a06"), 10, 0), Rect2(Vector2.ZERO, z)); if bomb: c.draw_rect(Rect2(bomb.z * z.x, 6, bomb.w * z.x, z.y - 12), AM); c.draw_rect(Rect2(bomb.p * (z.x - 6), 0, 6, z.y), Color.WHITE)); b.name = "Bomb"; bomb["node"] = b; L.append(b); L.append(lab("%d von 3" % bomb.n, 20, AM, D.F8)); L.append(btn("bomb", "Jetzt!", {"c": "buy", "fs": 26}))
	for i in m.o.size():
		var o = m.o[i]; var s := ", ".join([o.get("s", ""), cost(o.get("c"))].filter(func(x): return x != "")); L.append(btn("opt:%d" % i, o.t, {"s": s, "off": not G.can(o.get("c")), "c": "buy" if m.o.size() == 1 else "", "fs": 20}))
	dialog(L)
func bomb_tap() -> void:
	var b = bomb
	if b == null: return
	if b.p >= b.z - 0.015 and b.p <= b.z + b.w + 0.015:
		b.n += 1; b.w -= 0.04; b.v += 0.25; b.z = randf_range(0.05, 0.75); Snd.play("find"); Snd.buzz(15)
		if b.n >= 3: bomb = null; G.bomb_done(b.q, true)
		else: render_modal()
	else: bomb = null; G.bomb_done(b.q, false)
func star(c: Color) -> Pic: return Pic.new(Vector2(66, 66), func(n):
	var P := PackedVector2Array()
	for i in 10: P.append(Vector2(33, 35) + Vector2.from_angle(-PI / 2 + i * PI / 5) * (31.0 if i % 2 == 0 else 13.5))
	n.draw_colored_polygon(P, c); P.append(P[0]); n.draw_polyline(P, c.darkened(0.3), 2.5, true))
func show_reward(r: Dictionary, got: Dictionary, cards: Array) -> void:
	G.modal = {"rew": 1}; modal_box.visible = true; var st := hb(4); st.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in 3:
		var s := star(Color("#ffd23f") if i < r.stars else Color("#4a3526")); st.add_child(s)
		if i < r.stars: s.scale = Vector2.ZERO; s.pivot_offset = Vector2(33, 33); create_tween().tween_property(s, "scale", Vector2.ONE, 0.3).set_delay(0.2 + i * 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var t := lab("Garten gesichert" if r.o.has("early") else "Patient Null besiegt" if r.o.has("zero") else "Nacht überstanden", 30, CR, D.F8); t.horizontal_alignment = 1; var x := lab("%d Zombies ausgeschaltet, längste Serie %d\n%s" % [r.kills, r.combo, Guide.rew(got)], 18, MUT); x.horizontal_alignment = 1; var w := lab("Wähle eine Karte. Sie bleibt für den ganzen Durchlauf.", 18, AM, D.F7); w.horizontal_alignment = 1; var L := [st, t, x, w]
	for k in cards: var c = D.CARDS[k]; var b := btn("card:" + k, "", {"body": card_in(c[0], c[1], [], icon_pic(c[2])), "pad": 8}); L.append(b)
	dialog(L)

# ---------- Titel ----------
func start_play() -> void:
	clear(title_box); title_box.visible = false; page = ""; sheet = null; G.paused = false; G.ff = false; G.world.home_cam(); goal_key = ""; tick_t = 0; toast_t = 0; hud_key = ""; render_modal(); changed()
	if G.S.tut == 0 and G.S.day == 1: G.ask({"t": "Der Traum", "x": "Rotes Licht. Sirenen. Sie kommen über den Rasen, und du stehst mit der alten Schrotflinte vor deinem Haus.", "o": [{"t": "Kämpfen", "f": func(): G.start_battle({"dream": 1})}, {"t": "Ich kenne mich aus", "s": "Traum und Tutorial überspringen", "f": func(): G.S.tut = 99}]})
func show_title() -> void:
	G.demo_state(); sheet = null; G.modal = null; G.queue = []; bomb = null; G.ff = false; render_modal(); G.world.home_cam(); title_page("main")
func title_page(p: String) -> void:
	page = p; clear(title_box); title_box.visible = true; var W := R.size; var L := []; var M = G.META
	match p:
		"main":
			for i in [1, 2, 3]:
				var d = G.read(G.slot_path(i)); var h := hb(7); h.add_child(btn("slot:%d" % i, "Weiterspielen: Tag %d" % d.day if d else "Neues Spiel", {"s": "%s, %s, %s" % [D.CHARS[d.ch].n, G.C.diff[d.diff].n, "Vorbereitung" if d.phase == "prep" else "nach dem Ausbruch"] if d else "Speicherplatz %d" % i, "c": "buy" if d or i == 1 else "", "fs": 21}))
				if d: h.add_child(small(btn("del:%d" % i, "", {"ic": "x"}), 50))
				L.append(h)
			L.append(grid(3, [btn("page:boons", "Boni", {"s": pts(M.pts)}), btn("page:ach", "Erfolge", {"s": "%d von %d" % [M.ach.size(), D.ACH.size()]}), btn("page:coll", "Sammlung", {"s": "%d Relikte" % M.relics.size()})]))
			if M.best: var b := note("Bester Durchlauf: Tag %d. Gesammelte Sterne: %d." % [M.best, M.stars]); b.horizontal_alignment = 1; L.append(b)
		"new":
			var c = D.CHARS[nw.ch]; L.append(lab("Wer bist du?", 28, CR, D.F8)); var g := []
			for k in D.CHARS: var v := vb(3); var on: bool = nw.ch == k; v.add_child(face({"look": [1, 1, 0, 0], "shirt": D.CHARS[k].c}, 60)); v.get_child(0).size_flags_horizontal = Control.SIZE_SHRINK_CENTER; var n := lab(D.CHARS[k].n, 16, DK if on else CR, D.F7); n.horizontal_alignment = 1; v.add_child(n); g.append(btn("ch:" + k, "", {"body": v, "c": "on" if on else ""}))
			L.append_array([grid(3, g), lab("%s. %s." % [c.plus, c.minus], 18, AM, D.F7), lab("Wie schlimm wird es?", 24, CR, D.F8), grid(3, G.C.diff.keys().map(func(k): return btn("df:" + k, G.C.diff[k].n, {"c": "on" if nw.d == k else ""}))), grid(2, [btn("back", "Zurück"), btn("start", "Los geht’s", {"c": "buy"})])])
		"boons":
			L.append(lab("Dauerhafte Boni", 28, CR, D.F8)); L.append(note("%d Punkte. Du bekommst sie am Ende jedes Durchlaufs, für Erfolge und Relikte." % M.pts))
			for k in D.BOONS: var l: int = M.boons.get(k, 0); L.append(card("%s %d/5" % [D.BOONS[k][0], l], D.BOONS[k][1], [small(btn("boon:" + k, "%d Punkte" % (8 + l * 8), {"off": M.pts < 8 + l * 8, "c": "buy"})) if l < 5 else small(lab("Maximal", 16, MUT, null, false), 70)]))
			L.append(btn("back", "Zurück"))
		"ach":
			L.append(lab("Erfolge", 28, CR, D.F8)); for k in D.ACH: L.append(card(D.ACH[k][0], D.ACH[k][1], [], icon_pic("star", Color("#ffd23f") if M.ach.has(k) else Color("#57432f"))))
			L.append(btn("back", "Zurück"))
		"coll": L.append(lab("Sammlung", 28, CR, D.F8)); L.append_array(coll()); L.append(btn("back", "Zurück"))
		"end":
			var S = G.S; var g := []
			for a in [["Zombies", S.stats.kills], ["Kopfschüsse", S.stats.heads], ["Beste Serie", S.stats.combo], ["Sterne", S.stars], ["Tiefste Ebene", G.X.deep + 1], ["Räume", G.X.rooms.size()], ["Verluste", S.stats.lost], ["Kolosse", S.stats.boss]]: g.append(wide(str(a[1]), a[0]))
			L.append(grid(2, g)); for l in S.log.filter(func(l): return l.b).slice(0, 2): L.append(lab(l.t, 17))
			L.append(lab("+%d Punkte für dauerhafte Boni." % get_meta("pts", 0), 20, AM, D.F8)); L.append(grid(2, [btn("page:boons", "Boni kaufen"), btn("back", "Hauptmenü", {"c": "buy"})]))
	if p in ["main", "end"]:
		var t := lab("BUNKER ZERO" if p == "main" else "LEGENDE" if G.S.won else "GEFALLEN", 62, CR, D.F8, false); var s := lab("Die letzten 30 Tage" if p == "main" else "Tag %d, %s" % [G.S.day, "noch vor dem Ausbruch" if G.S.phase == "prep" else "%d. Nacht nach dem Ausbruch" % (G.night() + 1)], 24, AM, D.F7, false); var y := inset_top + W.y * 0.09
		for l in [[t, y, 14], [s, y + 70, 8]]: title_box.add_child(l[0]); l[0].horizontal_alignment = 1; l[0].position = Vector2(0, l[1]); l[0].size.x = W.x; l[0].add_theme_constant_override("outline_size", l[2]); l[0].add_theme_color_override("font_outline_color", Color("#1a0c06"))
	var pn := box(Color(BG, 0.94), 18, 14); var sc := ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER; sc.scroll_deadzone = 14; pn.add_child(sc); var v := vb(9); v.mouse_filter = Control.MOUSE_FILTER_PASS; sc.add_child(v); for c in L: v.add_child(c)
	title_box.add_child(pn); set_meta("tp", pn); lay_title.call_deferred()
func lay_title() -> void:
	var pn = get_meta("tp", null)
	if not is_instance_valid(pn) or not title_box.visible: return
	var W := R.size; var w := minf(W.x - 24, 460); var mx := W.y - inset_top - inset_bot - (24.0 if not page in ["main", "end"] else W.y * 0.09 + 125); var v: Control = pn.get_child(0).get_child(0); pn.size.x = w; var h := minf(mx, v.get_combined_minimum_size().y + 30); pn.size = Vector2(w, h); pn.position = Vector2((W.x - w) / 2, W.y - inset_bot - 12 - h)
func show_end(pts: int) -> void: set_meta("pts", pts); sheet = null; render_modal(); title_page("end"); changed()

# ---------- Anzeige ----------
func toast(t: String) -> void: clear(toast_box); var l := lab(t, 18, DK, D.F7); l.horizontal_alignment = 1; toast_box.add_child(l); toast_t = 2.8
func ticker(t: String, bad: bool) -> void:
	if G.demo or Guide.tut_on(): return
	clear(tick_box); tick_box.add_child(lab(t, 17, Color("#ffb08a") if bad else CR)); tick_t = 6
func render_hud() -> void:
	var S = G.S; var P: bool = S.phase == "prep"; var h := int(S.h) % 24; var ex: bool = G.lvl_of("radio") >= 2; var d: int = maxi(0, (S.outbreak if ex else G.C.outbreakDay) - S.day); var n: int = G.home().size(); var X = G.X
	var v := {"energy": int(S.energy), "money": G.fmt(S.res.money), "mat": G.fmt(S.res.mat), "food": G.fmt(S.res.food), "water": G.fmt(S.res.water), "power": roundi(S.bat), "ammo": G.fmt(S.res.ammo)}
	var low := {"energy": S.energy < 3, "food": S.res.food < n * 4, "water": S.res.water < n * 4, "power": X.dark > 0, "ammo": not P and S.res.ammo < 10}; var vis := ["energy", "money", "mat", "food", "water"] if P else ["energy", "mat", "food", "water", "power", "ammo"]
	if P and X.dark: vis.append("power")
	var key := "%s%s%s%s%s" % [v, low, h, d, S.day]
	if key == hud_key: return
	hud_key = key; clear(hud); var V := vb(5); hud.add_child(V); var t := hb(); V.add_child(t); t.add_child(lab("Tag %d   %02d:00" % [S.day, h], 21, CR, D.F8)); var c := lab(("Ausbruch in %d %s%s" % [d, "Tag" if d == 1 else "Tagen", "" if ex else " (±2)"] if d > 0 else "Ausbruch jederzeit!") if P else "%d. Nacht nach dem Ausbruch" % (G.night() + 1), 18, Color("#ff8a5a") if not P or d <= 5 else MUT, D.F7, false); t.add_child(c); var r := hb(2); V.add_child(r)
	for k in vis: var q := hb(4); var cc := Color("#ff7a55") if low.get(k) else CR; q.add_child(ico(k, 22, Color("#ff7a55") if low.get(k) else AM)); q.add_child(lab(str(v[k]), 19, cc, D.F7, false)); r.add_child(q)
func render_side() -> void:
	clear(side); side.add_theme_constant_override("separation", 7); var S = G.S; var P: bool = S.phase == "prep"; var o := {"col": 1, "is": 24, "fs": 14, "pad": 6}
	var mk := func(a, t, ic, on = false): var b := btn(a, t, o.merged({"ic": ic, "c": "on" if on else ""})); b.custom_minimum_size = Vector2(76, 58); b.size_flags_horizontal = Control.SIZE_SHRINK_END; side.add_child(b)
	if not P and S.h >= 16: mk.call("quiet", "Still" if S.quiet else "Laut", "quiet", S.quiet)
	mk.call("speed", "Pause" if G.paused else "Schnell" if S.spd == 2 else "Normal", "pause" if G.paused else "fast" if S.spd == 2 else "play", G.paused); mk.call("skip", "Stopp" if G.ff else "Tag beenden" if P else "Bis abends", "moon", G.ff)
func render_tabs() -> void:
	clear(tabs); var h := hb(5); tabs.add_child(h); var cur: String = {"dig": "more", "tech": "more", "info": "more", "menu": "more", "help": "more", "coll": "more", "person": "people", "staff": "people", "cell": "build"}.get(sheet, sheet if sheet else "")
	for t in [["build", "Bauen", "build"], ["people", "Leute", "people"], ["map", "Stadt" if G.S.phase == "prep" else "Draußen", "map"], ["more", "Mehr", "menu"]]: var b := btn("tab:" + t[0], t[1], {"col": 1, "ic": t[2], "is": 26, "fs": 16, "pad": 4, "c": "on" if cur == t[0] else ""}); h.add_child(b)
func render_mode() -> void:
	var m: Dictionary = G.world.mode; clear(mode_bar); mode_bar.visible = not m.is_empty() and sheet == null
	if not mode_bar.visible: return
	var h := hb(); mode_bar.add_child(h); h.add_child(lab("Feld zum Abstützen antippen" if m.has("sup") else "Platz für %s wählen" % D.ROOMS[m.t].n if m.has("t") else "Raum für die Zuweisung antippen" if m.has("assign") else "Feld zum Sprengen antippen" if m.has("bomb") else "Felder zum Graben markieren", 18, CR, D.F7)); h.add_child(small(btn("cancel", "Fertig" if m.has("sup") or m.has("mark") else "Abbrechen"), 96))
func guide_tick(dt: float) -> void:
	gt -= dt
	if gt > 0: return
	gt = 0.15; var S = G.S; var t := ""; var s := ""; var tut := Guide.tut_on(); pulse = ""
	if tut:
		if Guide.step_ok():
			S.tut += 1; Snd.play("find"); changed()
			if S.tut >= 6: S.tut = 99; S.res.money += 100; G.ask({"t": "Gut gemacht!", "x": "Das war der Ablauf: graben, bauen, arbeiten, einkaufen, Tag beenden. Oben steht ab jetzt immer dein nächstes Ziel mit Belohnung. Und achte auf die Nächte: Manchmal streunt schon jetzt etwas durch den Garten. (+100 €)", "o": [{"t": "Alles klar"}]})
			G.save(); gt = 0; return
		var st := Guide.step(); t = st[0]; pulse = st[1]; s = "Schritt %d von 6" % (S.tut + 1)
	elif S.goal < Guide.GOALS.size():
		var g = Guide.GOALS[S.goal]
		if G.modal == null and not G.in_battle and G.seq == null and g[1].call(): G.gain(g[2]); S.goal += 1; Snd.play("win"); toast("Ziel erreicht! " + Guide.rew(g[2])); changed(); return
		t = g[0]; s = "Belohnung: " + Guide.rew(g[2])
	goal.visible = t != "" and not G.in_battle and G.seq == null and (sheet == null or tut); var k := t + s
	if k != goal_key:
		goal_key = k; clear(goal); var c: Control
		if tut: c = box(CR, 13, 11); var h := hb(); c.add_child(h); var v := vb(); h.add_child(v); v.add_child(lab(t, 20, DK, D.F7)); v.add_child(lab(s, 15, Color("#6b4a2e"))); h.add_child(small(btn("tutskip", "Überspringen", {"fs": 15}), 100))
		else: c = btn("goalgo", t, {"s": s, "al": 0, "pad": 12, "ic": "star", "is": 26})
		goal.add_child(c)
func _process(dt: float) -> void:
	var W := R.size; var sa := DisplayServer.get_display_safe_area(); var ws := DisplayServer.window_get_size(); var mob := OS.has_feature("mobile")
	if mob and ws.y > 0: inset_top = maxf(0, sa.position.y * W.y / ws.y); inset_bot = maxf(0, (ws.y - sa.end.y) * W.y / ws.y)
	var play: bool = not G.demo and not G.over and not G.S.is_empty(); var calm: bool = play and not G.in_battle and G.seq == null
	if bomb and is_instance_valid(bomb.get("node")): bomb.a += dt * bomb.v; bomb.p = absf(fmod(bomb.a, 2) - 1); bomb.node.queue_redraw()
	hud.visible = calm; tabs.visible = calm; side.visible = calm and sheet == null and G.world.mode.is_empty(); seq_lab.visible = play and G.seq != null
	if not calm: panel.visible = false; mode_bar.visible = false; goal.visible = false; sus_box.visible = false
	if seq_lab.visible: seq_lab.text = G.SEQ[maxi(0, G.seq.i)][1]; seq_lab.position = Vector2(24, W.y * 0.62); seq_lab.size.x = W.x - 48
	if title_box.visible: lay_title()
	if play: guide_tick(dt)
	if calm:
		if dirty: dirty = false; render_sheet(); render_side(); render_tabs(); render_mode(); hud_key = ""
		render_hud(); var S = G.S; hud.position = Vector2(8, inset_top + 7); hud.size = Vector2(W.x - 16, 0); var y: float = hud.position.y + hud.size.y + 7
		if goal.visible and goal.get_child_count(): var c: Control = goal.get_child(0); goal.position = Vector2(8, y); c.size = Vector2(W.x - 16, 0); y += c.size.y + 7
		var th: float = tabs.get_combined_minimum_size().y + inset_bot; tabs.position = Vector2(0, W.y - th); tabs.size = Vector2(W.x, th); var by := W.y - th - 8
		if panel.visible: var top := maxf(y, W.y * 0.27); panel.position = Vector2(6, top); panel.size = Vector2(W.x - 12, by - top)
		side.size = Vector2.ZERO; side.position = Vector2(W.x - side.size.x - 8, by - side.size.y); mode_bar.position = Vector2(8, by - mode_bar.size.y); mode_bar.size = Vector2(W.x - 16, 0)
		var nt: bool = S.phase == "after" and S.h >= 16 and G.on_lvl("watch") > 0; sus_box.visible = sheet == null and (S.phase == "prep" and S.sus >= 20 or nt)
		if sus_box.visible:
			var tx := "Heute Nacht: etwa %d Zombies" % G.wave_info() if nt else ("Verdacht zu hoch: %d" if S.sus >= 50 else "Verdacht: %d") % int(S.sus)
			if sus_box.get_child_count() == 0 or sus_box.get_child(0).text != tx: clear(sus_box); sus_box.add_child(lab(tx, 16, Color("#ff8a5a") if nt or S.sus >= 50 else CR, D.F7, false))
			sus_box.size = Vector2.ZERO; sus_box.position = Vector2(8, y); y += sus_box.size.y + 6
		tick_t -= dt; tick_box.visible = tick_t > 0 and sheet == null
		if tick_box.visible: tick_box.position = Vector2(8, y); tick_box.size = Vector2(W.x - 16, 0)
	else: tick_box.visible = false
	toast_t -= dt; toast_box.visible = toast_t > 0 and play and not G.in_battle
	if toast_box.visible: toast_box.size = Vector2(minf(W.x - 40, 380), 0); toast_box.position = Vector2((W.x - toast_box.size.x) / 2, W.y - 210 - inset_bot)
	var pb = btns.get(pulse) if pulse != "" else null; pulse_box.visible = calm and G.modal == null and is_instance_valid(pb) and pb.is_visible_in_tree()
	if pulse_box.visible:
		var k := 3 + sin(G.clock * 6) * 3; var r: Rect2 = pb.get_global_rect(); pulse_box.position = r.position - Vector2(k, k); pulse_box.size = r.size + Vector2(k, k) * 2
		if panel.visible and get_meta("pl", "") != pulse and panel.get_child(0).get_child(1).is_ancestor_of(pb): panel.get_child(0).get_child(1).ensure_control_visible(pb)
	set_meta("pl", pulse)
