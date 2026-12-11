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
	var roster := root.get_node("HeroRoster")
	var rewards := root.get_node("RewardManager")
	var manager := root.get_node("GameManager")
	manager.call("set_paused", true)
	var profile := roster.call("get_profile", &"tigran") as HeroProfile
	roster.call("award_experience", profile.id, profile.experience_needed_for_next_level())
	check(profile.level == 2 and profile.talent_points() == 1, "XP grants one talent point")
	var base := float(profile.effective_attributes()["physical"])
	check(roster.call("invest_talent", profile.id, "force"), "Talent invested through roster")
	check(rewards.call("grant_item", &"training_sword", 1), "Grant real equipment")
	check(rewards.call("equip_item", profile.id, &"training_sword"), "Equip real equipment")
	var expected := (base + 12.0) * 1.02
	check(is_equal_approx(float(profile.effective_attributes()["physical"]), expected), "Combined gear and skill source")
	var party: Array[CombatantData] = roster.call("get_combat_party")
	check(is_equal_approx(float(party[0].attributes()["physical"]), expected), "Party uses combined stats")
	check(rewards.call("unequip_item", profile.id, &"weapon"), "Unequip real equipment")
	check(is_equal_approx(float(profile.effective_attributes()["physical"]), base * 1.02), "Unequip preserves talent")
	check(profile.talent_points() == 0, "Equipment does not consume talent points")
	quit(1 if failures else 0)
