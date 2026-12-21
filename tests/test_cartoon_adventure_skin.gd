extends SceneTree
const Cartoon = preload("res://scripts/ui/cartoon_adventure_skin.gd")
const Wave = preload("res://scripts/ui/cartoon_wave_bar.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if not Cartoon.available():
		print("Cartoon demo not installed; Royal fallback remains active.")
		quit(0)
		return
	var failures := 0
	var navy := Color("#20263c")
	var lime := Color("#b4e82a")
	for pixel in [Cartoon.recolor_pixel(navy, false), Cartoon.recolor_pixel(lime, true)]:
		if not (pixel.g > pixel.r and pixel.g > pixel.b):
			failures += 1
	var sample := Color(0.9, 0.15, 0.2, 0.4)
	var normal := Cartoon.recolor_pixel(sample, false)
	var active := Cartoon.recolor_pixel(sample, true)
	var muted := Cartoon.recolor_pixel(sample, false, true)
	if active.g <= normal.g or normal.g <= muted.g or not is_equal_approx(active.a, sample.a):
		failures += 1
	var neutral := Color(1.0, 1.0, 1.0, 0.5)
	if Cartoon.recolor_pixel(neutral, true) != neutral:
		failures += 1
	if not is_equal_approx(Cartoon.recolor_pixel(Color(0.2, 0.3, 0.8, 0.4), false).a, 0.4):
		failures += 1
	if Cartoon.button().texture != Cartoon.art(Cartoon.BUTTON):
		failures += 1
	if Cartoon.button(true).texture != Cartoon.art(Cartoon.ACTIVE):
		failures += 1
	var wave := Wave.new()
	wave.size = Vector2(300, 24)
	root.add_child(wave)
	wave.set_wave(3, 10)
	if not is_equal_approx(wave.fill_width(), 292.0 * 0.3):
		failures += 1
	wave.set_wave(0, 10)
	if not is_zero_approx(wave.fill_width()):
		failures += 1
	wave.queue_free()
	var status := Control.new()
	var bar := Control.new()
	bar.name = "Barra"
	status.add_child(bar)
	var track := TextureRect.new()
	track.name = "bar_track"
	bar.add_child(track)
	var name_label := Label.new()
	status.add_child(name_label)
	Cartoon.compact_actor_status(status)
	if name_label.visible or not bar.visible or status.size != Vector2(180, 20) or track.size != Vector2(180, 12):
		failures += 1
	status.free()
	var scene := Control.new()
	root.add_child(scene)
	var section := Control.new()
	section.name = "Habilidades"
	scene.add_child(section)
	var panel := Control.new()
	panel.name = "Painel_Habilidades"
	section.add_child(panel)
	var group := Control.new()
	group.name = "Habilidades_do_Heroi_Tigran"
	group.size = Vector2(1024, 188)
	panel.add_child(group)
	Cartoon.build_party_row(group)
	Cartoon.update_party_row(scene, 0, 75, 100, 12)
	var row_fill := group.get_node("CartoonHPFill") as TextureRect
	if not is_equal_approx(row_fill.size.x, 309.0):
		failures += 1
	if (group.get_node("CartoonHPText") as Label).text != "75 / 100":
		failures += 1
	if (group.get_node("CartoonLevel") as Label).text != "NV. 12":
		failures += 1
	scene.queue_free()
	await process_frame
	print("Cartoon asset and progress checks: ", failures, " failures")
	quit(failures)
