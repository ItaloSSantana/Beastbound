extends SceneTree

var failures := 0

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("Persistent shell check failed: " + message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	preload("res://tests/navigation_fixture.gd").prepare(self)
	var shell := (load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(shell)
	current_scene = shell
	await process_frame
	var bar := shell.get("tab_bar") as Control
	var shared_header := shell.get_node("GlobalHeader") as Control
	var first_gold := (shared_header.get_node("GoldAmount") as Label).get_rect()
	var typography = preload("res://scripts/ui/emerald_typography.gd")
	_check((shared_header.get_node("PlayerName") as Label).get_theme_font("font") == typography.FONT_TITLE, "título da aventura usa a tipografia ilustrada")
	_check((shared_header.get_node("ExperienceTrack") as TextureRect).texture.resource_path.ends_with("xp_track.svg"), "(shared_header.get_node(\"ExperienceTrack\") as TextureRect).texture.resource_path.ends_with(\"xp_track.svg\")")
	_check((bar.get_node("NavTab1/Caption") as Label).get_theme_font("font") == typography.FONT_BODY, "(bar.get_node(\"NavTab1/Caption\") as Label).get_theme_font(\"font\") == typography.FONT_BODY")
	shell.call("_refresh_energy", 100)
	var energy := shared_header.get_node("EnergyAmount") as Label
	var energy_chip := shell.get("_compact_resources") as Control
	_check(energy_chip.get_rect().encloses(energy.get_rect()), "energy_chip.get_rect().encloses(energy.get_rect())")
	_check(energy.get_theme_font("font").get_string_size(energy.text, HORIZONTAL_ALIGNMENT_LEFT, -1, energy.get_theme_font_size("font_size")).x <= energy.size.x - 4.0, "energy.get_theme_font(\"font\").get_string_size(energy.text, HORIZONTAL_ALIGNMENT_LEFT, -1, energy.get_theme_font_size(\"font_size\")).x <= energy.size.x - 4.0")
	_check(energy_chip.get_rect().end.y <= 170.0, "energy_chip.get_rect().end.y <= 170.0")
	shell.call("_refresh_energy", int(root.get_node("RewardManager").call("get_energy")))
	_check(bar.get_node_or_null("NavTab4/MissionRewardBadge") is Label, "bar.get_node_or_null(\"NavTab4/MissionRewardBadge\") is Label")
	var first_icon := (bar.get_node("NavTab1/Icon") as TextureRect).texture
	var first_rect := (bar.get_node("NavTab1") as Control).get_rect()
	var manager := root.get_node("GameManager")
	manager.call("set_paused", true)
	manager.call("set_repeat_enabled", true)
	var wave: int = manager.call("get_current_wave")
	for route in [&"heroes", &"equipment", &"missions", &"map", &"adventure", &"heroes", &"equipment"]:
		shell.call("navigate", route)
		await process_frame
		_check(shell.get("active_tab") == route, "shell.get(\"active_tab\") == route")
		_check(shell.get("tab_bar") == bar, "shell.get(\"tab_bar\") == bar")
		_check(bool(shell.get("_emerald_mode")), "bool(shell.get(\"_emerald_mode\"))")
		_check(shell.get_node("GlobalHeader") == shared_header and shared_header.visible, "shell.get_node(\"GlobalHeader\") == shared_header and shared_header.visible")
		var gold_rect := (shared_header.get_node("GoldAmount") as Label).get_rect()
		if route == &"adventure":
			_check((shell.get("_compact_resources") as Control).get_rect().encloses(gold_rect), "saldo da aventura dentro da faixa")
		else:
			_check(gold_rect != first_gold, "outras telas restauram a posição do saldo")
		_check(shell.get("screen").get_node_or_null("Cabecalho") == null, "shell.get(\"screen\").get_node_or_null(\"Cabecalho\") == null")
		_check(is_equal_approx(bar.size.y, 155.0), "is_equal_approx(bar.size.y, 155.0)")
		_check((bar.get_node("NavTab1/Icon") as TextureRect).texture == first_icon, "(bar.get_node(\"NavTab1/Icon\") as TextureRect).texture == first_icon")
		_check((bar.get_node("NavTab1") as Control).get_rect() == first_rect if route == &"adventure" else (bar.get_node("NavTab1") as Control).get_rect() != first_rect, "(bar.get_node(\"NavTab1\") as Control).get_rect() == first_rect")
		_check((shell.get("_emerald_selected") as Panel).visible, "(shell.get(\"_emerald_selected\") as Panel).visible")
		_check((shell.get_node("GlobalHeader/EmeraldLHeader") as TextureRect).visible == false, "(shell.get_node(\"GlobalHeader/EmeraldLHeader\") as TextureRect).visible == false")
		var shared_stage := shared_header.get_node_or_null("SharedStageHUD") as Control
		_check(shared_stage != null and shared_stage.visible == (route != &"adventure"), "shared_stage != null and shared_stage.visible == (route != &\"adventure\")")
		if route == &"heroes":
			var hero_screen: Node = shell.get("screen")
			var summary := hero_screen.get_node("EmeraldTeamSummary") as Control
			_check(summary.get_node("ManageTeam") != null, "summary.get_node(\"ManageTeam\") != null")
			_check(summary.get_node("BondProgress") is ProgressBar, "summary.get_node(\"BondProgress\") is ProgressBar")
			var sanctuary := hero_screen.get_node("Conteudo/HeroScroll/ScrollContent/Destaque/Santuario") as Control
			var slot_count: int = 0
			for child in sanctuary.get_children():
				if child is Control and String(child.name).begins_with("Slot_"):
					var slot := child as Control
					slot_count += 1
					_check(Rect2(Vector2.ZERO, sanctuary.size).encloses(slot.get_rect()), "Rect2(Vector2.ZERO, sanctuary.size).encloses(slot.get_rect())")
			_check(slot_count == 8, "slot_count == 8")
			_check(sanctuary.get_node_or_null("EmeraldFX") != null, "sanctuary.get_node_or_null(\"EmeraldFX\") != null")
			_check(sanctuary.get_node_or_null("SanctuaryFrame") != null, "sanctuary.get_node_or_null(\"SanctuaryFrame\") != null")
			var roster_panel := hero_screen.get_node("Conteudo/Escolha_Seu_Heroi") as Control
			var glowing_cards: int = 0
			for card in roster_panel.get_children():
				var glow := card.get_node_or_null("EmeraldFX") as Control
				if glow != null and glow.visible:
					glowing_cards += 1
			_check(glowing_cards == 1, "glowing_cards == 1")
			var controller := hero_screen.get_node("HeroSelectionController")
			var manage := summary.get_node("ManageTeam") as Control
			var target: Dictionary = controller.call("_target_at", manage.get_global_rect().get_center())
			_check(target.get("kind") == &"emerald_manage", "target.get(\"kind\") == &\"emerald_manage\"")
			controller.set("_emerald_managing", true)
			controller.call("_refresh_emerald_summary")
			_check((summary.get_node("TeamAction") as Button).visible, "(summary.get_node(\"TeamAction\") as Button).visible")
			controller.set("_emerald_managing", false)
			controller.call("_refresh_emerald_summary")
			_check(not (summary.get_node("TeamAction") as Button).visible, "not (summary.get_node(\"TeamAction\") as Button).visible")
			_check(not (hero_screen.get_node("Conteudo/HeroScroll/ScrollContent/Minha_Equipe") as Control).visible, "not (hero_screen.get_node(\"Conteudo/HeroScroll/ScrollContent/Minha_Equipe\") as Control).visible")
			_check(is_equal_approx((hero_screen.get_node("Conteudo") as Control).scale.x, 1.0), "is_equal_approx((hero_screen.get_node(\"Conteudo\") as Control).scale.x, 1.0)")
			_check(summary.get_global_rect().position.y >= roster_panel.get_global_rect().end.y, "summary.get_global_rect().position.y >= roster_panel.get_global_rect().end.y")
			_check(summary.get_global_rect().end.y <= (hero_screen.get_node("Conteudo/HeroScroll") as Control).get_global_rect().position.y, "summary.get_global_rect().end.y <= (hero_screen.get_node(\"Conteudo/HeroScroll\") as Control).get_global_rect().position.y")
		if route == &"equipment":
			var inventory_screen: Node = shell.get("screen")
			var inventory_content := inventory_screen.get_node("Conteudo") as Control
			var summary := inventory_content.get_node("EmeraldInventorySummary") as Control
			_check(is_equal_approx(inventory_content.scale.x, 1.0), "is_equal_approx(inventory_content.scale.x, 1.0)")
			_check(summary.get_global_rect().position.y >= shared_header.position.y + 170.0, "summary.get_global_rect().position.y >= shared_header.position.y + 170.0")
			_check(summary.get_global_rect().end.y <= inventory_content.get_global_rect().position.y, "summary.get_global_rect().end.y <= inventory_content.get_global_rect().position.y")
			var forge := inventory_content.get_node("CraftingButton") as Control
			var grid_view := inventory_content.get_node("ItemViewport") as ScrollContainer
			_check(forge.get_global_rect().end.y <= bar.position.y, "forge.get_global_rect().end.y <= bar.position.y")
			_check(grid_view.get_global_rect().end.y <= forge.get_global_rect().position.y, "grid_view.get_global_rect().end.y <= forge.get_global_rect().position.y")
		var content := shell.get("screen").get_node_or_null("Conteudo") as Control
		if route != &"adventure" and content != null:
			_check(content.get_global_rect().position.y >= shared_header.position.y + 170.0 - 0.1, "content.get_global_rect().position.y >= shared_header.position.y + 170.0 - 0.1")
			_check(content.get_global_rect().end.y <= bar.position.y + 0.1, "content.get_global_rect().end.y <= bar.position.y + 0.1")
		_check(manager.call("is_paused"), "manager.call(\"is_paused\")")
		_check(manager.call("is_repeat_enabled"), "manager.call(\"is_repeat_enabled\")")
		_check(manager.call("get_current_wave") == wave, "manager.call(\"get_current_wave\") == wave")
	var old_screen: Node = shell.get("screen")
	shell.call("navigate", &"equipment")
	_check(shell.get("screen") == old_screen, "shell.get(\"screen\") == old_screen")
	for entry in [[1, &"adventure"], [2, &"heroes"], [3, &"equipment"], [4, &"missions"]]:
		var tab := bar.get_node("NavTab%d" % entry[0]) as Control
		var point := root.get_screen_transform() * tab.get_global_rect().get_center()
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.position = point
		press.pressed = true
		Input.parse_input_event(press)
		await process_frame
		var release := InputEventMouseButton.new()
		release.button_index = MOUSE_BUTTON_LEFT
		release.position = point
		Input.parse_input_event(release)
		await process_frame
		_check(shell.get("active_tab") == entry[1], "shell.get(\"active_tab\") == entry[1]")
	var missions: Node = shell.get("screen")
	_check(missions.has_node("MissionScroll"), "missions.has_node(\"MissionScroll\")")
	var mission_rewards := root.get_node("RewardManager")
	var daily_entries: Array = mission_rewards.call("get_missions", "daily")
	var mission_scroll := missions.get_node("MissionScroll") as ScrollContainer
	var daily_rows: Dictionary = missions.get("_rows")
	_check(daily_rows.size() == daily_entries.size(), "Missões apresenta todas as diárias reais")
	_check((missions.get("_milestones") as Array).size() == daily_entries.size(), "marcos correspondem às missões, não a recompensas extras")
	for mission in daily_entries:
		var mission_row: Dictionary = daily_rows[str(mission["id"])]
		var claim_button := mission_row["button"] as Button
		var expected := "Resgatado" if bool(mission["claimed"]) else "Resgatar" if bool(mission["ready"]) else "Ir"
		_check(claim_button.text == expected, "ação corresponde ao estado real")
		var reward_nodes := (mission_row["card"] as Control).get_node("Rewards")
		var expected_count := int(int(mission["coins"]) > 0) + int(int(mission["energy"]) > 0) + (mission["items"] as Dictionary).size()
		_check(reward_nodes.get_child_count() == expected_count, "chips correspondem às recompensas do catálogo")
	_check(mission_scroll.get_global_rect().end.y <= bar.get_global_rect().position.y, "lista de missões não sobrepõe a TabBar")
	missions.call("select_category", "weekly")
	_check(missions.get("category") == "weekly", "missions.get(\"category\") == \"weekly\"")
	missions.call("select_category", "journey")
	_check(missions.get("category") == "journey", "missions.get(\"category\") == \"journey\"")
	print("PASS: clicks on four navigation tabs and mission categories")
	var touch_tab := bar.get_node("NavTab2") as Control
	var touch_point := root.get_screen_transform() * touch_tab.get_global_rect().get_center()
	var touch := InputEventScreenTouch.new()
	touch.index = 1
	touch.position = touch_point
	touch.pressed = true
	Input.parse_input_event(touch)
	await process_frame
	var touch_release := InputEventScreenTouch.new()
	touch_release.index = 1
	touch_release.position = touch_point
	Input.parse_input_event(touch_release)
	await process_frame
	_check(shell.get("active_tab") == &"heroes", "shell.get(\"active_tab\") == &\"heroes\"")
	shell.call("apply_navigation_safe_inset", 42.0)
	_check(is_equal_approx(bar.position.y, 1723.0), "is_equal_approx(bar.position.y, 1723.0)")
	for route in [&"adventure", &"heroes", &"equipment", &"map"]:
		shell.call("navigate", route)
		await process_frame
		_check(shell.get("screen").get_node_or_null("Navegacao") == null, "shell.get(\"screen\").get_node_or_null(\"Navegacao\") == null")
		_check(is_equal_approx(bar.position.y, 1723.0), "is_equal_approx(bar.position.y, 1723.0)")
	var map_controller := (shell.get("screen") as Node).get_node("MapController")
	var back := map_controller.get_node_or_null("../Conteudo/Titulo/BackToCombat") as Control
	_check(is_instance_valid(back) and back.is_visible_in_tree(), "Mapa possui botão Voltar ao combate")
	if is_instance_valid(back):
		var phase_before := StringName(manager.call("get_active_phase_id"))
		var wave_before := int(manager.call("get_current_wave"))
		var point := back.get_global_rect().get_center()
		map_controller.call("_handle_pointer", "back_regression", point, true)
		map_controller.call("_handle_pointer", "back_regression", point, false)
		await process_frame
		_check(shell.get("active_tab") == &"adventure", "Voltar ao combate retorna pelo shell")
		_check(StringName(manager.call("get_active_phase_id")) == phase_before, "Voltar não reinicia a fase")
		_check(int(manager.call("get_current_wave")) == wave_before, "Voltar preserva a onda")
		_check(bool(manager.call("is_paused")), "Voltar preserva pausa")
	print("CHECK: touch, safe inset, no local navigation")
	print("PASS: persistent shell, repeated routes, pause, repeat and current wave; global emerald navigation and route-aware compact header")
	quit(1 if failures > 0 else 0)
