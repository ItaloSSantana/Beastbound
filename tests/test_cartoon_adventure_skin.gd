extends SceneTree
const Cartoon = preload("res://scripts/ui/cartoon_adventure_skin.gd")
const Wave = preload("res://scripts/ui/cartoon_wave_bar.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if not Cartoon.available():
		push_error("Kenney UI assets are missing.")
		quit(1)
		return
	var failures := 0
	var original := load(Cartoon.ROOT + Cartoon.BUTTON) as Texture2D
	if Cartoon.art(Cartoon.BUTTON) != original:
		failures += 1
	if Cartoon.plate("button").texture == null:
		failures += 1
	if Cartoon.plate("active").texture == null:
		failures += 1
	if Cartoon.button().texture != original or Cartoon.button(true).texture != original:
		failures += 1
	if Cartoon.button().modulate_color == Cartoon.button(true).modulate_color:
		failures += 1
	var skill_label := Label.new()
	root.add_child(skill_label)
	skill_label.text = "Investida bestial"
	Cartoon.style_skill_caption(skill_label)
	if skill_label.size.x != 204.0 or skill_label.size.y != 74.0 or not skill_label.clip_text:
		failures += 1
	if Cartoon.button().modulate_color == Cartoon.button(true).modulate_color:
		failures += 1
	skill_label.queue_free()
	var sample := Panel.new()
	root.add_child(sample)
	sample.size = Vector2(320, 100)
	sample.add_theme_stylebox_override("panel", Cartoon.button(true))
	var wave := Wave.new()
	wave.size = Vector2(300, 24)
	root.add_child(wave)
	wave.set_wave(3, 10)
	if not is_equal_approx(wave.fill_width(), 292.0 * 0.3):
		failures += 1
	wave.set_wave(0, 10)
	if not is_zero_approx(wave.fill_width()):
		failures += 1
	sample.queue_free()
	wave.queue_free()
	await process_frame
	print("Kenney asset and progress checks: ", failures, " failures")
	quit(failures)
