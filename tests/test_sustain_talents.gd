extends SceneTree

const Talents = preload("res://scripts/heroes/talent_catalog.gd")
const Policy = preload("res://tools/balance_policy.gd")
var failures := 0
var observed_lifesteal := 0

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
	var ranks := {"vigor": 5, "armor": 5, "skin": 1, "guard": 1}
	var expected := {&"tigran": [13.0, 0.05], &"brutus": [19.0, 0.0], &"fyra": [12.0, 0.0], &"niko": [5.0, 0.10], &"luma": [0.0, 0.0]}
	for hero_id in expected:
		var profile := CharacterCatalog.create_profile(hero_id)
		profile.level = 20
		profile.refresh_level_stats()
		profile.restore_talents(ranks)
		check(profile.talent_ranks == ranks, "Ranks restored %s" % hero_id)
		var unit := profile.create_combatant()
		var stats := unit.attributes()
		check(is_equal_approx(float(stats["regen"]), float(expected[hero_id][0])), "Real regen attribute %s" % hero_id)
		check(is_equal_approx(float(stats["lifesteal"]), float(expected[hero_id][1])), "Real lifesteal attribute %s" % hero_id)
		check(is_equal_approx(float(profile.effective_attributes()["regen"]), float(stats["regen"])), "Profile matches combat %s" % hero_id)
		unit.current_hp = 100
		check(unit.advance_regeneration(1.0) == int(expected[hero_id][0]), "Regeneration per second %s" % hero_id)
		unit.current_hp = unit.max_hp
		check(unit.advance_regeneration(1.0) == 0, "No overheal %s" % hero_id)
		unit.current_hp = 0
		check(unit.advance_regeneration(1.0) == 0 and unit.current_hp == 0, "No regeneration resurrection %s" % hero_id)
		check(float(Talents.modifiers({"roots": 1}, hero_id).get("lifesteal", 0.0)) == 0.0, "Utility active not a hidden passive %s" % hero_id)
	var assassin := CharacterCatalog.create_profile(&"niko")
	assassin.level = 20
	assassin.refresh_level_stats()
	assassin.restore_talents(ranks)
	var attacker := assassin.create_combatant()
	manager.healing_resolved.connect(_on_healing)
	attacker.current_hp = 100
	manager.call("_apply_lifesteal", attacker, 200)
	check(attacker.current_hp == 120 and observed_lifesteal == 20, "Lifesteal uses applied damage and emits effective healing")
	attacker.current_hp = attacker.max_hp - 3
	manager.call("_apply_lifesteal", attacker, 200)
	check(attacker.current_hp == attacker.max_hp and observed_lifesteal == 23, "Lifesteal clipped to missing HP")
	attacker.current_hp = 0
	manager.call("_apply_lifesteal", attacker, 200)
	check(attacker.current_hp == 0 and observed_lifesteal == 23, "Lifesteal cannot resurrect")
	for hero_id in [&"tigran", &"fyra", &"niko"]:
		var profile := CharacterCatalog.create_profile(hero_id)
		profile.level = 11
		profile.refresh_level_stats()
		for i in range(10):
			var next := Policy.next_talent(profile, 5)
			check(not next.is_empty() and profile.invest_talent(next), "Strategic legal talent %s" % hero_id)
		check(not profile.talent_ranks.has("skin") and not profile.talent_ranks.has("guard"), "Strategic respects level gates at 11 %s" % hero_id)
		profile.level = 41
		profile.refresh_level_stats()
		for i in range(30):
			var next := Policy.next_talent(profile, 5)
			check(not next.is_empty() and profile.invest_talent(next), "Strategic legal talent at 41 %s" % hero_id)
		check(profile.talent_ranks.has("skin") and profile.talent_ranks.has("guard"), "Strategic invests in sustain when tiers unlock %s" % hero_id)
	quit(1 if failures else 0)

func _on_healing(_caster: StringName, _target: StringName, amount: int, source: StringName) -> void:
	if source == &"lifesteal":
		observed_lifesteal += amount
