extends Node

const StorageService = preload("res://scripts/rewards/storage_service.gd")
const EnergyService = preload("res://scripts/rewards/energy_service.gd")
const DropService = preload("res://scripts/rewards/drop_service.gd")
const RewardSettlementService = preload("res://scripts/rewards/reward_settlement_service.gd")
const EconomyRepositoryScript = preload("res://scripts/rewards/economy_repository.gd")
const Services = preload("res://scripts/core/service_access.gd")
const SavePaths = preload("res://scripts/persistence/save_path_repository.gd")

signal enemy_rewards_awarded(enemy_id: StringName, rewards: Dictionary)
signal forge_operation_completed(operation_id: StringName, operation_kind: StringName, affected_items: Array)
signal wave_summary_ready(summary: Dictionary)
signal currency_changed(balance: int)
signal energy_changed(balance: int)
signal chests_changed

const MAX_ENERGY := 100
const ENERGY_REGEN_SECONDS := 300
var _next_energy_at: int = 0
var _energy_poll_elapsed := 0.0
const FINAL_CHEST_COST := 10
const RANDOM_CHEST_CHANCE := 0.02
const MAX_RANDOM_CHESTS := 2
signal chest_claimed(rewards: Dictionary)
signal missions_changed
const MissionCatalog = preload("res://scripts/missions/mission_catalog.gd")
var _missions = preload("res://scripts/missions/mission_state.gd").new()
var _random_chests_offered := 0
var _energy := MAX_ENERGY
var _chests: Dictionary = {}
var _pending_victory: Dictionary = {}
var _final_offered := false
var _gear_serial := 0
signal inventory_changed(item_id: StringName, quantity: int)
signal item_lock_changed(item_id: StringName, is_locked: bool)
signal reserve_changed(item_id: StringName, quantity: int)
signal storage_changed(state: Dictionary)
signal storage_operation_failed(reason: StringName)
signal inventory_full_changed(is_full: bool)
signal auto_loot_rules_changed
signal equipment_changed(hero_id: StringName)
signal campaign_progress_changed(event: Dictionary)

const STARTING_CURRENCY := 300
const InventoryExpansionCatalogScript = preload("res://scripts/rewards/inventory_expansion_catalog.gd")
const INVENTORY_CAPACITY := InventoryExpansionCatalogScript.CAPACITY
const RESERVE_CAPACITY := 40
@export_range(1, 100000, 1) var configured_reserve_capacity := RESERVE_CAPACITY
const EnemyRewardCatalogScript = preload("res://scripts/rewards/enemy_reward_catalog.gd")
const EnemyContentCatalogScript = preload("res://scripts/combat/enemy_content_catalog.gd")
const ItemCatalogScript = preload("res://scripts/rewards/item_catalog.gd")
const CampaignRewardCatalogScript = preload("res://scripts/rewards/campaign_reward_catalog.gd")
const ForgeCatalogScript = preload("res://scripts/ui/forge_catalog.gd")
const AutoLootRulesScript = preload("res://scripts/rewards/auto_loot_rules.gd")
const AutoLootRouterScript = preload("res://scripts/rewards/auto_loot_router.gd")
const EquipmentComparisonScript = preload("res://scripts/rewards/equipment_comparison.gd")

@onready var _hero_roster: Node = Services.resolve(self, &"HeroRoster")

var _rng := RandomNumberGenerator.new()
var _currency_balance := STARTING_CURRENCY
var _inventory: Dictionary = {}
var _reserved_inventory: Dictionary = {}
var _inventory_capacity := INVENTORY_CAPACITY
var _reserve_capacity := RESERVE_CAPACITY
var _last_inventory_full := false
var _locked_items: Dictionary = {}
var _equipped: Dictionary = {}
var _loading_equipment := false
var _processed_enemy_rewards: Dictionary = {}
var _pending_enemy_rewards: Dictionary = {}
var _finalized_waves: Dictionary = {}
var _run_id := 0
var _active_wave := 0
var _active_wave_open := false
var _wave_coin_total := 0
var _wave_experience_by_hero: Dictionary = {}
var _wave_items: Dictionary = {}
var _wave_participants: Array[StringName] = []
var _last_wave_summary: Dictionary = {}
var _campaign_reward_receipts: Dictionary = {}
var _offline_reward_periods: Array[String] = []
var _auto_loot_rules: RefCounted = AutoLootRulesScript.new("", false)
var _auto_loot_router: RefCounted = AutoLootRouterScript.new(_auto_loot_rules)
var _unlocked_recipes: Dictionary = {}
var _forge_statistics := {"crafted": 0, "disassembled": 0, "transferred": 0}
var _economy_repository: RefCounted = EconomyRepositoryScript.new()

var _account_initialized := false

func _ready() -> void:
	if OS.get_cmdline_user_args().has("--auth-scoped-dev"):
		var bootstrap := Services.resolve(self, &"AuthBootstrap")
		if bootstrap == null or not bool(bootstrap.call("is_account_prepared")):
			return
	initialize_account_runtime()

func initialize_account_runtime() -> void:
	if _account_initialized:
		return
	_account_initialized = true
	_auto_loot_rules.call("load_rules")
	if preload("res://scripts/heroes/talent_test_mode.gd").enabled():
		persistence_test_path = "user://economy_talent_test.cfg"
	_rng.randomize()
	_reserve_capacity = maxi(1, configured_reserve_capacity)
	_load_economy()
	_sync_recipe_unlocks()
	_missions.refresh(_mission_now())
	call_deferred("refresh_mission_journey")
	call_deferred("_connect_campaign_progression")
	_hero_roster.connect("hero_progress_changed", _on_mission_hero_changed)
	refresh_energy()
	if preload("res://scripts/heroes/talent_test_mode.gd").enabled() and OS.get_cmdline_user_args().has("--reforge-test"):
		_seed_reforge_test_items()
	if preload("res://scripts/heroes/talent_test_mode.gd").enabled() and OS.get_cmdline_user_args().has("--enhancement-test"):
		_seed_enhancement_test_items()

func begin_run() -> void:
	_run_id += 1
	# Phase receipts use this counter across launches. Publish the new run
	# before emitting events that reference it.
	if not _save_economy():
		_run_id -= 1
		push_error("Cannot persist new combat run.")
		return
	_chests.clear()
	_final_offered = false
	_random_chests_offered = 0
	chests_changed.emit()
	_active_wave = 0
	_active_wave_open = false
	_reset_wave_totals()

func begin_wave(wave_number: int, participant_ids: Array) -> void:
	if wave_number <= 0:
		return
	if _active_wave == wave_number and _active_wave_open:
		return
	_active_wave = wave_number
	_active_wave_open = true
	_reset_wave_totals()
	for participant_variant in participant_ids:
		var hero_id := StringName(participant_variant)
		if not _wave_participants.has(hero_id) and _hero_roster.call("get_profile", hero_id) != null:
			_wave_participants.append(hero_id)

func roll_enemy_rewards(
	enemy_id: StringName,
	_wave_number: int,
	random_source: RandomNumberGenerator = null
) -> Dictionary:
	var definition := EnemyRewardCatalogScript.get_reward_definition(enemy_id)
	if definition.is_empty():
		return {}
	var rng := random_source if random_source != null else _rng
	var coin_min := maxi(0, int(definition.get("coins_min", 0)))
	var coin_max := maxi(coin_min, int(definition.get("coins_max", coin_min)))
	var items: Array[Dictionary] = []
	for raw_drop in definition.get("drops", []):
		if not raw_drop is Dictionary:
			continue
		var rolled := _roll_drop(raw_drop, rng)
		if int(rolled.get("quantity", 0)) <= 0:
			continue
		var item_id := StringName(rolled.get("item_id", &""))
		var item := ItemCatalogScript.get_item(item_id)
		if item == null:
			push_warning("EnemyRewardCatalog references unknown item: %s" % item_id)
			continue
		rolled["display_name"] = item.display_name
		items.append(rolled)
	return {
		"enemy_id": enemy_id,
		"coins": rng.randi_range(coin_min, coin_max),
		"experience": maxi(0, int(definition.get("experience", 0))),
		"items": items,
		"duplicate": false,
	}

## Applies the already-rolled catalog rewards in the offline claim's outer
## SaveManager transaction. Items use the same auto-loot and storage rules as
## live enemy rewards; full storage rejects the claim without consuming it.
func apply_offline_enemy_rewards(period_id: String, coins: int, items: Dictionary) -> bool:
	if period_id.is_empty() or coins < 0 or _offline_reward_periods.has(period_id):
		return false
	var additions: Dictionary = {}
	var preferred: Dictionary = {}
	var disassembly_returns: Dictionary = {}
	for raw_id in items:
		var item_id := StringName(raw_id)
		var quantity := int(items[raw_id])
		if quantity <= 0 or not ItemCatalogScript.has_item(item_id):
			return false
		var definition := ItemCatalogScript.get_item(item_id)
		var route := StringName(_evaluate_auto_loot(item_id).get("route", &"reject"))
		var instance: bool = ItemCatalogScript.instances.has(item_id)
		if route == &"disassembly":
			var raw_definition: Dictionary = ItemCatalogScript.ITEM_DEFINITIONS.get(item_id, {})
			var protected := bool(raw_definition.get("special", false)) or bool(raw_definition.get("protected_from_auto_loot", false))
			if definition == null or definition.category != "equipment" or instance or protected or is_item_locked(item_id) or equipped_count(item_id) > 0:
				route = &"reject"
			else:
				var returned: Dictionary = ForgeCatalogScript.provisional_disassembly_returns(0, quantity)
				for returned_id in returned:
					disassembly_returns[returned_id] = int(disassembly_returns.get(returned_id, 0)) + int(returned[returned_id])
				continue
		if route in [&"inventory", &"reserve"]:
			preferred[item_id] = route
		additions[item_id] = quantity
	for returned_id in disassembly_returns:
		additions[returned_id] = int(additions.get(returned_id, 0)) + int(disassembly_returns[returned_id])
	var plan := RewardSettlementService.plan(_currency_balance, _inventory, _reserved_inventory, _inventory_capacity, _reserve_capacity, coins, additions, preferred)
	if not bool(plan.get("success", false)):
		storage_operation_failed.emit(StringName(plan.get("reason", &"storage_full")))
		return false
	var old_currency := _currency_balance
	var old_inventory := _inventory
	var old_reserve := _reserved_inventory
	var was_full := get_inventory_used_slots() >= _inventory_capacity
	_currency_balance = int(plan["currency"])
	_inventory = plan["inventory"]
	_reserved_inventory = plan["reserve"]
	_offline_reward_periods.append(period_id)
	while _offline_reward_periods.size() > 100:
		_offline_reward_periods.pop_front()
	if not _save_economy():
		_currency_balance = old_currency
		_inventory = old_inventory
		_reserved_inventory = old_reserve
		_offline_reward_periods.erase(period_id)
		return false
	_publish_storage_changes(_string_name_keys(additions), was_full)
	if coins > 0:
		currency_changed.emit(_currency_balance)
	return true

func get_energy() -> int:
	return _energy

func get_energy_seconds_left() -> int:
	if _energy >= MAX_ENERGY:
		return 0
	return maxi(0, _next_energy_at - _energy_now())

func _process(delta: float) -> void:
	if not _account_initialized:
		return
	_energy_poll_elapsed += delta
	if _energy_poll_elapsed >= 1.0:
		_energy_poll_elapsed = 0.0
		refresh_energy()
		if _missions.refresh(_mission_now()):
			_save_economy()
			missions_changed.emit()

func refresh_energy(now: int = -1) -> void:
	if now < 0:
		now = _energy_now()
	var state := EnergyService.refresh(_energy, _next_energy_at, now, MAX_ENERGY, ENERGY_REGEN_SECONDS)
	_energy = int(state["balance"])
	_next_energy_at = int(state["next_at"])
	if bool(state["save"]):
		_save_economy()
	if bool(state["changed"]):
		energy_changed.emit(_energy)


func get_chests() -> Dictionary:
	return _chests.duplicate(true)

func offer_final_chest(level: int = 1) -> void:
	if _final_offered:
		return
	_final_offered = true
	_offer_chest("final", true, level)

# The offer is generated once and stored with the victory. Reopening the game
# restores the same choice and never grants the chest automatically.
func stage_victory(phase_id: StringName, difficulty_id: StringName, level: int) -> bool:
	if not _pending_victory.is_empty():
		return false
	offer_final_chest(level)
	if not _chests.has("final"):
		return false
	_pending_victory = {"phase_id": phase_id, "difficulty_id": difficulty_id, "run_id": _run_id, "chest": _chests["final"].duplicate(true)}
	return _save_economy()

func get_pending_victory() -> Dictionary:
	return _pending_victory.duplicate(true)

func capture_wave_runtime() -> Dictionary:
	return {"open": _active_wave_open, "summary": _last_wave_summary.duplicate(true),
		"chests": _chests.duplicate(true), "offered": _final_offered, "random_count": _random_chests_offered}

func restore_wave_runtime(state: Dictionary) -> void:
	_active_wave_open = bool(state["open"])
	_last_wave_summary = state["summary"].duplicate(true)
	_chests = state["chests"].duplicate(true)
	_final_offered = bool(state["offered"])
	_random_chests_offered = int(state["random_count"])
	chests_changed.emit()

func clear_pending_victory() -> bool:
	_pending_victory.clear()
	return _save_economy()

func _offer_chest(id: String, final: bool, level: int = 1) -> void:
	var materials: Array[StringName] = [&"slime_jelly", &"mushroom_spore"]
	var items := {}
	items[materials[_rng.randi_range(0, materials.size() - 1)]] = _rng.randi_range(2, 4) if final else _rng.randi_range(1, 2)
	if final and _rng.randf() < 0.8:
		_gear_serial += 1
		items[ItemCatalogScript.generate(_rng, level, _gear_serial, _hero_roster.call("get_team_ids"))] = 1
	var coins := 0
	if final or _rng.randf() < 0.2:
		coins = _rng.randi_range(40, 80) if final else _rng.randi_range(8, 20)
	_chests[id] = {"final": final, "coins": coins, "items": items, "receipt_id": "%d:%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]}
	chests_changed.emit()

func claim_chest(id: String) -> bool:
	refresh_energy()
	if not _chests.has(id):
		return false
	var chest: Dictionary = _chests[id]
	var cost := FINAL_CHEST_COST if bool(chest["final"]) else 0
	if _energy < cost:
		return false
	var items: Dictionary = chest["items"]
	var was_inventory_full := get_inventory_used_slots() >= _inventory_capacity
	var plan := _plan_storage_additions(items)
	if not bool(plan.get("success", false)):
		storage_operation_failed.emit(StringName(plan.get("reason", &"storage_full")))
		return false
	var old_inventory := _inventory.duplicate(true)
	var old_reserve := _reserved_inventory.duplicate(true)
	var old_energy := _energy
	var old_coins := _currency_balance
	var old_next_energy := _next_energy_at
	var old_missions: Dictionary = _missions.data.duplicate(true)
	_chests.erase(id)
	if cost > 0 and _energy == MAX_ENERGY:
		_next_energy_at = _energy_now() + ENERGY_REGEN_SECONDS
	_energy -= cost
	_currency_balance += int(chest["coins"])
	var awarded: Array[Dictionary] = []
	for key in items:
		var item_id := StringName(key)
		var quantity := int(items[key])
		var item := ItemCatalogScript.get_item(item_id)
		awarded.append({"item_id": item_id, "display_name": item.display_name, "quantity": quantity, "destination": plan["destinations"][item_id]})
	_inventory = plan["inventory"]
	_reserved_inventory = plan["reserve"]
	var mission_changed: bool = _missions.record("chests", 1, _mission_now())
	if not _save_economy():
		_inventory = old_inventory
		_reserved_inventory = old_reserve
		_energy = old_energy
		_currency_balance = old_coins
		_next_energy_at = old_next_energy
		_missions.restore(old_missions)
		_chests[id] = chest
		return false
	_publish_storage_changes(_string_name_keys(items), was_inventory_full)
	if mission_changed:
		missions_changed.emit()
	for key in items:
		inventory_changed.emit(StringName(key), get_item_quantity(StringName(key)))
	energy_changed.emit(_energy)
	currency_changed.emit(_currency_balance)
	chests_changed.emit()
	chest_claimed.emit({"final": chest["final"], "coins": chest["coins"], "items": awarded})
	var chest_equipment_count := 0
	for item in awarded:
		var item_definition := ItemCatalogScript.get_item(StringName(item.get("item_id", &"")))
		if item_definition != null and item_definition.category == "equipment":
			chest_equipment_count += int(item.get("quantity", 0))
	var chest_metrics := {"chests_opened": 1}
	if chest_equipment_count > 0:
		chest_metrics["equipment_obtained"] = chest_equipment_count
	_record_player_gameplay_event("chest:%s:%s" % [str(chest.get("receipt_id", "%d:%s" % [_run_id, id])), id], &"enemy_defeat", 0, chest_metrics)
	return true

func skip_final_chest() -> void:
	_chests.erase("final")
	chests_changed.emit()

func resolve_drop_rolls(
	drop_definition: Dictionary,
	drop_roll_percent: float,
	critical_roll_percent: float
) -> Dictionary:
	return DropService.resolve_drop_rolls(drop_definition, drop_roll_percent, critical_roll_percent)

func register_enemy_defeat(
	enemy_id: StringName,
	wave_number: int,
	enemy_instance_key: Variant,
	participant_ids: Array,
	random_source: RandomNumberGenerator = null,
	visual_enemy_id: StringName = &""
) -> Dictionary:
	var reward_key := str(enemy_instance_key)
	if reward_key.is_empty():
		return {"duplicate": true}
	if _processed_enemy_rewards.has(reward_key):
		var previous: Dictionary = _processed_enemy_rewards[reward_key].duplicate(true)
		previous["duplicate"] = true
		return previous
	var pending: Dictionary = _pending_enemy_rewards.get(reward_key, {})
	if not pending.is_empty():
		enemy_id = StringName(pending.get("enemy_id", enemy_id))
		wave_number = int(pending.get("wave", wave_number))
		participant_ids = pending.get("participants", participant_ids)
		visual_enemy_id = StringName(pending.get("visual_enemy_id", visual_enemy_id))
	elif not _active_wave_open or _active_wave != wave_number:
		begin_wave(wave_number, participant_ids)
	var rewards: Dictionary = pending.get("rewards", {}).duplicate(true) if not pending.is_empty() else roll_enemy_rewards(enemy_id, wave_number, random_source)
	if rewards.is_empty():
		return {"duplicate": false, "enemy_id": enemy_id, "coins": 0, "experience": 0, "items": []}
	var additions: Dictionary = {}
	var preferred_destinations: Dictionary = {}
	var routed_reward_items: Array[Dictionary] = []
	for item_variant in rewards.get("items", []):
		var item_reward: Dictionary = item_variant
		var item_id := StringName(item_reward.get("item_id", &""))
		var quantity := int(item_reward.get("quantity", 0))
		if quantity <= 0:
			continue
		if not ItemCatalogScript.has_item(item_id):
			storage_operation_failed.emit(&"invalid_reward_item")
			return {"duplicate": false, "accepted": false, "reason": "invalid_reward_item", "enemy_id": enemy_id, "coins": 0, "experience": 0, "items": []}
		var decision: Dictionary = {}
		var destination := StringName(item_reward.get("loot_destination", &"default"))
		if not bool(item_reward.get("loot_route_processed", false)):
			decision = _evaluate_auto_loot(item_id)
			destination = StringName(decision.get("route", &"reject"))
			item_reward["loot_route_processed"] = true
			item_reward["loot_destination"] = destination if destination in [&"inventory", &"reserve", &"disassembly"] else &"default"
			item_reward["auto_loot_rule_id"] = str(decision.get("rule_id", ""))
		else:
			decision = {"rule_id": item_reward.get("auto_loot_rule_id", "")}
		if destination == &"default":
			destination = &"reject"
		if destination == &"disassembly":
			var source_item := ItemCatalogScript.get_item(item_id)
			var definition_data: Dictionary = ItemCatalogScript.ITEM_DEFINITIONS.get(item_id, {})
			var protected_item := bool(definition_data.get("special", false)) or bool(definition_data.get("protected_from_auto_loot", false))
			if source_item == null or source_item.category != "equipment" or ItemCatalogScript.instances.has(item_id) or protected_item or is_item_locked(item_id) or equipped_count(item_id) > 0:
				# Destructive routing of non-equipment or unique generated gear is
				# unsupported; preserve the reward through the normal storage path.
				destination = &"reject"
				item_reward["loot_destination"] = &"default"
			else:
				var returned: Dictionary = item_reward.get("disassembly_returns", ForgeCatalogScript.provisional_disassembly_returns(0, quantity))
				for returned_id in returned:
					additions[returned_id] = int(additions.get(returned_id, 0)) + int(returned[returned_id])
				item_reward["destination"] = &"disassembly"
				item_reward["disassembly_returns"] = returned.duplicate(true)
				routed_reward_items.append(item_reward)
				continue
		if destination in [&"inventory", &"reserve"]:
			preferred_destinations[item_id] = destination
		routed_reward_items.append(item_reward)
		additions[item_id] = int(additions.get(item_id, 0)) + quantity
	var was_inventory_full := get_inventory_used_slots() >= _inventory_capacity
	var coin_amount := int(rewards.get("coins", 0))
	var plan := RewardSettlementService.plan(_currency_balance, _inventory, _reserved_inventory, _inventory_capacity, _reserve_capacity, coin_amount, additions, preferred_destinations)
	if not bool(plan.get("success", false)):
		if StringName(plan.get("reason", &"")) in [&"storage_full", &"inventory_full", &"reserve_full"]:
			if pending.is_empty():
				pending = {
					"enemy_id": enemy_id,
					"wave": wave_number,
					"participants": participant_ids.duplicate(),
					"visual_enemy_id": visual_enemy_id,
					"rewards": rewards.duplicate(true),
				}
			_pending_enemy_rewards[reward_key] = pending
			_save_economy()
		storage_operation_failed.emit(StringName(plan.get("reason", &"storage_full")))
		return {"duplicate": false, "accepted": false, "blocked": true, "storage_full": bool(plan.get("storage_full", false)), "reason": plan.get("reason", &"storage_full"), "enemy_id": enemy_id, "coins": 0, "experience": 0, "items": rewards.get("items", []).duplicate(true)}
	var on_same_open_wave := _active_wave_open and _active_wave == wave_number
	var old_inventory := _inventory
	var old_reserved := _reserved_inventory
	var old_currency := _currency_balance
	var old_wave_coins := _wave_coin_total
	var old_wave_items := _wave_items.duplicate(true)
	var old_wave_xp := _wave_experience_by_hero.duplicate(true)
	var old_wave_participants := _wave_participants.duplicate()
	var old_pending := _pending_enemy_rewards.duplicate(true)
	var old_processed := _processed_enemy_rewards.duplicate(true)
	var old_missions: Dictionary = _missions.data.duplicate(true)
	_inventory = plan["inventory"]
	_reserved_inventory = plan["reserve"]
	_currency_balance = int(plan["currency"])
	if on_same_open_wave:
		_wave_coin_total += coin_amount
	var committed_items: Array[Dictionary] = []
	for item_variant in routed_reward_items:
		var item_reward: Dictionary = item_variant
		var item_id := StringName(item_reward.get("item_id", &""))
		var quantity := int(item_reward.get("quantity", 0))
		if quantity <= 0:
			continue
		var wave_item: Dictionary = _wave_items.get(item_id, {
			"display_name": str(item_reward.get("display_name", item_id)),
			"quantity": 0,
			"critical_count": 0,
		})
		if on_same_open_wave:
			wave_item["quantity"] = int(wave_item.get("quantity", 0)) + quantity
			if bool(item_reward.get("critical", false)):
				wave_item["critical_count"] = int(wave_item.get("critical_count", 0)) + 1
			wave_item["destination"] = item_reward.get("destination", plan["destinations"].get(item_id, &"inventory"))
			_wave_items[item_id] = wave_item
		var delivered_item: Dictionary = item_reward.duplicate(true)
		delivered_item["destination"] = item_reward.get("destination", plan["destinations"].get(item_id, &"inventory"))
		committed_items.append(delivered_item)

	var experience_amount := int(rewards.get("experience", 0))
	var experience_awards: Array[Dictionary] = []
	var unique_participants: Array[StringName] = []
	for participant_variant in participant_ids:
		var hero_id := StringName(participant_variant)
		if unique_participants.has(hero_id) or _hero_roster.call("get_profile", hero_id) == null:
			continue
		unique_participants.append(hero_id)
		if on_same_open_wave and not _wave_participants.has(hero_id):
			_wave_participants.append(hero_id)
		if experience_amount <= 0:
			continue
		if on_same_open_wave:
			_wave_experience_by_hero[hero_id] = int(_wave_experience_by_hero.get(hero_id, 0)) + experience_amount
		var award := {
			"hero_id": hero_id,
			"display_name": str((_hero_roster.call("get_profile", hero_id) as HeroProfile).display_name),
			"experience": experience_amount,
		}
		if not on_same_open_wave:
			award["late_delivery"] = true
		experience_awards.append(award)
	rewards["experience_by_hero"] = experience_awards
	rewards["items"] = committed_items
	rewards["accepted"] = true
	rewards["reward_key"] = reward_key
	rewards["late_delivery"] = not on_same_open_wave
	_pending_enemy_rewards.erase(reward_key)
	_processed_enemy_rewards[reward_key] = rewards.duplicate(true)
	var mission_changed: bool = _missions.record("kills", 1, _mission_now())
	var direct_awards: Array[Dictionary] = []
	if not on_same_open_wave:
		direct_awards = experience_awards
	if not _commit_enemy_reward_state(reward_key, enemy_id, committed_items, direct_awards):
		_inventory = old_inventory
		_reserved_inventory = old_reserved
		_currency_balance = old_currency
		_wave_coin_total = old_wave_coins
		_wave_items = old_wave_items
		_wave_experience_by_hero = old_wave_xp
		_wave_participants = old_wave_participants
		_pending_enemy_rewards = old_pending
		_processed_enemy_rewards = old_processed
		_missions.restore(old_missions)
		storage_operation_failed.emit(&"save_failed")
		return {"duplicate": false, "accepted": false, "reason": "save_failed", "enemy_id": enemy_id, "coins": 0, "experience": 0, "items": []}
	_publish_storage_changes(_string_name_keys(additions), was_inventory_full)
	currency_changed.emit(_currency_balance)
	if mission_changed:
		missions_changed.emit()
	# Persist the reward idempotency marker before applying direct XP for a late
	# delivery, so a failed economy save cannot make that XP repeat on retry.
		rewards["experience_by_hero"] = experience_awards
		_processed_enemy_rewards[reward_key] = rewards.duplicate(true)
	enemy_rewards_awarded.emit(enemy_id if visual_enemy_id.is_empty() else visual_enemy_id, rewards.duplicate(true))
	return rewards

func _commit_enemy_reward_state(reward_key: String, enemy_id: StringName, items: Array[Dictionary], direct_awards: Array[Dictionary]) -> bool:
	var saver := get_node_or_null("/root/SaveManager")
	var profile := get_node_or_null("/root/PlayerProfile")
	if saver == null or not saver.has_method("transaction"):
		if not _save_economy():
			return false
		return _record_enemy_account_event(reward_key, enemy_id, items) and _record_bestiary_defeat(enemy_id, reward_key) and _apply_direct_awards(direct_awards)
	var economy_path := SavePaths.resolve(ECONOMY_SAVE_PATH) if persistence_test_path.is_empty() else persistence_test_path
	var profile_path := SavePaths.resolve("user://player_profile.cfg") if profile == null or str(profile.get("persistence_test_path")).is_empty() else str(profile.get("persistence_test_path"))
	var bestiary := get_node_or_null("/root/BestiaryManager")
	var goals := get_node_or_null("/root/PermanentProgressManager")
	var bestiary_path := str(bestiary.call("save_path")) if bestiary != null and bestiary.has_method("save_path") else SavePaths.resolve("user://bestiary_state.cfg")
	var paths := PackedStringArray([economy_path])
	if profile != null:
		paths.append(profile_path)
	paths.append(bestiary_path)
	if goals != null and goals.has_method("save_path"):
		paths.append(str(goals.call("save_path")))
	if not direct_awards.is_empty():
		if not bool(_hero_roster.call("_save_roster")):
			return false
		var roster_test_path := str(_hero_roster.get("persistence_test_path"))
		paths.append(SavePaths.resolve("user://hero_roster.cfg") if roster_test_path.is_empty() else roster_test_path)
	var transaction_id := "enemy_reward:%s" % reward_key
	var result: Dictionary = saver.call("transaction", transaction_id, paths, func() -> bool:
		if not _save_economy():
			return false
		if not _record_enemy_account_event(reward_key, enemy_id, items) or not _record_bestiary_defeat(enemy_id, reward_key):
			return false
		if not _apply_direct_awards(direct_awards):
			return false
		if goals != null:
			var metrics := {"enemies_defeated": 1}
			var definition := EnemyContentCatalogScript.get_enemy(enemy_id)
			if definition != null and definition.role == &"boss":
				metrics["bosses_defeated"] = 1
			var recorded: Dictionary = goals.call("record_event", "enemy_reward:" + reward_key, metrics)
			return bool(recorded.get("ok", false))
		return true
	)
	if not bool(result.get("ok", false)) and profile != null and profile.has_method("_load_profile"):
		profile.call("_load_profile")
	if not bool(result.get("ok", false)):
		if not direct_awards.is_empty():
			_hero_roster.call("_load_roster")
		if goals != null:
			goals.call("load_state")
		if bestiary != null:
			bestiary.call("_load_state")
	return bool(result.get("ok", false))

func _apply_direct_awards(awards: Array[Dictionary]) -> bool:
	for award in awards:
		var result: Dictionary = _hero_roster.call("award_experience", StringName(award["hero_id"]), int(award["experience"]))
		if result.is_empty():
			return false
		award["levels_gained"] = int(result.get("levels_gained", 0))
	return true

func _record_enemy_account_event(reward_key: String, enemy_id: StringName, items: Array[Dictionary]) -> bool:
	var profile := get_node_or_null("/root/PlayerProfile")
	if profile == null or not profile.has_method("record_gameplay_event"):
		return true
	var is_boss := EnemyRewardCatalogScript.is_boss(enemy_id)
	var equipment_count := 0
	for reward in items:
		var definition := ItemCatalogScript.get_item(StringName(reward.get("item_id", &"")))
		if definition != null and definition.category == "equipment":
			equipment_count += maxi(0, int(reward.get("quantity", 0)))
	var xp := int(profile.get("account_xp_per_boss" if is_boss else "account_xp_per_enemy"))
	var metrics := {"enemies_defeated": 1}
	if is_boss:
		metrics["bosses_defeated"] = 1
	if equipment_count > 0:
		metrics["equipment_obtained"] = equipment_count
	var result: Dictionary = profile.call("record_gameplay_event", "enemy:" + reward_key, &"boss_victory" if is_boss else &"enemy_defeat", xp, metrics)
	if not bool(result.get("ok", false)):
		push_warning("Evento de perfil não registrado: %s" % str(result.get("reason", "unknown")))
		return false
	return true

func _record_bestiary_defeat(enemy_id: StringName, event_id: String) -> bool:
	var bestiary := get_node_or_null("/root/BestiaryManager")
	if bestiary == null or not bestiary.has_method("record_defeated"):
		return true
	var definition := EnemyContentCatalogScript.get_enemy(enemy_id)
	var region_id := int(definition.region_ids[0]) if definition != null and not definition.region_ids.is_empty() else 0
	return bool(bestiary.call("record_defeated", enemy_id, event_id, region_id))

func _record_player_gameplay_event(event_id: String, source: StringName, xp: int, metrics: Dictionary) -> void:
	var profile := get_node_or_null("/root/PlayerProfile")
	if profile != null and profile.has_method("record_gameplay_event"):
		profile.call("record_gameplay_event", event_id, source, xp, metrics)

func retry_pending_enemy_rewards() -> int:
	var delivered := 0
	for reward_key_variant in _pending_enemy_rewards.keys():
		var reward_key := str(reward_key_variant)
		var pending: Dictionary = _pending_enemy_rewards.get(reward_key, {})
		if pending.is_empty():
			continue
		var result := register_enemy_defeat(
			StringName(pending.get("enemy_id", &"")),
			int(pending.get("wave", 0)),
			reward_key,
			pending.get("participants", []),
			null,
			StringName(pending.get("visual_enemy_id", &""))
		)
		if bool(result.get("accepted", false)):
			delivered += 1
	return delivered

func get_pending_storage_reward_count() -> int:
	return _pending_enemy_rewards.size()

func get_crafting_recipes() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for recipe in ForgeCatalogScript.get_recipes():
		var entry: Dictionary = recipe.duplicate(true)
		var requirements: Variant = entry.get("requirements", [])
		var recipe_id := StringName(entry.get("id", &""))
		var unlocked := bool(_unlocked_recipes.get(recipe_id, false)) or _craft_requirements_met(requirements)
		entry["unlocked"] = unlocked
		result.append(entry)
	return result

func get_forge_statistics() -> Dictionary:
	return _forge_statistics.duplicate(true)

func _is_crafting_recipe_unlocked(recipe: Dictionary) -> bool:
	var recipe_id := StringName(recipe.get("id", &""))
	if bool(_unlocked_recipes.get(recipe_id, false)):
		return true
	return _craft_requirements_met(recipe.get("requirements", []))

func _sync_recipe_unlocks() -> void:
	var changed := false
	for recipe in ForgeCatalogScript.get_recipes():
		var recipe_id := StringName(recipe.get("id", &""))
		if not _unlocked_recipes.has(recipe_id) and _craft_requirements_met(recipe.get("requirements", [])):
			_unlocked_recipes[recipe_id] = true
			changed = true
	if changed:
		_save_economy()

func _craft_requirements_met(requirements: Variant) -> bool:
	if not requirements is Array:
		return false
	for requirement_variant in requirements:
		if not requirement_variant is Dictionary:
			return false
		var requirement: Dictionary = requirement_variant
		var phase_id := StringName(requirement.get("phase_id", &""))
		if not phase_id.is_empty():
			var progression := get_node_or_null("/root/MapProgression")
			if progression == null or StringName(progression.call("get_phase_state", phase_id)) != &"completed":
				return false
		var minimum_level := int(requirement.get("hero_level", 0))
		if minimum_level > 0:
			var maximum_level := 0
			for profile in _hero_roster.call("get_roster"):
				if profile.is_unlocked:
					maximum_level = maxi(maximum_level, int(profile.level))
			if maximum_level < minimum_level:
				return false
	return true

func preview_craft(recipe_id: StringName) -> Dictionary:
	var recipe := ForgeCatalogScript.recipe_for(recipe_id)
	if recipe.is_empty():
		return {"ok": false, "affordable": false, "error": "Receita inexistente."}
	if not _is_crafting_recipe_unlocked(recipe):
		return {"ok": false, "affordable": false, "recipe": recipe, "error": "Requisitos da receita ainda não foram cumpridos."}
	var missing := {}
	var materials: Variant = recipe.get("materials", {})
	if not materials is Dictionary:
		return {"ok": false, "affordable": false, "recipe": recipe, "error": "Receita inválida."}
	for raw_id in materials:
		var material_id := StringName(raw_id)
		var required := int(materials[raw_id])
		if required <= 0 or not ItemCatalogScript.has_item(material_id):
			return {"ok": false, "affordable": false, "recipe": recipe, "error": "Receitas com materiais inválidos estão bloqueadas."}
		if is_item_locked(material_id):
			missing[material_id] = required
			continue
		var owned := get_item_quantity(material_id) + get_reserved_item_quantity(material_id)
		if owned < required:
			missing[material_id] = required - owned
	var available_currency := _currency_balance >= int(recipe.get("currency_cost", 0))
	var output_index := int(recipe.get("template_index", -1))
	if output_index < 0 or output_index >= ItemCatalogScript.TEMPLATES.size():
		return {"ok": false, "affordable": false, "recipe": recipe, "error": "Modelo de equipamento indisponível."}
	var current_phase := &""
	var progression := get_node_or_null("/root/MapProgression")
	if progression != null and progression.has_method("get_current_phase_id"):
		current_phase = StringName(progression.call("get_current_phase_id"))
	var level := _equipment_level_from_phase(current_phase)
	var storage_after_costs := _storage_after_costs(materials)
	var can_store_output := bool(storage_after_costs.get("valid", false)) and _has_slot_for_unique_output(storage_after_costs.get("inventory", {}), storage_after_costs.get("reserve", {}))
	return {
		"ok": true,
		"affordable": missing.is_empty() and available_currency and can_store_output,
		"recipe": recipe,
		"materials_missing": missing,
		"currency_cost": int(recipe.get("currency_cost", 0)),
		"level": level,
		"output_name": str(recipe.get("name", "Equipamento")),
		"error": "Sem espaço para guardar o resultado." if not can_store_output else ("Moedas insuficientes." if not available_currency else ""),
	}

func _equipment_level_from_phase(phase_id: StringName) -> int:
	var parts := String(phase_id).split("-")
	if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
		return ItemCatalogScript.equipment_level((int(parts[0]) - 1) * 10 + int(parts[1]))
	var highest := 1
	for profile in _hero_roster.call("get_roster"):
		if profile.is_unlocked:
			highest = maxi(highest, int(profile.level))
	return ItemCatalogScript.equipment_level(highest)

func _storage_after_costs(costs: Dictionary) -> Dictionary:
	var inventory := _inventory.duplicate(true)
	var reserved := _reserved_inventory.duplicate(true)
	for raw_id in costs:
		var item_id := StringName(raw_id)
		var required := int(costs[raw_id])
		if required <= 0 or is_item_locked(item_id) or get_item_quantity(item_id) + get_reserved_item_quantity(item_id) < required:
			return {"valid": false}
		var from_inventory := mini(required, int(inventory.get(item_id, 0)))
		_set_quantity(inventory, item_id, int(inventory.get(item_id, 0)) - from_inventory)
		var from_reserve := required - from_inventory
		_set_quantity(reserved, item_id, int(reserved.get(item_id, 0)) - from_reserve)
	return {"valid": true, "inventory": inventory, "reserve": reserved}

func _has_slot_for_unique_output(inventory: Dictionary, reserved: Dictionary) -> bool:
	return _used_slots(inventory) < _inventory_capacity or _used_slots(reserved) < _reserve_capacity

func _forge_transaction(operation: Callable) -> Dictionary:
	var saver := get_node_or_null("/root/SaveManager")
	var script_fixture := OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("-s")
	if saver == null or (script_fixture and not OS.get_cmdline_user_args().has("--quality-transactions")):
		return operation.call()
	# Establish an initial economy image even on a brand-new account.
	if not _save_economy():
		return {"ok": false, "error": "save_failed"}
	var paths: PackedStringArray = saver.call("_domain_files")
	var result: Dictionary = saver.call("transaction", "forge", paths, operation)
	if bool(result.get("ok", false)):
		return result.get("result", {}) as Dictionary
	_load_economy()
	for entry in [["PermanentProgressManager", "load_state"], ["CollectionManager", "_load_state"]]:
		var consumer := get_node_or_null("/root/" + String(entry[0]))
		if consumer != null:
			consumer.call(String(entry[1]))
	return {"ok": false, "error": "save_failed"}

func craft_item(recipe_id: StringName) -> Dictionary:
	return _forge_transaction(func() -> Dictionary: return _craft_item(recipe_id))

func _craft_item(recipe_id: StringName) -> Dictionary:
	var preview := preview_craft(recipe_id)
	if not bool(preview.get("ok", false)) or not bool(preview.get("affordable", false)):
		return {"ok": false, "error": str(preview.get("error", "Receita não pode ser fabricada."))}
	var recipe: Dictionary = preview["recipe"]
	var storage: Dictionary = _storage_after_costs(recipe.get("materials", {}))
	if not bool(storage.get("valid", false)):
		return {"ok": false, "error": "Os materiais mudaram; confira a receita novamente."}
	var old_inventory := _inventory.duplicate(true)
	var old_reserve := _reserved_inventory.duplicate(true)
	var old_coins := _currency_balance
	var old_serial := _gear_serial
	var old_missions: Dictionary = _missions.data.duplicate(true)
	var old_forge_statistics := _forge_statistics.duplicate(true)
	var old_unlocked_recipes := _unlocked_recipes.duplicate(true)
	var was_inventory_full := get_inventory_used_slots() >= _inventory_capacity
	_gear_serial += 1
	while ItemCatalogScript.has_item(StringName("gear_%d" % _gear_serial)):
		_gear_serial += 1
	var template: Array = ItemCatalogScript.TEMPLATES[int(recipe["template_index"])]
	var result_id := ItemCatalogScript.generate_reforged(_rng, int(preview["level"]), _gear_serial, template, int(recipe.get("rarity_rank", 0)))
	if result_id == &"":
		_gear_serial = old_serial
		return {"ok": false, "error": "Não foi possível gerar o resultado."}
	ItemCatalogScript.instances[result_id]["name"] = str(recipe.get("name", ItemCatalogScript.instances[result_id]["name"]))
	var inventory: Dictionary = storage["inventory"].duplicate(true)
	var reserved: Dictionary = storage["reserve"].duplicate(true)
	if _used_slots(inventory) < _inventory_capacity:
		inventory[result_id] = 1
	else:
		reserved[result_id] = 1
	_inventory = inventory
	_reserved_inventory = reserved
	_currency_balance -= int(recipe.get("currency_cost", 0))
	_forge_statistics["crafted"] = int(_forge_statistics.get("crafted", 0)) + 1
	_unlocked_recipes[recipe_id] = true
	var mission_changed := _missions.record("crafts", 1, _mission_now())
	if not _save_economy():
		_inventory = old_inventory
		_reserved_inventory = old_reserve
		_currency_balance = old_coins
		_gear_serial = old_serial
		_forge_statistics = old_forge_statistics
		_unlocked_recipes = old_unlocked_recipes
		_missions.restore(old_missions)
		ItemCatalogScript.instances.erase(result_id)
		return {"ok": false, "error": "Falha ao salvar a fabricação."}
	var changed_ids := _string_name_keys(recipe.get("materials", {}))
	changed_ids.append(result_id)
	_publish_storage_changes(changed_ids, was_inventory_full)
	currency_changed.emit(_currency_balance)
	if mission_changed:
		missions_changed.emit()
	forge_operation_completed.emit(result_id, &"craft", [result_id])
	return {"ok": true, "item_id": result_id, "quantity": 1, "destination": &"inventory" if inventory.has(result_id) else &"reserve"}

func preview_disassembly(item_ids: Array) -> Dictionary:
	if item_ids.is_empty():
		return {"ok": false, "error": "Selecione pelo menos um equipamento."}
	var seen := {}
	var returns := {}
	var eligible: Array[StringName] = []
	var protected: Array[StringName] = []
	var next_inventory := _inventory.duplicate(true)
	var next_reserve := _reserved_inventory.duplicate(true)
	for raw_id in item_ids:
		var item_id := StringName(raw_id)
		if seen.has(item_id):
			return {"ok": false, "error": "A seleção contém itens repetidos."}
		seen[item_id] = true
		var item := ItemCatalogScript.get_item(item_id)
		var quantity := get_item_quantity(item_id) + get_reserved_item_quantity(item_id)
		if item == null or item.category != "equipment" or quantity <= 0:
			return {"ok": false, "error": "Um item selecionado não está armazenado."}
		if is_item_locked(item_id) or equipped_count(item_id) > 0:
			protected.append(item_id)
			return {"ok": false, "eligible_ids": eligible, "protected_ids": protected, "returns": returns, "error": "Itens bloqueados ou equipados não podem ser desmontados."}
		eligible.append(item_id)
		var rarity := clampi(int(ItemCatalogScript.instances.get(item_id, {}).get("rarity", 0)), 0, ItemCatalogScript.RARITIES.size() - 1)
		var item_returns: Dictionary = ForgeCatalogScript.provisional_disassembly_returns(rarity, quantity)
		for material_id in item_returns:
			returns[material_id] = int(returns.get(material_id, 0)) + int(item_returns[material_id])
		next_inventory.erase(item_id)
		next_reserve.erase(item_id)
	for material_id_variant in returns:
		var material_id := StringName(material_id_variant)
		var quantity := int(returns[material_id_variant])
		if next_inventory.has(material_id):
			next_inventory[material_id] = int(next_inventory[material_id]) + quantity
		elif next_reserve.has(material_id):
			next_reserve[material_id] = int(next_reserve[material_id]) + quantity
		elif _used_slots(next_inventory) < _inventory_capacity:
			next_inventory[material_id] = quantity
		elif _used_slots(next_reserve) < _reserve_capacity:
			next_reserve[material_id] = quantity
		else:
			return {"ok": false, "eligible_ids": eligible, "protected_ids": protected, "returns": returns, "error": "Não há espaço para guardar os materiais retornados."}
	return {"ok": not eligible.is_empty(), "eligible_ids": eligible, "protected_ids": protected, "returns": returns, "inventory_after": next_inventory, "reserve_after": next_reserve, "removed": eligible.size(), "error": "Seleção vazia." if eligible.is_empty() else ""}

func disassemble_items(item_ids: Array) -> Dictionary:
	return _forge_transaction(func() -> Dictionary: return _disassemble_items(item_ids))

func _disassemble_items(item_ids: Array) -> Dictionary:
	var preview := preview_disassembly(item_ids)
	if not bool(preview.get("ok", false)):
		return {"ok": false, "error": str(preview.get("error", "Seleção inválida."))}
	var old_inventory := _inventory.duplicate(true)
	var old_reserve := _reserved_inventory.duplicate(true)
	var old_locks := _locked_items.duplicate(true)
	var old_gear: Dictionary = {}
	for id in preview["eligible_ids"]:
		if ItemCatalogScript.instances.has(id):
			old_gear[id] = ItemCatalogScript.instances[id].duplicate(true)
	var old_missions: Dictionary = _missions.data.duplicate(true)
	var old_forge_statistics := _forge_statistics.duplicate(true)
	var was_inventory_full := get_inventory_used_slots() >= _inventory_capacity
	_inventory = preview["inventory_after"].duplicate(true)
	_reserved_inventory = preview["reserve_after"].duplicate(true)
	for id in preview["eligible_ids"]:
		_locked_items.erase(id)
		ItemCatalogScript.instances.erase(id)
	_forge_statistics["disassembled"] = int(_forge_statistics.get("disassembled", 0)) + int(preview["removed"])
	var mission_changed := _missions.record("disassemblies", int(preview["removed"]), _mission_now())
	if not _save_economy():
		_inventory = old_inventory
		_reserved_inventory = old_reserve
		_locked_items = old_locks
		_missions.restore(old_missions)
		_forge_statistics = old_forge_statistics
		for id in old_gear:
			ItemCatalogScript.instances[id] = old_gear[id]
		return {"ok": false, "error": "Falha ao salvar a desmontagem."}
	var changed_ids: Array[StringName] = []
	for id in preview["eligible_ids"]:
		changed_ids.append(id)
	changed_ids.append_array(_string_name_keys(preview["returns"]))
	_publish_storage_changes(changed_ids, was_inventory_full)
	if mission_changed:
		missions_changed.emit()
	forge_operation_completed.emit(StringName("disassemble:" + ",".join(PackedStringArray(preview["eligible_ids"]))), &"disassemble", preview["eligible_ids"].duplicate())
	return {"ok": true, "removed": preview["eligible_ids"].duplicate(), "returns": preview["returns"].duplicate(true)}

func get_equipment_owner(item_id: StringName) -> StringName:
	for hero_variant in _equipped:
		for equipped_id in (_equipped[hero_variant] as Dictionary).values():
			if StringName(equipped_id) == item_id:
				return StringName(hero_variant)
	return &""

func preview_equipment_transfer(source_hero_id: StringName, destination_hero_id: StringName, item_id: StringName) -> Dictionary:
	if source_hero_id == destination_hero_id:
		return {"ok": false, "error": "Escolha outro herói para receber o equipamento."}
	var source := _hero_roster.call("get_profile", source_hero_id) as HeroProfile
	var destination := _hero_roster.call("get_profile", destination_hero_id) as HeroProfile
	var source_slots: Dictionary = _equipped.get(source_hero_id, {})
	var destination_slots: Dictionary = _equipped.get(destination_hero_id, {})
	var projection: Dictionary = EquipmentComparisonScript.preview_transfer(source, destination, item_id, source_slots, destination_slots)
	if not bool(projection.get("ok", false)):
		return {"ok": false, "error": str(projection.get("reason", "Transferência indisponível."))}
	if get_item_quantity(item_id) <= 0 or is_item_locked(item_id):
		return {"ok": false, "error": "O equipamento está ausente ou bloqueado."}
	return projection

func transfer_equipment(source_hero_id: StringName, destination_hero_id: StringName, item_id: StringName) -> Dictionary:
	var preview := preview_equipment_transfer(source_hero_id, destination_hero_id, item_id)
	if not bool(preview.get("ok", false)):
		return preview
	var old_equipped := _equipped.duplicate(true)
	var old_missions: Dictionary = _missions.data.duplicate(true)
	var old_forge_statistics := _forge_statistics.duplicate(true)
	var item := ItemCatalogScript.get_item(item_id)
	var source_slots: Dictionary = _equipped[source_hero_id].duplicate(true)
	var destination_slots: Dictionary = _equipped.get(destination_hero_id, {}).duplicate(true)
	source_slots.erase(item.equipment_slot)
	if item.equipment_slot == &"weapon" and ItemCatalogScript.is_two_handed(item_id):
		source_slots.erase(&"offhand")
	var replaced := StringName(destination_slots.get(item.equipment_slot, &""))
	if replaced != &"":
		destination_slots.erase(item.equipment_slot)
	if item.equipment_slot == &"weapon" and ItemCatalogScript.is_two_handed(item_id):
		destination_slots.erase(&"offhand")
	destination_slots[item.equipment_slot] = item_id
	_equipped[source_hero_id] = source_slots
	_equipped[destination_hero_id] = destination_slots
	_forge_statistics["transferred"] = int(_forge_statistics.get("transferred", 0)) + 1
	var mission_changed := _missions.record("transfers", 1, _mission_now())
	if not _save_economy():
		_equipped = old_equipped
		_missions.restore(old_missions)
		_forge_statistics = old_forge_statistics
		_refresh_equipment(source_hero_id)
		_refresh_equipment(destination_hero_id)
		return {"ok": false, "error": "Falha ao salvar a transferência."}
	_refresh_equipment(source_hero_id)
	_refresh_equipment(destination_hero_id)
	equipment_changed.emit(source_hero_id)
	equipment_changed.emit(destination_hero_id)
	if mission_changed:
		missions_changed.emit()
	return {"ok": true, "displaced_item_id": replaced}

func complete_wave(wave_number: int) -> Dictionary:
	var wave_key := "%d:%d" % [_run_id, wave_number]
	if _finalized_waves.has(wave_key) or not _active_wave_open or _active_wave != wave_number:
		return _complete_wave(wave_number)
	var saver := get_node_or_null("/root/SaveManager")
	var script_fixture := OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("-s")
	if saver == null or bool(saver.call("is_transaction_active")) or (script_fixture and not OS.get_cmdline_user_args().has("--quality-transactions")):
		return _complete_wave(wave_number)
	if not _save_economy():
		return {"duplicate": true, "error": "save_failed", "wave": wave_number}
	var previous_finalized := _finalized_waves.duplicate(true)
	var previous_summary := _last_wave_summary.duplicate(true)
	var paths: PackedStringArray = saver.call("_domain_files")
	var result: Dictionary = saver.call("transaction", "wave:" + wave_key, paths, func() -> Dictionary:
		var summary := _complete_wave(wave_number)
		return {"ok": _save_economy(), "summary": summary}
	)
	if bool(result.get("ok", false)):
		return result["result"]["summary"] as Dictionary
	_load_economy()
	_finalized_waves = previous_finalized
	_last_wave_summary = previous_summary
	_active_wave_open = true
	for entry in [["HeroRoster", "_load_roster"], ["PermanentProgressManager", "load_state"], ["CollectionManager", "_load_state"]]:
		var consumer := get_node_or_null("/root/" + String(entry[0]))
		if consumer != null:
			consumer.call(String(entry[1]))
	var bridge := get_node_or_null("/root/Stage6EventBridge")
	if bridge != null:
		bridge.call("resync_after_rollback")
	return {"duplicate": true, "error": "save_failed", "wave": wave_number}

func _complete_wave(wave_number: int) -> Dictionary:
	var wave_key := "%d:%d" % [_run_id, wave_number]
	if _finalized_waves.has(wave_key):
		var previous: Dictionary = _finalized_waves[wave_key].duplicate(true)
		previous["duplicate"] = true
		return previous
	if not _active_wave_open or _active_wave != wave_number:
		return {"duplicate": true, "wave": wave_number}
	var item_summaries: Array[Dictionary] = []
	var item_ids: Array = _wave_items.keys()
	item_ids.sort()
	for item_id_variant in item_ids:
		var item_id := StringName(item_id_variant)
		var item_summary: Dictionary = _wave_items[item_id].duplicate(true)
		item_summary["item_id"] = item_id
		item_summaries.append(item_summary)
	var experience_summaries: Array[Dictionary] = []
	for hero_id in _wave_participants:
		var experience_amount := int(_wave_experience_by_hero.get(hero_id, 0))
		if experience_amount <= 0:
			continue
		var experience_result: Dictionary = _hero_roster.call("award_experience", hero_id, experience_amount)
		var profile := _hero_roster.call("get_profile", hero_id) as HeroProfile
		if profile == null:
			continue
		experience_summaries.append({
			"hero_id": hero_id,
			"display_name": profile.display_name,
			"experience": experience_amount,
			"levels_gained": int(experience_result.get("levels_gained", 0)),
			"level": profile.level,
			"current_experience": profile.experience,
			"experience_to_next_level": profile.experience_needed_for_next_level(),
		})
	var summary := {
		"wave": wave_number,
		"coins": _wave_coin_total,
		"experience_by_hero": experience_summaries,
		"items": item_summaries,
		"duplicate": false,
	}
	_finalized_waves[wave_key] = summary.duplicate(true)
	_last_wave_summary = summary.duplicate(true)
	_active_wave_open = false
	if _random_chests_offered < MAX_RANDOM_CHESTS and _rng.randf() < RANDOM_CHEST_CHANCE:
		_random_chests_offered += 1
		_offer_chest("wave:%d" % wave_number, false)
	wave_summary_ready.emit(summary.duplicate(true))
	return summary

func get_currency_balance() -> int:
	return _currency_balance

func spend_currency(amount: int) -> bool:
	if amount <= 0 or amount > _currency_balance:
		return false
	_currency_balance -= amount
	if not _save_economy():
		_currency_balance += amount
		return false
	currency_changed.emit(_currency_balance)
	return true

func get_inventory() -> Dictionary:
	return _inventory.duplicate(true)

func get_reserved_inventory() -> Dictionary:
	return _reserved_inventory.duplicate(true)

func get_item_quantity(item_id: StringName) -> int:
	return int(_inventory.get(item_id, 0))

func get_reserved_item_quantity(item_id: StringName) -> int:
	return int(_reserved_inventory.get(item_id, 0))

func grant_item(item_id: StringName, quantity: int) -> bool:
	return bool(store_item(item_id, quantity).get("success", false))

func store_item(item_id: StringName, quantity: int) -> Dictionary:
	if quantity <= 0 or not ItemCatalogScript.has_item(item_id):
		return _storage_failure(&"invalid_item")
	var plan := _plan_storage_additions({item_id: quantity})
	if not bool(plan.get("success", false)):
		storage_operation_failed.emit(StringName(plan.get("reason", &"storage_full")))
		return plan
	if not _apply_storage_plan(plan):
		return _storage_failure(&"save_failed")
	return {"success": true, "destination": StringName(plan["destinations"].get(item_id, &"inventory")), "quantity": quantity}

func get_storage_state() -> Dictionary:
	var inventory_used := get_inventory_used_slots()
	var reserve_used := get_reserve_used_slots()
	return {
		"inventory_used": inventory_used,
		"inventory_capacity": _inventory_capacity,
		"inventory_full": inventory_used >= _inventory_capacity,
		"reserve_used": reserve_used,
		"reserve_capacity": _reserve_capacity,
		"reserve_full": reserve_used >= _reserve_capacity,
		"total_stored_slots": inventory_used + reserve_used,
	}

func get_inventory_expansion_catalog() -> Array[Dictionary]:
	return InventoryExpansionCatalogScript.entries()

func get_next_inventory_expansion() -> Dictionary:
	var candidates: Array[Dictionary] = []
	for entry in InventoryExpansionCatalogScript.entries():
		if not entry is Dictionary:
			continue
		var target_capacity: Variant = entry.get("capacity", null)
		var cost: Variant = entry.get("cost", null)
		if not target_capacity is int or not cost is int or int(target_capacity) <= _inventory_capacity or int(target_capacity) > InventoryExpansionCatalogScript.MAX_CAPACITY or int(cost) < 0:
			continue
		candidates.append(entry)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["capacity"]) < int(b["capacity"]))
	return candidates[0].duplicate(true) if not candidates.is_empty() else {}

func expand_inventory_capacity() -> bool:
	var upgrade := get_next_inventory_expansion()
	if upgrade.is_empty():
		storage_operation_failed.emit(&"capacity_maximum")
		return false
	var cost := int(upgrade["cost"])
	if cost > _currency_balance:
		storage_operation_failed.emit(&"insufficient_currency")
		return false
	var was_full := get_inventory_used_slots() >= _inventory_capacity
	var old_currency := _currency_balance
	var old_capacity := _inventory_capacity
	_currency_balance -= cost
	_inventory_capacity = int(upgrade["capacity"])
	if not _save_economy():
		_currency_balance = old_currency
		_inventory_capacity = old_capacity
		storage_operation_failed.emit(&"save_failed")
		return false
	currency_changed.emit(_currency_balance)
	if was_full:
		inventory_full_changed.emit(false)
	storage_changed.emit(get_storage_state())
	return true

func reserve_item(item_id: StringName, quantity: int = -1) -> bool:
	var source_quantity := get_item_quantity(item_id)
	var transfer_quantity := source_quantity if quantity < 0 else quantity
	if source_quantity <= 0 or transfer_quantity <= 0 or transfer_quantity > source_quantity or equipped_count(item_id) > source_quantity - transfer_quantity:
		return _emit_storage_failure(&"invalid_transfer")
	if ItemCatalogScript.instances.has(item_id) and transfer_quantity != 1:
		return _emit_storage_failure(&"unique_equipment_quantity")
	if not _can_add_quantity_to(_reserved_inventory, _reserve_capacity, item_id, transfer_quantity):
		return _emit_storage_failure(&"reserve_full")
	var inventory := _inventory.duplicate(true)
	var reserved := _reserved_inventory.duplicate(true)
	_set_quantity(inventory, item_id, source_quantity - transfer_quantity)
	_set_quantity(reserved, item_id, get_reserved_item_quantity(item_id) + transfer_quantity)
	return _apply_storage_state(inventory, reserved, [item_id])

func withdraw_reserved_item(item_id: StringName, quantity: int = -1) -> bool:
	var source_quantity := get_reserved_item_quantity(item_id)
	var transfer_quantity := source_quantity if quantity < 0 else quantity
	if source_quantity <= 0 or transfer_quantity <= 0 or transfer_quantity > source_quantity:
		return _emit_storage_failure(&"invalid_transfer")
	if ItemCatalogScript.instances.has(item_id) and transfer_quantity != 1:
		return _emit_storage_failure(&"unique_equipment_quantity")
	if not _can_add_quantity_to(_inventory, _inventory_capacity, item_id, transfer_quantity):
		return _emit_storage_failure(&"inventory_full")
	var inventory := _inventory.duplicate(true)
	var reserved := _reserved_inventory.duplicate(true)
	_set_quantity(reserved, item_id, source_quantity - transfer_quantity)
	_set_quantity(inventory, item_id, get_item_quantity(item_id) + transfer_quantity)
	return _apply_storage_state(inventory, reserved, [item_id])

func reserve_items(item_ids: Array) -> bool:
	return _transfer_items_atomically(item_ids, true)

func withdraw_reserved_items(item_ids: Array) -> bool:
	return _transfer_items_atomically(item_ids, false)

func _transfer_items_atomically(item_ids: Array, to_reserve: bool) -> bool:
	if item_ids.is_empty():
		return _emit_storage_failure(&"empty_selection")
	var source := _inventory if to_reserve else _reserved_inventory
	var destination := _reserved_inventory if to_reserve else _inventory
	var destination_capacity := _reserve_capacity if to_reserve else _inventory_capacity
	var source_copy := source.duplicate(true)
	var destination_copy := destination.duplicate(true)
	var changed: Array[StringName] = []
	var seen: Dictionary = {}
	for raw_id in item_ids:
		var item_id := StringName(raw_id)
		if seen.has(item_id) or not ItemCatalogScript.has_item(item_id):
			return _emit_storage_failure(&"invalid_selection")
		seen[item_id] = true
		var quantity := int(source_copy.get(item_id, 0))
		if quantity <= 0 or (to_reserve and equipped_count(item_id) > 0):
			return _emit_storage_failure(&"invalid_transfer")
		if ItemCatalogScript.instances.has(item_id) and quantity != 1:
			return _emit_storage_failure(&"unique_equipment_quantity")
		if not _can_add_quantity_to(destination_copy, destination_capacity, item_id, quantity):
			return _emit_storage_failure(&"reserve_full" if to_reserve else &"inventory_full")
		_set_quantity(source_copy, item_id, 0)
		_set_quantity(destination_copy, item_id, int(destination_copy.get(item_id, 0)) + quantity)
		changed.append(item_id)
	if to_reserve:
		return _apply_storage_state(source_copy, destination_copy, changed)
	else:
		return _apply_storage_state(destination_copy, source_copy, changed)

func get_auto_loot_rules() -> RefCounted:
	return _auto_loot_rules

func save_auto_loot_configuration() -> bool:
	var saved := bool(_auto_loot_rules.call("save_rules"))
	if saved:
		auto_loot_rules_changed.emit()
	return saved

func _evaluate_auto_loot(item_id: StringName) -> Dictionary:
	var definition := ItemCatalogScript.get_item(item_id)
	if definition == null:
		return {"route": &"reject", "matched": false, "reason": "invalid_item"}
	var instance: Dictionary = ItemCatalogScript.instances.get(item_id, {})
	var item_type := "material" if definition.category == "materials" else ("weapon" if definition.equipment_slot == &"weapon" else "equipment")
	var snapshot := {
		"id": item_id,
		"category": definition.category,
		"item_type": item_type,
		"slot": definition.equipment_slot,
		"weapon_family": str(instance.get("hero", "")),
		"material_family": str(instance.get("family", "")),
		"rarity": int(instance.get("rarity", 0)),
		"level": int(instance.get("level", 1)),
	}
	var context := {
		"has_inventory_space": get_inventory_used_slots() < _inventory_capacity,
		"has_reserve_space": get_reserve_used_slots() < _reserve_capacity,
		"destruction_enabled": bool(_auto_loot_rules.get("destruction_enabled")),
	}
	return _auto_loot_router.call("evaluate", snapshot, context)

func preview_auto_loot_route(item_id: StringName) -> StringName:
	var route := StringName(_evaluate_auto_loot(item_id).get("route", &"reject"))
	return route if route in [&"inventory", &"reserve", &"disassembly"] else &"inventory"

func _plan_storage_additions(additions: Dictionary, preferred_destinations: Dictionary = {}) -> Dictionary:
	return StorageService.plan_additions(_inventory, _reserved_inventory, _inventory_capacity, _reserve_capacity, additions, preferred_destinations)

func _apply_storage_plan(plan: Dictionary) -> bool:
	var changed: Array[StringName] = []
	for raw_id in plan["destinations"]:
		changed.append(StringName(raw_id))
	return _apply_storage_state(plan["inventory"], plan["reserve"], changed)

func _apply_storage_state(inventory: Dictionary, reserved: Dictionary, changed_ids: Array[StringName], clear_empty_locks: bool = false) -> bool:
	var was_full := get_inventory_used_slots() >= _inventory_capacity
	var old_inventory := _inventory
	var old_reserved := _reserved_inventory
	var old_locks := _locked_items.duplicate(true)
	_inventory = inventory
	_reserved_inventory = reserved
	if clear_empty_locks:
		for item_id in changed_ids:
			if get_item_quantity(item_id) + get_reserved_item_quantity(item_id) <= 0:
				_locked_items.erase(item_id)
	if not _save_economy():
		_inventory = old_inventory
		_reserved_inventory = old_reserved
		_locked_items = old_locks
		storage_operation_failed.emit(&"save_failed")
		return false
	_publish_storage_changes(changed_ids, was_full)
	if not _pending_enemy_rewards.is_empty():
		call_deferred("retry_pending_enemy_rewards")
	return true

func _publish_storage_changes(changed_ids: Array[StringName], was_full: bool = false) -> void:
	for item_id in changed_ids:
		inventory_changed.emit(item_id, get_item_quantity(item_id))
		reserve_changed.emit(item_id, get_reserved_item_quantity(item_id))
	var is_full := get_inventory_used_slots() >= _inventory_capacity
	if was_full != is_full:
		inventory_full_changed.emit(is_full)
	storage_changed.emit(get_storage_state())

func _string_name_keys(dictionary: Dictionary) -> Array[StringName]:
	return StorageService.string_name_keys(dictionary)

func _used_slots(storage: Dictionary) -> int:
	return StorageService.used_slots(storage)

func _can_add_quantity_to(storage: Dictionary, capacity: int, item_id: StringName, quantity: int) -> bool:
	return StorageService.can_add_quantity_to(storage, capacity, item_id, quantity)

func _set_quantity(storage: Dictionary, item_id: StringName, quantity: int) -> void:
	StorageService.set_quantity(storage, item_id, quantity)

func _storage_failure(reason: StringName) -> Dictionary:
	return StorageService.storage_failure(reason)

func _emit_storage_failure(reason: StringName) -> bool:
	storage_operation_failed.emit(reason)
	return false

func equipped_count(item_id: StringName) -> int:
	var count := 0
	for slots in _equipped.values():
		for equipped_id in (slots as Dictionary).values():
			if StringName(equipped_id) == item_id:
				count += 1
	return count

func get_equipment(hero_id: StringName) -> Dictionary:
	return (_equipped.get(hero_id, {}) as Dictionary).duplicate()

func equip_item(hero_id: StringName, item_id: StringName) -> bool:
	var profile := _hero_roster.call("get_profile", hero_id) as HeroProfile
	var item := ItemCatalogScript.get_item(item_id)
	if profile == null or not profile.is_unlocked or item == null or item.category != "equipment" or item.equipment_slot == &"":
		return false
	if not ItemCatalogScript.compatible_with(item_id, hero_id):
		return false
	var slots: Dictionary = _equipped.get(hero_id, {}).duplicate()
	if StringName(slots.get(item.equipment_slot, &"")) == item_id:
		return true
	if equipped_count(item_id) >= get_item_quantity(item_id):
		return false
	if item.equipment_slot == &"offhand" and ItemCatalogScript.is_two_handed(StringName(slots.get(&"weapon", &""))):
		return false
	if item.equipment_slot == &"weapon" and ItemCatalogScript.is_two_handed(item_id):
		slots.erase(&"offhand")
	slots[item.equipment_slot] = item_id
	_equipped[hero_id] = slots
	_refresh_equipment(hero_id)
	if not _loading_equipment:
		_save_economy()
	equipment_changed.emit(hero_id)
	return true

func unequip_item(hero_id: StringName, slot: StringName) -> bool:
	var profile := _hero_roster.call("get_profile", hero_id) as HeroProfile
	if profile == null or not profile.is_unlocked:
		return false
	var slots: Dictionary = _equipped.get(hero_id, {})
	if not slots.has(slot):
		return false
	slots.erase(slot)
	_refresh_equipment(hero_id)
	_save_economy()
	equipment_changed.emit(hero_id)
	return true

func _refresh_equipment(hero_id: StringName) -> void:
	var profile := _hero_roster.call("get_profile", hero_id) as HeroProfile
	if profile == null:
		return
	var bonuses := {}
	for item_id in (_equipped.get(hero_id, {}) as Dictionary).values():
		var item := ItemCatalogScript.get_item(StringName(item_id))
		if item != null:
			for key in item.modifiers:
				bonuses[key] = float(bonuses.get(key, 0.0)) + float(item.modifiers[key])
	profile.attribute_modifiers["equipment"] = bonuses
	_hero_roster.hero_progress_changed.emit(hero_id)

func get_inventory_capacity() -> int:
	return _inventory_capacity

func get_inventory_used_slots() -> int:
	return _used_slots(_inventory)

func get_reserve_capacity() -> int:
	return _reserve_capacity

func get_reserve_used_slots() -> int:
	return _used_slots(_reserved_inventory)

func is_item_locked(item_id: StringName) -> bool:
	return bool(_locked_items.get(item_id, false))

func set_item_locked(item_id: StringName, is_locked: bool) -> bool:
	if get_item_quantity(item_id) + get_reserved_item_quantity(item_id) <= 0 or not ItemCatalogScript.has_item(item_id):
		return false
	if is_item_locked(item_id) == is_locked:
		return true
	_locked_items[item_id] = is_locked
	_save_economy()
	item_lock_changed.emit(item_id, is_locked)
	return true

func toggle_item_lock(item_id: StringName) -> bool:
	if get_item_quantity(item_id) <= 0:
		return false
	return set_item_locked(item_id, not is_item_locked(item_id))

func discard_item(item_id: StringName, quantity: int = 1) -> bool:
	return _discard_from_storage(item_id, quantity, false)

func discard_reserved_item(item_id: StringName, quantity: int = -1) -> bool:
	var amount := get_reserved_item_quantity(item_id) if quantity < 0 else quantity
	return _discard_from_storage(item_id, amount, true)

func discard_items(item_ids: Array) -> bool:
	return _discard_many_from_storage(item_ids, false)

func discard_reserved_items(item_ids: Array) -> bool:
	return _discard_many_from_storage(item_ids, true)

func _discard_from_storage(item_id: StringName, quantity: int, from_reserve: bool) -> bool:
	var source := _reserved_inventory if from_reserve else _inventory
	var current := int(source.get(item_id, 0))
	if quantity <= 0 or quantity > current or is_item_locked(item_id) or not ItemCatalogScript.has_item(item_id):
		return false
	if not from_reserve and current - quantity < equipped_count(item_id):
		return false
	var inventory := _inventory.duplicate(true)
	var reserved := _reserved_inventory.duplicate(true)
	_set_quantity(reserved if from_reserve else inventory, item_id, current - quantity)
	return _apply_storage_state(inventory, reserved, [item_id], true)

func _discard_many_from_storage(item_ids: Array, from_reserve: bool) -> bool:
	if item_ids.is_empty():
		return false
	var source := _reserved_inventory if from_reserve else _inventory
	var quantities_by_id: Dictionary = {}
	for item_variant in item_ids:
		var item_id := StringName(item_variant)
		var quantity := int(source.get(item_id, 0))
		if quantities_by_id.has(item_id) or quantity <= 0 or is_item_locked(item_id) or not ItemCatalogScript.has_item(item_id):
			return false
		if not from_reserve and equipped_count(item_id) > 0:
			return false
		quantities_by_id[item_id] = quantity
	var inventory := _inventory.duplicate(true)
	var reserved := _reserved_inventory.duplicate(true)
	var changed: Array[StringName] = []
	for raw_id in quantities_by_id:
		var item_id := StringName(raw_id)
		_set_quantity(reserved if from_reserve else inventory, item_id, 0)
		changed.append(item_id)
	return _apply_storage_state(inventory, reserved, changed, true)

# Only called by explicit debug flags; never replaces or deletes existing gear.
func _seed_reforge_test_items() -> void:
	var template: Array = ItemCatalogScript.TEMPLATES[0]
	var count := 0
	for raw_id in _inventory:
		var id := StringName(raw_id)
		if reforge_eligible(id) and ItemCatalogScript.template_for(id) == template:
			if int(ItemCatalogScript.instances[id].get("rarity", -1)) == 2 and "crit" in ItemCatalogScript.secondary_keys(id):
				count += 1
	while count < 3 and get_inventory_used_slots() < INVENTORY_CAPACITY:
		_gear_serial += 1
		while ItemCatalogScript.has_item(StringName("gear_%d" % _gear_serial)):
			_gear_serial += 1
		var id := ItemCatalogScript.generate_reforged(_rng, 10, _gear_serial, template, 2, "crit")
		if id == &"" or not grant_item(id, 1):
			break
		count += 1
	if count < 3:
		print("Reforge test: free inventory slots before relaunching.")

func _seed_enhancement_test_items() -> void:
	_seed_reforge_test_items()
	for material in [&"slime_jelly", &"mushroom_spore"]:
		var missing := maxi(0, 250 - get_item_quantity(material))
		if missing > 0:
			grant_item(material, missing)
	if _currency_balance < 100000:
		_currency_balance = 100000
		_save_economy()
		currency_changed.emit(_currency_balance)

func enhancement_eligible(item_id: StringName) -> bool:
	# Unique generated gear only; equipped and locked gear can be improved in place.
	return get_item_quantity(item_id) == 1 and not ItemCatalogScript.template_for(item_id).is_empty()

func preview_enhancement(item_id: StringName) -> Dictionary:
	if not enhancement_eligible(item_id):
		return {"ok": false, "error": "Selecione um equipamento gerado."}
	var data: Dictionary = ItemCatalogScript.instances[item_id]
	var current := ItemCatalogScript.enhancement(item_id)
	if current >= ItemCatalogScript.MAX_ENHANCEMENT:
		return {"ok": false, "error": "Aprimoramento máximo (+15)."}
	var next := current + 1
	var rarity := clampi(int(data.get("rarity", 0)), 0, 5)
	var cost := 50 * (rarity + 1) * next
	var materials := {&"slime_jelly": next * 2}
	if next >= 6:
		materials[&"mushroom_spore"] = next
	var affordable := _currency_balance >= cost
	for material in materials:
		if is_item_locked(material) or get_item_quantity(material) < int(materials[material]):
			affordable = false
	return {"ok": true, "current": current, "next": next, "cost": cost, "materials": materials, "affordable": affordable, "before": data["modifiers"].duplicate(true), "after": ItemCatalogScript.enhanced_modifiers(item_id, next)}

func enhance_item(item_id: StringName, expected_level: int = -1) -> Dictionary:
	return _forge_transaction(func() -> Dictionary: return _enhance_item(item_id, expected_level))

func _enhance_item(item_id: StringName, expected_level: int = -1) -> Dictionary:
	var preview := preview_enhancement(item_id)
	if not bool(preview.get("ok", false)):
		return preview
	if expected_level >= 0 and int(preview["current"]) != expected_level:
		return {"ok": false, "error": "O equipamento mudou. Confira novamente."}
	if not bool(preview["affordable"]):
		return {"ok": false, "error": "Moedas ou materiais insuficientes ou bloqueados."}
	var previous_data: Dictionary = ItemCatalogScript.instances[item_id].duplicate(true)
	var previous_inventory := _inventory.duplicate(true)
	var previous_coins := _currency_balance
	var materials: Dictionary = preview["materials"]
	ItemCatalogScript.instances[item_id] = ItemCatalogScript.enhanced_data(item_id, int(preview["next"]))
	_currency_balance -= int(preview["cost"])
	for material in materials:
		var remaining := get_item_quantity(material) - int(materials[material])
		if remaining == 0:
			_inventory.erase(material)
		else:
			_inventory[material] = remaining
	var mission_before: Dictionary = _missions.data.duplicate(true)
	var mission_changed: bool = _missions.record("enhancements", 1, _mission_now())
	if not _save_economy():
		_missions.restore(mission_before)
		ItemCatalogScript.instances[item_id] = previous_data
		_inventory = previous_inventory
		_currency_balance = previous_coins
		return {"ok": false, "error": "Falha ao salvar o aprimoramento."}
	for hero_id in _equipped:
		var slots: Dictionary = _equipped[hero_id]
		if item_id in slots.values():
			_refresh_equipment(StringName(hero_id))
			equipment_changed.emit(StringName(hero_id))
	for material in materials:
		inventory_changed.emit(material, get_item_quantity(material))
	inventory_changed.emit(item_id, 1)
	currency_changed.emit(_currency_balance)
	if mission_changed:
		missions_changed.emit()
	forge_operation_completed.emit(StringName("enhance:%s:%d" % [String(item_id), int(preview["next"])]), &"enhance", [item_id])
	return {"ok": true, "item_id": item_id, "enhancement": int(preview["next"])}

# Reforge preview is side-effect free and is revalidated immediately before commit.
func reforge_eligible(item_id: StringName) -> bool:
	return get_item_quantity(item_id) == 1 and not is_item_locked(item_id) and equipped_count(item_id) == 0 and ItemCatalogScript.enhancement(item_id) == 0 and not ItemCatalogScript.template_for(item_id).is_empty()

func preview_reforge(ids: Array, guaranteed: String = "") -> Dictionary:
	if ids.size() != 3:
		return {"ok": false, "error": "Selecione três equipamentos."}
	var seen := {}
	var template: Array = []
	var rank := -1
	var level := 2147483647
	for raw_id in ids:
		var id := StringName(raw_id)
		if seen.has(id) or not reforge_eligible(id):
			return {"ok": false, "error": "Item inválido, equipado, bloqueado, aprimorado ou repetido."}
		seen[id] = true
		var candidate := ItemCatalogScript.template_for(id)
		var data: Dictionary = ItemCatalogScript.instances[id]
		var rarity := int(data.get("rarity", -1))
		if rarity < 0 or rarity >= ItemCatalogScript.RARITIES.size():
			return {"ok": false, "error": "Raridade inválida."}
		if template.is_empty():
			template = candidate
			rank = rarity
		elif candidate != template or rarity != rank:
			return {"ok": false, "error": "Use itens do mesmo tipo e raridade."}
		level = mini(level, maxi(1, int(data.get("level", 1))))
	var options := ItemCatalogScript.guaranteed_options(ids, template, rank, level)
	if not guaranteed.is_empty() and guaranteed not in options:
		return {"ok": false, "error": "O atributo não é elegível nas raridades possíveis."}
	var cost := 100 * (rank + 1)
	return {"ok": true, "template": template, "rank": rank, "level": level, "options": options, "cost": cost, "affordable": _currency_balance >= cost, "chance": float(ItemCatalogScript.UPGRADE_CHANCES[rank])}

func reforge_items(ids: Array, guaranteed: String = "") -> Dictionary:
	return _forge_transaction(func() -> Dictionary: return _reforge_items(ids, guaranteed))

func _reforge_items(ids: Array, guaranteed: String = "") -> Dictionary:
	var preview := preview_reforge(ids, guaranteed)
	if not bool(preview.get("ok", false)):
		return preview
	if not bool(preview["affordable"]):
		return {"ok": false, "error": "Moedas insuficientes."}
	var rank := int(preview["rank"])
	var result_rank := mini(rank + 1, 5) if _rng.randf() < float(preview["chance"]) else rank
	var previous_serial := _gear_serial
	var previous_coins := _currency_balance
	_gear_serial += 1
	while ItemCatalogScript.has_item(StringName("gear_%d" % _gear_serial)):
		_gear_serial += 1
	var result_id := ItemCatalogScript.generate_reforged(_rng, int(preview["level"]), _gear_serial, preview["template"], result_rank, guaranteed)
	if result_id == &"":
		_gear_serial = previous_serial
		return {"ok": false, "error": "Não foi possível gerar o equipamento."}
	for raw_id in ids:
		_inventory.erase(StringName(raw_id))
	_inventory[result_id] = 1
	_currency_balance -= int(preview["cost"])
	# One economy save, before emitting any notifications. Roll back memory on failure.
	var mission_before: Dictionary = _missions.data.duplicate(true)
	var mission_changed: bool = _missions.record("reforges", 1, _mission_now())
	if not _save_economy():
		_missions.restore(mission_before)
		_inventory.erase(result_id)
		ItemCatalogScript.instances.erase(result_id)
		for raw_id in ids:
			_inventory[StringName(raw_id)] = 1
		_currency_balance = previous_coins
		_gear_serial = previous_serial
		return {"ok": false, "error": "Falha ao salvar a reforja."}
	for raw_id in ids:
		var id := StringName(raw_id)
		_locked_items.erase(id)
		ItemCatalogScript.instances.erase(id)
		inventory_changed.emit(id, 0)
	inventory_changed.emit(result_id, 1)
	currency_changed.emit(_currency_balance)
	if mission_changed:
		missions_changed.emit()
	forge_operation_completed.emit(result_id, &"reforge", [result_id])
	return {"ok": true, "item_id": result_id, "upgraded": result_rank > rank, "rarity": result_rank}

# Mission rewards and claim markers share the economy save.
var mission_test_time: int = -1

func _mission_now() -> int:
	return mission_test_time if mission_test_time >= 0 else int(Time.get_unix_time_from_system())

func record_mission_event(metric: String, amount: int = 1) -> void:
	record_mission_events({metric: amount})

func record_mission_events(events: Dictionary) -> bool:
	var previous: Dictionary = _missions.data.duplicate(true)
	var changed := false
	var now := _mission_now()
	for metric_variant in events:
		var amount := int(events[metric_variant])
		if amount > 0:
			changed = _missions.record(str(metric_variant), amount, now) or changed
	if not changed:
		return true
	if not _save_economy():
		_missions.restore(previous)
		return false
	missions_changed.emit()
	return true

func _connect_campaign_progression() -> void:
	var map := get_node_or_null("/root/MapProgression")
	if map == null or not map.has_signal("phase_completed"):
		return
	var callback := Callable(self, "_on_campaign_phase_completed")
	if not map.is_connected("phase_completed", callback):
		map.connect("phase_completed", callback)

func _on_campaign_phase_completed(
	difficulty_id: StringName,
	phase_id: StringName,
	first_clear: bool,
	chapter_complete: bool,
	difficulty_complete: bool
) -> void:
	var parts := String(phase_id).split("-")
	var chapter_id := int(parts[0]) if parts.size() == 2 and parts[0].is_valid_int() else 0
	var phase_reward := {}
	var chapter_reward := {}
	var difficulty_reward := {}
	if first_clear:
		phase_reward = _claim_campaign_reward(
			CampaignRewardCatalogScript.first_clear_key(difficulty_id, phase_id),
			&"first_clear", difficulty_id, phase_id, chapter_id
		)
	if chapter_complete:
		chapter_reward = _claim_campaign_reward(
			CampaignRewardCatalogScript.chapter_clear_key(difficulty_id, chapter_id),
			&"chapter_clear", difficulty_id, phase_id, chapter_id
		)
	if difficulty_complete:
		difficulty_reward = _claim_campaign_reward(
			CampaignRewardCatalogScript.difficulty_clear_key(difficulty_id),
			&"difficulty_clear", difficulty_id, phase_id, chapter_id
		)
	refresh_mission_journey()
	campaign_progress_changed.emit({
		"difficulty_id": difficulty_id,
		"phase_id": phase_id,
		"first_clear": first_clear,
		"chapter_complete": chapter_complete,
		"difficulty_complete": difficulty_complete,
		"phase_reward": phase_reward,
		"chapter_reward": chapter_reward,
		"difficulty_reward": difficulty_reward,
	})

func _claim_campaign_reward(
	receipt_id: String,
	kind: StringName,
	difficulty_id: StringName,
	phase_id: StringName,
	chapter_id: int
) -> Dictionary:
	if _campaign_reward_receipts.has(receipt_id):
		return {"claimed": true, "duplicate": true, "items": {}}
	var reward := CampaignRewardCatalogScript.get_reward(kind, difficulty_id, phase_id, chapter_id)
	if reward.is_empty():
		return {"claimed": false, "disabled": true, "items": {}}
	var coins := int(reward.get("coins", 0))
	var energy := int(reward.get("energy", 0))
	var items: Variant = reward.get("items", {})
	if coins < 0 or energy < 0 or not items is Dictionary or _energy + energy > MAX_ENERGY:
		return {"claimed": false, "error": "invalid_reward"}
	for raw_id in items:
		var id := StringName(raw_id)
		var quantity: Variant = items[raw_id]
		if not ItemCatalogScript.has_item(id) or not quantity is int or quantity <= 0:
			return {"claimed": false, "error": "invalid_reward_item"}
	var storage_plan := _plan_storage_additions(items)
	if not bool(storage_plan.get("success", false)):
		storage_operation_failed.emit(StringName(storage_plan.get("reason", &"storage_full")))
		return {"claimed": false, "error": "storage_full" if bool(storage_plan.get("storage_full", false)) else "invalid_reward_item", "storage_full": bool(storage_plan.get("storage_full", false))}
	var coins_before := _currency_balance
	var energy_before := _energy
	var inventory_before := _inventory.duplicate(true)
	var reserve_before := _reserved_inventory.duplicate(true)
	var next_energy_before := _next_energy_at
	var was_inventory_full := get_inventory_used_slots() >= _inventory_capacity
	_currency_balance += coins
	_energy += energy
	_inventory = storage_plan["inventory"]
	_reserved_inventory = storage_plan["reserve"]
	_campaign_reward_receipts[receipt_id] = true
	if not _save_economy():
		_currency_balance = coins_before
		_energy = energy_before
		_inventory = inventory_before
		_reserved_inventory = reserve_before
		_next_energy_at = next_energy_before
		_campaign_reward_receipts.erase(receipt_id)
		return {"claimed": false, "error": "save_failed"}
	var map := get_node_or_null("/root/MapProgression")
	if map != null and kind == &"first_clear" and map.has_method("mark_first_clear_reward_claimed"):
		map.call("mark_first_clear_reward_claimed", difficulty_id, phase_id)
	_publish_storage_changes(_string_name_keys(items), was_inventory_full)
	if coins > 0:
		currency_changed.emit(_currency_balance)
	if energy > 0:
		energy_changed.emit(_energy)
	return {"claimed": true, "coins": coins, "energy": energy, "items": items.duplicate(true)}

func _on_mission_hero_changed(_hero_id: StringName) -> void:
	if not _loading_equipment:
		refresh_mission_journey()

func refresh_mission_journey() -> void:
	var now := _mission_now()
	var changed: bool = _missions.refresh(now)
	var map := get_node_or_null("/root/MapProgression")
	if map != null:
		var phases := 0
		var chapters := 0
		var difficulties: Array = map.call("get_difficulty_ids") if map.has_method("get_difficulty_ids") else [&"normal"]
		for chapter in map.call("get_chapter_ids"):
			for difficulty_variant in difficulties:
				var difficulty := StringName(difficulty_variant)
				if map.has_method("get_completed_phase_count"):
					phases += int(map.call("get_completed_phase_count", chapter, difficulty))
				else:
					phases += int(map.call("get_completed_phase_count", chapter))
				var state: StringName = StringName(map.call("get_chapter_state", chapter, difficulty)) if map.has_method("get_chapter_state") else StringName(map.call("get_chapter_state", chapter))
				if state == &"completed":
					chapters += 1
		changed = _missions.record_peak("unique_phases", phases, now) or changed
		changed = _missions.record_peak("chapters", chapters, now) or changed
	var highest_level := 0
	var highest_talents := 0
	for profile in _hero_roster.call("get_roster"):
		highest_level = maxi(highest_level, int(profile.level))
		var invested := 0
		for rank in profile.talent_ranks.values():
			invested += int(rank)
		highest_talents = maxi(highest_talents, invested)
	changed = _missions.record_peak("hero_level", highest_level, now) or changed
	changed = _missions.record_peak("talents", highest_talents, now) or changed
	var bonds := get_node_or_null("/root/BondManager")
	if bonds != null:
		var catalog = preload("res://scripts/heroes/bond_catalog.gd")
		var highest_bond := 1
		for key in catalog.DEFINITIONS:
			highest_bond = maxi(highest_bond, catalog.level_for_xp(int(bonds.call("get_xp", key))))
		changed = _missions.record_peak("bond_level", highest_bond, now) or changed
	if changed:
		_save_economy()
		missions_changed.emit()

func _refresh_mission_periods() -> void:
	if _missions.refresh(_mission_now()):
		_save_economy()

func get_missions(category: String) -> Array[Dictionary]:
	_refresh_mission_periods()
	return _missions.entries(category)

func mission_reset_seconds(category: String) -> int:
	_refresh_mission_periods()
	if category == "journey" or category not in MissionCatalog.PERIODS:
		return 0
	return maxi(0, MissionCatalog.reset_at(category, int(_missions.data[category]["key"])) - _mission_now())

func mission_claim_error(id: String) -> String:
	_refresh_mission_periods()
	var entry: Dictionary = _missions.claimable(id)
	if entry.is_empty():
		return "Missão incompleta ou já resgatada."
	if _energy + int(entry["energy"]) > MAX_ENERGY:
		return "Libere espaço na energia para resgatar."
	var storage_plan := _plan_storage_additions(entry["items"])
	if not bool(storage_plan.get("success", false)):
		return "Inventário e reserva cheios. Libere espaço para resgatar."
	return ""

func claim_mission(id: String) -> Dictionary:
	var error := mission_claim_error(id)
	if not error.is_empty():
		return {"ok": false, "error": error}
	var entry: Dictionary = _missions.claimable(id)
	var previous: Dictionary = _missions.data.duplicate(true)
	var storage_plan := _plan_storage_additions(entry["items"])
	if not bool(storage_plan.get("success", false)):
		storage_operation_failed.emit(StringName(storage_plan.get("reason", &"storage_full")))
		return {"ok": false, "error": "Inventário e reserva cheios. Libere espaço para resgatar."}
	var inventory_before := _inventory.duplicate(true)
	var reserve_before := _reserved_inventory.duplicate(true)
	var coins_before := _currency_balance
	var energy_before := _energy
	var timer_before := _next_energy_at
	var was_inventory_full := get_inventory_used_slots() >= _inventory_capacity
	_missions.mark_claimed(entry)
	_currency_balance += int(entry["coins"])
	_energy += int(entry["energy"])
	if _energy >= MAX_ENERGY:
		_next_energy_at = 0
	elif _next_energy_at <= 0:
		_next_energy_at = _energy_now() + ENERGY_REGEN_SECONDS
	_inventory = storage_plan["inventory"]
	_reserved_inventory = storage_plan["reserve"]
	if not _save_economy():
		_missions.restore(previous)
		_inventory = inventory_before
		_reserved_inventory = reserve_before
		_currency_balance = coins_before
		_energy = energy_before
		_next_energy_at = timer_before
		return {"ok": false, "error": "Não foi possível salvar o resgate."}
	_publish_storage_changes(_string_name_keys(entry["items"]), was_inventory_full)
	currency_changed.emit(_currency_balance)
	energy_changed.emit(_energy)
	missions_changed.emit()
	var period_key := int((_missions.data.get(str(entry.get("category", "")), {}) as Dictionary).get("key", 0))
	var mission_metrics := {"missions_completed": 1}
	var mission_equipment_count := 0
	for item_id in entry.get("items", {}):
		var item_definition := ItemCatalogScript.get_item(StringName(item_id))
		if item_definition != null and item_definition.category == "equipment":
			mission_equipment_count += int(entry["items"][item_id])
	if mission_equipment_count > 0:
		mission_metrics["equipment_obtained"] = mission_equipment_count
	var player_profile := get_node_or_null("/root/PlayerProfile")
	var mission_xp := int(player_profile.get("account_xp_per_mission")) if player_profile != null else 0
	_record_player_gameplay_event("mission:%s:%d:%s" % [str(entry.get("category", "")), period_key, id], &"mission_claim", mission_xp, mission_metrics)
	return {"ok": true}

func get_last_wave_summary() -> Dictionary:
	return _last_wave_summary.duplicate(true)

func get_active_wave() -> int:
	return _active_wave if _active_wave_open else 0

func get_active_run_id() -> int:
	return _run_id

func get_processed_enemy_count() -> int:
	return _processed_enemy_rewards.size()

func format_currency(value: int) -> String:
	var digits := str(maxi(0, value))
	var formatted := ""
	for index in range(digits.length()):
		if index > 0 and (digits.length() - index) % 3 == 0:
			formatted += "."
		formatted += digits.substr(index, 1)
	return formatted

func _roll_drop(drop_definition: Dictionary, source: RandomNumberGenerator) -> Dictionary:
	var drop_chance := clampf(float(drop_definition.get("drop_chance_percent", 0.0)), 0.0, 100.0)
	var drop_roll := source.randf_range(0.0, 100.0)
	if drop_roll >= drop_chance:
		return {
			"item_id": StringName(drop_definition.get("item_id", &"")),
			"quantity": 0,
			"critical": false,
		}
	var critical_roll := source.randf_range(0.0, 100.0)
	return resolve_drop_rolls(drop_definition, drop_roll, critical_roll)

func _reset_wave_totals() -> void:
	_wave_coin_total = 0
	_wave_experience_by_hero.clear()
	_wave_items.clear()
	_wave_participants.clear()

const ECONOMY_SAVE_PATH := "user://economy.cfg"
var persistence_test_path := ""

func _economy_persistence_enabled() -> bool:
	return not persistence_test_path.is_empty() or (not OS.get_cmdline_args().has("--script") and not OS.get_cmdline_args().has("-s"))

func _save_economy() -> bool:
	if not _economy_persistence_enabled():
		return true
	var cfg := ConfigFile.new()
	cfg.set_value("economy", "version", 3)
	cfg.set_value("economy", "gear_serial", _gear_serial)
	var owned_gear := {}
	var owned_ids: Dictionary = {}
	for id in _inventory:
		owned_ids[id] = true
	for id in _reserved_inventory:
		owned_ids[id] = true
	for pending_value in _pending_enemy_rewards.values():
		var pending_entry: Dictionary = pending_value
		var pending_reward: Dictionary = pending_entry.get("rewards", {})
		for pending_item_variant in pending_reward.get("items", []):
			var pending_item: Dictionary = pending_item_variant
			var pending_item_id := StringName(pending_item.get("item_id", &""))
			if ItemCatalogScript.instances.has(pending_item_id):
				owned_ids[pending_item_id] = true
	if _pending_victory.get("chest", {}) is Dictionary:
		var victory_chest: Dictionary = _pending_victory.get("chest", {})
		var victory_items: Dictionary = victory_chest.get("items", {})
		for id in victory_items:
			if ItemCatalogScript.instances.has(StringName(id)):
				owned_ids[StringName(id)] = true
	for id in owned_ids:
		if ItemCatalogScript.instances.has(id):
			owned_gear[id] = ItemCatalogScript.instances[id]
	cfg.set_value("economy", "gear_instances", owned_gear)
	cfg.set_value("economy", "coins", _currency_balance)
	cfg.set_value("economy", "energy", _energy)
	cfg.set_value("economy", "next_energy_at", _next_energy_at)
	cfg.set_value("economy", "inventory", _inventory)
	cfg.set_value("economy", "reserve", _reserved_inventory)
	cfg.set_value("economy", "inventory_capacity", _inventory_capacity)
	cfg.set_value("economy", "reserve_capacity", _reserve_capacity)
	cfg.set_value("economy", "locked", _locked_items)
	cfg.set_value("economy", "equipped", _equipped)
	cfg.set_value("economy", "campaign_reward_receipts", _campaign_reward_receipts)
	cfg.set_value("economy", "offline_reward_periods", _offline_reward_periods)
	cfg.set_value("economy", "pending_enemy_rewards", _pending_enemy_rewards)
	cfg.set_value("economy", "pending_victory", _pending_victory)
	# Persist only receipt IDs; reward payloads are not needed for replay
	# prevention and would substantially enlarge every economy write.
	cfg.set_value("economy", "processed_enemy_reward_ids", PackedStringArray(_processed_enemy_rewards.keys()))
	cfg.set_value("economy", "run_id", _run_id)
	cfg.set_value("economy", "finalized_wave_keys", PackedStringArray(_finalized_waves.keys()))
	cfg.set_value("economy", "unlocked_recipes", _unlocked_recipes)
	cfg.set_value("economy", "forge_statistics", _forge_statistics)
	cfg.set_value("missions", "state", _missions.data)
	var target := SavePaths.resolve(ECONOMY_SAVE_PATH) if persistence_test_path.is_empty() else persistence_test_path
	var saver := get_node_or_null("/root/SaveManager")
	var saved: bool = bool(_economy_repository.save_config(cfg, target, saver))
	if not saved:
		push_warning("Economy save failed for %s" % target)
	return saved

func _load_economy() -> void:
	if not _economy_persistence_enabled():
		return
	_offline_reward_periods.clear()
	var target := SavePaths.resolve(ECONOMY_SAVE_PATH) if persistence_test_path.is_empty() else persistence_test_path
	var cfg: ConfigFile = _economy_repository.load_config(target)
	if cfg == null:
		return
	var save_version: Variant = cfg.get_value("economy", "version", 0)
	if save_version not in [1, 2, 3]:
		return
	var coins: Variant = cfg.get_value("economy", "coins", STARTING_CURRENCY)
	var items: Variant = cfg.get_value("economy", "inventory", {})
	var locks: Variant = cfg.get_value("economy", "locked", {})
	var saved_reserve: Variant = cfg.get_value("economy", "reserve", {}) if save_version >= 2 else {}
	var saved_inventory_capacity: Variant = cfg.get_value("economy", "inventory_capacity", INVENTORY_CAPACITY) if save_version >= 2 else INVENTORY_CAPACITY
	var saved_reserve_capacity: Variant = cfg.get_value("economy", "reserve_capacity", RESERVE_CAPACITY) if save_version >= 2 else RESERVE_CAPACITY
	if not coins is int or coins < 0 or not items is Dictionary or not locks is Dictionary or not saved_reserve is Dictionary or not saved_inventory_capacity is int or not saved_reserve_capacity is int:
		return
	var receipts: Variant = cfg.get_value("economy", "campaign_reward_receipts", {})
	if receipts is Dictionary:
		for receipt in receipts:
			if (receipt is String or receipt is StringName) and receipts[receipt] == true:
				_campaign_reward_receipts[str(receipt)] = true
	var processed_offline: Variant = cfg.get_value("economy", "offline_reward_periods", [])
	if processed_offline is Array:
		for raw_period in processed_offline:
			if raw_period is String and not raw_period.is_empty() and not _offline_reward_periods.has(raw_period):
				_offline_reward_periods.append(raw_period)
	while _offline_reward_periods.size() > 100:
		_offline_reward_periods.pop_front()
	_missions.restore(cfg.get_value("missions", "state", {}))
	_missions.refresh(_mission_now())
	_gear_serial = maxi(0, int(cfg.get_value("economy", "gear_serial", 0)))
	var saved_gear: Variant = cfg.get_value("economy", "gear_instances", {})
	if saved_gear is Dictionary:
		for id in saved_gear:
			if str(id).begins_with("gear_") and saved_gear[id] is Dictionary and saved_gear[id].has("name") and saved_gear[id].get("modifiers") is Dictionary:
				ItemCatalogScript.instances[StringName(id)] = saved_gear[id]
				_gear_serial = maxi(_gear_serial, int(str(id).trim_prefix("gear_")))
	var saved_recipes: Variant = cfg.get_value("economy", "unlocked_recipes", {}) if save_version >= 3 else {}
	if saved_recipes is Dictionary:
		for recipe in ForgeCatalogScript.get_recipes():
			var recipe_id := StringName(recipe.get("id", &""))
			if saved_recipes.get(recipe_id, false) == true:
				_unlocked_recipes[recipe_id] = true
	var saved_forge_statistics: Variant = cfg.get_value("economy", "forge_statistics", {}) if save_version >= 3 else {}
	if saved_forge_statistics is Dictionary:
		for statistic in _forge_statistics:
			_forge_statistics[statistic] = maxi(0, int(saved_forge_statistics.get(statistic, 0)))
	var pending_rewards: Variant = cfg.get_value("economy", "pending_enemy_rewards", {}) if save_version >= 2 else {}
	var processed_rewards: Variant = cfg.get_value("economy", "processed_enemy_rewards", {})
	_run_id = maxi(0, int(cfg.get_value("economy", "run_id", 0)))
	_pending_victory.clear()
	_chests.erase("final")
	_final_offered = false
	var saved_victory: Variant = cfg.get_value("economy", "pending_victory", {})
	if saved_victory is Dictionary and saved_victory.get("chest") is Dictionary and saved_victory.has("phase_id") and saved_victory.has("difficulty_id"):
		_pending_victory = saved_victory.duplicate(true)
		_chests["final"] = _pending_victory["chest"].duplicate(true)
		_final_offered = true
	_finalized_waves.clear()
	var wave_keys: Variant = cfg.get_value("economy", "finalized_wave_keys", PackedStringArray())
	if wave_keys is PackedStringArray or wave_keys is Array:
		for key in wave_keys:
			_finalized_waves[str(key)] = {"duplicate": true}
	_processed_enemy_rewards.clear()
	if processed_rewards is Dictionary:
		for receipt in processed_rewards:
			if processed_rewards[receipt] is Dictionary:
				_processed_enemy_rewards[str(receipt)] = processed_rewards[receipt].duplicate(true)
	var receipt_ids: Variant = cfg.get_value("economy", "processed_enemy_reward_ids", PackedStringArray())
	if receipt_ids is PackedStringArray or receipt_ids is Array:
		for receipt in receipt_ids:
			var key := str(receipt)
			if not key.is_empty() and not _processed_enemy_rewards.has(key):
				_processed_enemy_rewards[key] = {"accepted": true, "reward_key": key}
	if pending_rewards is Dictionary:
		for reward_key_variant in pending_rewards:
			var reward_key := str(reward_key_variant)
			var pending_entry: Variant = pending_rewards[reward_key_variant]
			if not pending_entry is Dictionary:
				continue
			var reward_data: Variant = pending_entry.get("rewards", {})
			if not reward_data is Dictionary:
				continue
			var pending_items: Variant = reward_data.get("items", [])
			if not pending_items is Array:
				continue
			var valid_pending := true
			for pending_item_variant in pending_items:
				if not pending_item_variant is Dictionary:
					valid_pending = false
					break
				var pending_item_id := StringName(pending_item_variant.get("item_id", &""))
				var pending_quantity := int(pending_item_variant.get("quantity", 0))
				if not ItemCatalogScript.has_item(pending_item_id) or pending_quantity <= 0:
					valid_pending = false
					break
			if valid_pending:
				_pending_enemy_rewards[reward_key] = pending_entry.duplicate(true)
	var valid := {}
	var valid_reserve := {}
	var valid_locks := {}
	for id in items:
		if not (id is String or id is StringName):
			continue
		var item_id := StringName(id)
		if ItemCatalogScript.has_item(item_id) and items[id] is int and items[id] > 0 and (not ItemCatalogScript.instances.has(item_id) or int(items[id]) == 1):
			valid[item_id] = items[id]
			if locks.get(id, false) == true:
				valid_locks[item_id] = true
	_currency_balance = coins
	_energy = clampi(int(cfg.get_value("economy", "energy", MAX_ENERGY)), 0, MAX_ENERGY)
	_next_energy_at = maxi(0, int(cfg.get_value("economy", "next_energy_at", 0)))
	var migrated := {}
	for old_id in valid.keys():
		var old_item := ItemCatalogScript.get_item(old_id)
		if old_item.category != "equipment" or ItemCatalogScript.instances.has(old_id):
			continue
		var ids: Array[StringName] = []
		for index in range(int(valid[old_id])):
			_gear_serial += 1
			var new_id := StringName("gear_%d" % _gear_serial)
			var data: Dictionary = ItemCatalogScript.ITEM_DEFINITIONS[old_id].duplicate(true)
			data["slot"] = old_item.equipment_slot
			data["rarity"] = 0
			data["level"] = 1
			ItemCatalogScript.instances[new_id] = data
			valid[new_id] = 1
			ids.append(new_id)
			if valid_locks.has(old_id):
				valid_locks[new_id] = true
		migrated[old_id] = ids
		valid.erase(old_id)
		valid_locks.erase(old_id)
	for id in saved_reserve:
		if not (id is String or id is StringName):
			continue
		var item_id := StringName(id)
		var quantity: Variant = saved_reserve[id]
		if ItemCatalogScript.has_item(item_id) and quantity is int and quantity > 0 and (not ItemCatalogScript.instances.has(item_id) or int(quantity) == 1):
			valid_reserve[item_id] = quantity
			if locks.get(id, false) == true:
				valid_locks[item_id] = true
	# Unique generated equipment cannot be duplicated across the two stores.
	for raw_id in valid_reserve.keys():
		var reserved_id := StringName(raw_id)
		if ItemCatalogScript.instances.has(reserved_id) and valid.has(reserved_id):
			valid_reserve.erase(reserved_id)
	_inventory = valid
	_reserved_inventory = valid_reserve
	_inventory_capacity = maxi(INVENTORY_CAPACITY, mini(100000, int(saved_inventory_capacity)))
	_reserve_capacity = maxi(RESERVE_CAPACITY, mini(100000, int(saved_reserve_capacity)))
	# Earlier versions did not cap received drops. Preserve every existing pile rather than lose data.
	_inventory_capacity = maxi(_inventory_capacity, get_inventory_used_slots())
	_reserve_capacity = maxi(_reserve_capacity, get_reserve_used_slots())
	_locked_items = valid_locks
	_equipped.clear()
	var saved_equipment: Variant = cfg.get_value("economy", "equipped", {})
	_loading_equipment = true
	if saved_equipment is Dictionary:
		for raw_hero in saved_equipment:
			if not (raw_hero is String or raw_hero is StringName) or not saved_equipment[raw_hero] is Dictionary:
				continue
			var hero_id := StringName(raw_hero)
			for raw_slot in saved_equipment[raw_hero]:
				var raw_item: Variant = saved_equipment[raw_hero][raw_slot]
				if (raw_item is String or raw_item is StringName) and (raw_slot is String or raw_slot is StringName):
					var restored_id := StringName(raw_item)
					if migrated.has(restored_id):
						var candidates: Array = migrated[restored_id]
						if candidates.is_empty():
							continue
						restored_id = candidates.pop_front()
					var item := ItemCatalogScript.get_item(restored_id)
					if item != null and item.equipment_slot == ItemCatalogScript.canonical_slot(StringName(raw_slot)):
						equip_item(hero_id, item.id)
	_loading_equipment = false
	if save_version < 3 or not migrated.is_empty():
		_save_economy()
	_last_inventory_full = get_inventory_used_slots() >= _inventory_capacity
	storage_changed.emit(get_storage_state())

# Optional clock override for isolated headless simulations.
var simulation_unix_time: int = -1
func _energy_now() -> int:
	return simulation_unix_time if simulation_unix_time >= 0 else int(Time.get_unix_time_from_system())
