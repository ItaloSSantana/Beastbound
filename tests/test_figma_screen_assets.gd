extends SceneTree

const FigmaSkin = preload("res://scripts/ui/figma_screen_skin.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _run() -> void:
	preload("res://tests/navigation_fixture.gd").prepare(self)
	for texture in [FigmaSkin.FOREST, FigmaSkin.INVENTORY, FigmaSkin.MISSIONS, FigmaSkin.SKILLS, FigmaSkin.BONDS]:
		check(texture != null and texture.get_width() > 0, "Fundo Figma carregado")
	check(FigmaSkin.style("panel").texture == FigmaSkin.PANEL, "Painel usa recurso Figma")
	check(FigmaSkin.style("selected").texture == FigmaSkin.SELECTED, "Seleção usa recurso Figma")
	check(FigmaSkin.style("button").texture == FigmaSkin.BUTTON, "Botão usa recurso Figma")
	var shell := (load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(shell)
	current_scene = shell
	await process_frame
	for route in [&"missions", &"equipment", &"map", &"heroes"]:
		shell.call("navigate", route)
		await process_frame
		var screen := shell.get("screen") as Node
		check(is_instance_valid(screen), "Tela disponível: %s" % route)
		if route == &"missions" and is_instance_valid(screen):
			var controller: Node
			for candidate in [screen] + screen.find_children("*", "Control", true, false):
				if candidate.get_script() != null and candidate.get_script().resource_path == "res://scripts/ui/missions_view.gd":
					controller = candidate
					break
			check(controller != null, "Controlador de missões disponível")
			if controller != null:
				var backdrop := controller.get("_backdrop") as TextureRect
				check(backdrop != null and backdrop.texture == FigmaSkin.MISSIONS, "Missões usa seu fundo Figma")
	shell.call("_open_player_profile")
	await process_frame
	check(shell.get_node_or_null("PlayerProfileOverlay/ProfileFrame") != null, "Perfil abre com moldura")
	shell.call("_close_profile")
	await process_frame
	shell.call("_open_settings")
	await process_frame
	check(shell.get_node_or_null("PlayerSettingsOverlay") != null, "Configurações abre")
	shell.call("_close_settings")
	await process_frame
	shell.call("_open_bestiary")
	await process_frame
	check(shell.get_node_or_null("BestiaryOverlay") != null, "Bestiário abre")
	shell.call("_close_bestiary")
	await process_frame
	print("Figma screen assets: %d failures" % failures)
	quit(1 if failures else 0)
