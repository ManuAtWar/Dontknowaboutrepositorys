extends Control
## Deine Sachen: links was du traegst und ausprobieren kannst, Mitte was du kennst, rechts was du kannst.

var v: Survival
var _mix: Array = []
var _own: VBoxContainer
var _know: VBoxContainer
var _can: VBoxContainer
var _try: Button
var _dna: Array = []
var _choosing := false

func setup(s: Survival) -> void:
	v = s
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var back := Panel.new()
	back.set_anchors_preset(Control.PRESET_CENTER)
	back.offset_left = -590; back.offset_right = 590
	back.offset_top = -330; back.offset_bottom = 330
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.052, 0.042, 0.93)
	sb.set_corner_radius_all(6)
	sb.border_color = Color(1.0, 0.70, 0.38, 0.35)
	sb.set_border_width_all(1)
	back.add_theme_stylebox_override("panel", sb)
	add_child(back)
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 34; h.offset_right = -34; h.offset_top = 26; h.offset_bottom = -26
	h.add_theme_constant_override("separation", 34)
	back.add_child(h)
	_own = _column(h, 300)
	_know = _column(h, 430)
	_can = _column(h, 300)

func _column(h: HBoxContainer, w: float) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.x = w
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(sc)
	var b := VBoxContainer.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_constant_override("separation", 5)
	sc.add_child(b)
	return b

func _text(b: Control, t: String, size_ := 18, c := Color(0.96, 0.91, 0.82), title := false) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", v.g.hud.title_font if title else v.g.hud.text_font)
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", c)
	b.add_child(l)
	return l

func _button(b: Control, t: String, on: Callable, lit := false, off := false) -> Button:
	var q := Button.new()
	q.text = t
	q.disabled = off
	q.focus_mode = Control.FOCUS_NONE
	q.alignment = HORIZONTAL_ALIGNMENT_LEFT
	q.add_theme_font_override("font", v.g.hud.text_font)
	q.add_theme_font_size_override("font_size", 19)
	for n: String in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1.0, 0.70, 0.38, 0.30 if lit else (0.16 if n == "hover" else 0.06))
		if n == "disabled": sb.bg_color.a = 0.02
		sb.set_corner_radius_all(4)
		sb.content_margin_left = 12; sb.content_margin_top = 6; sb.content_margin_bottom = 6
		q.add_theme_stylebox_override(n, sb)
	q.pressed.connect(on)
	b.add_child(q)
	return q

func toggle() -> void:
	if visible: close()
	else: open()

func open() -> void:
	visible = true
	_mix.clear()
	if not v.g.bot:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	refresh()

func close() -> void:
	if not visible or _choosing:
		return
	visible = false
	if v.g.playing and not v.g.bot:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func refresh() -> void:
	if not visible or _choosing:
		return
	for b: VBoxContainer in [_own, _know, _can]:
		for c in b.get_children():
			b.remove_child(c)
			c.queue_free()
	var s: Dictionary = v.s
	_text(_own, "Du trägst", 30, Color(1.0, 0.76, 0.46), true)
	_text(_own, "Klick an, was du zusammenlegen willst.", 16, Color(0.8, 0.74, 0.65))
	var any := false
	for k: String in Survival.DINGE:
		if int(s.get(k, 0)) > 0:
			any = true
			var n: String = Survival.DINGE[k]
			if k == "dunkel" and k in s.wissen: n += " (giftig!)"
			_button(_own, "%s  ×%d" % [n, s[k]], func() -> void:
				if k in _mix: _mix.erase(k)
				elif _mix.size() < 3: _mix.append(k)
				refresh(), k in _mix)
	for k: String in s.funde:
		_text(_own, "★ " + v.funde.ALLE[k][0], 19, Color(1.0, 0.80, 0.50))
		_text(_own, v.funde.ALLE[k][1], 15, Color(0.78, 0.72, 0.63))
	if not any:
		_text(_own, "Nichts. Nicht mal Taschen.", 18, Color(0.7, 0.65, 0.58))
	_mix = _mix.filter(func(k: String) -> bool: return int(s.get(k, 0)) > 0)
	_try = _button(_own, "Ausprobieren: " + " + ".join(_mix.map(func(k: String) -> String: return Survival.DINGE[k])) if _mix else "Ausprobieren", func() -> void:
		var m := _mix.duplicate()
		_mix.clear()
		v.try_mix(m)
		refresh(), true, _mix.is_empty())
	_text(_know, "Du kennst", 30, Color(1.0, 0.76, 0.46), true)
	if s.rezepte.is_empty():
		_text(_know, "Noch gar nichts. Leg Dinge zusammen und schau, was passiert.", 18, Color(0.7, 0.65, 0.58))
	for r: String in s.rezepte:
		var q: Array = Survival.REZEPTE[r]
		var cost: Array = q[1].keys().map(func(k: String) -> String: return "%d %s" % [q[1][k], Survival.DINGE[k]])
		var have: bool = r in Survival.EINMAL and s[r]
		_button(_know, "%s%s" % [q[0], "  ✓" if have else ("  bauen" if r in Survival.BAUEN else "")], v.craft.bind(r), false, not v.can(r))
		_text(_know, "%s  %s" % [", ".join(cost), q[2]], 15, Color(0.78, 0.72, 0.63))
	if s.kap in [7, 17]: # die Geschichte ist erzaehlt: jederzeit weiter in die naechste Zeit
		_button(_can, "Zeitsprung in die Eiszeit …" if s.kap == 7 else "Zeitsprung zu den ersten Bauern …", choose_dna, true)
	_text(_can, "Du kannst", 30, Color(1.0, 0.76, 0.46), true)
	for k: String in Survival.KOENNEN:
		var l := v.lvl(k)
		var x := float(s.koennen.get(k, 0.0))
		_text(_can, "%s: %s%s" % [Survival.KOENNEN[k], Survival.RANG[l], "  (DNA)" if k in s.dna else ""], 18)
		var p := ProgressBar.new()
		p.show_percentage = false
		p.custom_minimum_size.y = 6
		p.max_value = 1.0
		var i := mini(l, 3)
		p.value = 1.0 if l >= 4 else clampf((x - Survival.STUFEN[i]) / (Survival.STUFEN[i + 1] - Survival.STUFEN[i]), 0.0, 1.0)
		var bg := StyleBoxFlat.new(); bg.bg_color = Color(1, 1, 1, 0.10); bg.set_corner_radius_all(3)
		var fg := StyleBoxFlat.new(); fg.bg_color = Color(1.0, 0.68, 0.34); fg.set_corner_radius_all(3)
		p.add_theme_stylebox_override("background", bg)
		p.add_theme_stylebox_override("fill", fg)
		_can.add_child(p)

## Ende der Epoche: drei Dinge gehen in die Blutlinie ueber
func choose_dna() -> void:
	_choosing = false
	visible = true
	_dna.clear()
	if v.g.bot:
		visible = false
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_show_dna()

func _show_dna() -> void:
	_choosing = false
	for b: VBoxContainer in [_own, _know, _can]:
		for c in b.get_children():
			b.remove_child(c)
			c.queue_free()
	_choosing = true
	_text(_own, "Deine DNA", 30, Color(1.0, 0.76, 0.46), true)
	_text(_own, "Deine Nachfahren werden fast alles vergessen. Bis zu drei Dinge bleiben im Blut. Wähle, was du am besten kannst.", 18)
	for k: String in Survival.DNA:
		if v.lvl(k) >= 2:
			_button(_know, "%s  (%s, %s)" % [Survival.DNA[k], Survival.KOENNEN[k], Survival.RANG[v.lvl(k)]], func() -> void:
				if k in _dna: _dna.erase(k)
				elif _dna.size() < 3: _dna.append(k)
				_show_dna(), k in _dna)
	if World.epoche <= 2:
		_text(_can, "Der Zeitsprung", 30, Color(1.0, 0.76, 0.46), true)
		_text(_can, "30.000 Jahre vergehen. Das Eis schmilzt, das Tal wird grün. Deine Nachfahren jagen noch, aber jemand hat ein Korn in die Erde gesteckt." if World.epoche == 2 else "40.000 Jahre vergehen. Das Tal liegt unter Schnee. Von deiner Hütte steht nur noch eine Ruine, aber deine Bilder sind noch da.", 17, Color(0.8, 0.74, 0.65))
		_button(_can, "In die Eiszeit springen" if World.epoche == 1 else "Zu den ersten Bauern springen", func() -> void:
			_choosing = false
			visible = false
			v.s.dna = _dna.duplicate()
			v.g.save_game()
			v.g.zeitsprung(_dna.duplicate(), false, World.epoche + 1), true)
	else:
		_text(_can, "Die nächste Epoche, die Metallzeit, ist noch nicht gebaut. Bis dahin lebst du mit deiner Wahl im Tal weiter.", 17, Color(0.8, 0.74, 0.65))
	_button(_can, "Noch hier bleiben" if World.epoche <= 2 else "Weiterleben", func() -> void:
		v.s.dna = _dna.duplicate()
		_choosing = false
		close()
		v.g.save_game(), true)
