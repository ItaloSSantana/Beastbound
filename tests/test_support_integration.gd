extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", message])
	if not ok:
		failures += 1

func _run() -> void:
	await process_frame
	var manager := root.get_node("GameManager")
	manager.call("set_paused", true)
	var caster := CombatantData.new(&"luma", "Serenna", false, 1000, 100, 0, 1.0, 1)
	var guardian := CombatantData.new(&"brutus", "Bramor", false, 1000, 100, 50, 1.0, 1)
	var enemy := CombatantData.new(&"slime", "Slime", true, 10000, 100, 0, 1.0, 1)
	var party: Array[CombatantData] = [caster, guardian]
	var enemies: Array[CombatantData] = [enemy]
	manager.set("_party", party)
	manager.set("_enemies", enemies)
	manager.set("_units_by_id", {caster.id: caster, guardian.id: guardian, enemy.id: enemy})
	manager.set("_battle_status", &"combat")
	manager.set("_battle_active", true)
	caster.current_hp = 800
	guardian.current_hp = 200
	caster.attribute_modifiers["skills"] = {"healing_done": 0.10}
	guardian.attribute_modifiers["skills"] = {"healing_received": 0.10}
	for i in range(2):
		manager.call("_register_support_hit", caster)
	check(guardian.current_hp == 200, "No healing before third successful hit")
	manager.call("_execute_skill", caster, enemy, &"brutal")
	check(caster.support_hits == 3, "Active damage advances support counter")
	check(guardian.current_hp == 267 and caster.current_hp == 800, "Lowest HP ratio receives scaled healing")
	var enemy_two := CombatantData.new(&"slime_2", "Slime 2", true, 10000, 100, 0, 1.0, 1)
	enemies.append(enemy_two)
	manager.set("_enemies", enemies)
	caster.skill_cooldowns.clear()
	var previous_hits := caster.support_hits
	manager.call("_execute_skill", caster, enemy, &"quake")
	check(caster.support_hits == previous_hits + 1, "Area damage counts as one support action")
	guardian.current_hp = 0
	manager.call("_support_heal", caster)
	check(guardian.current_hp == 0 and caster.current_hp > 800, "No resurrection; living ally healed")
	guardian.current_hp = 500
	var enemy_before := enemy.current_hp
	manager.call("_retaliate", guardian, enemy)
	check(enemy.current_hp < enemy_before, "Guardian retaliation changes real enemy HP")
	manager.set("_battle_status", &"idle")
	var hits := caster.support_hits
	manager.call("_register_support_hit", caster)
	check(caster.support_hits == hits, "Support does not trigger outside combat")
	quit(1 if failures else 0)
