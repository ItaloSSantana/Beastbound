extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var manager := root.get_node("GameManager")
	manager.call("set_paused", true)
	var screen := (load("res://Gameplay_Mobile_1080x1920.tscn") as PackedScene).instantiate()
	root.add_child(screen)
	await process_frame
	var hero := CharacterCatalog.create_profile(&"fyra").create_combatant()
	hero.equipped_skills = [&"brutal"]
	hero.skill_modes[&"brutal"] = false
	var enemy := EnemyCatalog.create_enemy(&"slime", 1)
	var party: Array[CombatantData] = [hero]
	var enemies: Array[CombatantData] = [enemy]
	manager.set("_party", party)
	manager.set("_enemies", enemies)
	manager.set("_units_by_id", {hero.id: hero, enemy.id: enemy})
	manager.set("_battle_status", &"combat")
	manager.set("_battle_active", true)
	screen.get_node("CombatRuntime/CombatUI").call("configure_party", party)
	var slot := screen.get_node("Habilidades/Painel_Habilidades/Habilidades_do_Heroi_Tigran/Habilidade_Rasgar") as Control
	var input := slot.get_node_or_null("SkillInput") as Button
	if not slot.visible or input == null:
		_fail("slot da habilidade")
		return
	manager.call("set_paused", false)
	var before := enemy.current_hp
	input.pressed.emit()
	if enemy.current_hp >= before:
		_fail("toque na habilidade manual")
		return
	print("PASS: slot real e ativação manual por botão")
	quit(0)

func _fail(message: String) -> void:
	printerr("FAIL: " + message)
	quit(1)
