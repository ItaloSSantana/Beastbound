extends SceneTree

const ItemCatalogScript = preload("res://scripts/rewards/item_catalog.gd")

var _failures := 0
var _test_path := ""

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var manager := root.get_node("RewardManager") as Node
	_test_path = "user://.test_inventory_storage_isolated.cfg"
	if FileAccess.file_exists(_test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_test_path))
	var previous_path := String(manager.get("persistence_test_path"))
	manager.set("persistence_test_path", _test_path)
	_set_manager_state(manager, {}, {}, 1, 1, 1000)
	manager.call("_save_economy")

	_check(bool(manager.call("store_item", &"slime_jelly", 2).get("success", false)), "guarda material no inventário")
	var reserved_result: Dictionary = manager.call("store_item", &"mushroom_spore", 3)
	_check(bool(reserved_result.get("success", false)) and StringName(reserved_result.get("destination", &"")) == &"reserve", "inventário cheio encaminha item à reserva")
	var full_result: Dictionary = manager.call("store_item", &"training_accessory", 1)
	_check(not bool(full_result.get("success", false)) and bool(full_result.get("storage_full", false)), "ambos cheios retornam bloqueio explícito")
	_check(int(manager.call("get_item_quantity", &"slime_jelly")) == 2 and int(manager.call("get_reserved_item_quantity", &"mushroom_spore")) == 3, "falha de capacidade não descarta dados")

	_check(not bool(manager.call("withdraw_reserved_item", &"mushroom_spore")), "retirada bloqueada sem espaço no inventário")
	_check(int(manager.call("get_reserved_item_quantity", &"mushroom_spore")) == 3, "retirada bloqueada preserva a reserva")
	manager.set("_inventory_capacity", 2)
	_check(bool(manager.call("withdraw_reserved_item", &"mushroom_spore")), "retirada transfere item para o inventário")
	_check(int(manager.call("get_item_quantity", &"mushroom_spore")) == 3 and int(manager.call("get_reserved_item_quantity", &"mushroom_spore")) == 0, "transferência altera os dois lados uma vez")

	manager.set("_inventory_capacity", 1)
	manager.set("_reserved_inventory", {&"mushroom_spore": 3, &"training_sword": 1})
	manager.set("_inventory", {&"slime_jelly": 2})
	var before_inventory: Dictionary = manager.call("get_inventory")
	var before_reserve: Dictionary = manager.call("get_reserved_inventory")
	_check(not bool(manager.call("withdraw_reserved_items", [&"mushroom_spore", &"training_sword"])), "transferência em lote falha atomicamente quando não cabe")
	_check(manager.call("get_inventory") == before_inventory and manager.call("get_reserved_inventory") == before_reserve, "lote inválido não move parcialmente os itens")

	manager.set("_inventory_capacity", 40)
	manager.set("_currency_balance", 600)
	_check(int(manager.call("get_next_inventory_expansion").get("capacity", 0)) == 50, "catálogo de expansão provisório oferece o próximo nível")
	_check(bool(manager.call("expand_inventory_capacity")), "expansão disponível é comprada")
	_check(int(manager.call("get_inventory_capacity")) == 50 and int(manager.call("get_currency_balance")) == 100, "expansão persiste capacidade e custo")

	_set_manager_state(manager, {&"slime_jelly": 1}, {&"mushroom_spore": 1}, 1, 1, 1000)
	manager.set("_chests", {"isolated": {"final": false, "coins": 20, "items": {&"training_accessory": 1}}})
	_check(not bool(manager.call("claim_chest", "isolated")), "baú cheio retorna falha explícita")
	_check((manager.get("_chests") as Dictionary).has("isolated"), "baú não é consumido quando os dois armazenamentos estão cheios")
	_check(int(manager.call("get_currency_balance")) == 1000, "recompensa bloqueada não concede moedas")

	var gear_id := StringName("gear_storage_test")
	ItemCatalogScript.instances[gear_id] = {"name": "Armadura de teste", "category": "equipment", "slot": &"armor", "modifiers": {"armor": 4.0}, "level": 1, "rarity": 0}
	manager.set("_inventory", {})
	manager.set("_reserved_inventory", {gear_id: 1})
	manager.set("_inventory_capacity", 40)
	manager.set("_reserve_capacity", 40)
	_check(bool(manager.call("_save_economy")), "salva instância única de equipamento na reserva isolada")
	ItemCatalogScript.instances.erase(gear_id)
	manager.set("_inventory", {})
	manager.set("_reserved_inventory", {})
	manager.call("_load_economy")
	_check(int(manager.call("get_reserved_item_quantity", gear_id)) == 1, "load restaura o equipamento reservado")
	_check(ItemCatalogScript.instances.has(gear_id), "load restaura dados completos da instância de equipamento")

	_set_manager_state(manager, {&"slime_jelly": 1}, {&"mushroom_spore": 3}, 40, 40, 1000)
	manager.call("_save_economy")
	var inventory_scene := (load("res://Equipment.tscn") as PackedScene).instantiate() as Control
	root.add_child(inventory_scene)
	current_scene = inventory_scene
	await process_frame
	await process_frame
	var controller := inventory_scene.get_node("VisualFeedback") as Node
	controller.call("set_reserve_view", true)
	_check(bool(controller.call("is_reserve_view_active")), "interface abre a visualização da reserva")
	_check((controller.call("get_visible_item_ids") as Array).has(&"mushroom_spore"), "interface apresenta itens reais da reserva")
	_check(bool(controller.call("select_item", &"mushroom_spore")), "reserva permite seleção individual")
	_check(bool(controller.call("request_discard_selected")), "descarte individual na reserva exige confirmação")
	_check(bool(controller.call("confirm_pending_discard")), "descarte individual confirmado é aplicado")
	_check(int(manager.call("get_reserved_item_quantity", &"mushroom_spore")) == 0, "descarte confirmado remove somente o item da reserva")

	_set_manager_state(manager, {}, {&"slime_jelly": 1, &"mushroom_spore": 2}, 40, 40, 1000)
	manager.call("_save_economy")
	controller.call("_refresh_inventory")
	controller.call("toggle_multi_select")
	_check(bool(controller.call("select_item", &"slime_jelly")) and bool(controller.call("select_item", &"mushroom_spore")), "reserva permite seleção múltipla")
	_check(bool(controller.call("request_discard_selected")), "descarte em lote da reserva abre confirmação")
	_check(bool(controller.call("confirm_pending_discard")), "descarte em lote confirmado é aplicado")
	_check((manager.call("get_reserved_inventory") as Dictionary).is_empty(), "descarte em lote remove apenas os itens confirmados")
	inventory_scene.queue_free()
	await process_frame

	manager.set("persistence_test_path", previous_path)
	ItemCatalogScript.instances.erase(gear_id)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_test_path))
	_finish()

func _set_manager_state(manager: Node, inventory: Dictionary, reserve: Dictionary, inventory_capacity: int, reserve_capacity: int, coins: int) -> void:
	manager.set("_inventory", inventory.duplicate(true))
	manager.set("_reserved_inventory", reserve.duplicate(true))
	manager.set("_inventory_capacity", inventory_capacity)
	manager.set("_reserve_capacity", reserve_capacity)
	manager.set("_currency_balance", coins)
	manager.set("_locked_items", {})
	manager.set("_equipped", {})
	manager.set("_pending_enemy_rewards", {})
	manager.set("_processed_enemy_rewards", {})

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		_failures += 1
		push_error("FAIL: " + label)

func _finish() -> void:
	print("Inventory storage failures: ", _failures)
	quit(1 if _failures > 0 else 0)
