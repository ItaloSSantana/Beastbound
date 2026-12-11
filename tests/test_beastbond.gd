extends SceneTree

const Catalog = preload("res://scripts/heroes/bond_catalog.gd")
const Manager = preload("res://scripts/heroes/bond_manager.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", message])
	if not ok:
		failures += 1

func hero(id: StringName) -> CombatantData:
	return CombatantData.new(id, String(id), false, 1000, 100, 10, 1.0, 1)

func _run() -> void:
	var manager := Manager.new()
	root.add_child(manager)
	manager.persistence_test_path = "user://test_beastbond_roundtrip.cfg"
	var key_count := {}
	for i in range(Catalog.HERO_IDS.size()):
		for j in range(i + 1, Catalog.HERO_IDS.size()):
			var a := StringName(Catalog.HERO_IDS[i])
			var b := StringName(Catalog.HERO_IDS[j])
			var key := Catalog.pair_key(a, b)
			check(not key.is_empty() and key == Catalog.pair_key(b, a), "Canonical pair %s" % key)
			key_count[key] = true
	check(key_count.size() == 10, "All ten combinations")
	var a := hero(&"tigran")
	var b := hero(&"fyra")
	var enemy := CombatantData.new(&"slime", "Enemy", true, 1000, 10, 10, 1.0, 1)
	var party: Array[CombatantData] = [a, b]
	var key := Catalog.pair_key(a.species_id, b.species_id)
	manager.begin_battle()
	check(manager.award_wave(party, 1) == 5, "Wave XP")
	check(manager.award_wave(party, 1) == 0, "Duplicate wave ignored")
	check(manager.award_wave(party, 2, true) == 10, "Boss XP")
	manager._xp[key] = 1500
	check(manager.modify_hit(party, a, enemy, {"damage": 100})["damage"] == 110, "Direct damage")
	b.current_hp = 0
	check(manager.modify_hit(party, a, enemy, {"damage": 100})["damage"] == 100, "No bonus when partner dies")
	b.current_hp = b.max_hp
	var guard := hero(&"brutus")
	party.assign([a, guard])
	manager._xp[Catalog.pair_key(a.species_id, guard.species_id)] = 1500
	manager.modify_hit(party, enemy, guard, {"damage": 100, "blocked": true})
	check(manager.modify_hit(party, a, enemy, {"damage": 100})["damage"] == 125, "Block charges next attack")
	check(manager.modify_hit(party, a, enemy, {"damage": 100})["damage"] == 100, "Charge consumed")
	party.assign([guard, b])
	manager._xp[Catalog.pair_key(guard.species_id, b.species_id)] = 1500
	manager.modify_hit(party, enemy, guard, {"damage": 100, "blocked": true})
	check(is_equal_approx(manager.defense_scale(party, b, enemy), 0.85), "Armor break")
	manager.advance(5.1)
	check(is_equal_approx(manager.defense_scale(party, b, enemy), 1.0), "Armor break expires")
	var healer := hero(&"luma")
	var rogue := hero(&"niko")
	party.assign([a, healer])
	manager.clear_combat()
	manager._xp[Catalog.pair_key(a.species_id, healer.species_id)] = 1500
	manager.on_heal(party, healer, a)
	check(manager.modify_hit(party, a, enemy, {"damage": 100})["damage"] == 115, "Heal triggers damage bonus")
	manager.advance(5.1)
	check(manager.modify_hit(party, a, enemy, {"damage": 100})["damage"] == 100, "Heal bonus expires")
	party.assign([a, rogue])
	manager.clear_combat()
	manager._xp[Catalog.pair_key(a.species_id, rogue.species_id)] = 1500
	enemy.current_hp = 290
	check(manager.modify_hit(party, a, enemy, {"damage": 100})["damage"] == 120, "Execution bonus")
	enemy.current_hp = 300
	check(manager.modify_hit(party, a, enemy, {"damage": 100})["damage"] == 100, "Execution threshold")
	enemy.current_hp = 1000
	party.assign([guard, healer])
	manager.clear_combat()
	manager._xp[Catalog.pair_key(guard.species_id, healer.species_id)] = 1500
	manager.on_heal(party, healer, guard)
	check(is_equal_approx(manager.retaliation_multiplier(party, guard), 1.25), "Heal charges retaliation")
	check(is_equal_approx(manager.retaliation_multiplier(party, guard), 1.0), "Retaliation charge consumed")
	party.assign([guard, rogue])
	manager.clear_combat()
	manager._xp[Catalog.pair_key(guard.species_id, rogue.species_id)] = 1500
	manager.modify_hit(party, enemy, guard, {"damage": 100, "blocked": true})
	check(manager.modify_hit(party, rogue, enemy, {"damage": 100, "critical": true})["damage"] == 115, "Blocked attacker receives critical bonus damage")
	check(manager.modify_hit(party, rogue, enemy, {"damage": 100, "critical": false})["damage"] == 100, "No noncritical bonus")
	party.assign([b, healer])
	manager.clear_combat()
	manager._xp[Catalog.pair_key(b.species_id, healer.species_id)] = 1500
	check(is_equal_approx(manager.effect_multiplier(party, b), 1.2), "Negative effect potency")
	party.assign([b, rogue])
	manager.clear_combat()
	manager._xp[Catalog.pair_key(b.species_id, rogue.species_id)] = 1500
	check(manager.modify_hit(party, rogue, enemy, {"damage": 100})["damage"] == 100, "Unafflicted target unchanged")
	enemy.status_effects.apply(&"slow", 3.0, 0.2, b.id, 0.0, 0.5)
	check(manager.modify_hit(party, rogue, enemy, {"damage": 100})["damage"] == 115, "Afflicted target bonus")
	enemy.status_effects.clear()
	party.assign([healer, rogue])
	manager.clear_combat()
	manager._xp[Catalog.pair_key(healer.species_id, rogue.species_id)] = 1500
	check(manager.modify_hit(party, rogue, enemy, {"damage": 100, "critical": true})["damage"] == 100, "First critical applies mark")
	check(manager.modify_hit(party, healer, enemy, {"damage": 100})["damage"] == 110, "Marked target takes additional damage")
	manager.advance(4.1)
	check(manager.modify_hit(party, healer, enemy, {"damage": 100})["damage"] == 100, "Critical mark expires")
	check(Catalog.level_for_xp(99) == 1 and Catalog.level_for_xp(100) == 2 and Catalog.level_for_xp(1500) == 5, "Level thresholds")
	manager.begin_battle()
	manager._xp[key] = 0
	party.assign([a, b])
	check(manager.award_wave(party, 1) == 5, "Repeat run can earn XP")
	manager._xp[key] = 1500
	manager._save_progress()
	manager._xp.clear()
	manager._load_progress()
	check(manager.get_xp(key) == 1500, "Pair XP persists")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(manager.persistence_test_path))
	manager.queue_free()
	quit(1 if failures else 0)
