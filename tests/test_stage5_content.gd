extends SceneTree

const EnemyCatalogScript = preload("res://scripts/combat/enemy_catalog.gd")
const Balance = preload("res://scripts/combat/combat_balance.gd")
const Content = preload("res://scripts/combat/enemy_content_catalog.gd")
const Rewards = preload("res://scripts/rewards/enemy_reward_catalog.gd")
const Combatant = preload("res://scripts/combat/combatant_data.gd")
const TestEconomyPath := "user://stage5_enemy_reward_economy.cfg"
const TestProfilePath := "user://stage5_enemy_reward_profile.cfg"
const TestBestiaryPath := "user://stage5_bestiary.cfg"

var _failures := 0
var _checks := 0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	_test_data_catalogs_and_production_parity()
	_test_composition_fallback_and_isolated_elite()
	_test_elite_ability_and_boss_components()
	await _test_bestary_persistence_and_reward_transaction()
	await _test_bestiary_view()
	_cleanup()
	print("Stage 5 content: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)

func _check(value: bool, message: String) -> void:
	_checks += 1
	if not value:
		_failures += 1
		push_error("FAIL: " + message)
	else:
		print("PASS: " + message)

func _test_data_catalogs_and_production_parity() -> void:
	var ids := Content.get_enemy_ids()
	_check(ids.size() == 9, "catálogo público inclui os novos inimigos da floresta e oculta fixtures")
	var region_ids := Content.get_region_ids()
	_check(region_ids == [1, 2, 3, 4], "catálogo regional cobre os quatro capítulos existentes")
	for region_id in region_ids:
		var region := Content.get_region(region_id)
		_check(region != null and ResourceLoader.exists(region.backdrop_path), "região %d aponta para cenário existente" % region_id)
	for enemy_id in [&"slime", &"mushroom", &"forest_spirit", &"wandering_root", &"ancient_treant", &"emerald_guardian", &"crystal_guardian", &"phoenix", &"glacial_guardian"]:
		var definition := Content.get_enemy(enemy_id)
		_check(definition != null and definition.enemy_id == enemy_id, "definição de inimigo carregada: %s" % enemy_id)
		_check(Rewards.has_enemy(enemy_id), "recompensa existe para %s" % enemy_id)
	var expected_xp := {&"emerald_guardian": 294, &"crystal_guardian": 309, &"phoenix": 324, &"glacial_guardian": 344}
	for enemy_id in expected_xp:
		var reward := Rewards.get_reward_definition(enemy_id)
		_check(int(reward.get("experience", -1)) == int(expected_xp[enemy_id]), "XP preexistente de chefe preservado para %s" % enemy_id)
	var catalog := EnemyCatalogScript.new()
	var composition_mismatches := 0
	for chapter in range(1, 5):
		for phase in range(1, 11):
			for wave in range(1, Balance.wave_count(phase) + 1):
				var expected: Array[StringName] = Balance.composition(chapter, phase, wave)
				var actual := catalog.create_wave(wave, chapter, phase, &"normal")
				var actual_ids: Array[StringName] = []
				for enemy in actual:
					actual_ids.append(enemy.species_id)
				if actual_ids != expected:
					composition_mismatches += 1
	_check(composition_mismatches == 0, "composições da campanha preservadas: %d divergências" % composition_mismatches)
	var crystal := catalog.create_enemy(&"crystal_guardian", 1, 1, 10, &"normal")
	var phoenix := catalog.create_enemy(&"phoenix", 1, 3, 10, &"normal")
	var glacial := catalog.create_enemy(&"glacial_guardian", 1, 4, 10, &"normal")
	var crystal_base_scale: Dictionary = Balance.scales(1, 10, 1, &"normal")
	_check(crystal.defense == roundi(roundi(35.0 * float(crystal_base_scale["defense"])) * 1.5) and crystal.enemy_area_attack_interval == 0, "multiplicador de defesa do Guardião de Cristal permanece 1,5×")
	_check(is_equal_approx(phoenix.attack_speed, 1.125), "multiplicador de velocidade da Fênix permanece 1,5×")
	_check(glacial.enemy_area_attack_interval == 3 and is_equal_approx(float(glacial.attributes()["resist_ice"]), 0.25), "área e resistência glacial seguem dados configuráveis")
	var emerald := catalog.create_enemy(&"emerald_guardian", 1, 1, 10, &"normal")
	_check(emerald.enemy_area_attack_interval == 4, "intervalo de área do Guardião Esmeralda preservado")
	_check(is_equal_approx(float(phoenix.attributes()["resist_fire"]), 0.25), "resistência de fogo da Fênix preservada")

func _test_composition_fallback_and_isolated_elite() -> void:
	var catalog := EnemyCatalogScript.new()
	var demo_ids: Array[StringName] = []
	for unit in catalog.create_wave(1, 0, 1, &"demo"):
		demo_ids.append(unit.species_id)
	_check(demo_ids == [&"elite_slime"], "regra demonstrativa cria encontro elite isolado")
	var elite := catalog.create_enemy(&"elite_slime", 1, 1, 1, &"normal")
	var normal_slime := catalog.create_enemy(&"slime", 1, 1, 1, &"normal")
	_check(elite.enemy_rank == &"elite" and elite.base_max_hp > normal_slime.base_max_hp and elite.attack > normal_slime.attack, "modificadores de elite alteram instância sem mudar base comum")
	_check(elite.enemy_abilities.size() == 1 and elite.enemy_abilities[0].ability_id == &"entangling_burst", "habilidade de elite carregada pelo catálogo de Resources")
	_check(elite.attributes()["armor"] > normal_slime.attributes()["armor"] and Content.get_passive(&"iron_hide") != null, "passiva declarativa da elite altera a defesa efetiva")
	_check(not Content.get_enemy_ids().has(&"elite_slime") and Content.get_enemy_ids(true).has(&"elite_slime"), "elite de exemplo fica fora da campanha e do catálogo público")
	_check(Rewards.has_enemy(&"elite_slime"), "recompensa específica de elite é resolvida pelo Resource")

func _test_elite_ability_and_boss_components() -> void:
	var game := root.get_node("GameManager")
	var previous_status: StringName = game.get("_battle_status")
	var previous_active: bool = game.get("_battle_active")
	var previous_paused: bool = game.get("_is_paused")
	game.set("_battle_status", &"combat")
	game.set("_battle_active", true)
	game.set("_is_paused", false)
	var hero := Combatant.new(&"test_hero", "Teste", false, 5000, 100, 10, 1.0, 1)
	var dummy_party: Array[Combatant] = [hero]
	var dummy_enemies: Array[Combatant] = []
	var elite := EnemyCatalogScript.create_enemy(&"elite_slime", 1, 0, 1, &"normal")
	dummy_enemies.append(elite)
	game.set("_party", dummy_party)
	game.set("_enemies", dummy_enemies)
	game.set("_units_by_id", {hero.id: hero, elite.id: elite})
	var ability := elite.enemy_abilities[0]
	var chance_before := ability.effect_chance
	ability.effect_chance = 1.0
	var hp_before := hero.current_hp
	game.call("_resolve_enemy_ability", elite.id, ability)
	_check(hero.current_hp < hp_before and hero.status_effects.has(&"slow"), "habilidade de elite causa dano e aplica efeito real")
	ability.effect_chance = chance_before
	var warden := EnemyCatalogScript.create_enemy(&"practice_warden", 1, 0, 10, &"normal")
	warden.current_hp = int(warden.max_hp * 0.45)
	dummy_enemies.assign([warden])
	game.set("_units_by_id", {hero.id: hero, warden.id: warden})
	game.set("_enemies", dummy_enemies)
	game.call("_activate_boss_phases", warden)
	_check(warden.boss_phase_index == 0 and warden.boss_shield == 250.0, "fase de chefe ativa escudo ao cruzar o limiar de vida")
	_check(warden.receive_damage(300) == 0, "imunidade temporária bloqueia dano durante a janela configurada")
	warden.advance_skill_cooldowns(0.5)
	_check(warden.receive_damage(300) == 50 and warden.boss_shield == 0.0, "escudo de chefe absorve dano remanescente após imunidade")
	game.set("_battle_status", previous_status)
	game.set("_battle_active", previous_active)
	game.set("_is_paused", previous_paused)
	game.call("set_paused", true)

func _test_bestary_persistence_and_reward_transaction() -> void:
	var bestiary := root.get_node("BestiaryManager")
	bestiary.set("persistence_test_path", TestBestiaryPath)
	bestiary.call("_load_state")
	_check(bestiary.call("record_encountered", &"slime", 1), "primeiro encontro desbloqueia entrada")
	_check(not bestiary.call("record_encountered", &"slime", 1), "repetir descoberta não duplica estatística")
	var rewards := root.get_node("RewardManager")
	rewards.set("persistence_test_path", TestEconomyPath)
	rewards.call("_load_economy")
	var profile := root.get_node("PlayerProfile")
	profile.set("persistence_test_path", TestProfilePath)
	profile.call("_load_profile")
	rewards.call("begin_wave", 1, [])
	var reward: Dictionary = rewards.call("register_enemy_defeat", &"elite_slime", 1, "stage5:elite:unique", [], null, &"elite_slime")
	_check(bool(reward.get("accepted", false)), "derrota de elite usa RewardManager existente")
	_check(int(bestiary.call("get_overview").get("defeats", {}).get(&"elite_slime", 0)) == 1, "recompensa aceita registra derrota no mesmo fluxo transacional")
	var duplicate: Dictionary = rewards.call("register_enemy_defeat", &"elite_slime", 1, "stage5:elite:unique", [], null, &"elite_slime")
	_check(bool(duplicate.get("duplicate", false)) and int(bestiary.call("get_overview").get("defeats", {}).get(&"elite_slime", 0)) == 1, "resgate repetido não duplica recompensa nem derrota no Bestiário")
	bestiary.call("_load_state")
	var persisted: Dictionary = bestiary.call("get_overview")
	_check(int(persisted.get("defeats", {}).get(&"elite_slime", 0)) == 1 and int(persisted.get("discovered_count", 0)) >= 2, "descobertas e derrotas persistem após recarregar domínio")

func _test_bestiary_view() -> void:
	var packed := load("res://scenes/bestiary/Bestiary.tscn") as PackedScene
	_check(packed != null, "cena do Bestiário carregável")
	if packed == null:
		return
	var view := packed.instantiate() as Control
	root.add_child(view)
	await process_frame
	_check(view.find_child("BestiaryScroll", true, false) != null and view.find_child("CloseBestiary", true, false) != null, "tela apresenta lista rolável e retorno para o Perfil")
	var profile_scene := (load("res://scenes/profile/PlayerProfile.tscn") as PackedScene).instantiate() as Control
	root.add_child(profile_scene)
	await process_frame
	var request_seen := [false]
	profile_scene.connect("bestiary_requested", func() -> void: request_seen[0] = true)
	for node in profile_scene.find_children("*", "Button", true, false):
		var button := node as Button
		if button.text == "BESTIÁRIO":
			button.pressed.emit()
	_check(request_seen[0], "atalho do Perfil emite pedido de abertura sem criar aba na TabBar")
	profile_scene.queue_free()
	view.queue_free()

func _cleanup() -> void:
	for path in [TestEconomyPath, TestProfilePath, TestBestiaryPath]:
		var absolute := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(absolute)
