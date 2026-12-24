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
	check(hud != null, "HUD da Aventura")
	if hud == null:
		quit(1)
		return
	check(screen.has_node("Fundo_Base/IllustratedAdventureBackdrop"), "Fundo da Aventura")
	check(not (screen.get_node("Habilidades") as Control).visible, "HUD anterior oculto")
	var stage := hud.get_node("Stage") as Control
	var bottom := hud.get_node("Bottom") as Control
	var pause := stage.get_node("Pause") as Button
	var repeat := stage.get_node("Repeat") as Button
	var map := stage.get_node("Map") as Button
	check(pause.get_global_rect().end.x < repeat.get_global_rect().position.x, "Ações separadas")
	check(repeat.get_global_rect().end.x < map.get_global_rect().position.x, "Mapa separado")
	for i in range(4):
		var slot := bottom.get_node("Slot%d" % i) as Control
		var icon := slot.get_child(1) as TextureRect
		var input := slot.get_node("Input") as Button
		check(input.get_global_rect().encloses(icon.get_global_rect()), "Ícone dentro do botão")
		check(input.get_global_rect().size.x > 0, "Área de toque da habilidade")
	check((shell.get_node("FigmaGlobalHeader") as Control).visible, "Cabeçalho compartilhado")
	var nav := shell.get_node("FigmaGlobalNavigation")
	var header_id := shell.get_node("FigmaGlobalHeader").get_instance_id()
	for route in [&"heroes", &"equipment", &"missions", &"map", &"adventure"]:
		shell.call("navigate", route)
		await process_frame
		check(shell.get_node("FigmaGlobalHeader").get_instance_id() == header_id, "Cabeçalho persistente")
		check(shell.get_node("FigmaGlobalNavigation") == nav, "Navegação persistente")
	print("Aventura Figma: ", "OK" if failures == 0 else "FALHOU")
	quit(1 if failures else 0)
