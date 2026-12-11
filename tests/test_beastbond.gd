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
	manager._save_progress()
	manager._xp.clear()
	manager._load_progress()
	check(manager.get_xp(key) == 1500, "Pair XP persists")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(manager.persistence_test_path))
	manager.queue_free()
	quit(1 if failures else 0)
