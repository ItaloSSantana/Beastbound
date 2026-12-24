extends SceneTree

var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("_run")

func chrome_visible(shell: Node) -> bool:
	return (shell.get_node("FigmaGlobalHeader") as Control).visible and (shell.get_node("FigmaGlobalNavigation") as Control).visible

func _run() -> void:
	preload("res://tests/navigation_fixture.gd").prepare(self)
	var shell := (load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(shell)
	current_scene = shell
	await process_frame
	for route in [&"adventure", &"heroes", &"equipment", &"missions", &"map", &"heroes"]:
		shell.call("navigate", route)
		await process_frame
		check(chrome_visible(shell), "Cabeçalho e navegação presentes em " + String(route))
	var settings_hit := shell.get_node("FigmaGlobalHeader/Settings") as Button
	var original_filter := settings_hit.mouse_filter
	shell.call("_open_settings")
	await process_frame
	await process_frame
	check(settings_hit.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Cabeçalho não intercepta a tela de configurações")
	shell.call("_close_settings")
	await process_frame
	await process_frame
	check(settings_hit.mouse_filter == original_filter, "Toque restaurado após fechar configurações")
	var hero_screen := shell.get("screen") as Node
	var controller := hero_screen.get_node("HeroSelectionController")
	controller.call("_open_skills")
	await process_frame
	await process_frame
	var skills := shell.get_node_or_null("SkillTreePreview") as Control
	check(skills != null, "Tela de habilidades aberta")
	check(not chrome_visible(shell), "Habilidades sem cabeçalho ou navegação sobrepostos")
	if skills != null:
		check(skills.z_index > (shell.get_node("FigmaGlobalHeader") as Control).z_index, "Habilidades acima da interface global")
		skills.queue_free()
	await process_frame
	await process_frame
	check(chrome_visible(shell), "Interface global restaurada após Habilidades")
	shell.call("navigate", &"equipment")
	await process_frame
	var feedback := (shell.get("screen") as Node).get_node("VisualFeedback")
	feedback.call("_open_reforge")
	await process_frame
	await process_frame
	var forge := (shell.get("screen") as Node).get_node_or_null("ReforgeView") as Control
	check(forge != null, "Forja aberta")
	check(not chrome_visible(shell), "Forja sem interface global sobreposta")
	if forge != null:
		forge.call("close")
	await process_frame
	await process_frame
	check(chrome_visible(shell), "Interface global restaurada após Forja")
	print("Camadas da interface: ", "OK" if failures == 0 else "FALHOU")
	quit(1 if failures else 0)
