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
	var roster := root.get_node("HeroRoster")
	var economy := root.get_node("RewardManager")
	var manager := root.get_node("GameManager")
	manager.call("set_paused", true)
	var progression := root.get_node("MapProgression")
	progression.call("reset_session")
	for hero_variant in roster.call("get_roster"):
		var hero := hero_variant as HeroProfile
		hero.is_unlocked = hero.id in [&"tigran", &"fyra"]
	roster.set("_team_ids", [&"tigran", &"fyra"] as Array[StringName])
	roster.set("_pending_recruits", [] as Array[StringName])
	for phase_id in [&"1-1", &"1-2", &"1-3"]:
		if not progression.call("is_phase_completed", &"normal", phase_id):
			progression.call("complete_phase", phase_id, &"normal")
	var available: Array = []
	for tier in Talents.TIERS:
		available.append_array(tier[1])
		available.append_array(tier[2])
	check(available.size() == 28 and Talents.TIERS.size() == 11, "28 talentos em 11 níveis")
	check(Talents.required_level("king") == 100 and Talents.required_level("brutal-force") == 999999, "Nível final e modificador retirado")
	check(Talents.sanitize({"force": 1, "brutal-force": 1}, 10) == {"force": 1}, "Migração devolve pontos de modificador")
	check(not Talents.can_invest({}, "edge", 19) and Talents.can_invest({}, "edge", 20), "Nível substitui pré-requisito")
	for hero_id in [&"tigran", &"fyra", &"luma", &"brutus", &"niko"]:
		var all_ranks := {}
		for id in available:
			all_ranks[id] = int(Talents.DEFINITIONS[id]["max"])
		var restored := Talents.sanitize(all_ranks, 1000)
		check(restored == all_ranks, "All talents reachable: %s" % hero_id)
		var names := {}
		for id in [&"brutal", &"quake", &"rush", &"blood", &"bastion", &"roots"]:
			var skill := Skills.get_skill(id, hero_id, restored)
			check(not skill.is_empty() and float(skill["cooldown"]) > 0.0, "Valid active %s %s" % [hero_id, id])
			names[skill["name"]] = true
		check(names.size() == 6, "Six distinct skills: %s" % hero_id)
	var profile := roster.call("get_profile", &"luma") as HeroProfile
	check(profile.is_unlocked, "Serenna becomes recruitable through Normal 1-3")
	profile.level = 80
	profile.refresh_level_stats()
	check(not roster.call("set_equipped_skills", profile.id, ["blood"]), "Fourth active locked")
	for id in ["force", "edge", "focus", "frenzy", "blood", "steel", "rhythm"]:
		check(roster.call("invest_talent", profile.id, id), "Learn %s" % id)
	check(roster.call("set_equipped_skills", profile.id, ["blood", "quake"]), "Fourth active equips")
	check(not roster.call("set_equipped_skills", profile.id, ["blood", "quake", "rush"]), "Two slots only")
	var caster := profile.create_combatant()
	var ally := CharacterCatalog.create_profile(&"brutus").create_combatant()
	var enemy := CombatantData.new(&"slime", "Slime", true, 10000, 100, 0, 1.0, 1)
	var party: Array[CombatantData] = [caster, ally]
	var enemies: Array[CombatantData] = [enemy]
	manager.set("_party", party)
	manager.set("_enemies", enemies)
	manager.set("_units_by_id", {caster.id: caster, ally.id: ally, enemy.id: enemy})
	manager.set("_battle_status", &"combat")
	ally.current_hp = 100
	var enemy_hp := enemy.current_hp
	check(manager.call("_execute_skill", caster, enemy, &"blood"), "Serenna active heals")
	check(ally.current_hp > 100 and enemy.current_hp == enemy_hp, "Heal is not enemy damage")
	check(is_equal_approx(float(Skills.get_skill(&"blood", &"luma", profile.talent_ranks)["cooldown"]), float(Skills.get_skill(&"blood", &"luma")["cooldown"])), "Retired cooldown modifier no longer invested")
	check(caster.living_ally and float(caster.attributes()["reduction"]) >= 0.04, "Ally synergy")
	ally.current_hp = 0
	manager.call("_refresh_living_allies")
	check(not caster.living_ally and float(caster.attributes()["reduction"]) < 0.04, "Synergy disabled after defeat")
	# This test exercises a paid respec of an advanced build, not the starting economy.
	economy.set("_currency_balance", 1000)
	var coins := int(economy.call("get_currency_balance"))
	profile.attribute_modifiers["equipment"] = {"hp": 10.0}
	check(roster.call("reset_talents", profile.id), "Reset")
	check(profile.talent_ranks.is_empty() and profile.equipped_skills.is_empty(), "Reset clears tree and skills")
	check(profile.talent_points() == 79 and profile.level == 80, "XP and points preserved")
	check(profile.attribute_modifiers["equipment"]["hp"] == 10.0, "Reset preserves equipment")
	check(int(economy.call("get_currency_balance")) == coins - 500, "Reset cost")
	quit(1 if failures else 0)
