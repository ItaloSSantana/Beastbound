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
	await process_frame
	print("Cartoon asset and progress checks: ", failures, " failures")
	quit(failures)
