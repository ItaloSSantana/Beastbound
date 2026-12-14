extends SceneTree

var failures := 0

func check(value: bool, message: String) -> void:
	print("%s %s" % ["PASS" if value else "FAIL", message])
	if not value:
		failures += 1

func _initialize() -> void:
	call_deferred("run_checks")

func run_checks() -> void:
	preload("res://tests/navigation_fixture.gd").prepare(self)
	var rewards := root.get_node("RewardManager")
	root.get_node("GameManager").call("set_paused", true)
	var shell := (load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(shell)
	current_scene = shell
	await process_frame
	shell.call("navigate", &"equipment")
	await process_frame
	var screen: Control = shell.get("screen")
	var feedback := screen.get_node_or_null("VisualFeedback")
	check(screen.scene_file_path == "res://Equipment.tscn" and feedback != null, "interface oficial e VisualFeedback carregados")
	var inventory: Dictionary = rewards.get("_inventory")
	inventory[&"slime_jelly"] = 2
	inventory[&"mushroom_spore"] = 5
	rewards.emit_signal("inventory_changed", &"slime_jelly", 2)
	await process_frame
	await process_frame
	var ids: Array = feedback.call("get_visible_item_ids")
	check(ids.has(&"slime_jelly") and ids.has(&"mushroom_spore"), "itens reais exibidos pelo sinal de RewardManager")
	var grid := screen.get_node("Conteudo/ItemViewport/ItemGrid") as Control
	for entry in [["slime_jelly", "Gelatina de Slime", "×2"], ["mushroom_spore", "Esporo de Cogumelo", "×5"]]:
		var card := grid.get_node_or_null("ItemCard_" + entry[0]) as Control
		check(card != null, "cartão do catálogo %s" % entry[0])
		if card != null:
			check((card.get_node("Name") as Label).text == entry[1], "nome do item %s" % entry[0])
			check((card.get_node("Quantity") as Label).text == entry[2], "quantidade do item %s" % entry[0])
			check((card.get_node("Icon") as TextureRect).texture != null, "ícone do item %s" % entry[0])
	check(feedback.call("select_item", &"slime_jelly"), "seleção individual")
	check(feedback.call("get_selected_item_id") == &"slime_jelly", "seleção usa ID real")
	var equip := screen.get_node("Conteudo/ActionEquip") as Control
	var inventory_before_equip := rewards.call("get_inventory") as Dictionary
	feedback.call("_activate_target", {"kind": "storage_primary"})
	check(equip.modulate.a < 1.0 and rewards.call("get_inventory") == inventory_before_equip, "Equipar permanece visualmente e funcionalmente desativado para materiais")
	feedback.call("toggle_multi_select")
	feedback.call("select_all_visible")
	check(feedback.call("is_multi_select_enabled"), "seleção múltipla ativa")
	check((feedback.call("get_selected_item_ids") as Array).size() == 2, "selecionar todos inclui as duas pilhas")
	feedback.call("toggle_multi_select")
	var bar: Control = shell.get("tab_bar")
	var tab := bar.get_node("NavTab2") as Control
	var navigator := shell.get_node("GlobalNavigation")
	var point := tab.get_global_rect().get_center()
	navigator.call("_handle_pointer", "animation_test", point, true)
	await create_timer(0.10).timeout
	check(tab.scale.x < 1.0, "microanimação de pressão da navegação")
	navigator.call("_handle_pointer", "animation_test", point, false)
	await process_frame
	check(shell.get("active_tab") == &"heroes", "navegação para Heróis")
	await create_timer(0.18).timeout
	check(tab.scale.is_equal_approx(Vector2.ONE), "microanimação retorna à escala original")
	shell.call("navigate", &"equipment")
	await process_frame
	check(shell.get("screen").get_node("VisualFeedback").call("get_visible_item_ids").size() == 2, "itens persistem na sessão ao navegar")
	var live_screen: Control = shell.get("screen")
	var live_feedback := live_screen.get_node("VisualFeedback")
	live_feedback.call("_activate_target", {"kind": "crafting"})
	await process_frame
	await process_frame
	var forge := live_screen.get_node_or_null("ReforgeView")
	check(forge != null and shell.call("navigation_blocked"), "Forja abre e protege navegação")
	if forge != null:
		var enhancement_tab := forge.find_child("EnhancementTab", true, false) as Button
		check(enhancement_tab != null, "Aba Aprimoramento disponível")
		if enhancement_tab != null:
			enhancement_tab.pressed.emit()
			await process_frame
			check(forge.find_child("EnhancementItems", true, false) != null, "Aprimoramento abre na Forja")
			var reforge_tab := forge.find_child("ReforgeTab", true, false) as Button
			if reforge_tab != null:
				reforge_tab.pressed.emit()
				await process_frame
			check(forge.find_child("ReforgeItems", true, false) != null, "Retorno à Reforja")
		var back := forge.find_child("ReforgeBack", true, false) as Button
		check(back != null, "Voltar da Forja")
		if back != null:
			back.pressed.emit()
		await process_frame
		check(live_screen.get_node_or_null("ReforgeView") == null and not shell.call("navigation_blocked"), "Forja retorna ao inventário")
	print("Resumo acabamento atual: %d falha(s)" % failures)
	quit(1 if failures > 0 else 0)
