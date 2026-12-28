extends Node
## Klänge und Musik, die sich an Tag, Nacht und Kampf anpasst.
var pool := []; var last := {}; var music := {}; var cur := ""; var cache := {}
func _ready() -> void:
	for i in 14:
		var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	for k in ["day", "night", "battle"]:
		var p := AudioStreamPlayer.new(); var s = load("res://audio/music_%s.ogg" % k); s.loop = true; p.stream = s; p.volume_db = -60; add_child(p); music[k] = p
func play(k: String, vol := 0.0, pitch := 1.0) -> void:
	if G.META.mute or G.demo or G.silent: return
	var n := Time.get_ticks_msec()
	if n - last.get(k, -999) < 40: return
	last[k] = n
	if not cache.has(k): cache[k] = load("res://audio/%s.wav" % k)
	for p in pool:
		if not p.playing: p.stream = cache[k]; p.volume_db = vol; p.pitch_scale = pitch * randf_range(0.94, 1.06); p.play(); return
func _process(dt: float) -> void:
	if G.silent: return
	var want := "" if G.META.mute or G.META.get("nomusic") else "battle" if G.in_battle or G.seq != null else "night" if G.demo or G.S and (G.S.phase == "after" or G.S.h >= 20) else "day"
	for k in music:
		var p = music[k]; var to := -11.0 if k == want else -60.0
		if k == want and not p.playing: p.play()
		p.volume_db = move_toward(p.volume_db, to, dt * (60 if k == want else 32))
		if p.volume_db <= -59 and p.playing and k != want: p.stop()
func buzz(ms: int) -> void:
	if G.META.vib and not G.demo and not G.silent: Input.vibrate_handheld(ms)
