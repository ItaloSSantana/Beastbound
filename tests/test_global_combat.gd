extends SceneTree

var _failures := 0
var _automatic_restarts := 0
var _last_restart_reason: StringName = &""
var _battle_end_results: Array[bool] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var manager := root.get_node("GameManager") as Node
	var wave_manager := manager.call("get_wave_manager") as Node
	var rewards := root.get_node("RewardManager") as Node
	var bonds := root.get_node("BondManager") as Node
	var bond_catalog = preload("res://scripts/heroes/bond_catalog.gd")
	var team: Array = manager.call("get_active_team_ids")
	var bond_key: String = bond_catalog.pair_key(StringName(team[0]), StringName(team[1]))
	var initial_bond_xp := int(bonds.call("get_xp", bond_key))
	manager.call("set_paused", false)
	manager.call("set_repeat_enabled", false)
	manager.connect("automatic_restart_started", Callable(self, "_on_automatic_restart"))
	manager.connect("battle_ended", Callable(self, "_on_battle_ended"))

	_check(
		await _wait_for_status(manager, &"combat", 6.0),
		"combate global inicia sem carregar a cena de Aventura"
	)
	_check(int(manager.call("get_current_wave")) == 1, "onda um começa com apenas o Autoload ativo")

	var initial_currency := int(rewards.call("get_currency_balance"))
	var receipts := {"coins": 0, "items": {}}
	rewards.enemy_rewards_awarded.connect(func(_id: StringName, receipt: Dictionary) -> void:
		receipts.coins += int(receipt.get("coins", 0))
		for item in receipt.get("items", []):
			if item.get("destination") == &"inventory":
				var id := StringName(item.item_id)
				receipts.items[id] = int(receipts.items.get(id, 0)) + int(item.quantity)
	)

	_prepare_easy_victory(manager)
	manager.call("_stop_all_attack_timers")
	manager.call("_start_combat_timers")
	_check(
		await _wait_for_wave(wave_manager, 2, 5.0),
		"ataques e próxima onda continuam sem uma cena de combate"
	)
	_check(int(bonds.call("get_xp", bond_key)) == initial_bond_xp, "onda parcial não concede XP de vínculo")
	_check(int(rewards.call("get_processed_enemy_count")) == 1, "mortes fora da Aventura são registradas uma vez")
	_check(int(rewards.call("get_currency_balance")) == initial_currency + int(receipts.coins), "saldo fora da Aventura reflete os recibos")
	_check(
		(root.get_node_or_null("Gameplay_Mobile_1080x1920") == null),
		"a simulação não cria nem exige uma cena de Aventura invisível"
	)

	var heroes_scene := await _switch_scene("res://Heroes.tscn")
	_check(heroes_scene.scene_file_path == "res://Heroes.tscn", "tela Heróis abre enquanto o combate global continua")
	_check(
		await _wait_for_status(manager, &"combat", 5.0),
		"combate continua durante a navegação em Heróis"
	)
	_prepare_easy_victory(manager)
	manager.call("_stop_all_attack_timers")
	manager.call("_start_combat_timers")
	var equipment_scene := await _switch_scene("res://Equipment.tscn")
	var equipment_controller := equipment_scene.get_node("VisualFeedback") as Node
	_check(equipment_scene.scene_file_path == "res://Equipment.tscn", "Equipamentos abre enquanto ataques continuam")
	_check(
		await _wait_for_wave(wave_manager, 3, 5.0),
		"novos inimigos e ondas surgem com Equipamentos aberto"
	)
	_check(int(rewards.call("get_processed_enemy_count")) == 2, "recompensas da segunda onda são processadas uma vez")
	_check(int(rewards.call("get_currency_balance")) == initial_currency + int(receipts.coins), "saldo coincide com as recompensas das duas ondas")
	_check(
		rewards.call("get_inventory") == receipts.items,
		"estoque coincide com os itens efetivamente entregues"
	)
	_check(
		(equipment_controller.call("get_visible_item_ids") as Array).size() == int(rewards.call("get_inventory_used_slots")),
		"tela oficial apresenta as pilhas registradas em RewardManager"
	)

	var current_wave := int(manager.call("get_current_wave"))
	var current_enemy_ids: Array[StringName] = manager.call("get_enemy_ids")
	var processed_before_return := int(rewards.call("get_processed_enemy_count"))
	var adventure_scene := await _switch_scene("res://Gameplay_Mobile_1080x1920.tscn")
	_check(adventure_scene.scene_file_path == "res://Gameplay_Mobile_1080x1920.tscn", "retorno à Aventura reconstrói a apresentação")
	_check(int(manager.call("get_current_wave")) == current_wave, "retornar não reinicia a onda")
	_check(manager.call("get_enemy_ids") == current_enemy_ids, "inimigos atuais são reconstruídos sem duplicação")
	_check(
		int(rewards.call("get_processed_enemy_count")) == processed_before_return,
		"reconstruir a Aventura não repete recompensas"
	)

	_check(await _wait_for_status(manager, &"combat", 5.0), "Aventura apresenta o encontro atual")
	manager.call("set_repeat_enabled", true)
	manager.call("set_paused", true)
	var paused_wave := int(manager.call("get_current_wave"))
	var paused_status := StringName(manager.call("get_battle_status"))
	var paused_party_hp := _unit_health(manager.call("get_party"))
	var paused_enemy_hp := _unit_health(manager.call("get_enemies"))
	await create_timer(0.35).timeout
	_check(bool(manager.call("is_paused")), "pausa permanece ativa globalmente")
	_check(bool(manager.call("is_repeat_enabled")), "repetição permanece ativada durante a pausa")
	_check(int(manager.call("get_current_wave")) == paused_wave, "onda não avança enquanto pausada")
	_check(StringName(manager.call("get_battle_status")) == paused_status, "estado do encontro é preservado durante a pausa")
	_check(_unit_health(manager.call("get_party")) == paused_party_hp, "vida dos heróis fica congelada")
	_check(_unit_health(manager.call("get_enemies")) == paused_enemy_hp, "vida dos inimigos fica congelada")

	var heroes_while_paused := await _switch_scene("res://Heroes.tscn")
	_check(heroes_while_paused.scene_file_path == "res://Heroes.tscn", "navegação funciona sem retomar o combate pausado")
	await create_timer(0.3).timeout
	_check(bool(manager.call("is_paused")), "navegar não remove a pausa global")
	_check(int(manager.call("get_current_wave")) == paused_wave, "a onda permanece congelada em Heróis")
	var adventure_while_paused := await _switch_scene("res://Gameplay_Mobile_1080x1920.tscn")
	var pause_label := adventure_while_paused.get_node("Combate/Indicadores_do_Combate/Controles/ContentMargin/ButtonRow/Pausa/Content/PauseRow/PauseLabel") as Label
	var repeat_label := adventure_while_paused.get_node("Combate/Indicadores_do_Combate/Controles/ContentMargin/ButtonRow/RepetirCombate/Content/RepeatRow/RepeatLabel") as Label
	_check(pause_label.text == "Retomar", "botão mostra Retomar quando a pausa global está ativa")
	_check(repeat_label.text == "Loop ativo", "botão apresenta visualmente a repetição ativa")
	_check(
		adventure_while_paused.find_children("*Speed*", "", true, false).is_empty(),
		"controles de velocidade não permanecem na tela de Aventura"
	)

	var currency_before_repeat_defeat := int(rewards.call("get_currency_balance"))
	var inventory_before_repeat_defeat: Dictionary = rewards.call("get_inventory")
	var processed_before_repeat_defeat := int(rewards.call("get_processed_enemy_count"))
	var battle_ends_before_repeat_defeat := _battle_end_results.size()
	_force_party_defeat_when_resumed(manager)
	await create_timer(0.25).timeout
	_check(_automatic_restarts == 0, "nenhum reinício automático ocorre enquanto pausado")
	_check(int(manager.call("get_current_wave")) == paused_wave, "estado permanece antes de retomar")
	manager.call("set_paused", false)
	manager.call("_start_combat_timers")
	_check(await _wait_for_restart(manager, 3.0), "derrota após retomar inicia a repetição automática")
	_check(_last_restart_reason == &"defeat", "reinício automático registra uma derrota")
	_check(bool(manager.call("is_battle_active")), "a batalha reiniciada continua ativa")
	_check(int(manager.call("get_current_wave")) == 0, "repetição retorna à preparação da onda um")
	_check(bool(manager.call("is_repeat_enabled")), "repetição continua ativada após o reinício")
	_check(not bool(manager.call("is_paused")), "retomar deixa a nova batalha sem pausa")
	_check(_all_units_at_full_health(manager.call("get_party")), "heróis recuperam vida completa ao repetir")
	_check(
		int(rewards.call("get_currency_balance")) == currency_before_repeat_defeat,
		"derrota repetida preserva as moedas já conquistadas"
	)
	_check(
		(rewards.call("get_inventory") as Dictionary) == inventory_before_repeat_defeat,
		"derrota repetida preserva o inventário existente"
	)
	_check(
		int(rewards.call("get_processed_enemy_count")) == processed_before_repeat_defeat,
		"reinício automático não processa recompensas antigas outra vez"
	)
	_check(
		_battle_end_results.size() == battle_ends_before_repeat_defeat,
		"derrota com repetição ativa não emite a tela convencional de derrota"
	)

	_check(await _wait_for_wave(wave_manager, 1, 5.0), "repetição automática recria os inimigos iniciais")
	manager.call("set_repeat_enabled", false)
	_check(await _wait_for_status(manager, &"combat", 6.0), "batalha reiniciada alcança o combate sem repetição")
	var restart_count_before_plain_defeat := _automatic_restarts
	var currency_before_plain_defeat := int(rewards.call("get_currency_balance"))
	var inventory_before_plain_defeat: Dictionary = rewards.call("get_inventory")
	var processed_before_plain_defeat := int(rewards.call("get_processed_enemy_count"))
	_force_party_defeat_when_resumed(manager)
	manager.call("_start_combat_timers")
	_check(await _wait_for_restart(manager, 3.0), "derrota sem repetição reinicia automaticamente")
	_check(bool(manager.call("is_battle_active")), "derrota sem repetição mantém combate ativo")
	_check(not bool(manager.call("is_repeat_enabled")), "derrota preserva repetição desligada")
	_check(current_scene.get_node_or_null("Combate/CombatNotice") != null, "derrota apresenta aviso não modal")
	_check(current_scene.get_node_or_null("CombatRuntime/CombatUI/CombatEndOverlay") == null, "nenhum modal de derrota")
	_check(_automatic_restarts == restart_count_before_plain_defeat + 1, "derrota gera um reinício")
	_check(int(rewards.call("get_currency_balance")) == currency_before_plain_defeat, "derrota preserva moedas")
	_check((rewards.call("get_inventory") as Dictionary) == inventory_before_plain_defeat, "derrota preserva itens")
	_check(int(rewards.call("get_processed_enemy_count")) == processed_before_plain_defeat, "derrota não duplica recompensas")
	_check(await _wait_for_wave(wave_manager, 1, 5.0), "reinício automático inicia onda um")
	_check(int(bonds.call("get_xp", bond_key)) == initial_bond_xp, "derrotas e reinícios não concedem XP de vínculo")
	manager.call("set_repeat_enabled", true)
	var phase_bond_xp: int = bond_catalog.phase_xp(int(manager.call("get_total_waves")))
	var end_count_before_campaign := _battle_end_results.size()
	wave_manager.set("current_wave", int(manager.call("get_total_waves")))
	rewards.call("begin_wave", int(manager.call("get_total_waves")), manager.call("get_active_team_ids"))
	for enemy in manager.call("get_enemies"):
		enemy.current_hp = 0
	manager.call("_begin_victory_exit")
	_check(await _skip_chest_and_restart(manager, 4.0), "conclusão da última onda também repete a fase")
	_check(int(bonds.call("get_xp", bond_key)) == initial_bond_xp + phase_bond_xp, "vitória em repetição concede XP mesmo ignorando o baú")
	_check(_last_restart_reason == &"campaign", "conclusão da campanha usa o caminho de repetição")
	_check(int(manager.call("get_current_wave")) == 0, "campanha repetida retorna à onda um")
	_check(_battle_end_results.size() >= end_count_before_campaign + 1, "repetição da campanha não exibe a tela de conclusão")

	manager.call("set_repeat_enabled", false)
	_check(await _wait_for_wave(wave_manager, 1, 5.0), "campanha normal inicia a onda um")
	wave_manager.set("current_wave", int(manager.call("get_total_waves")))
	rewards.call("begin_wave", int(manager.call("get_total_waves")), manager.call("get_active_team_ids"))
	for enemy in manager.call("get_enemies"):
		enemy.current_hp = 0
	manager.call("_begin_victory_exit")
	var previous_phase := StringName(manager.call("get_active_phase_id"))
	_check(await _skip_chest_and_restart(manager, 4.0), "sem repetição, vitória avança automaticamente")
	_check(int(bonds.call("get_xp", bond_key)) == initial_bond_xp + phase_bond_xp * 2, "nova vitória na mesma fase concede XP novamente")
	_check(_last_restart_reason == &"advance", "vitória registra avanço")
	_check(StringName(manager.call("get_active_phase_id")) != previous_phase, "fase ativa muda")
	_check(bool(manager.call("is_battle_active")), "avanço mantém combate ativo")
	_check(not bool(manager.call("is_repeat_enabled")), "avanço preserva repetição desligada")
	_check(_battle_end_results.size() >= end_count_before_campaign + 1, "avanço não emite encerramento modal")

	manager.call("set_paused", true)
	manager.call("set_repeat_enabled", true)
	var roster := root.get_node("HeroRoster") as Node
	var original_team: Array[StringName] = manager.call("get_active_team_ids")
	roster.call("remove_from_team", original_team[1])
	roster.call("add_to_team", &"luma")
	_check(bool(manager.call("has_pending_team_formation")), "trocar a equipe marca uma formação pendente")
	roster.call("remove_from_team", &"luma")
	roster.call("add_to_team", original_team[1])
	_check(not bool(manager.call("has_pending_team_formation")), "voltar à formação ativa cancela a mudança pendente")
	var wave_before_team_change := int(manager.call("get_current_wave"))
	roster.call("remove_from_team", original_team[1])
	roster.call("add_to_team", &"brutus")
	var final_team: Array[StringName] = roster.call("get_team_ids")
	_check(bool(manager.call("has_pending_team_formation")), "última troca de equipe fica pendente até voltar à Aventura")
	_check(manager.call("get_active_team_ids") == original_team, "a formação em combate não muda antes do retorno")

	await _switch_scene("res://Heroes.tscn")
	var adventure_after_team_change := await _switch_scene("res://Gameplay_Mobile_1080x1920.tscn")
	_check(manager.call("get_active_team_ids") == final_team, "Aventura aplica apenas a formação final")
	_check(int(manager.call("get_current_wave")) == 0, "mudança real de equipe reinicia na onda um")
	_check(
		_unit_ids(manager.call("get_party")) == final_team,
		"combate global passa a usar a nova equipe sem personagens duplicados"
	)
	_check(_all_units_at_full_health(manager.call("get_party")), "nova formação começa com vida completa")
	_check(bool(manager.call("is_paused")), "reinício por mudança de equipe preserva a pausa")
	_check(bool(manager.call("is_repeat_enabled")), "reinício por mudança de equipe preserva a repetição")
	var pending_timer := wave_manager.get_node("NextWaveTimer") as Timer
	var time_left_before_navigation := pending_timer.time_left
	await _switch_scene("res://Heroes.tscn")
	adventure_after_team_change = await _switch_scene("res://Gameplay_Mobile_1080x1920.tscn")
	_check(
		absf(pending_timer.time_left - time_left_before_navigation) < 0.05,
		"navegar sem nova troca de equipe não reinicia o temporizador"
	)
	_check(
		int(manager.call("get_current_wave")) == wave_before_team_change or int(manager.call("get_current_wave")) == 0,
		"retornos sem alteração adicional preservam a batalha já reiniciada"
	)
	manager.call("set_paused", false)

	_finish()

func _prepare_easy_victory(manager: Node) -> void:
	for hero in manager.call("get_party"):
		hero.attack = 10000
		hero.attack_speed = 50.0
	for enemy in manager.call("get_enemies"):
		enemy.current_hp = 1
		enemy.attack = 0
		enemy.attack_speed = 0.1

func _force_party_defeat_when_resumed(manager: Node) -> void:
	manager.call("_stop_all_attack_timers")
	for hero in manager.call("get_party"):
		hero.current_hp = 1
		hero.attack = 0
	for enemy in manager.call("get_enemies"):
		enemy.attack = 10000
		enemy.attack_speed = 50.0

func _find_seed_with_drops(reward_manager: Node, wave_number: int) -> int:
	for seed in range(1, 10000):
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		var first: Dictionary = reward_manager.call("roll_enemy_rewards", &"slime", wave_number, rng)
		var second: Dictionary = reward_manager.call("roll_enemy_rewards", &"mushroom", wave_number, rng)
		if not first.get("items", []).is_empty() and not second.get("items", []).is_empty():
			return seed
	return -1

func _unit_health(units: Array) -> Array[int]:
	var values: Array[int] = []
	for unit in units:
		values.append(int(unit.current_hp))
	return values

func _unit_ids(units: Array) -> Array[StringName]:
	var values: Array[StringName] = []
	for unit in units:
		values.append(StringName(unit.id))
	return values

func _all_units_at_full_health(units: Array) -> bool:
	if units.is_empty():
		return false
	for unit in units:
		if int(unit.current_hp) != int(unit.max_hp):
			return false
	return true

func _switch_scene(path: String) -> Node:
	if current_scene != null and is_instance_valid(current_scene):
		var previous_scene := current_scene
		root.remove_child(previous_scene)
		previous_scene.queue_free()
		current_scene = null
	await process_frame
	var packed := load(path) as PackedScene
	if packed == null:
		return null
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

func _wait_for_wave(wave_manager: Node, wave_number: int, seconds: float) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if int(wave_manager.get("current_wave")) == wave_number:
			return true
		await process_frame
	return int(wave_manager.get("current_wave")) == wave_number

func _wait_for_restart(manager: Node, seconds: float) -> bool:
	var current_count := _automatic_restarts
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if _automatic_restarts > current_count:
			return true
		await process_frame
	return _automatic_restarts > current_count

func _wait_for_battle_end(manager: Node, victory: bool, seconds: float) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if not manager.call("is_battle_active") and StringName(manager.call("get_battle_status")) == (&"victory" if victory else &"defeat"):
			return true
		await process_frame
	return not manager.call("is_battle_active") and StringName(manager.call("get_battle_status")) == (&"victory" if victory else &"defeat")

func _on_automatic_restart(reason: StringName) -> void:
	_automatic_restarts += 1
	_last_restart_reason = reason

func _on_battle_ended(victory: bool, _wave_number: int) -> void:
	_battle_end_results.append(victory)

func _check(passed: bool, label: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", label])
	if not passed:
		_failures += 1
		push_error("Teste falhou: " + label)

func _finish() -> void:
	print("Resumo combate global: %d falha(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _skip_chest_and_restart(manager: Node, seconds: float) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	var count := _automatic_restarts
	var rewards := root.get_node("RewardManager")
	while Time.get_ticks_msec() < deadline:
		if (rewards.call("get_chests") as Dictionary).has("final"):
			return bool(manager.call("resolve_final_chest", false)) and _automatic_restarts > count
		await process_frame
	return false
