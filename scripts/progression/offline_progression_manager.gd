extends Node

const SavePaths = preload("res://scripts/persistence/save_path_repository.gd")

## Offline rewards are estimated only from successful live phase runs made by
## the same team configuration. No combat scene or per-frame simulation runs here.
signal pending_report_changed(report: Dictionary)
signal report_claimed(report: Dictionary)

const MAX_OFFLINE_SECONDS := 8 * 60 * 60
const MIN_REPORT_SECONDS := 30
const MAX_PERFORMANCE_SAMPLES := 30
const SAVE_PATH := "user://offline_progression.cfg"
const EnemyCatalogScript = preload("res://scripts/combat/enemy_catalog.gd")
const BondCatalog = preload("res://scripts/heroes/bond_catalog.gd")
const ItemCatalogScript = preload("res://scripts/rewards/item_catalog.gd")
const EnemyRewardCatalogScript = preload("res://scripts/rewards/enemy_reward_catalog.gd")

@export_range(1, 48, 1) var max_offline_hours := 8
var persistence_test_path := ""
var _state: Dictionary = {}
var _game_manager: Node
var _hero_roster: Node
var _reward_manager: Node
var _map_progression: Node
var _bond_manager: Node
var _attempt_started_msec := 0
var _background_started_msec := 0
var _backgrounded := false
var _was_paused_before_background := false
var _initialized := false
var last_clock_anomaly := ""
var simulation_unix_time := -1
var simulation_ticks_msec := -1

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
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _running_as_script() and not OS.get_cmdline_user_args().has("--offline-test"):
		return
	call_deferred("_initialize_after_autoloads")

func _initialize_after_autoloads() -> void:
	if _initialized:
		return
	_initialized = true
	_game_manager = get_node_or_null("/root/GameManager")
	_hero_roster = get_node_or_null("/root/HeroRoster")
	_reward_manager = get_node_or_null("/root/RewardManager")
	_map_progression = get_node_or_null("/root/MapProgression")
	_bond_manager = get_node_or_null("/root/BondManager")
	_load_state()
	_connect_combat_events()
	_attempt_started_msec = _ticks_msec()
	if _state.is_empty():
		_state = _new_state()
		_save_state()
		return
	if not _state.get("pending_report", {}).is_empty():
		var pending: Dictionary = _state["pending_report"]
		_restore_safe_checkpoint(pending.get("battle_checkpoint", {}))
		_game_manager.call("set_paused", true)
		pending_report_changed.emit(get_pending_report())
	elif bool(_state.get("awaiting_return", false)):
		var checkpoint: Dictionary = _state.get("checkpoint", {})
		var checkpoint_restored := _restore_safe_checkpoint(checkpoint)
		_process_return(int(_state.get("checkpoint_utc", 0)), _now_utc(), checkpoint)
		if _game_manager != null and get_pending_report().is_empty():
			_game_manager.call("set_paused", bool(checkpoint.get("was_paused", true)) or not checkpoint_restored)
	else:
		_state["session_id"] = _new_session_id()
		_save_state()

func _running_as_script() -> bool:
	return OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("-s")

func _save_target() -> String:
	return SavePaths.resolve(SAVE_PATH) if persistence_test_path.is_empty() else persistence_test_path

func _new_state() -> Dictionary:
	return {
		"version": 1,
		"session_id": _new_session_id(),
		"awaiting_return": false,
		"checkpoint_utc": 0,
		"checkpoint": {},
		"pending_report": {},
		"samples": [],
		"processed_periods": [],
		"last_clock_anomaly": "",
	}

func _new_session_id() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return "%d-%d" % [_now_utc(), rng.randi()]

func _load_state() -> void:
	var config := ConfigFile.new()
	if config.load(_save_target()) != OK:
		_state = {}
		return
	var raw: Variant = config.get_value("offline", "state", {})
	if not raw is Dictionary or int(raw.get("version", 0)) != 1:
		_state = {}
		return
	_state = raw.duplicate(true)
	if not _state.get("samples", []) is Array or not _state.get("processed_periods", []) is Array or not _state.get("pending_report", {}) is Dictionary:
		_state = {}

func _save_state() -> bool:
	if _state.is_empty():
		return false
	var config := ConfigFile.new()
	config.set_value("offline", "state", _state)
	var saver := get_node_or_null("/root/SaveManager")
	return bool(saver.call("save_config_atomic", config, _save_target())) if saver != null else config.save(_save_target()) == OK

func _connect_combat_events() -> void:
	if _game_manager == null:
		return
	var victory_callback := Callable(self, "_on_battle_ended")
	var defeat_callback := Callable(self, "_on_automatic_restart")
	var reset_callback := Callable(self, "_on_battle_reset")
	if _game_manager.has_signal("battle_ended") and not _game_manager.is_connected("battle_ended", victory_callback):
		_game_manager.connect("battle_ended", victory_callback)
	if _game_manager.has_signal("automatic_restart_started") and not _game_manager.is_connected("automatic_restart_started", defeat_callback):
		_game_manager.connect("automatic_restart_started", defeat_callback)
	if _game_manager.has_signal("battle_reset") and not _game_manager.is_connected("battle_reset", reset_callback):
		_game_manager.connect("battle_reset", reset_callback)

func _on_battle_ended(victory: bool, _wave: int) -> void:
	_record_attempt(victory)

func _on_automatic_restart(reason: StringName) -> void:
	# The same signal also marks a successful phase advance/repeat. Only the
	# explicit defeat reason is a failed performance sample.
	if reason == &"defeat":
		_record_attempt(false)

func _on_battle_reset(_party: Array) -> void:
	_attempt_started_msec = _ticks_msec()

func _record_attempt(victory: bool) -> void:
	if _game_manager == null or _hero_roster == null or _state.is_empty():
		return
	var duration := maxf(0.0, float(_ticks_msec() - _attempt_started_msec) / 1000.0)
	var phase_id := StringName(_game_manager.call("get_active_phase_id"))
	var difficulty_id := StringName(_game_manager.call("get_active_difficulty_id"))
	var team_ids: Array[StringName] = _game_manager.call("get_active_team_ids")
	var signature := _team_signature(team_ids)
	var sample := {
		"phase_id": String(phase_id),
		"difficulty_id": String(difficulty_id),
		"signature": signature,
		"duration_seconds": maxf(1.0, duration),
		"victory": victory,
		"at_utc": _now_utc(),
	}
	var samples: Array = _state.get("samples", [])
	samples.append(sample)
	while samples.size() > MAX_PERFORMANCE_SAMPLES:
		samples.pop_front()
	_state["samples"] = samples
	_attempt_started_msec = _ticks_msec()
	_save_state()

func _team_snapshot(team_ids: Array[StringName]) -> Array[Dictionary]:
	var snapshot: Array[Dictionary] = []
	for hero_id in team_ids:
		var profile: Variant = _hero_roster.call("get_profile", hero_id)
		if profile == null:
			continue
		var equipment: Dictionary = _reward_manager.call("get_equipment", hero_id) if _reward_manager != null else {}
		snapshot.append({
			"id": String(hero_id),
			"level": int(profile.level),
			"experience": int(profile.experience),
			"talents": profile.talent_ranks.duplicate(true),
			"skills": profile.equipped_skills.duplicate(),
			"skill_modes": profile.skill_modes.duplicate(true),
			"equipment": equipment.duplicate(true),
			"attribute_modifiers": profile.attribute_modifiers.duplicate(true),
		})
	return snapshot

func _team_signature(team_ids: Array[StringName]) -> String:
	var stable_team: Array[Dictionary] = _team_snapshot(team_ids)
	var equipment_instances: Dictionary = {}
	for member in stable_team:
		# Accumulated XP does not change combat strength until a level-up. Keep
		# samples usable across ordinary XP awards, but invalidate on level changes.
		member.erase("experience")
		for item_variant in (member.get("equipment", {}) as Dictionary).values():
			var item_id := StringName(item_variant)
			if ItemCatalogScript.instances.has(item_id):
				equipment_instances[String(item_id)] = ItemCatalogScript.instances[item_id].duplicate(true)
	var data := {"team": stable_team}
	data["equipment_instances"] = equipment_instances
	if _reward_manager != null and _reward_manager.has_method("get_auto_loot_rules"):
		var rules: Variant = _reward_manager.call("get_auto_loot_rules")
		if rules != null:
			data["loot_rules"] = rules.call("get_rules")
			data["loot_destruction"] = bool(rules.get("destruction_enabled"))
	var bond_key := BondCatalog.pair_key(team_ids[0], team_ids[1]) if team_ids.size() == 2 else ""
	data["bond_key"] = bond_key
	data["bond_level"] = BondCatalog.level_for_xp(int(_bond_manager.call("get_xp", bond_key))) if _bond_manager != null and not bond_key.is_empty() else 0
	return _sha256(JSON.stringify(data))

func _restore_safe_checkpoint(checkpoint: Dictionary) -> bool:
	if _game_manager == null:
		return false
	var was_active := bool(checkpoint.get("battle_active", false))
	var restored := false
	if was_active:
		var expected: Array[StringName] = []
		for hero_id in checkpoint.get("team_ids", []):
			expected.append(StringName(hero_id))
		var selected: Array[StringName] = _hero_roster.call("get_team_ids") if _hero_roster != null else []
		if expected == selected:
			restored = bool(_game_manager.call("restore_safe_checkpoint", checkpoint))
		if not restored:
			push_warning("OfflineProgression: checkpoint de combate ignorado; fase ou equipe não pode ser restaurada com segurança.")
	else:
		restored = true
	if not restored:
		_game_manager.call("set_paused", true)
	return restored

func _capture_checkpoint() -> Dictionary:
	var difficulty := StringName(_game_manager.call("get_active_difficulty_id")) if _game_manager != null else StringName(_map_progression.call("get_active_difficulty"))
	var phase_id := StringName(_game_manager.call("get_active_phase_id")) if _game_manager != null else StringName(_map_progression.call("get_current_phase_id_for", difficulty))
	var team_ids: Array[StringName] = _game_manager.call("get_active_team_ids") if _game_manager != null and bool(_game_manager.call("is_battle_active")) else (_hero_roster.call("get_team_ids") if _hero_roster != null else [])
	var repeat_enabled := bool(_game_manager.call("is_repeat_enabled")) if _game_manager != null else false
	var was_paused := bool(_game_manager.call("is_paused")) if _game_manager != null else true
	var auto_loot: Dictionary = {}
	if _reward_manager != null:
		var rules: Variant = _reward_manager.call("get_auto_loot_rules")
		if rules != null:
			auto_loot = {"rules": rules.call("get_rules"), "destruction_enabled": bool(rules.get("destruction_enabled"))}
	return {
		"difficulty_id": String(difficulty),
		"phase_id": String(phase_id),
		"team_ids": team_ids.map(func(id: StringName) -> String: return String(id)),
		"team_snapshot": _team_snapshot(team_ids),
		"team_signature": _team_signature(team_ids),
		"repeat_enabled": repeat_enabled,
		"was_paused": was_paused,
		"battle_active": bool(_game_manager.call("is_battle_active")) if _game_manager != null else false,
		"active_wave": int(_game_manager.call("get_current_wave")) if _game_manager != null else 0,
		"battle_status": String(_game_manager.call("get_battle_status")) if _game_manager != null else "",
		"energy": int(_reward_manager.call("get_energy")) if _reward_manager != null else 0,
		"auto_loot": auto_loot,
		"captured_at_utc": _now_utc(),
	}

func handle_background() -> void:
	if _backgrounded or _state.is_empty():
		return
	_backgrounded = true
	_background_started_msec = _ticks_msec()
	_was_paused_before_background = bool(_game_manager.call("is_paused")) if _game_manager != null else true
	_state["checkpoint"] = _capture_checkpoint()
	_state["checkpoint_utc"] = _now_utc()
	_state["awaiting_return"] = true
	_state["session_id"] = _state.get("session_id", _new_session_id())
	_save_state()
	if _game_manager != null and not _was_paused_before_background:
		_game_manager.call("set_paused", true)
	var saver := get_node_or_null("/root/SaveManager")
	if saver != null:
		saver.call("flush_backups")

func handle_foreground() -> void:
	if not _backgrounded:
		if _state.is_empty() or not bool(_state.get("awaiting_return", false)):
			return
		_backgrounded = true
		_was_paused_before_background = bool(_state.get("checkpoint", {}).get("was_paused", true))
		_background_started_msec = _ticks_msec()
	if not bool(_state.get("awaiting_return", false)):
		return
	var checkpoint: Dictionary = _state.get("checkpoint", {})
	_process_return(int(_state.get("checkpoint_utc", 0)), _now_utc(), checkpoint)
	var suspended_ms := maxi(0, _ticks_msec() - _background_started_msec)
	_attempt_started_msec += suspended_ms
	_backgrounded = false
	if get_pending_report().is_empty() and _game_manager != null and not _was_paused_before_background:
		_game_manager.call("set_paused", false)

func handle_shutdown() -> bool:
	if not _initialized or _state.is_empty():
		return false
	if not _backgrounded:
		handle_background()
	# Retry a failed checkpoint write rather than silently losing progress.
	if not _save_state():
		return false
	var saver := get_node_or_null("/root/SaveManager")
	return saver != null and bool(saver.call("flush_backups"))

func _process_return(start_utc: int, end_utc: int, checkpoint: Dictionary) -> void:
	_state["awaiting_return"] = false
	_state["session_id"] = _new_session_id()
	_state["resume_after_return"] = not bool(checkpoint.get("was_paused", false))
	_state["checkpoint_utc"] = end_utc
	_state["checkpoint"] = _capture_checkpoint()
	last_clock_anomaly = ""
	var raw_elapsed := end_utc - start_utc
	var elapsed := maxi(0, raw_elapsed)
	if raw_elapsed < 0:
		last_clock_anomaly = "clock_moved_backwards"
	_state["last_clock_anomaly"] = last_clock_anomaly
	if elapsed > max_offline_hours * 3600:
		elapsed = max_offline_hours * 3600
	if elapsed < MIN_REPORT_SECONDS or last_clock_anomaly != "" or not _state.get("pending_report", {}).is_empty():
		_save_state()
		return
	# Energy uses the existing UTC regeneration schedule; refresh it at the return
	# timestamp before reporting the actual recovered amount.
	if _reward_manager != null:
		_reward_manager.call("refresh_energy", end_utc)
	var report := _calculate_report(elapsed, checkpoint, start_utc, end_utc)
	if report.is_empty():
		_save_state()
		return
	_state["pending_report"] = report
	_save_state()
	pending_report_changed.emit(get_pending_report())

func _eligible_phase(checkpoint: Dictionary) -> Dictionary:
	if _map_progression == null:
		return {}
	var difficulty := StringName(checkpoint.get("difficulty_id", _map_progression.call("get_active_difficulty")))
	if not _map_progression.call("is_difficulty_unlocked", difficulty):
		return {}
	var selected := StringName(checkpoint.get("phase_id", ""))
	var phase_id := selected if not selected.is_empty() and bool(_map_progression.call("is_phase_completed", difficulty, selected)) else StringName(_map_progression.call("get_last_completed_phase_id", difficulty))
	if phase_id.is_empty() or not bool(_map_progression.call("is_phase_completed", difficulty, phase_id)):
		return {}
	var phase: Variant = _map_progression.call("get_phase", phase_id)
	return {"difficulty_id": difficulty, "phase_id": phase_id, "phase": phase} if phase != null else {}

func _matching_samples(phase_id: StringName, difficulty: StringName, signature: String) -> Array[Dictionary]:
	var matches: Array[Dictionary] = []
	for value in _state.get("samples", []):
		if not value is Dictionary:
			continue
		if StringName(value.get("phase_id", "")) == phase_id and StringName(value.get("difficulty_id", "")) == difficulty and str(value.get("signature", "")) == signature:
			matches.append(value)
	return matches

func _calculate_report(elapsed: int, checkpoint: Dictionary, start_utc: int, end_utc: int) -> Dictionary:
	var eligible := _eligible_phase(checkpoint)
	if eligible.is_empty():
		return {}
	var team_ids: Array[StringName] = []
	for raw_id in checkpoint.get("team_ids", []):
		team_ids.append(StringName(raw_id))
	var current_team: Array[StringName] = _hero_roster.call("get_team_ids") if _hero_roster != null else []
	if team_ids.is_empty() or team_ids != current_team or _team_signature(team_ids) != str(checkpoint.get("team_signature", "")):
		return {}
	var phase_id: StringName = eligible["phase_id"]
	var difficulty: StringName = eligible["difficulty_id"]
	var samples := _matching_samples(phase_id, difficulty, str(checkpoint["team_signature"]))
	if samples.is_empty():
		return {}
	var attempts := samples.size()
	var wins := 0
	var seconds := 0.0
	for sample in samples:
		seconds += maxf(1.0, float(sample.get("duration_seconds", 1.0)))
		if bool(sample.get("victory", false)):
			wins += 1
	var average_duration := seconds / float(attempts)
	var offline_attempts := floori(float(elapsed) / maxf(average_duration, 1.0))
	var win_rate := _wilson_lower_bound(wins, attempts, 1.96)
	var estimated_wins := mini(offline_attempts, floori(float(offline_attempts) * win_rate))
	if estimated_wins <= 0:
		return {}
	var phase: Variant = eligible["phase"]
	var total_waves := 1 if int(phase.phase_number) == 10 else int(phase.wave_count)
	var period_id := _sha256("%s|%d|%d|%s|%s" % [str(_state.get("session_id", "")), start_utc, end_utc, String(phase_id), String(difficulty)])
	var phase_rewards := _reproduce_phase_rewards(phase, difficulty, estimated_wins)
	if phase_rewards.is_empty():
		return {}
	var total_experience := int(phase_rewards["experience"])
	var xp_rows: Array[Dictionary] = []
	for hero_id in team_ids:
		var profile: Variant = _hero_roster.call("get_profile", hero_id)
		if profile == null or not bool(profile.is_unlocked):
			continue
		xp_rows.append({"hero_id": String(hero_id), "display_name": str(profile.display_name), "experience": total_experience})
	if xp_rows.is_empty():
		return {}
	var bond_xp := 0
	if team_ids.size() == 2 and not BondCatalog.pair_key(team_ids[0], team_ids[1]).is_empty():
		bond_xp = BondCatalog.phase_xp(total_waves, int(phase.phase_number) == 10) * estimated_wins
	var processed: Array = _state.get("processed_periods", [])
	if processed.has(period_id):
		return {}
	var item_summary := _summarize_offline_items(phase_rewards["items"])
	return {
		"id": period_id,
		"status": "pending",
		"battle_checkpoint": checkpoint.duplicate(true),
		"created_at_utc": end_utc,
		"elapsed_seconds": elapsed,
		"total_elapsed_seconds": maxi(0, end_utc - start_utc),
		"credited_seconds": elapsed,
		"phase_id": String(phase_id),
		"difficulty_id": String(difficulty),
		"difficulty_name": str(_map_progression.call("get_difficulty_name", difficulty)),
		"team": checkpoint.get("team_snapshot", []).duplicate(true),
		"team_ids": team_ids.map(func(id: StringName) -> String: return String(id)),
		"attempts_observed": attempts,
		"wins_observed": wins,
		"win_rate_lower_bound": win_rate,
		"estimated_attempts": offline_attempts,
		"estimated_wins": estimated_wins,
		"experience_by_hero": xp_rows,
		"total_experience_per_hero": total_experience,
		"coins": int(phase_rewards["coins"]),
		"items": phase_rewards["items"].duplicate(true),
		"materials": item_summary["materials"],
		"equipment": item_summary["equipment"],
		"reserve_items": item_summary["reserve_items"],
		"pending_storage_count": 0,
		"affinity_experience": bond_xp,
		"energy_recovered": maxi(0, int(_reward_manager.call("get_energy")) - int(checkpoint.get("energy", 0))) if _reward_manager != null else 0,
		"resume_battle": not bool(checkpoint.get("was_paused", false)),
		"enemy_count_per_phase": int(phase_rewards["kills"]),
		"wave_count_per_phase": total_waves,
		"enemies_defeated": int(phase_rewards["kills"]) * estimated_wins,
		"waves_completed": total_waves * estimated_wins,
		"limitation": "Moedas e drops foram agregados pelas probabilidades configuradas nos catálogos; primeiro-clear e baús pagos não são simulados.",
	}

func _reproduce_phase_rewards(phase: Variant, difficulty: StringName, run_count: int = 1) -> Dictionary:
	var chapter_id := int(phase.chapter_id)
	var phase_number := int(phase.phase_number)
	var wave_total := 1 if phase_number == 10 else int(phase.wave_count)
	var reward_total := {"experience": 0, "coins_expected": 0.0, "kills": 0, "items_expected": {}}
	for wave in range(1, wave_total + 1):
		var enemies: Array = EnemyCatalogScript.create_wave(wave, chapter_id, phase_number, difficulty)
		for enemy_variant in enemies:
			var enemy: CombatantData = enemy_variant
			var definition := EnemyRewardCatalogScript.get_reward_definition(enemy.species_id)
			if definition.is_empty():
				return {}
			reward_total["experience"] += maxi(0, int(definition.get("experience", 0))) * run_count
			var coin_min := maxi(0, int(definition.get("coins_min", 0)))
			var coin_max := maxi(coin_min, int(definition.get("coins_max", coin_min)))
			reward_total["coins_expected"] += (float(coin_min + coin_max) * 0.5) * run_count
			for drop_variant in definition.get("drops", []):
				if not drop_variant is Dictionary:
					continue
				var drop: Dictionary = drop_variant
				var item_id := StringName(drop.get("item_id", &""))
				var item := ItemCatalogScript.get_item(item_id)
				if item == null:
					continue
				var chance := clampf(float(drop.get("drop_chance_percent", 0.0)), 0.0, 100.0) / 100.0
				var critical := clampf(float(drop.get("critical_chance_percent", 0.0)), 0.0, 100.0) / 100.0
				var quantity := maxi(0, int(drop.get("quantity_base", 0)))
				var expected := float(quantity) * chance * (1.0 + critical) * run_count
				var items: Dictionary = reward_total["items_expected"]
				items[item_id] = float(items.get(item_id, 0.0)) + expected
			reward_total["kills"] += 1
	var item_totals: Dictionary = {}
	for item_id in reward_total["items_expected"]:
		# Fractional expected loot is rounded down. We do not turn probabilities
		# into guaranteed items, and the lower-bound win estimate stays conservative.
		var amount := floori(float(reward_total["items_expected"][item_id]))
		if amount > 0:
			item_totals[String(item_id)] = amount
	return {
		"experience": int(reward_total["experience"]),
		"coins": floori(float(reward_total["coins_expected"])),
		"kills": int(reward_total["kills"]),
		"items": item_totals,
	}

func _summarize_offline_items(items: Dictionary) -> Dictionary:
	var result := {"materials": {}, "equipment": [], "reserve_items": []}
	for item_id_variant in items:
		var item_id := StringName(item_id_variant)
		var item := ItemCatalogScript.get_item(item_id)
		if item == null:
			continue
		var row := {"item_id": String(item_id), "name": item.display_name, "quantity": int(items[item_id_variant])}
		var route := StringName(_reward_manager.call("preview_auto_loot_route", item_id)) if _reward_manager != null and _reward_manager.has_method("preview_auto_loot_route") else &"inventory"
		if route == &"reserve":
			result["reserve_items"].append(row)
		elif route == &"disassembly":
			result["materials"][String(item_id)] = int(row["quantity"])
		elif item.category == "materials":
			result["materials"][String(item_id)] = int(row["quantity"])
		else:
			result["equipment"].append(row)
	return result

func _wilson_lower_bound(successes: int, trials: int, z: float) -> float:
	if trials <= 0 or successes < 0 or successes > trials:
		return 0.0
	var n := float(trials)
	var p := float(successes) / n
	var z2 := z * z
	var denominator := 1.0 + z2 / n
	var center := p + z2 / (2.0 * n)
	var margin := z * sqrt((p * (1.0 - p) + z2 / (4.0 * n)) / n)
	return clampf((center - margin) / denominator, 0.0, 1.0)

func get_pending_report() -> Dictionary:
	return (_state.get("pending_report", {}) as Dictionary).duplicate(true)

func has_pending_report() -> bool:
	return not get_pending_report().is_empty()

func claim_pending_report() -> Dictionary:
	var report := get_pending_report()
	if report.is_empty() or str(report.get("status", "")) != "pending":
		return {"ok": false, "error": "no_pending_report"}
	var period_id := str(report.get("id", ""))
	var paths := _transaction_paths()
	var saver := get_node_or_null("/root/SaveManager")
	if saver == null:
		return {"ok": false, "error": "save_manager_missing"}
	var result: Dictionary = saver.call("transaction", "offline:" + period_id, paths, func() -> bool:
		if _reward_manager.has_method("apply_offline_enemy_rewards"):
			var offline_items: Variant = report.get("items", {})
			if not offline_items is Dictionary or not bool(_reward_manager.call("apply_offline_enemy_rewards", period_id, int(report.get("coins", 0)), offline_items)):
				return false
		var player_profile := get_node_or_null("/root/PlayerProfile")
		if player_profile != null and player_profile.has_method("record_gameplay_event"):
			var account_xp := mini(50000, maxi(0, int(report.get("enemies_defeated", 0)) * int(player_profile.get("account_xp_per_enemy"))) + maxi(0, int(report.get("estimated_wins", 0))) * int(player_profile.get("account_xp_per_phase")))
			var offline_metrics := {}
			for item_id in report.get("items", {}):
				var item := ItemCatalogScript.get_item(StringName(item_id))
				if item != null and item.category == "equipment":
					offline_metrics["equipment_obtained"] = int(offline_metrics.get("equipment_obtained", 0)) + int(report["items"][item_id])
			var profile_result: Dictionary = player_profile.call("record_gameplay_event", "offline:" + period_id, &"offline_claim", account_xp, offline_metrics, int(report.get("credited_seconds", 0)))
			if not bool(profile_result.get("ok", false)):
				push_warning("Recompensas offline continuam; o perfil não registrou a progressão da conta (%s)." % str(profile_result.get("reason", "unknown")))
		for entry_variant in report.get("experience_by_hero", []):
			var entry: Dictionary = entry_variant
			var award: Dictionary = _hero_roster.call("award_experience", StringName(entry.get("hero_id", "")), int(entry.get("experience", 0)))
			if award.is_empty():
				return false
		var bonds_applied := true
		if int(report.get("affinity_experience", 0)) > 0:
			bonds_applied = bool(_bond_manager.call("award_offline_phase", report.get("team_ids", []), int(report.get("affinity_experience", 0))))
		if not bonds_applied:
			return false
		var mission_events := {
			"kills": int(report.get("enemies_defeated", 0)),
			"waves": int(report.get("waves_completed", 0)),
			"phases": int(report.get("estimated_wins", 0)),
		}
		if _reward_manager.has_method("record_mission_events") and not bool(_reward_manager.call("record_mission_events", mission_events)):
			return false
		_state["pending_report"] = {}
		_state["processed_periods"].append(period_id)
		while _state["processed_periods"].size() > 100:
			_state["processed_periods"].pop_front()
		return _save_state()
	)
	if not bool(result.get("ok", false)):
		_reload_after_rollback()
		return {"ok": false, "error": result.get("error", "transaction_failed")}
	if _reward_manager != null:
		_reward_manager.call("refresh_mission_journey")
		_reward_manager.call("refresh_energy")
		if _reward_manager.has_signal("currency_changed"):
			_reward_manager.emit_signal("currency_changed", _reward_manager.call("get_currency_balance"))
	for entry in report.get("experience_by_hero", []):
		_hero_roster.emit_signal("hero_progress_changed", StringName(entry.get("hero_id", "")))
	_state["session_id"] = _new_session_id()
	_save_state()
	if _game_manager != null and bool(_state.get("resume_after_return", false)):
		_game_manager.call("set_paused", false)
	report_claimed.emit(report)
	pending_report_changed.emit({})
	return {"ok": true, "report": report}

func _reload_after_rollback() -> void:
	for pair in [[_reward_manager, "_load_economy"], [_hero_roster, "_load_roster"], [_map_progression, "_load_progress"], [_bond_manager, "_load_progress"]]:
		if pair[0] != null and pair[0].has_method(pair[1]):
			pair[0].call(pair[1])
	var player_profile := get_node_or_null("/root/PlayerProfile")
	if player_profile != null and player_profile.has_method("_load_profile"):
		player_profile.call("_load_profile")
	_load_state()

func _transaction_paths() -> PackedStringArray:
	var economy_path := SavePaths.resolve("user://economy.cfg") if str(_reward_manager.get("persistence_test_path")).is_empty() else str(_reward_manager.get("persistence_test_path"))
	var roster_path := SavePaths.resolve("user://hero_roster.cfg") if str(_hero_roster.get("persistence_test_path")).is_empty() else str(_hero_roster.get("persistence_test_path"))
	var campaign_path := SavePaths.resolve("user://map_progression.cfg") if str(_map_progression.get("persistence_test_path")).is_empty() else str(_map_progression.get("persistence_test_path"))
	var bond_path := SavePaths.resolve("user://beastbond.cfg") if str(_bond_manager.get("persistence_test_path")).is_empty() else str(_bond_manager.get("persistence_test_path"))
	var profile := get_node_or_null("/root/PlayerProfile")
	var profile_path := SavePaths.resolve("user://player_profile.cfg") if profile == null or str(profile.get("persistence_test_path")).is_empty() else str(profile.get("persistence_test_path"))
	return PackedStringArray([economy_path, roster_path, campaign_path, bond_path, profile_path, _save_target()])

func _now_utc() -> int:
	return simulation_unix_time if simulation_unix_time >= 0 else int(Time.get_unix_time_from_system())

func _ticks_msec() -> int:
	return simulation_ticks_msec if simulation_ticks_msec >= 0 else Time.get_ticks_msec()

func _sha256(value: String) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(value.to_utf8_buffer())
	return context.finish().hex_encode()

func phase_id_hash(phase_id: String, difficulty: StringName) -> int:
	return hash(phase_id + "|" + String(difficulty))
