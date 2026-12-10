extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var manager := root.get_node("GameManager")
	manager.call("set_paused", true)
	var hero := CharacterCatalog.create_profile(&"fyra").create_combatant()
	hero.equipped_skills = [&"brutal"]
	hero.skill_modes[&"brutal"] = false
	var enemy := EnemyCatalog.create_enemy(&"slime", 1)
	var party: Array[CombatantData] = [hero]
	var enemies: Array[CombatantData] = [enemy]
	manager.set("_party", party)
	manager.set("_enemies", enemies)
	manager.set("_units_by_id", {hero.id: hero, enemy.id: enemy})
	manager.set("_battle_active", true)
	manager.set("_battle_status", &"combat")
	if manager.call("use_manual_skill", hero.id, &"brutal"):
		_fail("habilidade executou em pausa")
		return
	manager.call("set_paused", false)
	var previous_hp := enemy.current_hp
	if not manager.call("use_manual_skill", hero.id, &"brutal") or enemy.current_hp >= previous_hp:
		_fail("execução manual")
		return
	if manager.call("use_manual_skill", hero.id, &"brutal"):
		_fail("recarga ignorada")
		return
	hero.advance_skill_cooldowns(20.0)
	hero.status_effects.apply(&"silence", 2.0, 1.0, enemy.id, 0.0, 0.5)
	if manager.call("use_manual_skill", hero.id, &"brutal"):
		_fail("silêncio ignorado")
		return
	hero.status_effects.clear()
	if not manager.call("use_manual_skill", hero.id, &"brutal"):
		_fail("recarga não expirou")
		return
	var first := EnemyCatalog.create_enemy(&"slime", 1)
	var second := EnemyCatalog.create_enemy(&"mushroom", 1)
	enemies.assign([first, second])
	manager.set("_enemies", enemies)
	manager.set("_units_by_id", {hero.id: hero, first.id: first, second.id: second})
	manager.set("_battle_status", &"combat")
	hero.equipped_skills = [&"quake"]
	hero.skill_modes[&"quake"] = false
	var first_before := first.current_hp
	var second_before := second.current_hp
	if not manager.call("use_manual_skill", hero.id, &"quake") or first.current_hp >= first_before or second.current_hp >= second_before:
		_fail("habilidade em área")
		return
	hero.equipped_skills = [&"brutal"]
	hero.skill_modes[&"brutal"] = true
	hero.skill_cooldowns.clear()
	manager.call("_on_attack_timer_timeout", hero.id)
	if float(hero.skill_cooldowns.get(&"brutal", 0.0)) <= 0.0:
		_fail("habilidade automática")
		return
	print("PASS: habilidade manual, pausa, recarga e silêncio")
	quit(0)

func _fail(message: String) -> void:
	printerr("FAIL: " + message)
	quit(1)
