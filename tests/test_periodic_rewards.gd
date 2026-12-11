extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var manager := root.get_node("GameManager")
	var rewards := root.get_node("RewardManager")
	manager.call("set_paused", true)
	var enemy := EnemyCatalog.create_enemy(&"slime", 1)
	enemy.current_hp = 1
	var party: Array[CombatantData] = manager.call("get_party")
	var enemies: Array[CombatantData] = [enemy]
	manager.set("_enemies", enemies)
	manager.set("_battle_status", &"combat")
	manager.set("_battle_active", true)
	var ids: Array = []
	for unit in party:
		ids.append(unit.id)
	rewards.call("begin_run")
	rewards.call("begin_wave", 1, ids)
	var before: int = rewards.call("get_processed_enemy_count")
	enemy.status_effects.apply(&"burn", 2.0, 10.0, party[0].id, 0.0, 0.5)
	manager.call("_process", 1.0)
	if enemy.current_hp != 1 or float(enemy.status_effects.effects[&"burn"]["remaining"]) != 2.0:
		printerr("FAIL: pausa não preservou efeito periódico")
		quit(1)
		return
	manager.call("_advance_unit_effects", enemy, 2.0)
	manager.call("_advance_unit_effects", enemy, 2.0)
	var after: int = rewards.call("get_processed_enemy_count")
	if enemy.is_alive() or after != before + 1:
		printerr("FAIL: derrota periódica não concedeu recompensa exatamente uma vez")
		quit(1)
		return
	print("PASS: derrota por efeito periódico concede recompensa uma vez")
	var missions: Array = rewards.call("get_missions", "daily")
	if int(missions[0]["progress"]) != 1:
		printerr("FAIL: inimigo derrotado deve contar uma única vez")
		quit(1)
		return
	quit(0)
