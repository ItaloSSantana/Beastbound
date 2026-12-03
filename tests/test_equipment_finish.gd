extends SceneTree

const InventoryDemoDataScript = preload("res://scripts/ui/inventory_demo_data.gd")
const ItemCatalogScript = preload("res://scripts/rewards/item_catalog.gd")

var _failures := 0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var reward_manager := root.get_node("RewardManager") as Node
	(root.get_node("GameManager") as Node).call("set_paused", true)
	_check((reward_manager.call("get_inventory") as Dictionary).is_empty(), "inventário real começa vazio no teste de dados de demonstração")
	InventoryDemoDataScript.set_enabled_for_tests(true)

	var equipment_scene := load("res://Equipment.tscn") as PackedScene
	var equipment := equipment_scene.instantiate() as Control
	root.add_child(equipment)
	await process_frame
	await process_frame
	var equipment_controller := equipment as Node
	var compact_slots: Array = equipment_controller.get("_compact_slots")
	_check(compact_slots.size() == 6, "inventário compacto mantém seis quadrantes")
	_check((equipment.get_node("Conteudo/Meu_Inventario/Titulo/DemoInventoryBadge") as Label).text == "DADOS DE TESTE", "modo de demonstração identifica claramente os dados")
	_check((compact_slots[0]["item_name"] as Label).text == "Gelatina de Slime", "demonstração usa o item real do catálogo para a gelatina")
	_check((compact_slots[0]["quantity_label"] as Label).text == "×2", "gelatina de demonstração mostra quantidade dois")
	_check((compact_slots[1]["item_name"] as Label).text == "Esporo de Cogumelo", "demonstração usa o ID cadastrado para o esporo")
	_check((compact_slots[1]["quantity_label"] as Label).text == "×5", "esporo de demonstração mostra quantidade cinco")
	_check((compact_slots[2]["quantity_label"] as Label).text == "×1", "demonstração cobre quantidade de um dígito")
	_check((compact_slots[3]["quantity_label"] as Label).text == "×10", "demonstração cobre quantidade com dois dígitos")
	_check((compact_slots[4]["quantity_label"] as Label).text == "×12", "demonstração testa uma pilha grande sem duplicar a gelatina")
	_check(StringName(compact_slots[0]["item_id"]) == &"slime_jelly", "ID da gelatina não é substituído pelo texto exibido")
	_check(StringName(compact_slots[1]["item_id"]) == &"mushroom_spore", "ID do esporo não é substituído pelo texto exibido")
	_check((compact_slots[5]["empty_label"] as Control).visible, "quadrante compacto restante continua vazio")
	_check(not ItemCatalogScript.has_item(&"demo_token"), "itens genéricos não são cadastrados no catálogo definitivo")
	_check(not ItemCatalogScript.has_item(&"demo_moon_shard"), "itens genéricos permanecem temporários")
	_check((reward_manager.call("get_inventory") as Dictionary).is_empty(), "inventário real não recebe os itens de demonstração")
	_check(int(reward_manager.call("get_item_quantity", &"slime_jelly")) == 0, "visualizar gelatina de teste não altera a quantidade real")
	_check(int(reward_manager.call("get_item_quantity", &"mushroom_spore")) == 0, "visualizar esporo de teste não altera a quantidade real")
	_check(_ids_are_unique(InventoryDemoDataScript.get_entries()), "dados de demonstração não repetem IDs")
	_check(_labels_fit(compact_slots), "nomes do inventário compacto cabem nas labels sem corte")
	_check(_icons_are_square(compact_slots), "placeholders compactos mantêm a mesma área quadrada")

	var hero_portrait := equipment.get_node("Conteudo/Selecao_Do_Heroi/Retrato_Fyra") as Control
	await _check_press_cycle(equipment_controller, hero_portrait, "hero")
	var equipment_slot := equipment.get_node("Conteudo/Equipamento_Do_Heroi/Slots_De_Equipamento/Arma") as Control
	await _check_press_cycle(equipment_controller, equipment_slot, "weapon")
	var compact_item := compact_slots[0]["root"] as Control
	await _check_press_cycle(equipment_controller, compact_item, "compact")
	var expand_button := equipment.get_node("Conteudo/Meu_Inventario/Titulo/ExpandInventoryButton") as Control
	await _check_press_cycle(equipment_controller, expand_button, "expand")
	var crafting_button := equipment.get_node("Conteudo/Meu_Inventario/Crafting") as Control
	await _check_press_cycle(equipment_controller, crafting_button, "crafting")
	var focused_target := hero_portrait
	equipment_controller.call("_handle_pointer", "focus_out_test", focused_target.get_global_rect().get_center(), true)
	equipment_controller.call("_cancel_pressed_targets")
	_check(focused_target.scale.is_equal_approx(Vector2.ONE), "perder foco restaura a escala original do seletor")

	var expanded_scene := load("res://InventoryExpanded.tscn") as PackedScene
	var expanded := expanded_scene.instantiate() as Control
	root.add_child(expanded)
	await process_frame
	await process_frame
	var expanded_controller := expanded as Node
	var expanded_slots: Array = expanded_controller.get("_slot_views")
	_check(expanded_slots.size() == 16, "grade expandida mantém dezesseis espaços")
	_check((expanded.get_node("Sobreposicao/Painel_Inventario/Cabecalho_Inventario/Capacidade/2_40") as Label).text == "5 / 40", "capacidade da demonstração conta cinco pilhas")
	_check((expanded.get_node("Sobreposicao/Painel_Inventario/Item_Selecionado/Item_selecionado") as Label).text == "DADOS DE TESTE", "inventário expandido identifica o conjunto temporário")
	_check((expanded_slots[5]["empty_marker"] as Control).visible, "grade expandida mantém espaços vazios distintos")
	_check(_labels_fit(expanded_slots), "nomes do inventário expandido cabem nas labels sem corte")
	_check(_icons_are_square(expanded_slots), "placeholders expandidos mantêm a mesma área quadrada")
	_check(bool(expanded_controller.call("select_item", &"demo_forest_essence")), "item de nome longo pode ser selecionado pelo ID temporário")
	_check(StringName(expanded_controller.get("_selected_item_id")) == &"demo_forest_essence", "seleção mantém o ID do item temporário")
	_check((expanded_slots[4]["background"] as TextureRect).texture.resource_path.ends_with("slot_selected.svg"), "seleção atualiza o destaque do quadrante")
	_check((expanded.get_node("Sobreposicao/Painel_Inventario/Item_Selecionado/Gelatina_de_Slime") as Label).text == "Fragmentos do Coração da Floresta Eterna", "painel de informações mostra o nome completo selecionado")
	_check((expanded.get_node("Sobreposicao/Painel_Inventario/Item_Selecionado/Quantidade_Selecionada/2") as Label).text == "12", "painel selecionado mostra a quantidade de dois dígitos")
	_check((expanded.get_node("Sobreposicao/Painel_Inventario/Acoes_Do_Item") as Control).visible, "barra de ações aparece para o item selecionado")
	_check(not bool(expanded_controller.call("request_discard", &"demo_forest_essence")), "DESCARTAR não altera uma pilha temporária")
	_check(not bool(expanded_controller.call("toggle_selected_item_lock")), "BLOQUEAR não persiste estado em item temporário")
	_check((reward_manager.call("get_inventory") as Dictionary).is_empty(), "seleção e ações de teste preservam o inventário real")
	_check(_labels_fit(expanded_slots), "nome longo permanece legível depois de selecionar o item")

	var category := expanded.get_node("Sobreposicao/Painel_Inventario/Categorias/Materiais") as Control
	await _check_press_cycle(expanded_controller, category, "category")
	var expanded_slot := expanded_slots[0]["root"] as Control
	await _check_press_cycle(expanded_controller, expanded_slot, "expanded_slot")
	var equip_action := expanded.get_node("Sobreposicao/Painel_Inventario/Acoes_Do_Item/Equipar") as Control
	await _check_press_cycle(expanded_controller, equip_action, "equip")
	var discard_action := expanded.get_node("Sobreposicao/Painel_Inventario/Acoes_Do_Item/Descartar") as Control
	await _check_press_cycle(expanded_controller, discard_action, "discard")
	var lock_action := expanded.get_node("Sobreposicao/Painel_Inventario/Acoes_Do_Item/Bloquear") as Control
	await _check_press_cycle(expanded_controller, lock_action, "lock")
	var details_action := expanded.get_node("Sobreposicao/Painel_Inventario/Acoes_Do_Item/Detalhes") as Control
	await _check_press_cycle(expanded_controller, details_action, "details")
	var close_button := expanded.get_node("Sobreposicao/Painel_Inventario/Cabecalho_Inventario/Fechar") as Control
	expanded_controller.call("_handle_pointer", "close_cancel_test", close_button.get_global_rect().get_center(), true)
	expanded_controller.call("_cancel_pressed_targets")
	_check(close_button.scale.is_equal_approx(Vector2.ONE), "cancelar pressionamento restaura a escala original do botão fechar")

	var scene_navigator := equipment.get_node("Navegacao_Telas") as Node
	var shop_tab := equipment.get_node("Navegacao/Aba_Loja") as Control
	await _check_navigation_press_cycle(scene_navigator, shop_tab)
	_check((reward_manager.call("get_inventory") as Dictionary).is_empty(), "navegação de teste não modifica o inventário real")

	InventoryDemoDataScript.set_enabled_for_tests(false)
	expanded.queue_free()
	equipment.queue_free()
	await process_frame
	_check((reward_manager.call("get_inventory") as Dictionary).is_empty(), "desativar a demonstração deixa o inventário real vazio")
	InventoryDemoDataScript.clear_test_override()
	_finish()

func _check_press_cycle(controller: Node, target: Control, label: String) -> void:
	var original_scale := target.scale
	var pointer_id := "test_%s" % label
	var point := target.get_global_rect().get_center()
	controller.call("_handle_pointer", pointer_id, point, true)
	await create_timer(0.1).timeout
	_check(target.scale.is_equal_approx(original_scale * Vector2(0.96, 0.96)), "%s reduz a escala ao pressionar" % label)
	controller.call("_handle_pointer", pointer_id, point, false)
	await create_timer(0.17).timeout
	_check(target.scale.is_equal_approx(original_scale), "%s retorna à escala original" % label)

func _check_navigation_press_cycle(navigator: Node, target: Control) -> void:
	var original_scale := target.scale
	var point := target.get_global_rect().get_center()
	navigator.call("_handle_pointer", "test_shop", point, true)
	await create_timer(0.1).timeout
	_check(target.scale.is_equal_approx(original_scale * Vector2(0.97, 0.97)), "navegação inferior reduz a escala ao pressionar")
	navigator.call("_handle_pointer", "test_shop", point, false)
	await create_timer(0.17).timeout
	_check(target.scale.is_equal_approx(original_scale), "navegação inferior retorna à escala original")

func _labels_fit(slot_views: Array) -> bool:
	for slot_view_variant in slot_views:
		var slot_view: Dictionary = slot_view_variant
		var label := slot_view["item_name"] as Label
		if label.visible and label.get_visible_line_count() < label.get_line_count():
			print("TEXTO CORTADO: '%s' linhas=%d visíveis=%d tamanho=%s fonte=%d" % [
				label.text,
				label.get_line_count(),
				label.get_visible_line_count(),
				str(label.size),
				label.get_theme_font_size("font_size"),
			])
			return false
	return true

func _icons_are_square(slot_views: Array) -> bool:
	var expected_size := Vector2(64.0, 64.0)
	for slot_view_variant in slot_views:
		var slot_view: Dictionary = slot_view_variant
		var icon := slot_view["icon_frame"] as Control
		if icon.size != expected_size or not is_equal_approx(icon.size.x, icon.size.y):
			return false
	return true

func _ids_are_unique(entries: Array[Dictionary]) -> bool:
	var seen: Dictionary = {}
	for entry in entries:
		var item_id := StringName(entry.get("item_id", &""))
		if item_id == &"" or seen.has(item_id):
			return false
		seen[item_id] = true
	return true

func _check(passed: bool, label: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", label])
	if not passed:
		_failures += 1
		push_error("Teste falhou: " + label)

func _finish() -> void:
	print("Resumo acabamento: %d falha(s)" % _failures)
	quit(1 if _failures > 0 else 0)
