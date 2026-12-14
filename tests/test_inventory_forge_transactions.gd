extends SceneTree

const Catalog = preload("res://scripts/rewards/item_catalog.gd")
const ForgeCatalog = preload("res://scripts/ui/forge_catalog.gd")

var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var rewards := root.get_node("RewardManager")
	var roster := root.get_node("HeroRoster")
	var absolute_test_path := ProjectSettings.globalize_path("user://stage2_forge_transactions.cfg")
	var test_path := "user://stage2_forge_transactions.cfg"
	if FileAccess.file_exists(absolute_test_path):
		DirAccess.remove_absolute(absolute_test_path)
	rewards.set("persistence_test_path", test_path)
	rewards.set("_inventory", {})
	rewards.set("_reserved_inventory", {})
	rewards.set("_inventory_capacity", 40)
	rewards.set("_reserve_capacity", 40)
	rewards.set("_locked_items", {})
	rewards.set("_equipped", {})
	rewards.set("_pending_enemy_rewards", {})
	rewards.set("_processed_enemy_rewards", {})
	rewards.set("_currency_balance", 1000)
	rewards.set("_forge_statistics", {"crafted": 0, "disassembled": 0, "transferred": 0})
	for recipe in ForgeCatalog.get_recipes():
		rewards.get("_unlocked_recipes")[StringName(recipe["id"])] = true
	var tigran := roster.call("get_profile", &"tigran") as HeroProfile
	var fyra := roster.call("get_profile", &"fyra") as HeroProfile
	var brutus := roster.call("get_profile", &"brutus") as HeroProfile
	var brutus_was_unlocked := brutus.is_unlocked
	brutus.is_unlocked = true

	_test_crafting(rewards)
	_test_disassembly(rewards)
	_test_transfer(rewards, tigran, fyra, brutus)
	_test_auto_loot(rewards)
	_test_no_loss_when_full(rewards)
	_test_persistence(rewards, test_path)

	brutus.is_unlocked = brutus_was_unlocked
	for id in Catalog.instances.keys().duplicate():
		if str(id).begins_with("gear_900"):
			Catalog.instances.erase(id)
	if FileAccess.file_exists(absolute_test_path):
		DirAccess.remove_absolute(absolute_test_path)
	print("Inventory and Forge transaction checks: %d, failures: %d" % [checks, failures])
	quit(1 if failures > 0 else 0)

func _test_crafting(rewards: Node) -> void:
	rewards.set("_inventory", {&"slime_jelly": 2, &"mushroom_spore": 1})
	rewards.set("_reserved_inventory", {})
	rewards.set("_currency_balance", 100)
	var before_currency := int(rewards.call("get_currency_balance"))
	var preview: Dictionary = rewards.call("preview_craft", &"craft_training_sword")
	_check(bool(preview.get("ok", false)) and bool(preview.get("affordable", false)), "prévia da receita valida materiais, moedas e espaço")
	_check(int(rewards.call("get_item_quantity", &"slime_jelly")) == 2, "prévia não consome materiais")
	var result: Dictionary = rewards.call("craft_item", &"craft_training_sword")
	var item_id := StringName(result.get("item_id", &""))
	_check(bool(result.get("ok", false)) and not item_id.is_empty(), "fabricação gera um equipamento real")
	_check(int(rewards.call("get_item_quantity", &"slime_jelly")) == 0 and int(rewards.call("get_item_quantity", &"mushroom_spore")) == 0, "fabricação consome materiais exatamente uma vez")
	_check(int(rewards.call("get_currency_balance")) == before_currency - 20, "fabricação debita o custo uma vez")
	_check(Catalog.get_item(item_id) != null and Catalog.instances.has(item_id), "equipamento fabricado mantém atributos e instância")
	var short_preview: Dictionary = rewards.call("preview_craft", &"craft_training_armor")
	_check(not bool(short_preview.get("affordable", false)), "receita sem materiais suficientes fica indisponível")
	_check(int(rewards.call("get_currency_balance")) == before_currency - 20, "falha de prévia não altera moedas")

func _test_disassembly(rewards: Node) -> void:
	rewards.set("_inventory", {&"training_armor": 1})
	rewards.set("_reserved_inventory", {})
	rewards.set("_locked_items", {})
	var preview: Dictionary = rewards.call("preview_disassembly", [&"training_armor"])
	_check(bool(preview.get("ok", false)) and int(preview.get("returns", {}).get(&"slime_jelly", 0)) == 1, "prévia individual apresenta retorno centralizado")
	_check(int(rewards.call("get_item_quantity", &"training_armor")) == 1, "prévia preserva o equipamento")
	var result: Dictionary = rewards.call("disassemble_items", [&"training_armor"])
	_check(bool(result.get("ok", false)), "desmontagem confirmada conclui")
	_check(int(rewards.call("get_item_quantity", &"training_armor")) == 0 and int(rewards.call("get_item_quantity", &"slime_jelly")) == 1, "desmontagem remove equipamento e guarda materiais")
	rewards.set("_inventory", {})
	rewards.set("_reserved_inventory", {&"training_armor": 1})
	var reserve_preview: Dictionary = rewards.call("preview_disassembly", [&"training_armor"])
	_check(bool(reserve_preview.get("ok", false)), "equipamento na Reserva também pode ser desmontado")
	var reserve_result: Dictionary = rewards.call("disassemble_items", [&"training_armor"])
	_check(bool(reserve_result.get("ok", false)) and int(rewards.call("get_reserved_item_quantity", &"training_armor")) == 0, "desmontagem da Reserva atualiza o armazenamento correto")
	rewards.set("_inventory", {&"training_armor": 1})
	rewards.set("_locked_items", {&"training_armor": true})
	_check(not bool(rewards.call("preview_disassembly", [&"training_armor"]).get("ok", false)), "equipamento bloqueado é protegido")
	rewards.set("_locked_items", {})

func _test_transfer(rewards: Node, tigran: HeroProfile, fyra: HeroProfile, brutus: HeroProfile) -> void:
	var armor_id := _create_gear(900101, 6)
	Catalog.instances[armor_id]["modifiers"] = {"hp": 123.0, "armor": 11.0}
	Catalog.instances[armor_id]["base_modifiers"] = {"hp": 123.0, "armor": 11.0}
	Catalog.instances[armor_id]["hero"] = ""
	Catalog.instances[armor_id]["name"] = "Armadura transferível"
	rewards.set("_inventory", {armor_id: 1, &"training_armor": 1})
	rewards.set("_reserved_inventory", {})
	rewards.set("_locked_items", {})
	rewards.set("_equipped", {&"tigran": {&"armor": armor_id}, &"fyra": {&"armor": &"training_armor"}})
	rewards.call("_refresh_equipment", &"tigran")
	rewards.call("_refresh_equipment", &"fyra")
	var preview: Dictionary = rewards.call("preview_equipment_transfer", &"tigran", &"fyra", armor_id)
	_check(bool(preview.get("ok", false)) and preview.has("source_before") and preview.has("destination_after"), "prévia compara atributos finais dos dois heróis")
	_check(StringName(rewards.call("get_equipment", &"tigran").get(&"armor", &"")) == armor_id, "prévia de transferência não altera a origem")
	var item_snapshot: Dictionary = Catalog.instances[armor_id].duplicate(true)
	var result: Dictionary = rewards.call("transfer_equipment", &"tigran", &"fyra", armor_id)
	_check(bool(result.get("ok", false)), "transferência compatível é confirmada")
	_check(StringName(rewards.call("get_equipment", &"fyra").get(&"armor", &"")) == armor_id and StringName(rewards.call("get_equipment", &"tigran").get(&"armor", &"")) != armor_id, "transferência move o proprietário sem duplicar")
	_check(Catalog.instances[armor_id] == item_snapshot and int(rewards.call("get_item_quantity", &"training_armor")) == 1, "transferência preserva atributos e devolve item substituído ao inventário")
	var sword_id := _create_gear(900102, 0)
	Catalog.instances[sword_id]["hero"] = "tigran"
	rewards.set("_inventory", {sword_id: 1})
	rewards.set("_equipped", {&"tigran": {&"weapon": sword_id}})
	_check(not bool(rewards.call("preview_equipment_transfer", &"tigran", &"fyra", sword_id).get("ok", false)), "transferência rejeita equipamento incompatível")
	var offhand_id := _create_gear(900103, 10)
	Catalog.instances[offhand_id]["hero"] = "tigran"
	var two_hand_id := _create_gear(900104, 1)
	Catalog.instances[two_hand_id]["hero"] = "brutus"
	Catalog.instances[two_hand_id]["two_handed"] = true
	rewards.set("_inventory", {offhand_id: 1, two_hand_id: 1})
	rewards.set("_equipped", {&"tigran": {&"offhand": offhand_id}, &"brutus": {&"weapon": two_hand_id}})
	var two_hand_preview: Dictionary = rewards.call("preview_equipment_transfer", &"brutus", &"tigran", two_hand_id)
	_check(not bool(two_hand_preview.get("ok", false)) and StringName(rewards.call("get_equipment", &"tigran").get(&"offhand", &"")) == offhand_id, "compatibilidade impede mover a arma exclusiva sem alterar a secundária")

func _test_auto_loot(rewards: Node) -> void:
	var rules: RefCounted = rewards.call("get_auto_loot_rules")
	rules.call("set_rules", [{"id": "reserve_jelly", "category": "materials", "item_type": "material", "material_id": "slime_jelly", "destination": "reserve", "priority": 20}])
	rules.call("set_destruction_enabled", false)
	rewards.set("_inventory", {})
	rewards.set("_reserved_inventory", {})
	_queue_reward(rewards, "route-reserve", &"slime_jelly")
	var result: Dictionary = rewards.call("register_enemy_defeat", &"slime", 1, "route-reserve", [&"tigran"])
	_check(bool(result.get("accepted", false)) and int(rewards.call("get_reserved_item_quantity", &"slime_jelly")) == 1, "loot automático encaminha materiais conforme regra")
	_check(StringName(result.get("items", [])[0].get("destination", &"")) == &"reserve", "resultado informa o destino aplicado")
	var duplicate: Dictionary = rewards.call("register_enemy_defeat", &"slime", 1, "route-reserve", [&"tigran"])
	_check(bool(duplicate.get("duplicate", false)) and int(rewards.call("get_reserved_item_quantity", &"slime_jelly")) == 1, "chave idempotente impede recompensa duplicada")
	rules.call("set_rules", [{"id": "destroy_equipment", "category": "equipment", "item_type": "equipment", "destination": "disassembly", "allow_destructive": true, "priority": 100}])
	_queue_reward(rewards, "destruction-gated", &"training_armor")
	var protected_result: Dictionary = rewards.call("register_enemy_defeat", &"mushroom", 1, "destruction-gated", [&"tigran"])
	_check(bool(protected_result.get("accepted", false)) and int(rewards.call("get_item_quantity", &"training_armor")) == 1, "desmontagem automática continua desativada sem opt-in global")
	rules.call("set_destruction_enabled", true)
	rewards.set("_inventory", {})
	_queue_reward(rewards, "destruction-enabled", &"training_armor")
	var destroyed: Dictionary = rewards.call("register_enemy_defeat", &"mushroom", 1, "destruction-enabled", [&"tigran"])
	_check(bool(destroyed.get("accepted", false)) and int(rewards.call("get_item_quantity", &"training_armor")) == 0, "desmontagem automática exige regra e habilitação global")
	_check(StringName(destroyed.get("items", [])[0].get("destination", &"")) == &"disassembly" and int(rewards.call("get_item_quantity", &"slime_jelly")) + int(rewards.call("get_reserved_item_quantity", &"slime_jelly")) >= 1, "desmontagem automática informa materiais retornados")

func _test_no_loss_when_full(rewards: Node) -> void:
	var rules: RefCounted = rewards.call("get_auto_loot_rules")
	rules.call("set_rules", [])
	rules.call("set_destruction_enabled", false)
	rewards.set("_inventory_capacity", 1)
	rewards.set("_reserve_capacity", 1)
	rewards.set("_inventory", {&"slime_jelly": 1})
	rewards.set("_reserved_inventory", {&"mushroom_spore": 1})
	_queue_reward(rewards, "blocked-storage", &"training_armor")
	var result: Dictionary = rewards.call("register_enemy_defeat", &"mushroom", 2, "blocked-storage", [&"tigran"])
	_check(not bool(result.get("accepted", false)) and bool(result.get("blocked", false)), "inventário e reserva cheios bloqueiam sem descartar")
	_check(int(rewards.call("get_pending_storage_reward_count")) == 1, "recompensa bloqueada fica pendente para nova tentativa")
	rewards.set("_inventory_capacity", 2)
	var delivered := int(rewards.call("retry_pending_enemy_rewards"))
	_check(delivered == 1 and int(rewards.call("get_item_quantity", &"training_armor")) == 1, "recompensa pendente é entregue quando surge espaço")
	_check(int(rewards.call("get_pending_storage_reward_count")) == 0 and bool(rewards.call("register_enemy_defeat", &"mushroom", 2, "blocked-storage", [&"tigran"]).get("duplicate", false)), "retry mantém idempotência")
	rewards.set("_inventory_capacity", 50)
	rewards.set("_reserve_capacity", 40)
	rewards.set("_currency_balance", 1000)
	_check(bool(rewards.call("expand_inventory_capacity")) and int(rewards.call("get_inventory_capacity")) == 60, "expansão aplica próximo nível configurado e paga o custo")

func _test_persistence(rewards: Node, path: String) -> void:
	var cfg := ConfigFile.new()
	var result := cfg.load(path)
	_check(result == OK, "economia salva em caminho de teste isolado")
	if result != OK:
		return
	_check(int(cfg.get_value("economy", "version", 0)) == 3, "schema de economia persiste a migração v3")
	_check(cfg.get_value("economy", "unlocked_recipes", {}) is Dictionary and cfg.get_value("economy", "forge_statistics", {}) is Dictionary, "receitas desbloqueadas e estatísticas do ferreiro persistem")
	_check(cfg.get_value("economy", "inventory_capacity", 0) == 60 and cfg.has_section_key("economy", "reserve"), "capacidade e Reserva persistem")
	_check(cfg.get_value("economy", "equipped", {}) is Dictionary, "equipamentos transferidos permanecem no snapshot persistido")
	var legacy := ConfigFile.new()
	legacy.set_value("economy", "version", 2)
	legacy.set_value("economy", "coins", 321)
	legacy.set_value("economy", "inventory", {&"slime_jelly": 2})
	legacy.set_value("economy", "reserve", {&"mushroom_spore": 3})
	legacy.set_value("economy", "inventory_capacity", 50)
	legacy.set_value("economy", "reserve_capacity", 45)
	legacy.set_value("economy", "locked", {})
	legacy.set_value("economy", "equipped", {})
	_check(legacy.save(path) == OK, "fixture de save de economia v2 foi criado")
	rewards.set("_unlocked_recipes", {})
	rewards.set("_forge_statistics", {"crafted": 0, "disassembled": 0, "transferred": 0})
	rewards.call("_load_economy")
	var migrated := ConfigFile.new()
	_check(migrated.load(path) == OK and int(migrated.get_value("economy", "version", 0)) == 3, "save v2 migra e regrava no schema v3")
	_check(int(rewards.call("get_currency_balance")) == 321 and int(rewards.call("get_item_quantity", &"slime_jelly")) == 2, "migração v2 preserva moedas e Inventário")
	_check(int(rewards.call("get_reserved_item_quantity", &"mushroom_spore")) == 3 and int(rewards.call("get_reserve_capacity")) == 45, "migração v2 preserva Reserva e sua capacidade")

func _queue_reward(rewards: Node, reward_key: String, item_id: StringName) -> void:
	var pending: Dictionary = rewards.get("_pending_enemy_rewards")
	pending[reward_key] = {
		"enemy_id": &"slime",
		"wave": 1,
		"participants": [&"tigran"],
		"rewards": {"coins": 0, "experience": 0, "items": [{"item_id": item_id, "quantity": 1, "display_name": str(item_id)}]},
	}
	rewards.set("_pending_enemy_rewards", pending)

func _create_gear(serial: int, template_index: int) -> StringName:
	while Catalog.has_item(StringName("gear_%d" % serial)):
		serial += 1
	var rng := RandomNumberGenerator.new()
	rng.seed = serial
	return Catalog.generate_reforged(rng, 10, serial, Catalog.TEMPLATES[template_index], 0)

func _check(ok: bool, message: String) -> void:
	checks += 1
	print("%s %s" % ["PASS" if ok else "FAIL", message])
	if not ok:
		failures += 1
		push_error(message)
