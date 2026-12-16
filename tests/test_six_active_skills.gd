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
	await process_frame
	for hero_id in [&"tigran", &"brutus", &"fyra", &"luma", &"niko"]:
		var profile := CharacterCatalog.create_profile(hero_id)
		profile.level = 30
		check(not Talents.active_unlocked(profile.talent_ranks, &"bastion"), "Defense locked")
		check(not Talents.active_unlocked(profile.talent_ranks, &"roots"), "Utility locked")
		check(not profile.invest_talent("bastion") and not profile.invest_talent("roots"), "Advanced actives require level")
		profile.level = 60
		check(profile.invest_talent("bastion") and profile.invest_talent("bastion"), "Defense unlocks at 60 without prerequisites")
		check(not profile.invest_talent("roots"), "Utility remains locked before 80")
		profile.level = 80
		profile.refresh_level_stats()
		check(profile.invest_talent("roots") and profile.invest_talent("roots"), "Utility unlocks at 80 without prerequisites")
		check(not profile.invest_talent("bastion-strength") and not profile.invest_talent("roots-quick"), "Retired modifiers are not investible")
		check(not Talents.active_unlocked(profile.talent_ranks, &"blood"), "No offense investment required")
		check(Talents.active_unlocked(profile.talent_ranks, &"bastion") and Talents.active_unlocked(profile.talent_ranks, &"roots"), "Both branch actives unlocked")
		var guard := Skills.get_skill(&"bastion", hero_id, profile.talent_ranks)
		var base_guard := Skills.get_skill(&"bastion", hero_id)
		check(is_equal_approx(float(guard["guard_factor"]), float(base_guard["guard_factor"]) * 1.08), "Guard rank strength")
		check(is_equal_approx(float(guard["guard_duration"]), float(base_guard["guard_duration"])), "Guard duration unchanged by retired modifier")
		var unit := profile.create_combatant()
		var before := float(unit.attributes()["reduction"])
		unit.apply_skill_guard(float(guard["guard_factor"]), float(guard["guard_duration"]))
		check(float(unit.attributes()["reduction"]) > before, "Guard affects combat")
		unit.advance_skill_cooldowns(30.0)
		check(is_equal_approx(float(unit.attributes()["reduction"]), before), "Guard expires")
		var utility := Skills.get_skill(&"roots", hero_id, profile.talent_ranks)
		check(is_equal_approx(float(utility["cooldown"]), float(Skills.get_skill(&"roots", hero_id)["cooldown"])), "Utility cooldown unchanged by retired modifier")
	quit(1 if failures else 0)
