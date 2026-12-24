extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)

func _run() -> void:
	preload("res://tests/navigation_fixture.gd").prepare(self)
	var shell := (load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(shell)
	current_scene = shell
	await process_frame
	for cycle in range(3):
		for route in [&"heroes", &"equipment", &"adventure", &"map", &"adventure"]:
			shell.call("navigate", route)
			await process_frame
			var container := shell.get_node("ScreenContainer")
			_check(container.get_child_count() == 1, "Expected one screen: %s" % route)
			_check(shell.get("active_tab") == route, "Incorrect active route: %s" % route)
			_check(shell.get_node("GlobalHeader").visible, "Incorrect header visibility")
			_check(shell.get_node("GlobalTabBar").visible, "Global navigation hidden")
			if route == &"heroes" and container.get_child_count() == 1:
				var screen := container.get_child(0)
				_check(screen.has_node("Conteudo/HeroScroll/ScrollContent/Atributos/Na_Equipe"), "Heroes layout incomplete")
				var controller: Node
				for child in screen.get_children():
					if child.get_script() != null and child.get_script().resource_path == "res://scripts/ui/heroes_controller.gd":
						controller = child
						break
				_check(is_instance_valid(controller), "Heroes controller missing")
				if is_instance_valid(controller):
					var view_model: RefCounted = controller.get("_heroes_vm")
					var roster := root.get_node_or_null("HeroRoster")
					_check(is_instance_valid(view_model), "Heroes view model not initialized")
					if is_instance_valid(view_model):
						_check(view_model.get("_roster") == roster, "Heroes roster not injected into view model")
						_check(view_model.call("selected_id") == roster.call("get_selected_hero_id"), "Heroes view model selection differs from roster")
					_check(is_instance_valid(controller.get("_action_button")), "Heroes initialization did not finish")
			if route == &"equipment" and container.get_child_count() == 1:
				var feedback := container.get_child(0).get_node_or_null("VisualFeedback")
				_check(is_instance_valid(feedback), "Inventory controller missing")
				if is_instance_valid(feedback):
					_check(feedback.get("_reward_manager") == root.get_node_or_null("RewardManager"), "Inventory manager not initialized")
					_check(is_instance_valid(feedback.get("_management_button")), "Inventory initialization did not finish")
	shell.call("navigate", &"heroes")
	await process_frame
	var hero_screen: Node = shell.get("screen")
	var hero_controller := hero_screen.get_node("HeroSelectionController")
	var scroll := hero_screen.get_node("Conteudo/HeroScroll") as ScrollContainer
	var action := scroll.get_node("ScrollContent/Destaque/Identidade/BondsAction") as Control
	var hit: Dictionary = hero_controller.call("_target_at", action.get_global_rect().get_center())
	_check(hit.get("kind") == &"bonds", "Bond access button hit target")
	hero_controller.call("_open_bonds")
	await process_frame
	await process_frame
	var view := hero_screen.get_node_or_null("Conteudo/BeastbondView") as Control
	_check(view != null and not scroll.visible, "Bond view replaces hero body")
	if view != null:
		_check(view.find_children("Partner_*", "Button", true, false).size() == 4, "Four selectable partners")
		var selected: StringName = root.get_node("HeroRoster").call("get_selected_hero_id")
		var partner := &"fyra" if selected != &"fyra" else &"tigran"
		view.call("select_partner", partner)
		await process_frame
		_check(view.get("partner_id") == partner, "Partner selection")
		var back := view.find_child("BackToHeroes", true, false) as Button
		_check(back != null, "Back button")
		if back != null:
			back.pressed.emit()
		await process_frame
		_check(scroll.visible and hero_screen.get_node_or_null("Conteudo/BeastbondView") == null, "Back restores ordinary hero screen")
		_check(root.get_node("HeroRoster").call("get_selected_hero_id") == selected, "Hero selection preserved")
	hero_controller.call("_open_bonds")
	await process_frame
	shell.call("navigate", &"heroes")
	await process_frame
	_check(scroll.visible and hero_screen.get_node_or_null("Conteudo/BeastbondView") == null, "Heroes tab returns to ordinary screen")
	hero_controller.call("_open_bonds")
	await process_frame
	shell.call("navigate", &"equipment")
	await process_frame
	shell.call("navigate", &"heroes")
	await process_frame
	var returned: Node = shell.get("screen")
	_check(returned.get_node_or_null("Conteudo/BeastbondView") == null and returned.get_node("Conteudo/HeroScroll").visible, "Leaving and returning starts normal Heroes")
	var header := shell.get_node("GlobalHeader") as Control
	var navigation := shell.get_node("GlobalTabBar") as Control
	var base_header := header.position
	var base_navigation := navigation.position
	for cycle in range(3):
		shell.call("apply_header_safe_inset", 24.0)
		shell.call("apply_navigation_safe_inset", 42.0)
		_check(is_equal_approx(header.position.y, 24.0), "Header inset accumulated")
		var m := preload("res://scripts/ui/figma_adventure_ui.gd").metrics((shell as Control).size, 24.0, 42.0)
		_check(is_equal_approx(navigation.position.y, (shell as Control).size.y - 42.0 - 79.0 * m.y * preload("res://scripts/ui/figma_adventure_ui.gd").VERTICAL_RATIO), "Navigation inset accumulated")
	shell.call("apply_header_safe_inset", base_header.y)
	shell.call("apply_navigation_safe_inset", 0.0)
	_check(header.position.is_equal_approx(base_header), "Header inset not restored")
	_check(navigation.position.is_equal_approx(base_navigation), "Navigation inset not restored")
	shell.call("_open_player_profile")
	await process_frame
	var profile := shell.get_node_or_null("PlayerProfileOverlay") as Control
	_check(profile != null and profile.visible, "Perfil abre visível")
	if profile != null:
		for records_mode in [&"achievements", &"objectives", &"collections", &"history"]:
			shell.call("_open_stage6_view", records_mode)
			await process_frame
			var records := shell.get_node_or_null("Stage6RecordsOverlay") as Control
			_check(records != null and records.visible and not profile.visible, "Registro substitui visualmente o Perfil: %s" % records_mode)
			_check(bool(shell.call("navigation_blocked")), "Modal de registros bloqueia navegação")
			shell.call("_close_stage6_view")
			await process_frame
			_check(profile.visible and shell.get_node_or_null("Stage6RecordsOverlay") == null, "Fechar registro restaura o mesmo Perfil")
		for secondary in [["_open_bestiary", "BestiaryOverlay", "_close_bestiary"], ["_open_settings", "PlayerSettingsOverlay", "_close_settings"]]:
			shell.call(secondary[0])
			await process_frame
			var overlay := shell.get_node_or_null(secondary[1]) as Control
			_check(overlay != null and overlay.visible and not profile.visible, "tela secundária substitui o Perfil: %s" % secondary[1])
			shell.call(secondary[2])
			await process_frame
			_check(profile.visible, "retorno restaura o Perfil: %s" % secondary[1])
		for method in ["_open_help_index", "_show_game_info"]:
			shell.call(method)
			await process_frame
			var help := shell.get_node_or_null("ContextHelpOverlay") as Control
			_check(help != null and help.visible and not profile.visible, "Ajuda/Sobre substitui o Perfil")
			if help != null:
				var header_title := help.find_child("HelpHeaderTitle", true, false) as Label
				var topics := help.find_child("HelpTopics", true, false) as OptionButton
				_check(header_title != null and header_title.text == ("SOBRE O JOGO" if method == "_show_game_info" else "AJUDA"), "título corresponde à subtela")
				_check(topics != null and topics.visible == (method == "_open_help_index"), "seletor aparece apenas na Ajuda")
				help.call("close")
				await process_frame
				_check(profile.visible and not help.visible, "fechar Ajuda/Sobre restaura Perfil")
		shell.call("_close_profile")
		await process_frame
	shell.queue_free()
	await process_frame
	print("Navigation regression failures: ", failures)
	quit(0 if failures == 0 else 1)
