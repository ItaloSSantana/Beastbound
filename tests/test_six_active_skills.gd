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
		for id in ["vigor", "armor", "skin", "guard", "bastion", "bastion-strength", "bastion-duration"]:
			check(profile.invest_talent(id), "Defense path independently learns %s" % id)
		for id in ["step", "breath", "trail", "roots", "roots-power", "roots-quick"]:
			check(profile.invest_talent(id), "Utility path independently learns %s" % id)
		check(not Talents.active_unlocked(profile.talent_ranks, &"blood"), "No offense investment required")
		check(Talents.active_unlocked(profile.talent_ranks, &"bastion") and Talents.active_unlocked(profile.talent_ranks, &"roots"), "Both branch actives unlocked")
		var guard := Skills.get_skill(&"bastion", hero_id, profile.talent_ranks)
		var base_guard := Skills.get_skill(&"bastion", hero_id)
		check(is_equal_approx(float(guard["guard_factor"]), float(base_guard["guard_factor"]) + 0.05), "Guard modifier strength")
		check(is_equal_approx(float(guard["guard_duration"]), float(base_guard["guard_duration"]) + 2.0), "Guard modifier duration")
		var unit := profile.create_combatant()
		var before := float(unit.attributes()["reduction"])
		unit.apply_skill_guard(float(guard["guard_factor"]), float(guard["guard_duration"]))
		check(float(unit.attributes()["reduction"]) > before, "Guard affects combat")
		unit.advance_skill_cooldowns(30.0)
		check(is_equal_approx(float(unit.attributes()["reduction"]), before), "Guard expires")
		var utility := Skills.get_skill(&"roots", hero_id, profile.talent_ranks)
		check(is_equal_approx(float(utility["cooldown"]), float(Skills.get_skill(&"roots", hero_id)["cooldown"]) * 0.8), "Utility modifier cooldown")
	quit(1 if failures else 0)
