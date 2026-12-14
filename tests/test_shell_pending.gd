extends SceneTree

var failures := 0

func check(ok: bool, message: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", message])
	if not ok:
		failures += 1

func _initialize() -> void:
	call_deferred("run_checks")

func click_control(control: Control) -> void:
	var point := root.get_screen_transform() * control.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame

func run_checks() -> void:
	preload("res://tests/navigation_fixture.gd").prepare(self)
	var shell := (load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(shell)
	current_scene = shell
	await process_frame
	var manager := root.get_node("GameManager")
	var rewards := root.get_node("RewardManager")
	var roster := root.get_node("HeroRoster")
	manager.call("set_paused", true)
	rewards.set("_currency_balance", 12457)
	rewards.emit_signal("currency_changed", 12457)
	var coins: int = rewards.call("get_currency_balance")
	shell.call("navigate", &"heroes")
	await process_frame
	var hero_label := shell.get("global_header").get_node("GoldAmount") as Label
	check(hero_label.text == rewards.call("format_currency", coins), "saldo real em Heróis pausado")
	shell.call("navigate", &"equipment")
	await process_frame
	var inventory_label := shell.get("global_header").get_node("GoldAmount") as Label
	print("SALDO real=%s herois=%s inventario=%s" % [coins, hero_label.text if is_instance_valid(hero_label) else "tela liberada", inventory_label.text])
	var inventory: Dictionary = rewards.get("_inventory")
	inventory[&"slime_jelly"] = 2
	var ui: Node = shell.get("screen").get_node("VisualFeedback")
	ui.call("_refresh_inventory")
	var ids: Array = ui.call("get_visible_item_ids")
	if ids.is_empty():
		check(false, "item válido disponível para modal")
	else:
		ui.call("select_item", ids[0])
		check(ui.call("request_discard_selected"), "abrir modal")
		check(shell.call("navigation_blocked"), "navegação bloqueada no modal")
		await click_control(shell.get("tab_bar").get_node("NavTab2") as Control)
		check(shell.get("active_tab") == &"equipment", "clique na aba bloqueado durante modal")
		ui.call("cancel_pending_discard")
		check(not shell.call("navigation_blocked"), "cancelar modal libera navegação")
	await click_control(shell.get("tab_bar").get_node("NavTab2") as Control)
	await process_frame
	check(shell.get("active_tab") == &"heroes", "clique na aba funciona após fechar modal")
	var team: Array = roster.call("get_team_ids")
	if team.size() > 1:
		roster.call("remove_from_team", team[1])
		roster.call("add_to_team", &"luma")
		check(manager.call("has_pending_team_formation"), "mudança de equipe fica pendente")
		shell.call("navigate", &"adventure")
		await process_frame
		check(manager.call("get_active_team_ids") == roster.call("get_team_ids"), "retorno aplica equipe")
		check(int(manager.call("get_current_wave")) == 0, "troca de equipe reinicia combate")
	var before: Dictionary = manager.call("get_battle_state")
	var map_button := shell.get("screen").get_node_or_null("Regiao/Painel_Regiao/Botao_Mapa") as Control
	if map_button == null:
		check(false, "botão Mapa disponível")
		quit(1)
		return
	await click_control(map_button)
	check(shell.get("active_tab") == &"map", "botão Mapa abre mapa")
	await click_control(shell.get("tab_bar").get_node("NavTab1") as Control)
	check(shell.get("active_tab") == &"adventure", "aba Aventura retorna do mapa")
	var after: Dictionary = manager.call("get_battle_state")
	check(after == before, "estado pausado do combate preservado no mapa")
	quit(1 if failures else 0)
