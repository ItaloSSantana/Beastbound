extends SceneTree

var _failures := 0
var _inventory_signal_count := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var reward_manager := root.get_node("RewardManager") as Node
	var hero_roster := root.get_node("HeroRoster") as Node
	_check((reward_manager.call("get_inventory") as Dictionary).is_empty(), "inventário começa sem dados demonstrativos")
	reward_manager.inventory_changed.connect(_on_inventory_changed)

	var packed_scene := load("res://Equipment.tscn") as PackedScene
	_check(packed_scene != null, "cena oficial Equipment.tscn carrega")
	if packed_scene == null:
		_finish()
		return
	var inventory_scene := packed_scene.instantiate() as Control
	root.add_child(inventory_scene)
	current_scene = inventory_scene
	await process_frame
	await process_frame
	var controller := inventory_scene.get_node("VisualFeedback") as Node
	_check((controller.call("get_visible_item_ids") as Array).is_empty(), "grade não apresenta os antigos cartões estáticos")
	_check(int((inventory_scene.get_node("Conteudo/CapacityCount") as Label).text.split("/")[0].strip_edges()) == 0, "capacidade começa com zero pilhas reais")
	var item_viewport := inventory_scene.get_node("Conteudo/ItemViewport") as ScrollContainer
	_check(item_viewport.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, "grade mantém a rolagem horizontal desativada")
	_check(item_viewport.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER, "rolagem vertical continua ativa sem barra nativa")
	_check(inventory_scene.get_node("Conteudo/ScrollbarThumb") != null, "indicador customizado permanece na cena")

	var team_ids: Array = hero_roster.call("get_team_ids")
	var slime_seed := _seed_for_item_quantity(reward_manager, &"slime", 1)
	var mushroom_seed := _seed_for_item_quantity(reward_manager, &"mushroom", 1)
	_check(slime_seed > 0 and mushroom_seed > 0, "sementes determinísticas encontram os dois drops existentes")
	if slime_seed > 0:
		_register_enemy(reward_manager, &"slime", "inventory-slime-a", team_ids, slime_seed)
		await _settle_ui()
		_check(int(reward_manager.call("get_item_quantity", &"slime_jelly")) == 1, "derrotar Slime encaminha Gelatina de Slime ao armazenamento oficial")
		_check((controller.call("get_visible_item_ids") as Array).has(&"slime_jelly"), "a tela oficial cria o cartão do drop recebido")
		var slime_card := inventory_scene.get_node_or_null("Conteudo/ItemViewport/ItemGrid/ItemCard_slime_jelly") as Control
		_check(slime_card != null, "cartão utiliza o ID real do catálogo")
		if slime_card != null:
			_check((slime_card.get_node("Name") as Label).text == "Gelatina de Slime", "cartão mostra o nome do catálogo")
			_check((slime_card.get_node("Quantity") as Label).text == "×1", "cartão mostra a quantidade recebida")
			_check((slime_card.get_node("Icon") as TextureRect).texture.resource_path.ends_with("materials/slime.svg"), "cartão usa o ícone associado ao item")
		_register_enemy(reward_manager, &"slime", "inventory-slime-b", team_ids, slime_seed)
		_register_enemy(reward_manager, &"slime", "inventory-slime-b", team_ids, slime_seed)
		await _settle_ui()
		_check(int(reward_manager.call("get_item_quantity", &"slime_jelly")) == 2, "itens iguais acumulam e a mesma instância de inimigo não duplica recompensa")
		_check(_inventory_signal_count == 2, "cada drop novo emite uma alteração e uma repetição não emite outra")
	if mushroom_seed > 0:
		_register_enemy(reward_manager, &"mushroom", "inventory-mushroom-a", team_ids, mushroom_seed)
		await _settle_ui()
		var inventory: Dictionary = reward_manager.call("get_inventory")
		_check(inventory.size() == 2 and int(inventory.get(&"mushroom_spore", 0)) == 1, "item diferente permanece em uma pilha independente")
		_check((controller.call("get_visible_item_ids") as Array).size() == 2, "a tela acompanha mais de uma pilha")

	_tap_control(controller, inventory_scene.get_node("Conteudo/CategoryLabel3") as Control)
	_check((controller.call("get_visible_item_ids") as Array).is_empty(), "filtro de equipamentos respeita o catálogo atual vazio")
	_tap_control(controller, inventory_scene.get_node("Conteudo/CategoryLabel2") as Control)
	_check((controller.call("get_visible_item_ids") as Array).size() == 2, "filtro Materiais mostra apenas itens catalogados nessa categoria")
	_tap_control(controller, inventory_scene.get_node("Conteudo/CategoryLabel1") as Control)
	_tap_control(controller, inventory_scene.get_node("Conteudo/ItemViewport/ItemGrid/ItemCard_slime_jelly") as Control)
	_check(StringName(controller.call("get_selected_item_id")) == &"slime_jelly", "painel acompanha a seleção individual")
	_tap_control(controller, inventory_scene.get_node_or_null("Conteudo/InlineItemPanel/Action1") as Control)
	await _settle_ui()
	_check(bool(reward_manager.call("is_item_locked", &"slime_jelly")), "item bloqueado não pode ser descartado")
	_check(_has_target(controller, "inline_lock"), "ação reflete visualmente o estado bloqueado")
	_check(not bool(reward_manager.call("discard_items", [&"slime_jelly"])), "descarte em lote rejeita item bloqueado")

	_tap_control(controller, inventory_scene.get_node("Conteudo/SelectionButton") as Control)
	_check(bool(controller.call("is_multi_select_enabled")), "checkbox superior ativa seleção múltipla")
	_check((inventory_scene.get_node("Conteudo/BulkPanel") as Control).visible and not (inventory_scene.get_node("Conteudo/SelectionButton") as Control).visible, "painel múltiplo substitui botão superior")
	_tap_control(controller, inventory_scene.get_node("Conteudo/BulkPanel/SelectAll") as Control)
	var selected_ids: Array = controller.call("get_selected_item_ids")
	_check(selected_ids.size() == 1 and selected_ids.has(&"mushroom_spore"), "Selecionar todos ignora o item bloqueado")
	_tap_control(controller, inventory_scene.get_node("Conteudo/BulkPanel/Discard") as Control)
	_check(bool(controller.call("has_confirmation_modal")), "modal de confirmação aparece antes da remoção")
	var cancel_batch := inventory_scene.get_node_or_null("InventoryDiscardConfirmation/ConfirmationPanel/CancelButton") as Control
	_tap_control(controller, cancel_batch)
	await _settle_ui()
	_check(int(reward_manager.call("get_item_quantity", &"mushroom_spore")) == 1, "cancelar preserva o item selecionado")
	_tap_control(controller, inventory_scene.get_node("Conteudo/BulkPanel/Discard") as Control)
	var confirm_batch := inventory_scene.get_node_or_null("InventoryDiscardConfirmation/ConfirmationPanel/ConfirmButton") as Control
	_tap_control(controller, confirm_batch)
	await _settle_ui()
	_check(int(reward_manager.call("get_item_quantity", &"mushroom_spore")) == 0, "descarte em lote remove o esporo inteiro")
	_check(int(reward_manager.call("get_item_quantity", &"slime_jelly")) == 2, "descarte em lote preserva item bloqueado")
	_check(not bool(controller.call("is_multi_select_enabled")), "confirmar descarte encerra a seleção múltipla")

	_tap_control(controller, inventory_scene.get_node("Conteudo/ItemViewport/ItemGrid/ItemCard_slime_jelly") as Control)
	_tap_control(controller, inventory_scene.get_node_or_null("Conteudo/InlineItemPanel/Action1") as Control)
	_check(not bool(reward_manager.call("is_item_locked", &"slime_jelly")), "item bloqueado pode ser desbloqueado")
	await _settle_ui()
	_check(not bool(reward_manager.call("is_item_locked", &"slime_jelly")), "estado desbloqueado sincroniza com RewardManager")
	_check(_has_target(controller, "inline_discard"), "descarte individual disponível após desbloquear")
	_tap_control(controller, inventory_scene.get_node_or_null("Conteudo/InlineItemPanel/Action2") as Control)
	_check(bool(controller.call("has_confirmation_modal")), "descarte individual abre confirmação")
	var cancel_single := inventory_scene.get_node_or_null("InventoryDiscardConfirmation/ConfirmationPanel/CancelButton") as Control
	_tap_control(controller, cancel_single)
	_check(int(reward_manager.call("get_item_quantity", &"slime_jelly")) == 2, "cancelar descarte individual não muda a pilha")

	await _test_navigation(controller, reward_manager)
	_check(int(reward_manager.call("get_item_quantity", &"slime_jelly")) == 2, "inventário e estado da sessão sobrevivem à alternância de telas")

	var current_controller := (current_scene as Control).get_node("VisualFeedback") as Node
	var current_inventory_scene := current_scene as Control
	_tap_control(current_controller, current_inventory_scene.get_node("Conteudo/ItemViewport/ItemGrid/ItemCard_slime_jelly") as Control)
	_tap_control(current_controller, current_inventory_scene.get_node_or_null("Conteudo/InlineItemPanel/Action2") as Control)
	_check(bool(current_controller.call("has_confirmation_modal")), "tela reconstruída mantém o descarte individual disponível")
	var confirm_single := current_inventory_scene.get_node_or_null("InventoryDiscardConfirmation/ConfirmationPanel/ConfirmButton") as Control
	_tap_control(current_controller, confirm_single)
	await _settle_ui()
	_check(int(reward_manager.call("get_item_quantity", &"slime_jelly")) == 0, "pilha removida chega a zero, sem quantidade negativa")
	_check(not bool(reward_manager.call("discard_item", &"slime_jelly", 1)), "não é possível descartar uma quantidade que não existe")
	_check((reward_manager.call("get_inventory") as Dictionary).is_empty(), "a fonte única e a interface terminam sem divergência")
	_finish()


func _test_navigation(controller: Node, reward_manager: Node) -> void:
	var navigation := (current_scene as Node).get_node("Navegacao_Telas") as Node
	_check(navigation != null, "tela de Inventário integra o controlador global de navegação")
	if navigation == null:
		return
	_tap_control(navigation, (current_scene as Node).get_node("Navegacao/NavTab2") as Control)
	_check(await _wait_for_scene("res://Heroes.tscn"), "Inventário abre Heróis pela navegação inferior")
	var heroes_navigation := (current_scene as Node).get_node("Navegacao_Telas") as Node
	_tap_control(heroes_navigation, (current_scene as Node).get_node("Navegacao/Aba_Equipamentos") as Control)
	_check(await _wait_for_scene("res://Equipment.tscn"), "Heróis retorna ao Inventário pela mesma navegação")
	var first_return_controller := (current_scene as Control).get_node("VisualFeedback") as Node
	_check(_controller_signal_connections(reward_manager, first_return_controller) == 1, "retorno conecta um único sinal de atualização do inventário")

	var adventure_tab := current_scene.get_node("Navegacao/NavTab1") as Control
	_dispatch_navigation_input(adventure_tab, false)
	_check(await _wait_for_scene("res://Gameplay_Mobile_1080x1920.tscn"), "Inventário retorna à Aventura pela navegação global")
	var inventory_tab := current_scene.get_node("Navegacao/Destino_Equipamentos") as Control
	_dispatch_navigation_input(inventory_tab, true)
	_check(await _wait_for_scene("res://Equipment.tscn"), "A aba Equipamentos da Aventura abre o inventário principal por toque")
	var returned_controller := (current_scene as Control).get_node("VisualFeedback") as Node
	_check(_controller_signal_connections(reward_manager, returned_controller) == 1, "segunda volta não duplica conexões de sinais")
	_check(is_instance_valid(returned_controller), "cenas são reconstruídas com um controlador de Inventário válido")


func _dispatch_navigation_input(tab: Control, touch: bool) -> void:
	var point := tab.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		if touch:
			var event := InputEventScreenTouch.new()
			event.position = point
			event.pressed = pressed
			root.push_input(event, true)
		else:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.position = point
			event.pressed = pressed
			root.push_input(event, true)


func _controller_signal_connections(reward_manager: Node, controller: Node) -> int:
	var count := 0
	for connection in reward_manager.get_signal_connection_list(&"inventory_changed"):
		var callable: Callable = connection.get("callable", Callable())
		if callable.get_object_id() == controller.get_instance_id():
			count += 1
	return count


func _register_enemy(manager: Node, enemy_id: StringName, key: String, team_ids: Array, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	manager.call("register_enemy_defeat", enemy_id, 1, key, team_ids, rng)


func _has_target(controller: Node, kind: String) -> bool:
	for target in controller.get("_targets"):
		if target.get("kind") == kind and is_instance_valid(target.get("hit")):
			return true
	return false

func _tap_control(controller: Node, hit: Control) -> void:
	if not is_instance_valid(hit):
		_check(false, "controle de interação ausente")
		return
	var point := hit.get_global_rect().get_center()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = point
	controller.call("_input", press)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = point
	controller.call("_input", release)


func _seed_for_item_quantity(manager: Node, enemy_id: StringName, target_quantity: int) -> int:
	for seed_value in range(1, 20000):
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var rewards: Dictionary = manager.call("roll_enemy_rewards", enemy_id, 1, rng)
		var quantity := 0
		for item_variant in rewards.get("items", []):
			quantity += int((item_variant as Dictionary).get("quantity", 0))
		if quantity == target_quantity:
			return seed_value
	return -1


func _wait_for_scene(scene_path: String, timeout_seconds: float = 4.0) -> bool:
	var elapsed := 0.0
	while elapsed < timeout_seconds:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == scene_path:
			await process_frame
			return true
		elapsed += 0.0167
	return false


func _settle_ui() -> void:
	await process_frame
	await process_frame


func _on_inventory_changed(_item_id: StringName, _quantity: int) -> void:
	_inventory_signal_count += 1


func _check(passed: bool, label: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", label])
	if not passed:
		_failures += 1
		push_error("Teste falhou: " + label)


func _finish() -> void:
	print("Resumo: %d falha(s)" % _failures)
	quit(1 if _failures > 0 else 0)
