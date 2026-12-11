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
	var initial_missions: Array = rewards.call("get_missions", "daily")
	var kills_before := int(initial_missions[0]["progress"])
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
	if int(missions[0]["progress"]) != mini(30, kills_before + 1):
		printerr("FAIL: inimigo derrotado deve contar uma única vez")
		quit(1)
		return
	# Use a deterministic Monday, a fresh mission state and an isolated economy file.
	var state = rewards.get("_missions")
	state.restore({})
	var monday := 1704067200
	rewards.set("mission_test_time", monday)
	rewards.set("persistence_test_path", "user://test_missions_economy.cfg")
	rewards.call("record_mission_event", "kills", 30)
	rewards.call("record_mission_event", "waves", 10)
	rewards.call("record_mission_event", "reforges", 1)
	var coins: int = rewards.call("get_currency_balance")
	var jelly: int = rewards.call("get_item_quantity", &"slime_jelly")
	if not rewards.call("claim_mission", "d_kills").get("ok", false) or rewards.call("claim_mission", "d_kills").get("ok", false):
		printerr("FAIL: resgate de missão ou proteção contra duplicação")
		quit(1)
		return
	if rewards.call("get_currency_balance") != coins + 120 or rewards.call("get_item_quantity", &"slime_jelly") != jelly + 3:
		printerr("FAIL: recompensa incorreta")
		quit(1)
		return
	rewards.set("_energy", 100)
	if rewards.call("claim_mission", "d_waves").get("ok", false):
		printerr("FAIL: energia acima do limite")
		quit(1)
		return
	rewards.set("_energy", 95)
	if not rewards.call("claim_mission", "d_waves").get("ok", false) or rewards.call("get_energy") != 100:
		printerr("FAIL: recompensa de energia")
		quit(1)
		return
	rewards.call("_load_economy")
	var restored: Array = rewards.call("get_missions", "daily")
	if not bool(restored[0]["claimed"]) or not bool(restored[1]["claimed"]) or rewards.call("claim_mission", "d_kills").get("ok", false):
		printerr("FAIL: resgate não persistiu")
		quit(1)
		return
	rewards.set("mission_test_time", monday + 86400)
	var daily: Array = rewards.call("get_missions", "daily")
	var weekly: Array = rewards.call("get_missions", "weekly")
	if int(daily[0]["progress"]) != 0 or bool(daily[0]["claimed"]) or int(weekly[0]["progress"]) != 30:
		printerr("FAIL: reset diário ou preservação semanal")
		quit(1)
		return
	rewards.set("mission_test_time", monday + 7 * 86400)
	weekly = rewards.call("get_missions", "weekly")
	var journey: Array = rewards.call("get_missions", "journey")
	if int(weekly[0]["progress"]) != 0 or not bool(journey[5]["ready"]):
		printerr("FAIL: reset semanal ou jornada permanente")
		quit(1)
		return
	rewards.set("mission_test_time", monday)
	daily = rewards.call("get_missions", "daily")
	if int(daily[0]["progress"]) != 0:
		printerr("FAIL: relógio retroativo reabriu missão")
		quit(1)
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_missions_economy.cfg"))
	print("PASS: missões, resgate único, energia, persistência e renovação diária/semanal")
	quit(0)
