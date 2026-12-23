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
	var screen := shell.get("screen") as Control
	check(screen.has_node("Fundo_Base/IllustratedAdventureBackdrop"), "Fundo ilustrado ativo")
	await process_frame
	var hud := screen.get_node_or_null("AdventureNativeHUD") as Control
	check(hud != null, "HUD nativo instalado")
	if hud == null:
		quit(1)
		return
	var stage := hud.get_node("Stage") as PanelContainer
	var actions := hud.get_node("Stage/Content/Actions") as HBoxContainer
	var bottom := hud.get_node("Bottom") as VBoxContainer
	var skills := hud.get_node("Bottom/Skills") as PanelContainer
	check(stage.is_visible_in_tree() and skills.is_visible_in_tree(), "Painéis visíveis")
	check(stage.get_theme_stylebox("panel") is StyleBoxTexture, "Painel nativo")
	check(stage.get_global_rect().encloses(actions.get_global_rect()), "Ações dentro do painel")
	check(stage.get_global_rect().end.y < bottom.get_global_rect().position.y, "Área de combate livre")
	for i in range(4):
		var slot := hud.get_node("Bottom/Skills/Content/Slots/Slot%d" % i) as VBoxContainer
		check(slot.get_node("Input") is Button and slot.get_node("Caption") is Label, "Habilidade nativa")
	for button in actions.get_children():
		var action := button as Button
		var icon := action.get_node("Content/Icon") as Control
		var caption := action.get_node("Content/Caption") as Control
		check(action.get_global_rect().encloses(icon.get_global_rect()), "Ícone dentro da ação")
		check(action.get_global_rect().encloses(caption.get_global_rect()), "Texto dentro da ação")
	for card in (hud.get_node("Bottom/Party") as Control).get_children():
		var emblem := card.get_node("Content/Heading/Emblem") as Control
		check((card as Control).get_global_rect().encloses(emblem.get_global_rect()), "Ícone dentro do cartão")
	for i in range(4):
		var slot := hud.get_node("Bottom/Skills/Content/Slots/Slot%d" % i) as Control
		check(skills.get_global_rect().encloses(slot.get_global_rect()), "Habilidade dentro do painel")
		var input := slot.get_node("Input") as Button
		check(input.icon != null, "Ícone da habilidade disponível")
	check(not (screen.get_node("Habilidades") as Control).visible, "HUD legado oculto")
	var header := shell.get("global_header") as Control
	var resources := shell.get("_compact_resources") as Control
	for name_key in ["GoldAmount", "CrystalAmount", "EnergyAmount"]:
		check(resources.get_rect().encloses((header.get_node(name_key) as Control).get_rect()), "Recurso dentro da faixa: " + name_key)
	var nav := shell.get("tab_bar") as Control
	var original_header := header.get_instance_id()
	var original_nav := nav.get_instance_id()

	check((nav.get_node("NavTab1") as Control).position.x == 40, "Navegação ilustrada")
	shell.call("navigate", &"heroes")
	await process_frame
	check((nav.get_node("NavTab1") as Control).position.x == 40, "Navegação ilustrada compartilhada")
	for route in [&"equipment", &"missions", &"map", &"adventure"]:
		shell.call("navigate", route)
		await process_frame
		check((shell.get("global_header") as Control).get_instance_id() == original_header, "Cabeçalho persistente")
		check((shell.get("tab_bar") as Control).get_instance_id() == original_nav, "Navegação persistente")
		check((nav.get_node("NavTab1") as Control).position.x == 40, "Geometria global preservada")

	check((shell.get("screen") as Node).has_node("Fundo_Base/IllustratedAdventureBackdrop"), "Aventura reabre com fundo")
	print("Aventura ilustrada: ", "OK" if failures == 0 else "FALHOU")
	quit(1 if failures else 0)
