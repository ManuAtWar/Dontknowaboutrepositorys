extends Node3D
## Rendert die Welt aus mehreren Blickwinkeln: godot res://tests/view.tscn -- <Zielordner>
func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var t := Time.get_ticks_msec()
	var w := World.new()
	add_child(w)
	w.build(2)
	print("Weltaufbau ms ", Time.get_ticks_msec() - t)
	var cam := Camera3D.new()
	cam.far = 5000
	cam.fov = 60
	add_child(cam)
	var i := 0
	for v: Array in [[7.0, Vector3(-60, 3, 70), Vector3(-30, 6, 0)], [10.0, Vector3(14, 2, 6), Vector3(-10, 1, -40)], [17.6, Vector3(38, 3, -36), Vector3(47, 4, -62)], [23.0, Vector3(-40, 3, 40), Vector3(-60, 9, -40)]]:
		w.hour = v[0]
		var p: Vector3 = v[1]
		var q: Vector3 = v[2]
		cam.position = w.ground(p) + Vector3(0, p.y, 0)
		cam.look_at(w.ground(q) + Vector3(0, q.y, 0))
		w.advance(0, cam.position, Vector3(999, 0, 999))
		for k in 5:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/v%d.png" % [out, i])
		i += 1
	get_tree().quit()
