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
	check(hud != null, "Aventura monta HUD nativo")
	if hud == null:
		quit(1)
		return
	var pause := hud.get_node("Stage/Content/Actions/Pause") as Button
	var repeat := hud.get_node("Stage/Content/Actions/Repeat") as Button
	var map := hud.get_node("Stage/Content/Actions/Map") as Button
	var manager := root.get_node("GameManager")
	manager.call("set_paused", false)
	manager.call("set_repeat_enabled", false)
	await process_frame
	check(pause.is_visible_in_tree() and repeat.is_visible_in_tree() and map.is_visible_in_tree(), "Controles visíveis")
	check(pause.get_global_rect().end.x < repeat.get_global_rect().position.x, "Ações separadas")
	check(repeat.get_global_rect().end.x < map.get_global_rect().position.x, "Mapa separado")
	pause.button_down.emit()
	await create_timer(0.2).timeout
	check(pause.scale.x < 1.0, "Pressão anima botão")
	pause.button_up.emit()
	pause.pressed.emit()
	await create_timer(0.25).timeout
	check(bool(manager.call("is_paused")), "Pausa altera combate")
	check((pause.get_node("Content/Caption") as Label).text == "Retomar", "Legenda acompanha pausa")
	check(pause.scale.is_equal_approx(Vector2.ONE), "Escala restaurada")
	repeat.pressed.emit()
	await create_timer(0.2).timeout
	check(bool(manager.call("is_repeat_enabled")), "Repetição altera combate")
	check((repeat.get_node("Content/Caption") as Label).text == "Loop ativo", "Legenda acompanha repetição")
	manager.call("set_paused", false)
	manager.call("set_repeat_enabled", false)
	hud.call("apply_safe_insets", 42.0, 30.0)
	check(is_equal_approx((hud.get_node("Stage") as Control).offset_top, 317.0), "Safe Area superior")
	check(is_equal_approx((hud.get_node("Bottom") as Control).offset_bottom, -230.0), "Safe Area inferior")
	var before := (shell.get("global_header") as Control).get_instance_id()
	map.pressed.emit()
	await process_frame
	check(shell.get("active_tab") == &"map", "Mapa navega")
	check((shell.get("global_header") as Control).get_instance_id() == before, "Cabeçalho global persistente")
	print("Controles nativos da Aventura: ", "OK" if failures == 0 else "FALHOU")
	quit(1 if failures else 0)
