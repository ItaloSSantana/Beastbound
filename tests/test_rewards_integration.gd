extends SceneTree

var _failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var gameplay_scene := load("res://Gameplay_Mobile_1080x1920.tscn") as PackedScene
	var gameplay := gameplay_scene.instantiate()
	root.add_child(gameplay)
	await process_frame
	await process_frame
	var manager := gameplay.get_node("CombatRuntime/CombatManager") as Node
	var journey := gameplay.get_node("CombatRuntime/JourneyController") as Node
	var wave_manager := gameplay.get_node("CombatRuntime/WaveManager") as Node
	var reward_manager := root.get_node("RewardManager") as Node
	var hero_roster := root.get_node("HeroRoster") as Node
	_check(StringName(journey.get("current_state")) == &"walking", "Aventura mantém estado inicial de caminhada")
	_check(await _wait_for_state(journey, &"combat", 5.0), "combate automático começa após o encontro")

	var initial_balance := int(reward_manager.call("get_currency_balance"))
	for hero in manager.call("get_party"):
		hero.attack = 10000
		hero.attack_speed = 20.0
	for enemy in manager.call("get_enemies"):
		enemy.current_hp = 1
		enemy.defense = 0
		enemy.attack = 0
		enemy.attack_speed = 0.1
	manager.call("_stop_all_attack_timers")
	manager.call("_start_combat_timers", {})
	_check(await _wait_for_state(journey, &"walking", 2.5), "vitória processa recompensas e retoma caminhada")
	_check(int(wave_manager.get("current_wave")) == 1, "inimigos atuais foram processados na onda 1")
	_check(int(reward_manager.call("get_currency_balance")) >= initial_balance + 5, "moedas dos dois inimigos chegam ao saldo")
	_check(int(reward_manager.call("get_processed_enemy_count")) == 2, "cada inimigo derrotado é contabilizado uma vez")
	var tigran := hero_roster.call("get_profile", &"tigran") as HeroProfile
	var fyra := hero_roster.call("get_profile", &"fyra") as HeroProfile
	_check(tigran.experience == 12 and fyra.experience == 12, "os dois heróis ativos recebem XP individual")
	var gold_label := gameplay.get_node("Cabecalho/Recursos/Moedas/12_450") as Label
	_check(gold_label.text == str(reward_manager.call("format_currency", reward_manager.call("get_currency_balance"))), "saldo de moedas atualiza a interface de Aventura")
	var expected_gold_text := gold_label.text
	var ui := gameplay.get_node("CombatRuntime/CombatUI") as Node
	_check(ui.get_node_or_null("WaveRewardSummary") != null, "resumo de recompensas aparece ao concluir a onda")
	var combat_area := gameplay.get_node("Combate") as Control
	var enemy_popups := 0
	for child in combat_area.get_children():
		if String(child.name) == "EnemyRewardPopup":
			enemy_popups += 1
	_check(enemy_popups > 0, "morte de inimigo mostra feedback compacto de recompensa")

	root.remove_child(gameplay)
	gameplay.queue_free()
	await process_frame
	var heroes_scene := load("res://Heroes.tscn") as PackedScene
	var heroes := heroes_scene.instantiate()
	root.add_child(heroes)
	await process_frame
	await process_frame
	var xp_label := heroes.get_node("Conteudo/Destaque/Identidade/Nivel_1") as Label
	var heroes_gold_label := heroes.get_node("Cabecalho/Recursos/Moedas/12_450") as Label
	_check(xp_label.text.contains("XP 12/"), "tela Heróis mostra nível e progresso de XP do perfil")
	_check(heroes_gold_label.text == expected_gold_text, "saldo de moedas também atualiza na tela Heróis")
	_finish()

func _wait_for_state(journey: Node, expected: StringName, seconds: float) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if StringName(journey.get("current_state")) == expected:
			return true
		await process_frame
	return StringName(journey.get("current_state")) == expected

func _check(passed: bool, label: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", label])
	if not passed:
		_failures += 1
		push_error("Teste falhou: " + label)

func _finish() -> void:
	print("Resumo integração: %d falha(s)" % _failures)
	quit(1 if _failures > 0 else 0)
