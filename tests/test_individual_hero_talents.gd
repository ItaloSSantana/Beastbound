extends SceneTree

const Talents = preload("res://scripts/heroes/talent_catalog.gd")
const Skills = preload("res://scripts/combat/skill_catalog.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", message])
	if not ok:
		failures += 1

func _run() -> void:
	var cases := {
		&"tigran": ["physical", 1.02],
		&"brutus": ["armor", 1.03],
		&"fyra": ["magic", 1.03],
		&"luma": ["magic", 1.03],
		&"niko": ["physical", 1.03],
	}
	var names := {}
	for hero_id in cases:
		var profile := CharacterCatalog.create_profile(hero_id)
		profile.level = 2
		profile.refresh_level_stats()
		var key: String = cases[hero_id][0]
		var before := float(profile.effective_attributes()[key])
		check(profile.invest_talent("force"), "Invest %s" % hero_id)
		var expected := before * float(cases[hero_id][1])
		check(is_equal_approx(float(profile.create_combatant().attributes()[key]), expected), "Personal combat attribute %s" % hero_id)
		var skill := Skills.get_skill(&"brutal", hero_id)
		names[skill["name"]] = true
		profile.restore_talents({"force": 1})
		check(is_equal_approx(float(profile.effective_attributes()[key]), expected), "Rank restores personal modifier %s" % hero_id)
	check(names.size() == 5, "Individual active names")
	check(Talents.get_effect(&"brutus", "force") != Talents.get_effect(&"fyra", "force"), "Individual talent effect text")
	check(float(Talents.modifiers({"edge": 1}, &"luma").get("healing_done", 0.0)) > 0.0, "Serenna support talent")
	check(float(Talents.modifiers({"edge": 1}, &"niko").get("crit", 0.0)) > 0.0, "Dastan crit talent")
	quit(1 if failures else 0)
