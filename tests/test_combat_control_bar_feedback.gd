extends SceneTree

var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	preload("res://tests/navigation_fixture.gd").prepare(self)
	var shell := (load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(shell)
	current_scene = shell
	await process_frame
	await process_frame
	var screen := shell.get("screen") as Control
	var hud := screen.get_node_or_null("AdventureNativeHUD") as Control
	check(hud != null, "HUD montado")
	if hud == null:
		quit(1)
		return
	var manager := root.get_node("GameManager")
	manager.call("set_paused", false)
	manager.call("set_repeat_enabled", false)
	var pause := hud.get_node("Stage/Pause") as Button
	var repeat := hud.get_node("Stage/Repeat") as Button
	pause.pressed.emit()
	await create_timer(0.25).timeout
	check(bool(manager.call("is_paused")), "Pausa altera combate")
	pause.pressed.emit()
	repeat.pressed.emit()
	await create_timer(0.25).timeout
	check(bool(manager.call("is_repeat_enabled")), "Repetição altera combate")
	manager.call("set_paused", false)
	manager.call("set_repeat_enabled", false)
	hud.call("apply_safe_insets", 42.0, 30.0)
	check(is_equal_approx((hud.get_node("Stage") as Control).position.y, 42.0), "Safe Area superior")
	var bottom := hud.get_node("Bottom") as Control
	var m := preload("res://scripts/ui/figma_adventure_ui.gd").metrics(hud.size, 42, 30)
	check(is_equal_approx(bottom.position.y, hud.size.y - 30 - 884.5 * m.y * preload("res://scripts/ui/figma_adventure_ui.gd").VERTICAL_RATIO), "Safe Area inferior")
	(hud.get_node("Stage/Map") as Button).pressed.emit()
	await process_frame
	check(shell.get("active_tab") == &"map", "Mapa navega")
	print("Controles Figma: ", "OK" if failures == 0 else "FALHOU")
	quit(1 if failures else 0)
