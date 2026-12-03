extends SceneTree

const ItemCatalogScript = preload("res://scripts/rewards/item_catalog.gd")

var _failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var reward_manager := root.get_node("RewardManager") as Node
	var hero_roster := root.get_node("HeroRoster") as Node
	_check((reward_manager.call("get_inventory") as Dictionary).is_empty(), "inventário começa vazio sem dados de exemplo")

	var gameplay_scene := load("res://Gameplay_Mobile_1080x1920.tscn") as PackedScene
	var gameplay := gameplay_scene.instantiate()
	root.add_child(gameplay)
	current_scene = gameplay
	await process_frame
	await process_frame
	var combat_manager := gameplay.get_node("CombatRuntime/CombatManager") as Node
	var journey := gameplay.get_node("CombatRuntime/JourneyController") as Node
	var wave_manager := gameplay.get_node("CombatRuntime/WaveManager") as Node
	_check(await _wait_for_wave(wave_manager, 1, 4.0), "Aventura inicia a primeira onda antes da navegação")
	var wave_before_navigation := int(wave_manager.get("current_wave"))
	var journey_state_before_navigation := StringName(journey.get("current_state"))
	var enemy_ids_before_navigation := _unit_ids(combat_manager.call("get_enemies"))
	_tap_navigation(gameplay, "equipment")
	var equipment_opened := await _wait_for_scene("res://Equipment.tscn", 4.0)
	_check(equipment_opened, "aba Equipamentos abre a cena independente")
	if not equipment_opened:
		_finish()
		return
	_check(not hero_roster.call("get_team_ids").is_empty(), "equipe preservada ao abrir Equipamentos")
	var equipment := current_scene as Control
	var equipment_controller := equipment as Node
	_check(StringName(hero_roster.call("get_selected_hero_id")) == &"tigran", "herói selecionado permanece sincronizado na tela de Equipamentos")
	_check((equipment.get_node("Conteudo/Equipamento_Do_Heroi/Slots_De_Equipamento/Arma/Vazio") as Label).text == "VAZIO", "slots de arma permanecem vazios")
	_check((equipment_controller.get("_compact_slots") as Array).size() == 6, "inventário compacto preserva seis espaços do export")
	_check(int(reward_manager.call("get_inventory_used_slots")) == 0, "inventário vazio não ocupa espaços")

	var base_seed := _seed_for_item_quantity(reward_manager, &"slime", &"slime_jelly", 1)
	_check(base_seed > 0, "semente controlada gera uma Gelatina de Slime")
	if base_seed > 0:
		_register_slime(reward_manager, hero_roster, "inventory-slime-1", base_seed)
		var after_first: Dictionary = reward_manager.call("get_inventory")
		_check(int(after_first.get(&"slime_jelly", 0)) == 1, "recompensa de inimigo adiciona a quantidade real ao inventário")
		var compact_slots: Array = equipment_controller.get("_compact_slots")
		var compact_first: Dictionary = compact_slots[0]
		_check((compact_first["item_name"] as Label).text == "Gelatina de Slime", "inventário compacto mostra o nome do catálogo pelo ID")
		_check((compact_first["quantity_label"] as Label).text == "×1", "inventário compacto atualiza a quantidade recebida")
		_check((compact_first["icon_frame"] as Control).size == Vector2(64.0, 64.0), "inventário compacto reserva o mesmo placeholder quadrado")
		_check((compact_first["item_name"] as Label).position.y >= (compact_first["icon_frame"] as Control).position.y + 64.0, "nome compacto fica abaixo da área do ícone")
		_register_slime(reward_manager, hero_roster, "inventory-slime-2", base_seed)
		var after_second: Dictionary = reward_manager.call("get_inventory")
		_check(after_second.size() == 1 and int(after_second.get(&"slime_jelly", 0)) == 2, "item repetido empilha por ID sem duplicar entrada")
		compact_slots = equipment_controller.get("_compact_slots")
		compact_first = compact_slots[0]
		_check((compact_first["quantity_label"] as Label).text == "×2", "interface compacta acompanha o empilhamento")
		var mushroom_seed := _seed_for_item_quantity(reward_manager, &"mushroom", &"mushroom_spore", 1)
		_check(mushroom_seed > 0, "semente controlada gera um Esporo de Cogumelo")
		if mushroom_seed > 0:
			_register_mushroom(reward_manager, hero_roster, "inventory-mushroom-1", mushroom_seed)
			var mixed_inventory: Dictionary = reward_manager.call("get_inventory")
			_check(mixed_inventory.size() == 2 and int(mixed_inventory.get(&"mushroom_spore", 0)) == 1, "IDs diferentes ocupam pilhas separadas")
			compact_slots = equipment_controller.get("_compact_slots")
			_check((compact_slots[1]["item_name"] as Label).text == "Esporo de Cogumelo", "segundo item usa o nome do catálogo pelo ID")
			_check((compact_slots[1]["quantity_label"] as Label).text == "×1", "quantidade do esporo aparece na tela compacta")
			_check((compact_slots[2]["empty_label"] as Control).visible, "espaços compactos além dos itens continuam vazios")

	var fyra_portrait := equipment.get_node("Conteudo/Selecao_Do_Heroi/Retrato_Fyra") as Control
	_tap_controller(equipment_controller, fyra_portrait)
	_check(StringName(hero_roster.call("get_selected_hero_id")) == &"fyra", "seletor dos cinco heróis atualiza HeroRoster")
	_check((equipment.get_node("Conteudo/Selecao_Do_Heroi/Identidade/Tigran") as Label).text == "FYRA", "nome e identidade acompanham o herói selecionado")
	var expand_button := equipment.get_node("Conteudo/Meu_Inventario/Titulo/ExpandInventoryButton") as Button
	expand_button.pressed.emit()
	var inventory_opened := await _wait_for_scene("res://InventoryExpanded.tscn", 4.0)
	_check(inventory_opened, "botão expande o inventário sobre a tela de Equipamentos")
	if not inventory_opened:
		_finish()
		return
	var expanded := current_scene as Control
	var expanded_controller := expanded as Node
	_check(expanded.get_node("Equipamentos_Ao_Fundo") != null, "inventário expandido mantém Equipamentos visível ao fundo")
	_check((expanded.get_node("Sobreposicao/Painel_Inventario/Cabecalho_Inventario/Capacidade/2_40") as Label).text == "2 / 40", "capacidade conta pilhas únicas, não unidades")
	var expanded_slots: Array = expanded_controller.get("_slot_views")
	_check(expanded_slots.size() == 16, "grade expandida apresenta os dezesseis espaços do Figma")
	var first_expanded_slot: Dictionary = expanded_slots[0]
	var selected_id: StringName = expanded_controller.get("_slot_item_ids")[0]
	_check(selected_id == &"slime_jelly", "grade mantém o ID do item para ações e seleção")
	_tap_controller(expanded_controller, first_expanded_slot["root"] as Control)
	_check(StringName(expanded_controller.get("_selected_item_id")) == &"slime_jelly", "toque seleciona o item correto na grade")
	_check((expanded.get_node("Sobreposicao/Painel_Inventario/Item_Selecionado/Gelatina_de_Slime") as Label).text == "Gelatina de Slime", "painel selecionado mostra o nome real do item")
	_check((first_expanded_slot["icon_frame"] as Control).size.x == (first_expanded_slot["icon_frame"] as Control).size.y, "placeholder de ícone mantém proporção quadrada")
	_check((first_expanded_slot["icon_frame"] as Control).size == Vector2(64.0, 64.0), "todos os itens reservam o mesmo espaço para ícone futuro")
	var equip_action := expanded.get_node("Sobreposicao/Painel_Inventario/Acoes_Do_Item/Equipar") as Control
	_tap_controller(expanded_controller, equip_action)
	_check(int(reward_manager.call("get_item_quantity", &"slime_jelly")) == 2, "ação EQUIPAR permanece visual e não altera o inventário")
	var details_action := expanded.get_node("Sobreposicao/Painel_Inventario/Acoes_Do_Item/Detalhes") as Control
	_tap_controller(expanded_controller, details_action)
	_check(expanded_controller.get("_confirmation_layer") == null, "DETALHES permanece visual sem abrir popup")
	_check(bool(expanded_controller.call("request_discard", &"slime_jelly")), "descarte abre uma confirmação antes de remover unidades")
	expanded_controller.call("cancel_pending_discard")
	await process_frame
	_check(int(reward_manager.call("get_item_quantity", &"slime_jelly")) == 2, "cancelar confirmação preserva a quantidade")

	_check(bool(expanded_controller.call("request_discard", &"slime_jelly")), "descarte parcial pede confirmação")
	_check(is_instance_valid(expanded_controller.get("_confirmation_layer")), "confirmação aparece antes de remover unidades")
	_check(bool(expanded_controller.call("confirm_pending_discard")), "confirmação descarta uma unidade")
	_check(int(reward_manager.call("get_item_quantity", &"slime_jelly")) == 1, "descarte parcial atualiza quantidade centralizada")
	_check((expanded_slots[0]["quantity_label"] as Label).text == "×1", "grade expandida reflete a quantidade restante")
	_check(bool(expanded_controller.call("request_discard", &"slime_jelly")), "segunda ação também solicita confirmação")
	_check(bool(expanded_controller.call("confirm_pending_discard")), "descarte remove a última unidade")
	_check(int(reward_manager.call("get_item_quantity", &"slime_jelly")) == 0, "item é removido quando a pilha chega a zero")
	_check(StringName(expanded_controller.get("_selected_item_id")) == &"", "seleção é limpa quando a última unidade é removida")
	_check((expanded.get_node("Sobreposicao/Painel_Inventario/Cabecalho_Inventario/Capacidade/2_40") as Label).text == "1 / 40", "outra pilha permanece ao descartar a gelatina")
	_check(StringName(expanded_controller.get("_slot_item_ids")[0]) == &"mushroom_spore", "esporo continua na grade após descartar a gelatina")
	_check(bool(expanded_controller.call("select_item", &"mushroom_spore")), "esporo pode ser selecionado pelo ID")
	_check(bool(expanded_controller.call("request_discard", &"mushroom_spore")), "esporo também solicita confirmação")
	_check(bool(expanded_controller.call("confirm_pending_discard")), "descarte remove a unidade restante de esporo")
	_check((reward_manager.call("get_inventory") as Dictionary).is_empty(), "inventário exibe espaços vazios após remover todas as pilhas")
	_check((expanded.get_node("Sobreposicao/Painel_Inventario/Cabecalho_Inventario/Capacidade/2_40") as Label).text == "0 / 40", "capacidade volta a zero após remover todas as pilhas")
	_check((expanded_slots[0]["empty_marker"] as Control).visible, "grade expandida restaura os espaços vazios")

	if base_seed > 0:
		_register_slime(reward_manager, hero_roster, "inventory-slime-3", base_seed)
		_check(bool(expanded_controller.call("select_item", &"slime_jelly")), "item recebido novamente aparece sem reabrir a cena")
		_check(bool(expanded_controller.call("toggle_selected_item_lock")), "bloqueio pode ser ativado para o ID selecionado")
		_check(bool(reward_manager.call("is_item_locked", &"slime_jelly")), "RewardManager registra proteção do item")
		_check((expanded_slots[0]["lock_icon"] as Control).visible, "grade mostra claramente o item bloqueado")
		_check(not bool(expanded_controller.call("request_discard", &"slime_jelly")), "item bloqueado não abre confirmação de descarte")
		_check(not bool(reward_manager.call("discard_item", &"slime_jelly", 1)), "camada central recusa descarte de item bloqueado")
		_check(int(reward_manager.call("get_item_quantity", &"slime_jelly")) == 1, "tentativa protegida mantém a quantidade")
		_check(bool(expanded_controller.call("toggle_selected_item_lock")), "bloqueio pode ser removido")
		_check(not bool(reward_manager.call("is_item_locked", &"slime_jelly")), "estado desbloqueado é compartilhado entre cenas")
		_check(bool(expanded_controller.call("request_discard", &"slime_jelly")), "item desbloqueado pode ser descartado após confirmação")
		_check(bool(expanded_controller.call("confirm_pending_discard")), "descarte após desbloquear funciona")

	var close_button := expanded.get_node("Sobreposicao/Painel_Inventario/Cabecalho_Inventario/Fechar") as Control
	_tap_controller(expanded_controller, close_button)
	_check(await _wait_for_scene("res://Equipment.tscn", 4.0), "fechar inventário retorna a Equipamentos")
	_check((reward_manager.call("get_inventory") as Dictionary).is_empty(), "inventário mantém o saldo correto ao fechar e reabrir cenas")
	var equipment_after_close := current_scene as Control
	var compact_empty_slots: Array = equipment_after_close.get("_compact_slots")
	_check((compact_empty_slots[0]["empty_label"] as Control).visible, "inventário compacto também restaura todos os espaços vazios")

	var equipment_again := current_scene as Control
	_tap_navigation(equipment_again, "heroes")
	_check(await _wait_for_scene("res://Heroes.tscn", 4.0), "navegação Equipamentos abre Heróis")
	_check(StringName(hero_roster.call("get_selected_hero_id")) == &"fyra", "seleção de herói persiste ao navegar entre telas")
	var heroes := current_scene as Control
	_tap_navigation(heroes, "adventure")
	_check(await _wait_for_scene("res://Gameplay_Mobile_1080x1920.tscn", 4.0), "navegação Heróis retorna para Aventura")
	var returned_gameplay := current_scene
	var returned_waves := returned_gameplay.get_node("CombatRuntime/WaveManager") as Node
	var returned_journey := returned_gameplay.get_node("CombatRuntime/JourneyController") as Node
	var returned_combat := returned_gameplay.get_node("CombatRuntime/CombatManager") as Node
	_check(int(returned_waves.get("current_wave")) == wave_before_navigation, "abrir Equipamentos não reinicia a onda em andamento")
	_check(_unit_ids(returned_combat.call("get_enemies")) == enemy_ids_before_navigation, "inimigos e combate são restaurados do snapshot da sessão")
	_check(StringName(returned_journey.get("current_state")) == journey_state_before_navigation, "estado de caminhada ou combate permanece após navegar")
	_check(int(reward_manager.call("get_currency_balance")) > 12450, "recompensas continuam operando durante a mesma sessão")
	_finish()

func _register_slime(reward_manager: Node, hero_roster: Node, enemy_key: String, seed: int) -> void:
	var random_source := RandomNumberGenerator.new()
	random_source.seed = seed
	reward_manager.call(
		"register_enemy_defeat",
		&"slime",
		maxi(1, int(reward_manager.get("_active_wave"))),
		enemy_key,
		hero_roster.call("get_team_ids"),
		random_source
	)

func _register_mushroom(reward_manager: Node, hero_roster: Node, enemy_key: String, seed: int) -> void:
	var random_source := RandomNumberGenerator.new()
	random_source.seed = seed
	reward_manager.call(
		"register_enemy_defeat",
		&"mushroom",
		maxi(1, int(reward_manager.get("_active_wave"))),
		enemy_key,
		hero_roster.call("get_team_ids"),
		random_source
	)

func _seed_for_item_quantity(reward_manager: Node, enemy_id: StringName, item_id: StringName, target_quantity: int) -> int:
	for seed in range(1, 20000):
		var random_source := RandomNumberGenerator.new()
		random_source.seed = seed
		var rewards: Dictionary = reward_manager.call("roll_enemy_rewards", enemy_id, 1, random_source)
		var quantity := 0
		for item_variant in rewards.get("items", []):
			var item: Dictionary = item_variant
			if StringName(item.get("item_id", &"")) == item_id:
				quantity += int(item.get("quantity", 0))
		if quantity == target_quantity:
			return seed
	return -1

func _tap_navigation(scene_root: Node, tab_id: StringName) -> void:
	var tab_paths := {
		&"adventure": "Aba_Aventura",
		&"heroes": "Aba_Herois",
		&"equipment": "Aba_Equipamentos",
	}
	if scene_root.get_node_or_null("Microanimacoes_UI") != null:
		tab_paths = {
			&"adventure": "Destino_Aventura",
			&"heroes": "Destino_Herois",
			&"equipment": "Destino_Equipamentos",
		}
	var tab_path := "Navegacao/%s" % str(tab_paths[tab_id])
	if scene_root is Control and scene_root.get_node_or_null("Navegacao") == null:
		tab_path = "Equipamentos_Ao_Fundo/%s" % tab_path
	var tab := scene_root.get_node(tab_path) as Control
	var navigator: Node
	if scene_root.get_node_or_null("Navegacao_Telas") != null:
		navigator = scene_root.get_node("Navegacao_Telas")
	elif scene_root.get_node_or_null("Microanimacoes_UI") != null:
		navigator = scene_root.get_node("Microanimacoes_UI")
	else:
		navigator = scene_root.get_node("CombatRuntime/Navegacao_Telas")
	_tap_controller(navigator, tab)

func _tap_controller(controller: Node, target: Control) -> void:
	var point := target.get_global_rect().get_center()
	controller.call("_handle_pointer", "test_pointer", point, true)
	controller.call("_handle_pointer", "test_pointer", point, false)

func _unit_ids(units: Array) -> Array[StringName]:
	var ids: Array[StringName] = []
	for unit_variant in units:
		var unit := unit_variant as CombatantData
		if unit != null:
			ids.append(unit.id)
	return ids

func _wait_for_wave(wave_manager: Node, wave_number: int, seconds: float) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if int(wave_manager.get("current_wave")) == wave_number:
			return true
		await process_frame
	return int(wave_manager.get("current_wave")) == wave_number

func _wait_for_scene(scene_path: String, seconds: float) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if current_scene != null and current_scene.scene_file_path == scene_path:
			await process_frame
			return true
		await process_frame
	return current_scene != null and current_scene.scene_file_path == scene_path

func _check(passed: bool, label: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", label])
	if not passed:
		_failures += 1
		push_error("Teste falhou: " + label)

func _finish() -> void:
	print("Resumo inventário: %d falha(s)" % _failures)
	quit(1 if _failures > 0 else 0)
