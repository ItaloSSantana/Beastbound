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
	_check(int(late_slime.get("coins", 0)) >= 3 and int(late_slime.get("coins", 0)) <= 5, "moedas acompanham a faixa de dificuldade da onda")

func _test_collection_and_summary(team_ids: Array) -> void:
	_reward_manager.call("begin_run")
	_reward_manager.call("begin_wave", 1, team_ids)
	var seed_base := _seed_for_item_quantity(&"slime", 1)
	var seed_fail := _seed_for_item_quantity(&"slime", 0)
	var seed_critical := _seed_for_item_quantity(&"slime", 2)
	_check(seed_base >= 0 and seed_fail >= 0 and seed_critical >= 0, "sementes determinísticas existem para os três resultados de drop")
	if seed_base < 0 or seed_fail < 0 or seed_critical < 0:
		return
	var rng_base := RandomNumberGenerator.new()
	rng_base.seed = seed_base
	var slime_one: Dictionary = _reward_manager.call("register_enemy_defeat", &"slime", 1, "slime-a", team_ids, rng_base)
	var rng_fail := RandomNumberGenerator.new()
	rng_fail.seed = seed_fail
	var slime_two: Dictionary = _reward_manager.call("register_enemy_defeat", &"slime", 1, "slime-b", team_ids, rng_fail)
	_check(int(slime_one.get("items", [])[0].get("quantity", 0)) == 1 and slime_two.get("items", []).is_empty(), "dois Slimes fazem sorteios independentes")
	_check(not bool(slime_one.get("duplicate", true)) and not bool(slime_two.get("duplicate", true)), "cada instância de inimigo pode registrar sua própria recompensa")
	var balance_after_two := int(_reward_manager.call("get_currency_balance"))
	var inventory_after_two: Dictionary = _reward_manager.call("get_inventory")
	var xp_tigran_after_two := int((_hero_roster.call("get_profile", &"tigran") as HeroProfile).experience)
	var xp_fyra_after_two := int((_hero_roster.call("get_profile", &"fyra") as HeroProfile).experience)
	var xp_reserve_after_two := int((_hero_roster.call("get_profile", &"niko") as HeroProfile).experience)
	var repeat_rng := RandomNumberGenerator.new()
	repeat_rng.seed = seed_critical
	var duplicate_result: Dictionary = _reward_manager.call("register_enemy_defeat", &"slime", 1, "slime-a", team_ids, repeat_rng)
	_check(bool(duplicate_result.get("duplicate", false)), "mesma instância não pode conceder recompensas duas vezes")
	_check(int(_reward_manager.call("get_currency_balance")) == balance_after_two, "duplicata não soma moedas")
	_check((_reward_manager.call("get_inventory") as Dictionary) == inventory_after_two, "duplicata não soma itens")
	_check(int((_hero_roster.call("get_profile", &"tigran") as HeroProfile).experience) == xp_tigran_after_two, "duplicata não concede experiência outra vez")
	_check(xp_tigran_after_two == 0 and xp_fyra_after_two == 0 and xp_reserve_after_two == 0, "XP fica pendente até a conclusão da onda")
	var seed_critical_rng := RandomNumberGenerator.new()
	seed_critical_rng.seed = seed_critical
	var slime_three: Dictionary = _reward_manager.call("register_enemy_defeat", &"slime", 1, "slime-c", team_ids, seed_critical_rng)
	var seed_normal_rng := RandomNumberGenerator.new()
	seed_normal_rng.seed = seed_base
	var slime_four: Dictionary = _reward_manager.call("register_enemy_defeat", &"slime", 1, "slime-d", team_ids, seed_normal_rng)
	_check(int(slime_three.get("items", [])[0].get("quantity", 0)) == 2 and bool(slime_three.get("items", [])[0].get("critical", false)), "drop crítico é exibido como quantidade dobrada")
	var mushroom_table := EnemyRewardCatalogScript.get_reward_definition(&"mushroom")
	_check(StringName(mushroom_table["drops"][0]["item_id"]) != StringName(EnemyRewardCatalogScript.get_reward_definition(&"slime")["drops"][0]["item_id"]), "itens possíveis variam conforme o inimigo")
	var seed_mushroom_fail := _seed_for_item_quantity(&"mushroom", 0)
	var mushroom_rng := RandomNumberGenerator.new()
	mushroom_rng.seed = seed_mushroom_fail
	var mushroom_result: Dictionary = _reward_manager.call("register_enemy_defeat", &"mushroom", 1, "mushroom-a", team_ids, mushroom_rng)
	_check(int(mushroom_result.get("experience", 0)) == 7, "Cogumelo concede sua experiência própria")
	var expected_coin_total := int(slime_one.get("coins", 0)) + int(slime_two.get("coins", 0)) + int(slime_three.get("coins", 0)) + int(slime_four.get("coins", 0)) + int(mushroom_result.get("coins", 0))
	_check(int(_reward_manager.call("get_currency_balance")) == 12450 + expected_coin_total, "moedas de cada inimigo são somadas uma única vez")
	var inventory: Dictionary = _reward_manager.call("get_inventory")
	var expected_slime_items := 4
	_check(int(inventory.get(&"slime_jelly", 0)) == expected_slime_items, "quantidades do mesmo item se acumulam pelo ID")
	_check(not inventory.has(&"mushroom_spore"), "falha de drop não cria entrada no inventário")
	var before_finish_balance := int(_reward_manager.call("get_currency_balance"))
	var summary: Dictionary = _reward_manager.call("complete_wave", 1)
	_check(int(summary.get("coins", 0)) == expected_coin_total, "resumo da onda soma todas as moedas")
	_check(summary.get("items", []).size() == 1 and int(summary.get("items", [])[0].get("quantity", 0)) == expected_slime_items, "resumo da onda lista item e quantidade total")
	_check(summary.get("experience_by_hero", []).size() == 2, "resumo apresenta XP individual dos dois heróis")
	_check(int((_hero_roster.call("get_profile", &"tigran") as HeroProfile).experience) == 27, "XP de slime e cogumelo é distribuído ao concluir a onda")
	_check(int((_hero_roster.call("get_profile", &"fyra") as HeroProfile).experience) == 27, "cada herói ativo recebe o total de XP da onda")
	_check(int((_hero_roster.call("get_profile", &"niko") as HeroProfile).experience) == 0, "herói reserva continua sem receber XP após a onda")
	var duplicate_summary: Dictionary = _reward_manager.call("complete_wave", 1)
	_check(bool(duplicate_summary.get("duplicate", false)), "finalizar a mesma onda outra vez é idempotente")
	_check(int(_reward_manager.call("get_currency_balance")) == before_finish_balance, "finalizar a onda não duplica moedas")
	var before_advance := int(_reward_manager.call("get_currency_balance"))
	_reward_manager.call("begin_wave", 2, team_ids)
	var empty_wave_summary: Dictionary = _reward_manager.call("complete_wave", 2)
	_check(int(empty_wave_summary.get("coins", -1)) == 0 and int(_reward_manager.call("get_currency_balance")) == before_advance, "avançar onda sem novas derrotas não duplica recompensas")
	_reward_manager.call("begin_run")
	_reward_manager.call("begin_wave", 1, team_ids)
	var restart_rng := RandomNumberGenerator.new()
	restart_rng.seed = seed_critical
	var repeated_after_restart: Dictionary = _reward_manager.call("register_enemy_defeat", &"slime", 1, "slime-a", team_ids, restart_rng)
	_check(bool(repeated_after_restart.get("duplicate", false)), "reinício não reaplica recompensa da mesma instância")
	_check(int(_reward_manager.call("get_currency_balance")) == before_advance, "reinício não concede moedas sem nova derrota")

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
