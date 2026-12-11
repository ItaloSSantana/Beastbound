extends SceneTree

const Catalog = preload("res://scripts/rewards/item_catalog.gd")
const Policy = preload("res://tools/balance_policy.gd")
const HEROES: Array[StringName] = [&"tigran", &"fyra", &"luma", &"brutus", &"niko"]
const EPOCH := 1700000000
var manager: Node
var rewards: Node
var roster: Node
var bonds: Node
var team: Array[StringName] = []
var wins := 0
var defeats := 0
var paid := 0
var free := 0
var skipped := 0
var best := 0
var policy := 0
var rng := RandomNumberGenerator.new()
var metrics := {"talents_spent": 0, "loadout_changes": 0, "equips": 0, "enhancements": 0, "reforges": 0, "reforge_upgrades": 0, "daily_claims": 0, "weekly_claims": 0, "journey_claims": 0, "skill_uses": 0, "waves_won": 0, "forge_coins": 0, "mission_coins": 0, "mission_energy": 0, "discarded_gear": 0}
var timeline: Array[Dictionary] = []
var phase_stats: Dictionary = {}
var skill_counts: Dictionary = {}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	if args.size() != 3:
		quit(2)
		return
	var player_seed := int(args[0])
	var days := int(args[1])
	policy = Policy.NAMES.find(args[2])
	if policy < 0 or days < 1:
		quit(2)
		return
	manager = root.get_node("GameManager")
	rewards = root.get_node("RewardManager")
	roster = root.get_node("HeroRoster")
	bonds = root.get_node("BondManager")
	# Script mode disables normal persistence. Refuse debug save overrides.
	for node in [rewards, roster, bonds, root.get_node("MapProgression")]:
		if not str(node.get("persistence_test_path")).is_empty():
			push_error("Balance Lab requires ordinary isolated script mode.")
			quit(2)
			return
	manager.call("set_paused", true)
	_set_clock(EPOCH)
	root.get_node("MapProgression").call("reset_session")
	var profiles := {}
	for profile in CharacterCatalog.create_roster():
		profile.level = 1
		profile.experience = 0
		profile.refresh_level_stats()
		profiles[profile.id] = profile
	roster.set("_profiles", profiles)
	rng.seed = player_seed
	seed(player_seed)
	team.assign([&"tigran", &"fyra"])
	if policy != 0:
		var first := rng.randi_range(0, 4)
		var second := (first + rng.randi_range(1, 4)) % 5
		team.assign([HEROES[first], HEROES[second]])
	roster.set("_team_ids", team)
	rewards.set("_inventory", {})
	rewards.set("_equipped", {})
	rewards.set("_locked_items", {})
	rewards.set("_energy", 100)
	rewards.set("_next_energy_at", 0)
	rewards.set("_currency_balance", rewards.STARTING_CURRENCY)
	rewards.set("_gear_serial", 0)
	Catalog.instances.clear()
	rewards.get("_missions").restore({})
	rewards.get("_missions").refresh(EPOCH)
	bonds.set("_xp", {})
	bonds.call("begin_battle")
	var loot_rng := rewards.get("_rng") as RandomNumberGenerator
	loot_rng.seed = player_seed + 1
	manager.set("_active_phase_id", &"1-1")
	manager.set("_active_difficulty_id", &"normal")
	manager.call("set_repeat_enabled", false)
	manager.automatic_restart_started.connect(_restart)
	manager.phase_completed_notice.connect(_completed)
	manager.skill_used.connect(_skill)
	manager.wave_completed.connect(_wave)
	_maintain()
	manager.call("_start_new_battle", true)
	var seconds := float(Policy.MINUTES[policy] * 60)
	for day in range(days):
		var elapsed := 0.0
		var next_action := 0.0
		_set_clock(EPOCH + day * 86400)
		manager.call("set_paused", false)
		while elapsed < seconds:
			_set_clock(EPOCH + day * 86400 + int(elapsed))
			_handle_chests()
			if elapsed >= next_action:
				_maintain()
				next_action += float(Policy.CADENCE[policy])
			await process_frame
			elapsed += root.get_process_delta_time()
		manager.call("set_paused", true)
		_handle_chests()
		_maintain()
		timeline.append(_snapshot(day + 1))
		_set_clock(EPOCH + (day + 1) * 86400)
		rewards.call("refresh_energy")
	var result := _snapshot(days)
	result.merge({"schema": 2, "seed": player_seed, "profile": Policy.NAMES[policy], "days": days, "minutes_per_day": Policy.MINUTES[policy], "team": team, "best_completed": best, "wins": wins, "defeats": defeats, "paid_chests": paid, "free_chests": free, "skipped": skipped, "timeline": timeline, "phase_stats": phase_stats, "skill_counts": skill_counts}, true)
	result.merge(metrics, true)
	print("LAB_RESULT " + JSON.stringify(result))
	quit(0)

func _set_clock(now: int) -> void:
	rewards.set("simulation_unix_time", now)
	rewards.set("mission_test_time", now)

func _snapshot(day: int) -> Dictionary:
	var levels: Array[int] = []
	var builds := {}
	for id in team:
		var profile := roster.call("get_profile", id) as HeroProfile
		levels.append(profile.level)
		builds[str(id)] = {"level": profile.level, "talents": profile.talent_ranks.duplicate(), "skills": profile.equipped_skills.duplicate(), "equipment": rewards.call("get_equipment", id), "unspent": profile.talent_points()}
	var bond: Dictionary = bonds.call("describe", team[0], team[1])
	return {"day": day, "phase": str(manager.call("get_active_phase_id")), "wave": manager.call("get_current_wave"), "levels": levels, "best_completed": best, "wins": wins, "defeats": defeats, "energy": rewards.call("get_energy"), "coins": rewards.call("get_currency_balance"), "inventory_slots": rewards.call("get_inventory_used_slots"), "bond_level": int(bond.get("level", 0)), "bond_xp": int(bond.get("xp", 0)), "builds": builds, "actions": metrics.duplicate()}

func _phase(id: String) -> Dictionary:
	if not phase_stats.has(id):
		phase_stats[id] = {"wins": 0, "defeats": 0, "waves": 0}
	return phase_stats[id]

func _restart(reason: StringName) -> void:
	if reason == &"defeat":
		defeats += 1
		var stats := _phase(str(manager.call("get_active_phase_id")))
		stats["defeats"] += 1

func _completed(completed: StringName, _next: StringName, _reason: StringName) -> void:
	wins += 1
	var stats := _phase(str(completed))
	stats["wins"] += 1
	var parts := str(completed).split("-")
	if parts.size() == 2:
		best = maxi(best, (int(parts[0])-1)*10+int(parts[1]))

func _wave(_number: int, _summary: Dictionary, _enemies: Array) -> void:
	metrics["waves_won"] += 1
	var stats := _phase(str(manager.call("get_active_phase_id")))
	stats["waves"] += 1

func _skill(hero_id: StringName, skill_id: StringName) -> void:
	metrics["skill_uses"] += 1
	var key := "%s/%s" % [hero_id, skill_id]
	skill_counts[key] = int(skill_counts.get(key, 0)) + 1

func _handle_chests() -> void:
	var chests: Dictionary = rewards.call("get_chests")
	for id in chests:
		if id == "final":
			if manager.call("resolve_final_chest", true):
				paid += 1
				_equip()
			elif manager.call("resolve_final_chest", false):
				skipped += 1
		elif rewards.call("claim_chest", str(id)):
			free += 1

func _maintain() -> void:
	for hero in team:
		var profile := roster.call("get_profile", hero) as HeroProfile
		var budget := mini(profile.talent_points(), 1 if policy == 0 else 40)
		for index in range(budget):
			var talent := Policy.next_talent(profile, policy)
			if talent.is_empty() or not roster.call("invest_talent", hero, talent):
				break
			metrics["talents_spent"] += 1
		var skills := Policy.loadout(profile, policy)
		if skills != profile.equipped_skills and roster.call("set_equipped_skills", hero, skills):
			metrics["loadout_changes"] += 1
	_equip()
	if policy >= 2:
		_reforge()
		_equip()
	_enhance()
	for category in ["daily", "weekly", "journey"]:
		for mission in rewards.call("get_missions", category):
			if not bool(mission.get("ready", false)) or bool(mission.get("claimed", false)):
				continue
			var result: Dictionary = rewards.call("claim_mission", str(mission["id"]))
			if result.get("ok", false):
				metrics[category + "_claims"] += 1
				metrics["mission_coins"] += int(mission["coins"])
				metrics["mission_energy"] += int(mission["energy"])
	_cleanup()

func _equip() -> void:
	var inventory: Dictionary = rewards.call("get_inventory")
	for raw in inventory:
		var id := StringName(raw)
		var item := Catalog.get_item(id)
		if item == null or item.category != "equipment" or int(rewards.call("equipped_count", id)) > 0:
			continue
		var selected: StringName = &""
		var gain := 0.0
		for hero in team:
			if not Catalog.compatible_with(id, hero):
				continue
			var slots: Dictionary = rewards.call("get_equipment", hero)
			var old := StringName(slots.get(item.equipment_slot, &""))
			var difference := Policy.item_score(id, hero, policy) - Policy.item_score(old, hero, policy)
			if item.equipment_slot == &"weapon" and Catalog.is_two_handed(id):
				difference -= Policy.item_score(StringName(slots.get(&"offhand", &"")), hero, policy)
			if difference > gain:
				selected = hero
				gain = difference
		if selected != &"" and rewards.call("equip_item", selected, id):
			metrics["equips"] += 1

func _reforge() -> void:
	var groups := {}
	for raw in rewards.call("get_inventory"):
		var id := StringName(raw)
		if not rewards.call("reforge_eligible", id):
			continue
		var data: Dictionary = Catalog.instances.get(id, {})
		var key := str(Catalog.template_for(id)) + ":" + str(data.get("rarity", 0))
		if not groups.has(key):
			groups[key] = []
		groups[key].append(id)
	for key in groups:
		var ids: Array = groups[key]
		if ids.size() < 3:
			continue
		var batch := ids.slice(0, 3)
		var preview: Dictionary = rewards.call("preview_reforge", batch)
		if not preview.get("ok", false) or not preview.get("affordable", false) or int(rewards.call("get_currency_balance")) - int(preview["cost"]) < int(Policy.RESERVE[policy]):
			continue
		var result: Dictionary = rewards.call("reforge_items", batch)
		if result.get("ok", false):
			metrics["reforges"] += 1
			metrics["forge_coins"] += int(preview["cost"])
			if result.get("upgraded", false):
				metrics["reforge_upgrades"] += 1
			break

func _enhance() -> void:
	for hero in team:
		var slots: Dictionary = rewards.call("get_equipment", hero)
		for raw in slots.values():
			var id := StringName(raw)
			if Catalog.enhancement(id) >= int(Policy.ENHANCE_LIMIT[policy]):
				continue
			var preview: Dictionary = rewards.call("preview_enhancement", id)
			if not preview.get("ok", false) or not preview.get("affordable", false) or int(rewards.call("get_currency_balance")) - int(preview["cost"]) < int(Policy.RESERVE[policy]):
				continue
			var result: Dictionary = rewards.call("enhance_item", id, int(preview["current"]))
			if result.get("ok", false):
				metrics["enhancements"] += 1
				metrics["forge_coins"] += int(preview["cost"])
				return

func _cleanup() -> void:
	var capacity := int(rewards.call("get_inventory_capacity"))
	var limit := capacity - (1 if policy == 4 else 6)
	if int(rewards.call("get_inventory_used_slots")) < limit:
		return
	var candidates: Array[StringName] = []
	for raw in rewards.call("get_inventory"):
		var id := StringName(raw)
		var item := Catalog.get_item(id)
		if item != null and item.category == "equipment" and int(rewards.call("equipped_count", id)) == 0 and not rewards.call("is_item_locked", id):
			candidates.append(id)
	candidates.sort_custom(func(a: StringName, b: StringName) -> bool: return Policy.item_score(a, team[0], policy) < Policy.item_score(b, team[0], policy))
	for id in candidates:
		if int(rewards.call("get_inventory_used_slots")) < limit:
			break
		if rewards.call("discard_item", id, int(rewards.call("get_item_quantity", id))):
			metrics["discarded_gear"] += 1
			Catalog.instances.erase(id)
