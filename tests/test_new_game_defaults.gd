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
	root.get_node("GameManager").call("set_paused", true)
	var roster := root.get_node("HeroRoster")
	var economy := root.get_node("RewardManager")
	var profiles: Array = roster.call("get_roster")
	check(profiles.size() == 5, "Five starting heroes")
	for profile: HeroProfile in profiles:
		check(profile.level == 1 and profile.experience == 0, "Fresh roster level 1 and zero XP: %s" % profile.id)
		check(profile.max_hp == profile.base_hp and profile.current_hp == profile.max_hp, "Fresh health: %s" % profile.id)
		check(profile.talent_ranks.is_empty() and profile.talent_points() == 0, "No initial talent investment: %s" % profile.id)
		check(profile.attack == profile.base_attack and profile.defense == profile.base_defense, "Unscaled base attributes: %s" % profile.id)
	check(int(economy.call("get_currency_balance")) == 300 and economy.STARTING_CURRENCY == 300, "Fresh economy grants 300 coins")
	check(not economy.call("spend_currency", 500), "Cannot spend more than starting balance")
	check(int(economy.call("get_currency_balance")) == 300, "Rejected purchase preserves balance")
	# Factory creates fresh independent objects, not a reset of the existing roster.
	var hero := roster.call("get_profile", &"tigran") as HeroProfile
	hero.award_experience(hero.experience_needed_for_next_level() + 5)
	var fresh := CharacterCatalog.create_profile(&"tigran")
	check(hero.level == 2 and hero.experience == 5 and fresh.level == 1 and fresh.experience == 0, "Fresh profile creation does not reset existing progress")
	quit(1 if failures else 0)
