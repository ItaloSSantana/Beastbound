extends Node

const ItemCatalog = preload("res://scripts/rewards/item_catalog.gd")
const EnemyCatalog = preload("res://scripts/combat/enemy_content_catalog.gd")
const SavePaths = preload("res://scripts/persistence/save_path_repository.gd")
const DELIVERY_PATH := "user://event_delivery.cfg"

var _known_levels: Dictionary = {}
var _known_talents: Dictionary = {}
var _known_bonds: Dictionary = {}
var _known_items: Dictionary = {}
var _known_equipment: Dictionary = {}
var _known_enemies: Dictionary = {}
var _formation_receipts: Dictionary = {}
var _pending_deliveries: Array[Dictionary] = []
var _delivery_dirty := false
var _session_token := ""
var _event_serial := 0

var _account_initialized := false

func _ready() -> void:
	if OS.get_cmdline_user_args().has("--auth-scoped-dev"):
		var bootstrap := get_node_or_null("/root/AuthBootstrap")
		if bootstrap == null or not bool(bootstrap.call("is_account_prepared")):
			return
	initialize_account_runtime()

func initialize_account_runtime() -> void:
	if _account_initialized:
		return
	_account_initialized = true
	_session_token = "%d-%d" % [Time.get_unix_time_from_system(), Time.get_ticks_usec()]
	_load_deliveries()
	_capture_baselines()
	_connect_events()
	var retry_timer := Timer.new()
	retry_timer.name = "Stage6EventRetry"
	retry_timer.wait_time = 1.0
	retry_timer.autostart = true
	retry_timer.timeout.connect(_retry_pending_deliveries)
	add_child(retry_timer)

func _capture_baselines() -> void:
	var roster := get_node_or_null("/root/HeroRoster")
	if roster != null:
		for profile in roster.call("get_roster"):
			if profile != null:
				_known_levels[String(profile.id)] = int(profile.level)
				_known_talents[String(profile.id)] = profile.talent_ranks.duplicate(true)
	var bonds := get_node_or_null("/root/BondManager")
	if bonds != null:
		for key in preload("res://scripts/heroes/bond_catalog.gd").DEFINITIONS:
			_known_bonds[String(key)] = int(bonds.call("get_xp", String(key)))
	var rewards := get_node_or_null("/root/RewardManager")
	if rewards != null:
		for item_id in _all_item_ids():
			_known_items[String(item_id)] = _item_total(rewards, item_id)
		for profile in roster.call("get_roster") if roster != null else []:
			if profile == null:
				continue
			var hero_id := StringName(profile.id)
			var equipped: Dictionary = rewards.call("get_equipment", hero_id)
			for slot in equipped:
				_known_equipment["%s:%s" % [String(hero_id), str(slot)]] = StringName(equipped[slot])
	var bestiary := get_node_or_null("/root/BestiaryManager")
	if bestiary != null:
		for entry in bestiary.call("get_catalog_entries", &"all"):
			if bool(entry.get("discovered", false)):
				_known_enemies[String(entry.get("enemy_id", &""))] = true

func resync_after_rollback() -> void:
	_known_levels.clear()
	_known_talents.clear()
	_known_bonds.clear()
	_known_items.clear()
	_known_equipment.clear()
	_known_enemies.clear()
	_capture_baselines()

func _connect_events() -> void:
	var rewards := get_node_or_null("/root/RewardManager")
	var roster := get_node_or_null("/root/HeroRoster")
	var bonds := get_node_or_null("/root/BondManager")
	var bestiary := get_node_or_null("/root/BestiaryManager")
	var map := get_node_or_null("/root/MapProgression")
	var game := get_node_or_null("/root/GameManager")
	if rewards != null:
		_connect(rewards, "enemy_rewards_awarded", Callable(self, "_on_enemy_rewards"))
		_connect(rewards, "inventory_changed", Callable(self, "_on_item_changed"))
		_connect(rewards, "reserve_changed", Callable(self, "_on_item_changed"))
		_connect(rewards, "equipment_changed", Callable(self, "_on_equipment_changed"))
		_connect(rewards, "forge_operation_completed", Callable(self, "_on_forge_operation"))
	if roster != null:
		_connect(roster, "recruitment_unlocked", Callable(self, "_on_recruited"))
		_connect(roster, "hero_progress_changed", Callable(self, "_on_hero_progress"))
	if bonds != null:
		_connect(bonds, "bond_changed", Callable(self, "_on_bond_changed"))
	if bestiary != null:
		_connect(bestiary, "state_changed", Callable(self, "_on_bestiary_changed"))
	if map != null:
		_connect(map, "phase_completed", Callable(self, "_on_phase_completed"))
		_connect(map, "difficulty_unlocked", Callable(self, "_on_difficulty_unlocked"))
	if game != null:
		_connect(game, "status_effect_applied", Callable(self, "_on_status_effect_applied"))
		_connect(game, "battle_reset", Callable(self, "_on_battle_reset"))

func _connect(source: Object, signal_name: StringName, callback: Callable) -> void:
	if source.has_signal(signal_name) and not source.is_connected(signal_name, callback):
		source.connect(signal_name, callback)

func _on_enemy_rewards(enemy_id: StringName, rewards: Dictionary) -> void:
	if not bool(rewards.get("accepted", false)):
		return
	var reward_key := str(rewards.get("reward_key", ""))
	if reward_key.is_empty():
		return
	var metrics := {"enemies_defeated": 1}
	var definition := EnemyCatalog.get_enemy(enemy_id)
	if definition != null and definition.role == &"boss":
		metrics["bosses_defeated"] = 1
	_record_goals("enemy_reward:" + reward_key, metrics)

func _on_recruited(hero_id: StringName) -> void:
	var roster := get_node_or_null("/root/HeroRoster")
	if roster == null or not bool(roster.call("is_unlocked", hero_id)):
		return
	var event_id := "hero_recruited:" + String(hero_id)
	_record_goals(event_id, {"heroes_recruited": 1})
	var collections := get_node_or_null("/root/CollectionManager")
	if collections != null:
		if not bool(collections.call("record_hero_recruited", hero_id, event_id)):
			_queue_delivery("CollectionManager", "record_hero_recruited", [hero_id, event_id], event_id + ":collection")

func _on_hero_progress(hero_id: StringName) -> void:
	_process_hero_progress(hero_id)

func _process_hero_progress(hero_id: StringName) -> void:
	var roster := get_node_or_null("/root/HeroRoster")
	if roster == null:
		return
	var profile = roster.call("get_profile", hero_id)
	if profile == null:
		return
	var key := String(hero_id)
	var prior_level := int(_known_levels.get(key, int(profile.level)))
	var prior_ranks: Dictionary = _known_talents.get(key, profile.talent_ranks).duplicate(true)
	var next_level := int(profile.level)
	var next_ranks: Dictionary = profile.talent_ranks.duplicate(true)
	_known_levels[key] = next_level
	_known_talents[key] = next_ranks
	var level_delta := maxi(0, next_level - prior_level)
	var talent_delta := 0
	for talent_id in next_ranks:
		talent_delta += maxi(0, int(next_ranks[talent_id]) - int(prior_ranks.get(talent_id, 0)))
	if level_delta == 0 and talent_delta == 0:
		return
	var metrics := {}
	if level_delta > 0:
		metrics["hero_levels"] = level_delta
	if talent_delta > 0:
		metrics["talents_invested"] = talent_delta
	_record_goals("hero_progress:%s:%d:%s" % [key, next_level, JSON.stringify(next_ranks)], metrics)

func _on_battle_reset(party: Array) -> void:
	var ids: Array[String] = []
	for value in party:
		var unit := value as CombatantData
		if unit != null:
			ids.append(String(unit.id))
	ids.sort()
	if ids.is_empty():
		return
	var signature := ",".join(PackedStringArray(ids))
	if _formation_receipts.has(signature):
		return
	_formation_receipts[signature] = true
	_record_goals("formation:" + signature, {"formations_used": 1})

func _on_bond_changed(bond_key: String) -> void:
	var bonds := get_node_or_null("/root/BondManager")
	var collections := get_node_or_null("/root/CollectionManager")
	if bonds == null:
		return
	var xp := int(bonds.call("get_xp", bond_key))
	var previous := int(_known_bonds.get(bond_key, 0))
	_known_bonds[bond_key] = xp
	if previous > 0 or xp <= 0:
		return
	var event_id := "bond_developed:" + bond_key
	_record_goals(event_id, {"bonds_developed": 1})
	if collections != null:
		if not bool(collections.call("record_bond_progress", StringName(bond_key), event_id)):
			_queue_delivery("CollectionManager", "record_bond_progress", [StringName(bond_key), event_id], event_id + ":collection")

func _on_phase_completed(difficulty_id: StringName, phase_id: StringName, _first_clear: bool, chapter_complete: bool, difficulty_complete: bool) -> void:
	var rewards := get_node_or_null("/root/RewardManager")
	var run_id := int(rewards.call("get_active_run_id")) if rewards != null and rewards.has_method("get_active_run_id") else 0
	var event_id := "phase:%s:%s:run:%d" % [String(difficulty_id), String(phase_id), run_id]
	var metrics := {"phases_won": 1}
	if chapter_complete:
		metrics["regions_completed"] = 1
	if difficulty_complete:
		metrics["campaigns_completed"] = 1
	_record_goals(event_id, metrics)

func _on_difficulty_unlocked(difficulty_id: StringName) -> void:
	_record_goals("difficulty_unlocked:" + String(difficulty_id), {"difficulties_unlocked": 1})

func _on_status_effect_applied(source_id: StringName, target_id: StringName, effect_id: StringName, _positive: bool) -> void:
	_event_serial += 1
	var event_id := "effect:%s:%s:%s:%s:%d" % [_session_token, String(source_id), String(target_id), String(effect_id), _event_serial]
	_record_goals(event_id, {"effects_applied": 1})

func _on_bestiary_changed() -> void:
	var bestiary := get_node_or_null("/root/BestiaryManager")
	if bestiary == null:
		return
	for entry in bestiary.call("get_catalog_entries", &"all"):
		if not bool(entry.get("discovered", false)):
			continue
		var id := String(entry.get("enemy_id", &""))
		if id.is_empty() or _known_enemies.has(id):
			continue
		_known_enemies[id] = true
		_record_goals("bestiary_discovered:" + id, {"bestiary_entries_discovered": 1})

func _on_item_changed(item_id: StringName, _quantity: int) -> void:
	call_deferred("_record_item_delta", item_id)

func _on_equipment_changed(hero_id: StringName) -> void:
	call_deferred("_record_equipment_change", hero_id)

func _record_equipment_change(hero_id: StringName) -> void:
	var rewards := get_node_or_null("/root/RewardManager")
	if rewards == null:
		return
	var equipped: Dictionary = rewards.call("get_equipment", hero_id)
	var slots: Dictionary = {}
	for slot in equipped:
		slots[String(slot)] = StringName(equipped[slot])
	var prior_keys: Array[String] = []
	var prefix := String(hero_id) + ":"
	for key in _known_equipment:
		if String(key).begins_with(prefix):
			prior_keys.append(String(key))
	for key in prior_keys:
		var slot := String(key).substr(prefix.length())
		var prior := StringName(_known_equipment[key])
		var current := StringName(slots.get(slot, &""))
		if prior == current:
			continue
		_known_equipment.erase(key)
		if current != &"":
			_known_equipment[key] = current
			_event_serial += 1
			_record_goals("equipment_equipped:%s:%s:%s:%d" % [String(hero_id), slot, String(current), _event_serial], {"equipment_equipped": 1})
	for raw_slot in slots:
		var key := "%s:%s" % [String(hero_id), raw_slot]
		if _known_equipment.has(key):
			continue
		var current := StringName(slots[raw_slot])
		if current == &"":
			continue
		_known_equipment[key] = current
		_event_serial += 1
		_record_goals("equipment_equipped:%s:%s:%s:%d" % [String(hero_id), raw_slot, String(current), _event_serial], {"equipment_equipped": 1})
	for id in _all_item_ids():
		_record_item_delta(id)

func _record_item_delta(item_id: StringName) -> void:
	var rewards := get_node_or_null("/root/RewardManager")
	if rewards == null:
		return
	var total := _item_total(rewards, item_id)
	var previous := int(_known_items.get(String(item_id), total))
	_known_items[String(item_id)] = total
	var delta := total - previous
	if delta <= 0:
		return
	var collections := get_node_or_null("/root/CollectionManager")
	_event_serial += 1
	var event_id := "item_obtained:%s:%s:%d" % [_session_token, String(item_id), _event_serial]
	var item := ItemCatalog.get_item(item_id)
	if collections != null and item != null:
		# CollectionManager maps rolled gear to one stable template-family entry.
		var category := &"equipment" if item.category == "equipment" else &"materials"
		if not bool(collections.call("record_item_obtained", item_id, delta, event_id)):
			_queue_delivery("CollectionManager", "record_item_obtained", [item_id, delta, event_id], event_id + ":collection")
	var item_data := ItemCatalog.get_item(item_id)
	if item_data != null and item_data.category == "equipment":
		var metrics := {"equipment_obtained": delta}
		var data: Dictionary = ItemCatalog.instances.get(item_id, {})
		var rarity := clampi(int(data.get("rarity", 0)), 0, ItemCatalog.RARITIES.size() - 1)
		metrics["equipment_rarity_%d" % rarity] = delta
		_record_goals(event_id + ":goal", metrics)

func _on_forge_operation(operation_id: StringName, kind: StringName, _items: Array) -> void:
	# The legacy signal's operation_id is sometimes the crafted item ID, so it
	# repeats across legitimate crafts. Receipt identity is per confirmed signal.
	_event_serial += 1
	var metrics := {"forge_operations": 1}
	if kind == &"enhance":
		metrics["equipment_enhancements"] = 1
	_record_goals("forge:%s:%s:%s:%d" % [_session_token, String(kind), String(operation_id), _event_serial], metrics)

func _item_total(rewards: Node, item_id: StringName) -> int:
	return int(rewards.call("get_item_quantity", item_id)) + int(rewards.call("get_reserved_item_quantity", item_id)) + int(rewards.call("equipped_count", item_id))

func _all_item_ids() -> Array[StringName]:
	var result := ItemCatalog.get_item_ids()
	for raw_id in ItemCatalog.instances:
		var id := StringName(raw_id)
		if not result.has(id):
			result.append(id)
	return result

func _record_goals(event_id: String, metrics: Dictionary) -> void:
	var goals := get_node_or_null("/root/PermanentProgressManager")
	if goals != null:
		var result: Dictionary = goals.call("record_event", event_id, metrics)
		if not bool(result.get("ok", false)):
			_queue_delivery("PermanentProgressManager", "record_event", [event_id, metrics.duplicate(true)], event_id + ":goal")

func _queue_delivery(target_name: String, method_name: String, arguments: Array, receipt: String) -> void:
	var saver := get_node_or_null("/root/SaveManager")
	if saver != null and bool(saver.call("is_transaction_active")):
		saver.call("fail_current_transaction")
		return
	for delivery in _pending_deliveries:
		if String(delivery.get("receipt", "")) == receipt:
			return
	_pending_deliveries.append({"target": target_name, "method": method_name, "arguments": arguments.duplicate(true), "receipt": receipt})
	_delivery_dirty = true
	_save_deliveries()

func _load_deliveries() -> void:
	var cfg := ConfigFile.new()
	var path := SavePaths.resolve(DELIVERY_PATH)
	if not FileAccess.file_exists(path):
		return
	if cfg.load(path) != OK:
		push_error("Event delivery queue could not be loaded: " + path)
		return
	var entries: Variant = cfg.get_value("queue", "entries", [])
	if entries is Array:
		for entry in entries:
			if entry is Dictionary and _valid_delivery(entry):
				_pending_deliveries.append(entry)

func _valid_delivery(entry: Dictionary) -> bool:
	var target := String(entry.get("target", ""))
	var method := String(entry.get("method", ""))
	var args: Variant = entry.get("arguments")
	return ((target == "PermanentProgressManager" and method == "record_event")
		or (target == "CollectionManager" and method in ["record_item_obtained", "record_hero_recruited", "record_bond_progress"])) and args is Array and not String(entry.get("receipt", "")).is_empty()

func _save_deliveries() -> bool:
	var saves := get_node_or_null("/root/SaveManager")
	if saves == null:
		return false
	var cfg := ConfigFile.new()
	cfg.set_value("queue", "entries", _pending_deliveries)
	if not bool(saves.call("save_config_atomic", cfg, SavePaths.resolve(DELIVERY_PATH))):
		return false
	_delivery_dirty = false
	return true

func _retry_pending_deliveries() -> void:
	# Do not deliver an unpersisted queue: a restart must be able to retry it.
	if _delivery_dirty and not _save_deliveries():
		return
	for index in range(_pending_deliveries.size() - 1, -1, -1):
		var delivery: Dictionary = _pending_deliveries[index]
		var target := get_node_or_null("/root/" + String(delivery.get("target", "")))
		if target == null or not target.has_method(StringName(delivery.get("method", ""))):
			continue
		var result: Variant = target.callv(StringName(delivery["method"]), delivery.get("arguments", []))
		var delivered := bool(result.get("ok", false)) if result is Dictionary else bool(result)
		if delivered:
			_pending_deliveries.remove_at(index)
			_delivery_dirty = true
	if _delivery_dirty:
		_save_deliveries()
