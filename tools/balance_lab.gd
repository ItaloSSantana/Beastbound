extends SceneTree

const Catalog = preload("res://scripts/rewards/item_catalog.gd")
const HEROES: Array[StringName] = [&"tigran", &"fyra", &"luma", &"brutus", &"niko"]
const PROFILES = ["Casual", "Regular", "Dedicated", "Hardcore", "Collector", "Strategic"]
const MINUTES = [20, 60, 180, 480, 60, 120]
var manager: Node
var rewards: Node
var roster: Node
var wins := 0
var defeats := 0
var paid := 0
var free := 0
var skipped := 0
var best := 0
var policy := 0
var rng := RandomNumberGenerator.new()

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
	policy = PROFILES.find(args[2])
	if policy < 0 or days < 1:
		quit(2)
		return
	manager = root.get_node("GameManager")
	rewards = root.get_node("RewardManager")
	roster = root.get_node("HeroRoster")
	manager.call("set_paused", true)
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
	var team: Array[StringName] = [&"tigran", &"fyra"]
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
	rewards.set("_currency_balance", 12450)
	var loot_rng := rewards.get("_rng") as RandomNumberGenerator
	loot_rng.seed = player_seed + 1
	manager.set("_active_phase_id", &"1-1")
	manager.set("_active_difficulty_id", &"normal")
	manager.call("set_repeat_enabled", false)
	manager.automatic_restart_started.connect(_restart)
	manager.phase_completed_notice.connect(_completed)
	manager.call("_start_new_battle", true)
	var seconds := float(MINUTES[policy] * 60)
	for day in range(days):
		var elapsed := 0.0
		manager.call("set_paused", false)
		while elapsed < seconds:
			rewards.set("simulation_unix_time", 1700000000 + day * 86400 + int(elapsed))
			_handle_chests(team)
			await process_frame
			elapsed += root.get_process_delta_time()
		manager.call("set_paused", true)
		rewards.set("simulation_unix_time", 1700000000 + (day + 1) * 86400)
		rewards.call("refresh_energy")
	var levels: Array[int] = []
	for id in team:
		levels.append((roster.call("get_profile", id) as HeroProfile).level)
	print("LAB_RESULT " + JSON.stringify({"seed":player_seed,"profile":PROFILES[policy],"days":days,"team":team,"phase":str(manager.call("get_active_phase_id")),"best_completed":best,"wave":manager.call("get_current_wave"),"levels":levels,"wins":wins,"defeats":defeats,"paid_chests":paid,"free_chests":free,"skipped":skipped,"energy":rewards.call("get_energy"),"coins":rewards.call("get_currency_balance"),"inventory_slots":rewards.call("get_inventory_used_slots")}))
	quit(0)

func _restart(reason: StringName) -> void:
	if reason == &"defeat":
		defeats += 1

func _completed(completed: StringName, _next: StringName, _reason: StringName) -> void:
	wins += 1
	var parts := str(completed).split("-")
	if parts.size() == 2:
		best = maxi(best, (int(parts[0])-1)*10+int(parts[1]))

func _handle_chests(team: Array[StringName]) -> void:
	var chests: Dictionary = rewards.call("get_chests")
	for id in chests:
		if id == "final":
			if manager.call("resolve_final_chest", true):
				paid += 1
				_equip(team)
			elif manager.call("resolve_final_chest", false):
				skipped += 1
		elif rewards.call("claim_chest", str(id)):
			free += 1

func _equip(team: Array[StringName]) -> void:
	var inventory: Dictionary = rewards.call("get_inventory")
	for raw in inventory:
		var id := StringName(raw)
		var item := Catalog.get_item(id)
		if item == null or item.category != "equipment":
			continue
		for hero in team:
			if not Catalog.compatible_with(id, hero):
				continue
			var slots: Dictionary = rewards.call("get_equipment", hero)
			var old := StringName(slots.get(item.equipment_slot, &""))
			var data: Dictionary = Catalog.instances.get(id, {})
			var previous: Dictionary = Catalog.instances.get(old, {})
			var score := int(data.get("level", 1)) * 10 + int(data.get("rarity", 0))
			var old_score := int(previous.get("level", 1)) * 10 + int(previous.get("rarity", 0))
			if old == &"" or score > old_score:
				if rewards.call("equip_item", hero, id):
					break
		if policy != 4 and int(rewards.call("equipped_count", id)) == 0:
			rewards.call("discard_item", id, 1)
