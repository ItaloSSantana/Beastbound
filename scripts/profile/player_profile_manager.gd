class_name PlayerProfileManager
extends Node

const SavePaths = preload("res://scripts/persistence/save_path_repository.gd")
const ProfileRepositoryScript = preload("res://scripts/profile/profile_repository.gd")
## Local account profile and account-level progression. Gameplay systems call
## these event APIs; presentation does not mutate profile data directly.

signal profile_changed(profile: Dictionary)
signal account_experience_changed(level: int, experience: int, required: int, levels_gained: int)

const SAVE_PATH := "user://player_profile.cfg"
const SCHEMA_VERSION := 1
const MAX_EVENT_IDS := 4096
const MAX_EVENT_ID_LENGTH := 160
const XP_SOURCES := [&"enemy_defeat", &"phase_victory", &"boss_victory", &"mission_claim", &"offline_claim"]
const STAT_KEYS := [&"enemies_defeated", &"bosses_defeated", &"phases_won", &"equipment_obtained", &"chests_opened", &"missions_completed", &"bonds_developed"]

@export_range(1, 10000, 1) var base_xp_to_next_level := 120
@export_range(0, 10000, 1) var xp_step_per_level := 40
@export_range(2, 999, 1) var account_level_cap := 100
@export_range(0, 100, 1) var account_xp_per_enemy := 1
@export_range(0, 1000, 1) var account_xp_per_boss := 10
@export_range(0, 1000, 1) var account_xp_per_phase := 8
@export_range(0, 1000, 1) var account_xp_per_mission := 5

var persistence_test_path := ""
var _profile: Dictionary = {}
var _dirty_active_seconds := 0.0
var _backgrounded := false
var _read_only_profile := false
var created_on_this_launch := false

var _account_initialized := false
var _profile_repository: RefCounted = ProfileRepositoryScript.new()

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
	_load_profile()
	if _profile.is_empty():
		var saver := get_node_or_null("/root/SaveManager")
		created_on_this_launch = saver == null or not bool(saver.call("had_persistent_data_at_launch"))
		_create_default_profile()
		if not _read_only_profile:
			_save_profile()

func _process(delta: float) -> void:
	if not _account_initialized:
		return
	if _backgrounded:
		return
	_dirty_active_seconds += maxf(0.0, delta)
	if _dirty_active_seconds >= 60.0:
		flush_profile()

func _notification(what: int) -> void:
	if not _account_initialized:
		return
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_backgrounded = true
		flush_profile()
	elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_WM_WINDOW_FOCUS_IN]:
		_backgrounded = false
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		flush_profile()

func xp_required_for_level(level: int) -> int:
	var safe_level := clampi(level, 1, maxi(1, account_level_cap))
	return maxi(1, base_xp_to_next_level + (safe_level - 1) * xp_step_per_level)

func get_profile() -> Dictionary:
	return _profile.duplicate(true)

func is_new_profile_this_launch() -> bool:
	return created_on_this_launch and not _read_only_profile

func get_overview() -> Dictionary:
	var result := _profile.duplicate(true)
	result["experience_required"] = xp_required_for_level(int(_profile.get("level", 1)))
	result["time_active_seconds"] = int(_profile.get("time_active_seconds", 0)) + floori(_dirty_active_seconds)
	result["time_offline_seconds"] = int(_profile.get("time_offline_seconds", 0))
	result["campaign"] = _campaign_summaries()
	result["heroes_recruited"] = _recruited_hero_count()
	result["heroes_available"] = _total_hero_count()
	return result

func update_identity(player_name: String, avatar_id: StringName) -> bool:
	var normalized := _normalize_name(player_name)
	if normalized.is_empty() or not _avatar_is_available(avatar_id):
		return false
	var previous := _profile.duplicate(true)
	_profile["display_name"] = normalized
	_profile["avatar_id"] = String(avatar_id)
	if not _save_profile():
		_profile = previous
		return false
	profile_changed.emit(get_overview())
	return true

## The origin supplies a stable key so retries and repeated UI signals cannot
## grant account XP twice. Coefficients are provisional Inspector settings.
func grant_account_xp(event_id: String, source: StringName, amount: int) -> Dictionary:
	if source not in XP_SOURCES or not _valid_event_id(event_id) or amount <= 0 or amount > 50000:
		return {"ok": false, "reason": "invalid_event"}
	var idempotency_key := "xp:" + event_id
	if _was_processed(idempotency_key):
		return {"ok": true, "duplicate": true, "levels_gained": 0}
	var previous := _profile.duplicate(true)
	_profile["experience"] = int(_profile.get("experience", 0)) + amount
	var old_level := int(_profile.get("level", 1))
	if old_level >= account_level_cap:
		_mark_processed(idempotency_key)
		if not _save_profile():
			_profile = previous
			return {"ok": false, "reason": "save_failed"}
		return {"ok": true, "duplicate": false, "capped": true, "levels_gained": 0, "level": old_level, "experience": int(_profile.get("experience", 0))}
	var new_level := old_level
	while new_level < account_level_cap and int(_profile["experience"]) >= xp_required_for_level(new_level):
		_profile["experience"] = int(_profile["experience"]) - xp_required_for_level(new_level)
		new_level += 1
	_profile["level"] = new_level
	if new_level >= account_level_cap:
		_profile["experience"] = 0
	_mark_processed(idempotency_key)
	if not _save_profile():
		_profile = previous
		return {"ok": false, "reason": "save_failed"}
	var gained := new_level - old_level
	account_experience_changed.emit(new_level, int(_profile["experience"]), xp_required_for_level(new_level), gained)
	profile_changed.emit(get_overview())
	return {"ok": true, "duplicate": false, "levels_gained": gained, "level": new_level, "experience": int(_profile["experience"])}

## Only metrics with concrete gameplay events are accepted. Incomplete legacy
## saves are not used to fabricate historical values.
func record_stat(metric: StringName, event_id: String, amount: int = 1) -> bool:
	if metric not in STAT_KEYS or not _valid_event_id(event_id) or amount <= 0 or amount > 1000000:
		return false
	var idempotency_key := "stat:%s:%s" % [String(metric), event_id]
	if _was_processed(idempotency_key):
		return true
	var previous := _profile.duplicate(true)
	var stats: Dictionary = _profile.get("statistics", {})
	stats[String(metric)] = int(stats.get(String(metric), 0)) + amount
	_profile["statistics"] = stats
	_mark_processed(idempotency_key)
	if not _save_profile():
		_profile = previous
		return false
	profile_changed.emit(get_overview())
	return true

## Applies one gameplay receipt and all of its account metrics in one profile
## write. The origin must provide a stable event ID to make retries harmless.
func record_gameplay_event(event_id: String, source: StringName, xp_amount: int, metrics: Dictionary, offline_seconds: int = 0) -> Dictionary:
	if not _valid_event_id(event_id) or source not in XP_SOURCES or xp_amount < 0 or xp_amount > 50000:
		return {"ok": false, "reason": "invalid_event"}
	if offline_seconds < 0 or offline_seconds > 60 * 60 * 24 * 31:
		return {"ok": false, "reason": "invalid_duration"}
	var metric_values: Dictionary = {}
	for metric_variant in metrics:
		var metric := StringName(metric_variant)
		var amount := int(metrics[metric_variant])
		if metric not in STAT_KEYS or amount < 0 or amount > 1000000:
			return {"ok": false, "reason": "invalid_metric"}
		if amount > 0:
			metric_values[String(metric)] = amount
	var key := "gameplay:" + event_id
	if _was_processed(key):
		return {"ok": true, "duplicate": true, "levels_gained": 0}
	var previous := _profile.duplicate(true)
	var old_level := int(_profile.get("level", 1))
	if xp_amount > 0 and old_level < account_level_cap:
		_profile["experience"] = int(_profile.get("experience", 0)) + xp_amount
		var new_level := old_level
		while new_level < account_level_cap and int(_profile["experience"]) >= xp_required_for_level(new_level):
			_profile["experience"] = int(_profile["experience"]) - xp_required_for_level(new_level)
			new_level += 1
		_profile["level"] = new_level
		if new_level >= account_level_cap:
			_profile["experience"] = 0
	var statistics: Dictionary = _profile.get("statistics", {})
	for metric_key in metric_values:
		statistics[metric_key] = int(statistics.get(metric_key, 0)) + int(metric_values[metric_key])
	_profile["statistics"] = statistics
	if offline_seconds > 0:
		_profile["time_offline_seconds"] = int(_profile.get("time_offline_seconds", 0)) + offline_seconds
	_mark_processed(key)
	if not _save_profile():
		_profile = previous
		return {"ok": false, "reason": "save_failed"}
	var gained := int(_profile.get("level", old_level)) - old_level
	if gained > 0:
		account_experience_changed.emit(int(_profile["level"]), int(_profile["experience"]), xp_required_for_level(int(_profile["level"])), gained)
	profile_changed.emit(get_overview())
	return {"ok": true, "duplicate": false, "levels_gained": gained}

## Offline time is supplied by OfflineProgression from its validated UTC window.
func add_offline_time(seconds: int, event_id: String) -> bool:
	if not _valid_event_id(event_id) or seconds <= 0 or seconds > 60 * 60 * 24 * 31:
		return false
	var idempotency_key := "offline_time:" + event_id
	if _was_processed(idempotency_key):
		return true
	var previous := _profile.duplicate(true)
	_profile["time_offline_seconds"] = int(_profile.get("time_offline_seconds", 0)) + seconds
	_mark_processed(idempotency_key)
	if not _save_profile():
		_profile = previous
		return false
	profile_changed.emit(get_overview())
	return true

func flush_profile() -> bool:
	var seconds := floori(_dirty_active_seconds)
	if seconds <= 0:
		return true
	var previous := int(_profile.get("time_active_seconds", 0))
	_profile["time_active_seconds"] = previous + seconds
	_dirty_active_seconds -= seconds
	_profile["last_active_utc"] = Time.get_datetime_string_from_unix_time(Time.get_unix_time_from_system(), true)
	if not _save_profile():
		_dirty_active_seconds += seconds
		_profile["time_active_seconds"] = previous
		return false
	profile_changed.emit(get_overview())
	return true

func _create_default_profile() -> void:
	var profile_id := ""
	for byte in Crypto.new().generate_random_bytes(16):
		profile_id += "%02x" % byte
	var now := Time.get_datetime_string_from_unix_time(Time.get_unix_time_from_system(), true)
	_profile = {"schema_version": SCHEMA_VERSION, "profile_id": profile_id, "display_name": "Aventureiro", "avatar_id": "tigran", "level": 1, "experience": 0, "created_utc": now, "last_active_utc": now, "time_active_seconds": 0, "time_offline_seconds": 0, "statistics": {}, "processed_events": {}}

func _load_profile() -> void:
	var existed := FileAccess.file_exists(_save_path())
	var config: ConfigFile = _profile_repository.load_config(_save_path())
	if config == null:
		if existed:
			_read_only_profile = true
			push_error("Player profile file is unreadable; preserving it and using a read-only session profile.")
		return
	var raw: Variant = config.get_value("profile", "data", {})
	if not raw is Dictionary:
		_read_only_profile = true
		push_error("Player profile payload is invalid; preserving it and using a read-only session profile.")
		return
	var data: Dictionary = raw
	if int(data.get("schema_version", 0)) > SCHEMA_VERSION:
		_read_only_profile = true
		push_warning("Player profile schema is newer than this build; profile left unchanged.")
		return
	_profile = data.duplicate(true)
	_profile["schema_version"] = SCHEMA_VERSION
	_profile["profile_id"] = str(_profile.get("profile_id", ""))
	if str(_profile["profile_id"]).is_empty():
		_create_default_profile()
		return
	var name := _normalize_name(str(_profile.get("display_name", "Aventureiro")))
	_profile["display_name"] = name if not name.is_empty() else "Aventureiro"
	_profile["avatar_id"] = str(_profile.get("avatar_id", "tigran"))
	_profile["level"] = clampi(int(_profile.get("level", 1)), 1, account_level_cap)
	_profile["experience"] = maxi(0, int(_profile.get("experience", 0)))
	_profile["created_utc"] = str(_profile.get("created_utc", Time.get_datetime_string_from_system(true)))
	_profile["last_active_utc"] = str(_profile.get("last_active_utc", _profile["created_utc"]))
	_profile["time_active_seconds"] = maxi(0, int(_profile.get("time_active_seconds", 0)))
	_profile["time_offline_seconds"] = maxi(0, int(_profile.get("time_offline_seconds", 0)))
	_profile["statistics"] = _sanitize_statistics(_profile.get("statistics", {}))
	_profile["processed_events"] = _sanitize_events(_profile.get("processed_events", {}))
	if not _avatar_is_available(StringName(_profile.get("avatar_id", "tigran"))):
		_profile["avatar_id"] = "tigran"

func _save_profile() -> bool:
	if _read_only_profile:
		return false
	if persistence_test_path.is_empty() and (OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("-s")):
		return true
	var config := ConfigFile.new()
	config.set_value("profile", "data", _profile.duplicate(true))
	var target := _save_path()
	var saver := get_node_or_null("/root/SaveManager")
	return _profile_repository.save_config(config, target, saver)

func _save_path() -> String:
	return SavePaths.resolve(SAVE_PATH) if persistence_test_path.is_empty() else persistence_test_path

func _valid_event_id(event_id: String) -> bool:
	return not event_id.strip_edges().is_empty() and event_id.length() <= MAX_EVENT_ID_LENGTH

func _was_processed(event_id: String) -> bool:
	return (_profile.get("processed_events", {}) as Dictionary).has(event_id)

func _mark_processed(event_id: String) -> void:
	var processed: Dictionary = _profile.get("processed_events", {})
	processed[event_id] = Time.get_unix_time_from_system()
	if processed.size() > MAX_EVENT_IDS:
		var ordered: Array = processed.keys()
		ordered.sort_custom(func(a: Variant, b: Variant) -> bool: return int(processed[a]) < int(processed[b]))
		while ordered.size() > MAX_EVENT_IDS:
			processed.erase(ordered.pop_front())
	_profile["processed_events"] = processed

func _sanitize_statistics(raw: Variant) -> Dictionary:
	var clean: Dictionary = {}
	if raw is Dictionary:
		for key in STAT_KEYS:
			clean[String(key)] = maxi(0, int(raw.get(String(key), 0)))
	return clean

func _sanitize_events(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var result: Dictionary = raw.duplicate(true)
	while result.size() > MAX_EVENT_IDS:
		var oldest := ""
		var oldest_stamp := 9223372036854775807
		for key in result:
			var stamp := int(result[key])
			if stamp < oldest_stamp:
				oldest_stamp = stamp
				oldest = str(key)
		result.erase(oldest)
	return result

func _normalize_name(value: String) -> String:
	var cleaned := " ".join(value.strip_edges().split(" ", false))
	if cleaned.length() < 2 or cleaned.length() > 24:
		return ""
	for index in cleaned.length():
		if cleaned.unicode_at(index) < 32:
			return ""
	return cleaned

func _avatar_is_available(hero_id: StringName) -> bool:
	var roster := get_node_or_null("/root/HeroRoster")
	return roster != null and bool(roster.call("is_unlocked", hero_id))

func _campaign_summaries() -> Array[Dictionary]:
	var summaries: Array[Dictionary] = []
	var map := get_node_or_null("/root/MapProgression")
	if map == null or not map.has_method("get_difficulty_ids"):
		return summaries
	for difficulty in map.call("get_difficulty_ids"):
		summaries.append(map.call("get_difficulty_summary", difficulty))
	return summaries

func _recruited_hero_count() -> int:
	var roster := get_node_or_null("/root/HeroRoster")
	if roster == null or not roster.has_method("get_roster"):
		return 0
	var count := 0
	for profile in roster.call("get_roster"):
		if bool(profile.is_unlocked):
			count += 1
	return count

func _total_hero_count() -> int:
	var roster := get_node_or_null("/root/HeroRoster")
	return roster.call("get_roster").size() if roster != null and roster.has_method("get_roster") else 0
