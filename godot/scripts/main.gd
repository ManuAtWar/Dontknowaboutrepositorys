extends Node
var save_t := 0.0
var slow_t := 0.0
func _ready() -> void:
	get_tree().quit_on_go_back = false; Engine.max_fps = 60
	var w = preload("res://scripts/world.gd").new(); var b = preload("res://scripts/battle.gd").new(); var u = preload("res://scripts/ui.gd").new(); add_child(w); add_child(b); add_child(u); u.show_title()
func _process(dt: float) -> void:
	dt = minf(dt, 0.05); G.clock += dt; step(dt); G.world.tick(dt)
	# Nach echter Zeit speichern: im Tutorial und in der Pause steht die Spieluhr.
	save_t += dt
	if save_t > 3 and G.modal == null: save_t = 0; G.save()
	# Ruckelt es länger, einmalig auf sparsame Grafik umstellen (nicht, wenn selbst eingestellt)
	slow_t = slow_t + dt if Engine.get_frames_per_second() < 36 and G.clock > 6 and not G.silent else 0.0
	if slow_t > 4 and not G.META.get("fxset") and not G.META.get("lowfx"): G.META["lowfx"] = true; G.save_meta()
func step(dt: float) -> void:
	if G.S.is_empty() or G.over: return
	if G.demo: G.move_people(dt); return
	if G.in_battle: G.battle.tick(dt); return
	if G.modal != null or G.ui.sheet or G.paused: return
	Guide.tips()
	if G.modal != null: return
	if Guide.tut_on() and G.S.tut < 5: G.move_people(dt); return
	var k: float = 14.0 if G.ff else float(G.S.spd); var m := ceili(k / 2) if k > 4 else 1
	for i in m:
		if G.modal != null or G.over or G.in_battle: break
		G.sim(dt * k / m)
		var u: float = G.ui.get_meta("until", 0.0)
		if G.ff and (u > 0 and G.S.h >= u or G.S.phase == "after" and G.S.h >= 20.9 and G.S.h < 22): G.ff = false; G.ui.set_meta("until", 0.0); G.ui.changed(); break
	if not G.ff: G.ui.set_meta("until", 0.0)
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_WM_CLOSE_REQUEST or w == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if G.S.is_empty() or G.demo or G.over: return
		G.save()
		if w == NOTIFICATION_APPLICATION_PAUSED and not G.in_battle: G.paused = true; G.ui.changed()
	if w == NOTIFICATION_WM_GO_BACK_REQUEST:
		if G.ui.sheet: G.ui.close_sheet()
		elif G.demo and G.ui.page != "main": G.ui.show_title()
		elif G.demo: get_tree().quit()
		elif not G.in_battle and G.modal == null: G.ui.open_sheet("menu")
