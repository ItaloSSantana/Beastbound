extends SceneTree

var _failures := 0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var manager := root.get_node("GameManager") as Node
	var wave_manager := manager.call("get_wave_manager") as Node
	var reward_manager := root.get_node("RewardManager") as Node
	var hero_roster := root.get_node("HeroRoster") as Node
	var gameplay := await _switch_scene("res://Gameplay_Mobile_1080x1920.tscn")
	_check(await _wait_for_status(manager, &"combat", 6.0), "combate automático começa após o encontro global")
	_check(int(manager.call("get_current_wave")) == 1, "Aventura mostra a primeira onda")

	var initial_balance := int(reward_manager.call("get_currency_balance"))
	var receipts := {"coins": 0, "items": {}}
	reward_manager.enemy_rewards_awarded.connect(func(_id: StringName, receipt: Dictionary) -> void:
		receipts.coins += int(receipt.get("coins", 0))
		for item in receipt.get("items", []):
			if item.get("destination") == &"inventory":
				var id := StringName(item.item_id)
				receipts.items[id] = int(receipts.items.get(id, 0)) + int(item.quantity)
	)

	for hero in manager.call("get_party"):
		hero.attack = 10000
		hero.attack_speed = 20.0
	for enemy in manager.call("get_enemies"):
		enemy.current_hp = 1
		enemy.defense = 0
		enemy.attack = 0
	manager.call("_stop_all_attack_timers")
	manager.call("_start_combat_timers")
	_check(await _wait_for_status(manager, &"walking", 3.5), "vitória processa recompensas e retoma a caminhada")
	_check(int(wave_manager.get("current_wave")) == 1, "primeira onda continua no manager global durante a transição")
	_check(int(reward_manager.call("get_currency_balance")) == initial_balance + int(receipts.coins), "saldo reflete os recibos da onda")
	_check(int(reward_manager.call("get_processed_enemy_count")) == 1, "cada inimigo derrotado é contabilizado uma vez")
	var tigran := hero_roster.call("get_profile", &"tigran") as HeroProfile
	var fyra := hero_roster.call("get_profile", &"fyra") as HeroProfile
	_check(tigran.experience > 0 and fyra.experience > 0, "XP da onda é distribuído aos dois participantes")
	var gold_label := gameplay.get_node("Cabecalho/Recursos/Moedas/12_450") as Label
	_check(
		gold_label.text == str(reward_manager.call("format_currency", reward_manager.call("get_currency_balance"))),
		"saldo de moedas atualiza na interface de Aventura"
	)
	var ui := gameplay.get_node("CombatRuntime/CombatUI") as Node
	_check(ui.get_node_or_null("WaveRewardSummary") != null, "resumo de recompensas aparece ao concluir a onda")
	var combat_area := gameplay.get_node("Combate") as Control
	var enemy_popups := 0
	for child in combat_area.get_children():
		if String(child.name) == "EnemyRewardPopup":
			enemy_popups += 1
	_check(enemy_popups == 0, "morte não mostra popup de loot")

	manager.call("set_paused", true)
	root.remove_child(gameplay)
	gameplay.queue_free()
	current_scene = null
	await process_frame
	var heroes := await _switch_scene("res://Heroes.tscn")
	var xp_label := heroes.get_node_or_null("Conteudo/HeroScroll/ScrollContent/Destaque/Identidade/ClassRow/Nivel_1") as Label
	var heroes_gold_label := heroes.get_node("Cabecalho/Recursos/Moedas/12_450") as Label
	var xp_counter := heroes.get_node_or_null("Conteudo/HeroScroll/ScrollContent/Atributos/ExperienceCounter") as Label
	var selected := hero_roster.call("get_profile", hero_roster.call("get_selected_hero_id")) as HeroProfile
	_check(xp_label != null and xp_label.text == "NÍVEL %d" % selected.level, "tela Heróis mostra nível real do perfil")
	_check(xp_counter != null and xp_counter.text == "%d / %d" % [selected.experience, selected.experience_needed_for_next_level()], "tela Heróis mostra XP real do perfil")
	_check(
		heroes_gold_label.text == str(reward_manager.call("format_currency", reward_manager.call("get_currency_balance"))),
		"saldo de moedas também atualiza na tela Heróis"
	)
	_check(int(wave_manager.get("current_wave")) == 1, "navegar para Heróis não recria a onda global")
	_finish()

func _switch_scene(path: String) -> Node:
	if current_scene != null and is_instance_valid(current_scene):
		var previous_scene := current_scene
		root.remove_child(previous_scene)
		previous_scene.queue_free()
		current_scene = null
	await process_frame
	var packed := load(path) as PackedScene
	var scene_instance := packed.instantiate()
	root.add_child(scene_instance)
	current_scene = scene_instance
	await process_frame
	await process_frame
	return current_scene

func _wait_for_status(manager: Node, expected: StringName, seconds: float) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if StringName(manager.call("get_battle_status")) == expected:
			return true
		await process_frame
	return StringName(manager.call("get_battle_status")) == expected

func _check(passed: bool, label: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", label])
	if not passed:
		_failures += 1
		push_error("Teste falhou: " + label)

func _finish() -> void:
	print("Resumo integração: %d falha(s)" % _failures)
	quit(1 if _failures > 0 else 0)
