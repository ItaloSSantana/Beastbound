extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	print("%s %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		failures += 1

func _run() -> void:
	await process_frame
	var roster := root.get_node("HeroRoster")
	root.get_node("GameManager").call("set_paused", true)
	var path := "user://talent_test_%d.cfg" % Time.get_ticks_usec()
	roster.set("persistence_test_path", path)
	var profile := roster.call("get_profile", &"tigran") as HeroProfile
	check(not roster.call("invest_talent", profile.id, "force"), "No points at level one")
	profile.level = 4
	profile.refresh_level_stats()
	profile.attribute_modifiers["equipment"] = {"physical": 10.0}
	var before := float(profile.effective_attributes()["physical"])
	check(not roster.call("invest_talent", profile.id, "edge"), "Prerequisite enforced")
	check(roster.call("invest_talent", profile.id, "force"), "Invest in force")
	check(roster.call("invest_talent", profile.id, "edge"), "Invest in edge")
	check(roster.call("invest_talent", profile.id, "vigor"), "Invest in vigor")
	check(not roster.call("invest_talent", profile.id, "force"), "Budget enforced")
	check(is_equal_approx(float(profile.effective_attributes()["physical"]), before * 1.02), "Equipment and talent combine")
	var unit := profile.create_combatant()
	check(is_equal_approx(float(unit.attributes()["physical"]), before * 1.02), "Combat receives talents")
	check(unit.max_hp > profile.max_hp, "Combat HP includes talent")
	profile.restore_talents({})
	roster.call("_load_roster")
	check(profile.talent_ranks == {"force": 1, "edge": 1, "vigor": 1}, "Talent save roundtrip")
	check(profile.talent_points() == 0, "Points restored from ranks")
	check(profile.attribute_modifiers["equipment"]["physical"] == 10.0, "Equipment preserved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	quit(1 if failures else 0)
