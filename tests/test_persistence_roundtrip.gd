extends SceneTree

var failures := 0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var map := root.get_node("MapProgression")
	var roster := root.get_node("HeroRoster")
	var economy := root.get_node("RewardManager")
	root.get_node("GameManager").call("set_paused", true)
	var prefix := "user://regression_%d_" % Time.get_ticks_usec()
	map.set("persistence_test_path", prefix + "map.cfg")
	roster.set("persistence_test_path", prefix + "roster.cfg")
	economy.set("persistence_test_path", prefix + "economy.cfg")
	map.call("reset_session")
	for hero_variant in roster.call("get_roster"):
		var hero := hero_variant as HeroProfile
		hero.is_unlocked = hero.id in [&"tigran", &"fyra"]
	roster.set("_team_ids", [&"tigran", &"fyra"] as Array[StringName])
	roster.set("_selected_hero_id", &"tigran")
	roster.set("_pending_recruits", [] as Array[StringName])
	check(map.call("complete_phase", &"1-1"), "Complete first phase")
	map.call("reset_session")
	map.call("_load_progress")
	check(map.call("get_current_phase_id") == &"1-2", "Restore next phase")
	check(map.call("get_phase_state", &"1-1") == &"completed", "Restore completed phase")
	for phase_id in [&"1-2", &"1-3", &"1-4", &"1-5"]:
		check(map.call("complete_phase", phase_id, &"normal"), "Progress fixture reaches recruitment %s" % String(phase_id))
	check(roster.call("is_unlocked", &"brutus"), "Brutus is recruited by Normal 1-5 before roster persistence")
	roster.call("remove_from_team", &"fyra")
	roster.call("add_to_team", &"brutus")
	roster.call("select_hero", &"brutus")
	roster.call("award_experience", &"brutus", 95)
	var profile := roster.call("get_profile", &"brutus") as HeroProfile
	var level := profile.level
	var xp := profile.experience
	roster.set("_team_ids", [] as Array[StringName])
	profile.level = 1
	profile.experience = 0
	roster.call("_load_roster")
	check(roster.call("get_team_ids") == [&"tigran", &"brutus"], "Restore ordered team")
	check(profile.level == level and profile.experience == xp, "Restore level and XP")
	check(roster.call("get_selected_hero_id") == &"brutus", "Restore selected hero")
	economy.set("_currency_balance", 123)
	economy.set("_inventory", {&"slime_jelly": 7})
	economy.call("set_item_locked", &"slime_jelly", true)
	economy.set("_currency_balance", 0)
	economy.set("_inventory", {})
	economy.set("_locked_items", {})
	economy.call("_load_economy")
	check(economy.call("get_currency_balance") == 123, "Restore coins")
	check(economy.call("get_item_quantity", &"slime_jelly") == 7, "Restore items")
	check(economy.call("is_item_locked", &"slime_jelly"), "Restore item lock")
	for suffix in ["map.cfg", "roster.cfg", "economy.cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(prefix + suffix))
	print("Persistence failures: %d" % failures)
	quit(1 if failures else 0)

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
	else:
		print("PASS " + message)
