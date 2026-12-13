extends SceneTree

const EnemyRewardCatalogScript = preload("res://scripts/rewards/enemy_reward_catalog.gd")
const ItemCatalogScript = preload("res://scripts/rewards/item_catalog.gd")

var _reward_manager: Node
var _hero_roster: Node
var _failures := 0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	_reward_manager = root.get_node("RewardManager")
	_hero_roster = root.get_node("HeroRoster")
	(root.get_node("GameManager") as Node).call("set_paused", true)
	var team_ids: Array = _hero_roster.call("get_team_ids")
	_prepare_profiles()
	_test_drop_rolls()
	_test_catalogs()
	_test_collection_and_summary(team_ids)
	_test_progression()
	_finish()

func _prepare_profiles() -> void:
	for hero_id in [&"tigran", &"fyra", &"luma", &"brutus", &"niko"]:
		var profile := _hero_roster.call("get_profile", hero_id) as HeroProfile
		profile.experience = 0

func _test_drop_rolls() -> void:
	var slime_definition := EnemyRewardCatalogScript.get_reward_definition(&"slime")
	var drop: Dictionary = slime_definition["drops"][0]
	var normal := _reward_manager.call("resolve_drop_rolls", drop, 20.0, 50.0) as Dictionary
	var failed := _reward_manager.call("resolve_drop_rolls", drop, 80.0, 0.0) as Dictionary
	var critical := _reward_manager.call("resolve_drop_rolls", drop, 20.0, 5.0) as Dictionary
	var noncritical := _reward_manager.call("resolve_drop_rolls", drop, 20.0, 95.0) as Dictionary
	_check(int(normal.get("quantity", 0)) == 1 and not bool(normal.get("critical", true)), "drop normal aprovado concede quantidade base")
	_check(int(failed.get("quantity", -1)) == 0 and not bool(failed.get("critical", true)), "drop normal reprovado concede zero mesmo com rolagem crítica")
	_check(int(critical.get("quantity", 0)) == 2 and bool(critical.get("critical", false)), "drop crítico dobra quantidade após aprovação normal")
	_check(int(noncritical.get("quantity", 0)) == 1 and not bool(noncritical.get("critical", true)), "drop aprovado sem crítico concede apenas quantidade base")

func _test_catalogs() -> void:
	var slime := EnemyRewardCatalogScript.get_reward_definition(&"slime")
	var mushroom := EnemyRewardCatalogScript.get_reward_definition(&"mushroom")
	_check(int(slime.get("experience", 0)) == 5 and int(mushroom.get("experience", 0)) == 7, "inimigos diferentes têm experiência configurada separadamente")
	_check(int(slime.get("coins_min", 0)) == 2 and int(mushroom.get("coins_min", 0)) == 3, "inimigos diferentes têm faixas de moedas distintas")
	_check(StringName(slime["drops"][0]["item_id"]) == &"slime_jelly", "Slime aponta para o ID estável da gelatina")
	_check(StringName(mushroom["drops"][0]["item_id"]) == &"mushroom_spore", "Cogumelo aponta para o ID estável do esporo")
	var slime_item := ItemCatalogScript.get_item(&"slime_jelly") as ItemDefinition
	var property_names: Array[StringName] = []
	for property in slime_item.get_property_list():
		property_names.append(StringName(property["name"]))
	_check(slime_item.id == &"slime_jelly" and slime_item.display_name == "Gelatina de Slime", "item é resolvido por ID estável e nome")
	_check(not property_names.has(&"quantity") and not property_names.has(&"icon") and not property_names.has(&"attack") and not property_names.has(&"rarity"), "definição de item não embute quantidade, imagem ou atributos")
	var high_wave_rng := RandomNumberGenerator.new()
	high_wave_rng.seed = 311
	var late_slime: Dictionary = _reward_manager.call("roll_enemy_rewards", &"slime", 11, high_wave_rng)
	var repeat_rng := RandomNumberGenerator.new()
	repeat_rng.seed = 311
	var repeated: Dictionary = _reward_manager.call("roll_enemy_rewards", &"slime", 11, repeat_rng)
	_check(int(late_slime.get("experience", 0)) == 5 and int(late_slime.get("coins", -1)) in range(2, 5), "Slime usa XP e faixa de moedas do catálogo")
	_check(late_slime.get("items", []) == repeated.get("items", []) and int(late_slime.get("coins", -1)) == int(repeated.get("coins", -2)), "rolagem de loot reproduzível com RNG injetado")
	var valid_drops := true
	for item_variant in late_slime.get("items", []):
		var item: Dictionary = item_variant
		valid_drops = valid_drops and EnemyRewardCatalogScript.get_reward_definition(&"slime")["drops"].any(func(drop: Dictionary) -> bool: return StringName(drop["item_id"]) == StringName(item["item_id"]))
	_check(valid_drops, "drops aplicados vêm exclusivamente do catálogo")

func _test_collection_and_summary(team_ids: Array) -> void:
	_reward_manager.call("begin_run")
	_reward_manager.call("begin_wave", 1, team_ids)
	var balance := int(_reward_manager.call("get_currency_balance"))
	var inventory: Dictionary = _reward_manager.call("get_inventory")
	var result: Dictionary = _reward_manager.call("register_enemy_defeat", &"slime", 1, "slime-a", team_ids)
	_check(int(result.get("experience", 0)) == 5 and int(result.get("coins", -1)) in range(2, 5), "Slime registra XP e moedas reais do catálogo")
	var duplicate: Dictionary = _reward_manager.call("register_enemy_defeat", &"slime", 1, "slime-a", team_ids)
	_check(bool(duplicate.get("duplicate", false)), "inimigo não concede XP duplicado")
	var summary: Dictionary = _reward_manager.call("complete_wave", 1)
	_check(summary.get("experience_by_hero", []).size() == team_ids.size(), "XP distribuído aos participantes")
	_check(bool((_reward_manager.call("complete_wave", 1) as Dictionary).get("duplicate", false)), "onda idempotente")
	_check(int(_reward_manager.call("get_currency_balance")) == balance + int(result.get("coins", 0)), "moedas do combate são persistidas uma única vez")
	var after_inventory: Dictionary = _reward_manager.call("get_inventory")
	var drops_valid := true
	for item_variant in result.get("items", []):
		var item: Dictionary = item_variant
		var item_id := StringName(item.get("item_id", &""))
		var before := int(inventory.get(item_id, 0))
		var after := int(after_inventory.get(item_id, 0))
		drops_valid = drops_valid and after >= before + int(item.get("quantity", 0))
	_check(drops_valid, "drops aceitos entram no Inventário ou Reserva sem duplicação")
	_reward_manager.call("offer_final_chest", 1)
	var energy := int(_reward_manager.get("_energy"))
	_check(_reward_manager.call("claim_chest", "final"), "baú final pode ser aberto")
	_check(int(_reward_manager.get("_energy")) == energy - 10, "baú final consome dez de energia")
	_check(int(_reward_manager.call("get_currency_balance")) > balance, "baú final concede moedas")
	_check(not _reward_manager.call("claim_chest", "final"), "baú não pode ser aberto duas vezes")

func _test_progression() -> void:
	var tigran := _hero_roster.call("get_profile", &"tigran") as HeroProfile
	tigran.level = 1
	tigran.experience = 75
	var one_level := _hero_roster.call("award_experience", &"tigran", 5) as Dictionary
	_check(int(one_level.get("level", 0)) == 2 and int(one_level.get("current_experience", -1)) == 0, "XP acumulado sobe um nível ao atingir o requisito")
	tigran.level = 1
	tigran.experience = 0
	var several_levels := _hero_roster.call("award_experience", &"tigran", 500) as Dictionary
	_check(int(several_levels.get("levels_gained", 0)) >= 2 and int(several_levels.get("current_experience", -1)) >= 0, "quantidade alta de XP permite vários níveis")
	var level_offset := tigran.level - 1
	_check(tigran.attack == roundi(tigran.base_attack * (1.0 + 0.025 * level_offset)) and tigran.defense == roundi(tigran.base_defense * (1.0 + 0.02 * level_offset)), "atributos crescem a partir da base sem acumulação")
	var attack_before_refresh := tigran.attack
	tigran.refresh_level_stats()
	_check(tigran.attack == attack_before_refresh, "recalcular nível não duplica crescimento")
	_check(tigran.experience_needed_for_next_level() == 80 + (tigran.level - 1) * 20, "fórmula de XP para o próximo nível é configurável e recalculada")

func _seed_for_item_quantity(enemy_id: StringName, target_quantity: int) -> int:
	for seed in range(1, 20000):
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		var rewards: Dictionary = _reward_manager.call("roll_enemy_rewards", enemy_id, 1, rng)
		var quantity := 0
		for item_variant in rewards.get("items", []):
			var item: Dictionary = item_variant
			quantity += int(item.get("quantity", 0))
		if quantity == target_quantity:
			return seed
	return -1

func _check(passed: bool, label: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", label])
	if not passed:
		_failures += 1
		push_error("Teste falhou: " + label)

func _finish() -> void:
	print("Resumo: %d falha(s)" % _failures)
	quit(1 if _failures > 0 else 0)
