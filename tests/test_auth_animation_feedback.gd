extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var ui := (load("res://scenes/auth/login_screen.tscn") as PackedScene).instantiate() as Control
	root.add_child(ui)
	await process_frame
	var group := ui.get_node("IllustratedCanvas/PanelGroup/Form/Figma_53") as Control
	var visual := group.get_node("Visual") as Control
	var button: Button
	for child in group.get_children():
		if child is Button:
			button = child
	assert(button != null)
	var area := button.get_rect()
	button.button_down.emit()
	await create_timer(0.15).timeout
	assert(visual.scale.x < 1.0)
	assert(button.get_rect() == area)
	button.button_up.emit()
	await create_timer(0.20).timeout
	assert(visual.scale.is_equal_approx(Vector2.ONE))
	ui.call("_set_mode", "register")
	ui.call("_set_mode", "login")
	await create_timer(0.25).timeout
	assert(is_equal_approx((ui.get_node("IllustratedCanvas/PanelGroup/Form") as Control).modulate.a, 1.0))
	ui.queue_free()
	print("Auth animation feedback checks passed")
	quit()
