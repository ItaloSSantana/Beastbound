extends Node

const SavePaths = preload("res://scripts/persistence/save_path_repository.gd")

signal history_changed
signal current_report_changed(report: Dictionary)
signal report_saved(report: Dictionary)
signal history_requested

const SAVE_PATH := "user://battle_history.cfg"
const SAVE_VERSION := 2
const DEFAULT_LIMIT := 50
const SAVE_MANAGER_PATH := NodePath("/root/SaveManager")

@export_range(1, 200, 1) var history_limit := DEFAULT_LIMIT
@export_file("*.cfg") var persistence_test_path := ""

var _history: Array[Dictionary] = []
var _current: Dictionary = {}
var _lifetime_stats: Dictionary = {}
var _started_usec := 0
var _last_finish_msec := 0
var _persistence_dirty := false
var last_error := ""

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
	_load()
	var rewards := get_node_or_null("/root/RewardManager")
	if rewards != null:
		if rewards.has_signal("enemy_rewards_awarded"):
			rewards.connect("enemy_rewards_awarded", _on_enemy_rewards_awarded)
		if rewards.has_signal("chest_claimed"):
			rewards.connect("chest_claimed", _on_chest_claimed)
	var game := get_node_or_null("/root/GameManager")
	if game != null and game.has_signal("skill_used"):
		game.connect("skill_used", _on_skill_used)
	var current_phase := StringName(game.call("get_active_phase_id")) if game != null and game.has_method("get_active_phase_id") else &""
	var current_difficulty := StringName(game.call("get_active_difficulty_id")) if game != null and game.has_method("get_active_difficulty_id") else &""
	if game != null and bool(game.call("is_battle_active")) and _current.is_empty():
		begin_battle(current_phase, current_difficulty, game.call("get_party"), int(game.call("get_total_waves")))
		var current_wave := int(game.call("get_current_wave"))
		if current_wave > 0:
			set_wave_started(current_wave, game.call("get_enemies"))
	var retry := Timer.new()
	retry.name = "BattleHistorySaveRetry"
	retry.wait_time = 5.0
	retry.autostart = true
	retry.timeout.connect(_retry_save)
	add_child(retry)

func _notification(what: int) -> void:
	if not _account_initialized:
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree() and not _current.is_empty():
		finish_battle("abandoned", int(_current.get("waves_completed", 0)), int(_current.get("current_wave", 0)))

func save_path() -> String:
	return persistence_test_path if not persistence_test_path.is_empty() else SavePaths.resolve(SAVE_PATH)

func request_history() -> void:
	history_requested.emit()

func begin_battle(phase_id: StringName, difficulty_id: StringName, party: Array, total_waves: int) -> void:
	if not _current.is_empty():
		finish_battle("abandoned", 0, int(_current.get("current_wave", 0)))
	var now := Time.get_unix_time_from_system()
	var team: Array[String] = []
	var actors: Dictionary = {}
	var snapshots: Dictionary = {}
	for value in party:
		var unit := value as CombatantData
		if unit == null:
			continue
		var id := String(unit.id)
		team.append(id)
		actors[id] = _new_actor(unit.id, unit.display_name, false)
		snapshots[id] = {"attributes": unit.attributes().duplicate(true), "level": unit.level, "skills": unit.equipped_skills.duplicate(), "skill_modes": unit.skill_modes.duplicate(true)}
	team.sort()
	var rewards := get_node_or_null("/root/RewardManager")
	if rewards != null:
		for id in snapshots:
			snapshots[id]["equipment"] = rewards.call("get_equipment", StringName(id))
	var token := "%d-%s-%s-%d" % [Time.get_ticks_usec(), String(difficulty_id), String(phase_id), team.size()]
	_current = {
		"id": token,
		"timestamp_unix": int(now),
		"phase_id": String(phase_id),
		"difficulty_id": String(difficulty_id),
		"team_ids": team,
		"total_waves": maxi(0, total_waves),
		"current_wave": 0,
		"waves_completed": 0,
		"result": "in_progress",
		"combat_seconds": 0.0,
		"wall_seconds": 0.0,
		"actors": actors,
		"team_snapshot": snapshots,
		"rewards": {"coins": 0, "experience": 0, "items": []},
		"enemy_ids": [],
	}
	_started_usec = Time.get_ticks_usec()
	current_report_changed.emit(get_current_report())

func set_wave_started(wave_number: int, enemy_units: Array) -> void:
	if _current.is_empty():
		return
	_current["current_wave"] = wave_number
	var ids: Array = _current.get("enemy_ids", [])
	for value in enemy_units:
		var unit := value as CombatantData
		if unit == null:
			continue
		var id := String(unit.id)
		if not ids.has(String(unit.species_id)):
			ids.append(String(unit.species_id))
		_ensure_actor(unit.id, unit.display_name, true)
	_current["enemy_ids"] = ids

func set_wave_completed(wave_number: int, summary: Dictionary) -> void:
	if _current.is_empty():
		return
	_current["waves_completed"] = maxi(int(_current.get("waves_completed", 0)), wave_number)
	_current["last_wave_summary"] = summary.duplicate(true)

func advance_combat_time(delta: float, living_ids: Array) -> void:
	if _current.is_empty() or delta <= 0.0:
		return
	_current["combat_seconds"] = float(_current.get("combat_seconds", 0.0)) + delta
	for raw_id in living_ids:
		var actor := _ensure_actor(StringName(raw_id), String(raw_id), _is_enemy_id(StringName(raw_id)))
		actor["alive_seconds"] = float(actor.get("alive_seconds", 0.0)) + delta

func record_action(actor_id: StringName) -> void:
	if _current.is_empty():
		return
	var actor := _ensure_actor(actor_id, String(actor_id), _is_enemy_id(actor_id))
	actor["attacks"] = int(actor.get("attacks", 0)) + 1

func record_skill(actor_id: StringName, skill_id: StringName) -> void:
	if _current.is_empty():
		return
	var actor := _ensure_actor(actor_id, String(actor_id), _is_enemy_id(actor_id))
	var skills: Dictionary = actor.get("skills", {})
	skills[String(skill_id)] = int(skills.get(String(skill_id), 0)) + 1
	actor["skills"] = skills
	actor["skills_used"] = int(actor.get("skills_used", 0)) + 1

func record_hit(attacker_id: StringName, target_id: StringName, details: Dictionary, applied: int, source_kind: StringName = &"direct", defeated: bool = false) -> void:
	if _current.is_empty():
		return
	var attacker := _ensure_actor(attacker_id, String(attacker_id), _is_enemy_id(attacker_id))
	var target := _ensure_actor(target_id, String(target_id), _is_enemy_id(target_id))
	var applied_amount := maxi(0, applied)
	var raw := maxi(0, int(details.get("raw_damage", details.get("damage", 0))))
	var calculated := maxi(0, int(details.get("calculated_damage", details.get("damage", applied_amount))))
	var absorbed := maxi(0, int(details.get("shield_absorbed", 0)))
	var prevented := maxi(0, int(details.get("mitigated_damage", maxi(0, raw - calculated))))
	target["damage_received"] = int(target.get("damage_received", 0)) + applied_amount
	target["damage_mitigated"] = int(target.get("damage_mitigated", 0)) + prevented
	target["damage_blocked"] = int(target.get("damage_blocked", 0)) + maxi(0, int(details.get("blocked_damage", 0)))
	target["damage_absorbed"] = int(target.get("damage_absorbed", 0)) + absorbed
	target["damage_overkill"] = int(target.get("damage_overkill", 0)) + maxi(0, int(details.get("overkill", 0)))
	if source_kind != &"periodic" and bool(details.get("blocked", false)):
		target["blocks"] = int(target.get("blocks", 0)) + 1
	if source_kind != &"periodic" and (bool(details.get("dodged", false)) or bool(details.get("missed", false))):
		target["evades"] = int(target.get("evades", 0)) + 1
	if source_kind != &"periodic":
		target["defense_attempts"] = int(target.get("defense_attempts", 0)) + 1
	if bool(details.get("immune", false)):
		target["damage_immune"] = int(target.get("damage_immune", 0)) + calculated
	if source_kind != &"periodic" and bool(details.get("critical", false)):
		attacker["critical_hits"] = int(attacker.get("critical_hits", 0)) + 1
	if source_kind != &"periodic":
		attacker["hit_attempts"] = int(attacker.get("hit_attempts", 0)) + 1
	if not bool(attacker.get("is_enemy", false)):
		attacker["damage_dealt"] = int(attacker.get("damage_dealt", 0)) + applied_amount
		attacker["damage_calculated"] = int(attacker.get("damage_calculated", 0)) + calculated
		var damage_key := "periodic_damage" if source_kind == &"periodic" else "direct_damage"
		attacker[damage_key] = int(attacker.get(damage_key, 0)) + applied_amount
	if defeated and bool(target.get("is_enemy", false)) and not bool(attacker.get("is_enemy", false)):
		attacker["enemies_defeated"] = int(attacker.get("enemies_defeated", 0)) + 1
	if bool(details.get("immune", false)):
		target["immune_hits"] = int(target.get("immune_hits", 0)) + 1

func record_death(unit_id: StringName) -> void:
	var actor := _ensure_actor(unit_id, String(unit_id), _is_enemy_id(unit_id))
	if int(actor.get("deaths", 0)) > 0:
		return
	actor["deaths"] = int(actor.get("deaths", 0)) + 1
	actor["died_at_combat_seconds"] = float(_current.get("combat_seconds", 0.0))

func record_healing(caster_id: StringName, target_id: StringName, attempted: int, effective: int, source: StringName) -> void:
	if _current.is_empty():
		return
	var caster := _ensure_actor(caster_id, String(caster_id), _is_enemy_id(caster_id))
	var target := _ensure_actor(target_id, String(target_id), _is_enemy_id(target_id))
	var amount := maxi(0, attempted)
	var healed := clampi(effective, 0, amount)
	caster["healing_attempted"] = int(caster.get("healing_attempted", 0)) + amount
	caster["healing_effective"] = int(caster.get("healing_effective", 0)) + healed
	caster["healing_wasted"] = int(caster.get("healing_wasted", 0)) + maxi(0, amount - healed)
	var sources: Dictionary = caster.get("healing_sources", {})
	sources[String(source)] = int(sources.get(String(source), 0)) + healed
	caster["healing_sources"] = sources
	target["healing_received"] = int(target.get("healing_received", 0)) + healed

func record_shield(provider_id: StringName, target_id: StringName, amount: float) -> void:
	if _current.is_empty() or amount <= 0.0:
		return
	var provider := _ensure_actor(provider_id, String(provider_id), _is_enemy_id(provider_id))
	var target := _ensure_actor(target_id, String(target_id), _is_enemy_id(target_id))
	provider["shields_granted"] = float(provider.get("shields_granted", 0.0)) + amount
	target["shields_received"] = float(target.get("shields_received", 0.0)) + amount

func record_effect(source_id: StringName, target_id: StringName, effect_id: StringName, positive: bool = false) -> void:
	if _current.is_empty():
		return
	var source := _ensure_actor(source_id, String(source_id), _is_enemy_id(source_id))
	var key := "positive_effects" if positive else "negative_effects"
	var effects: Dictionary = source.get(key, {})
	effects[String(effect_id)] = int(effects.get(String(effect_id), 0)) + 1
	source[key] = effects
	var target := _ensure_actor(target_id, String(target_id), _is_enemy_id(target_id))
	var applied: Dictionary = target.get("effects_received", {})
	applied[String(effect_id)] = int(applied.get(String(effect_id), 0)) + 1
	target["effects_received"] = applied

func record_rewards(rewards: Dictionary) -> void:
	if _current.is_empty() or not bool(rewards.get("accepted", true)):
		return
	var totals: Dictionary = _current.get("rewards", {})
	totals["coins"] = int(totals.get("coins", 0)) + int(rewards.get("coins", 0))
	totals["experience"] = int(totals.get("experience", 0)) + int(rewards.get("experience", 0))
	var received: Array = totals.get("items", [])
	for value in rewards.get("items", []):
		if not value is Dictionary:
			continue
		var row: Dictionary = value
		received.append({"item_id": str(row.get("item_id", "")), "quantity": int(row.get("quantity", 0)), "destination": str(row.get("destination", row.get("loot_destination", "inventory")))})
	totals["items"] = received
	_current["rewards"] = totals

func record_chest_rewards(rewards: Dictionary) -> void:
	if not bool(rewards.get("accepted", true)):
		return
	if not _current.is_empty():
		record_rewards(rewards)
		return
	if _history.is_empty() or Time.get_ticks_msec() - _last_finish_msec > 15000:
		return
	var latest: Dictionary = _history[0]
	if str(latest.get("result", "")) != "victory":
		return
	var previous: Dictionary = latest.get("rewards", {}).duplicate(true)
	previous["coins"] = int(previous.get("coins", 0)) + int(rewards.get("coins", 0))
	previous["experience"] = int(previous.get("experience", 0)) + int(rewards.get("experience", 0))
	var received: Array = previous.get("items", [])
	for value in rewards.get("items", []):
		if value is Dictionary:
			received.append({"item_id": str(value.get("item_id", "")), "quantity": int(value.get("quantity", 0)), "destination": str(value.get("destination", value.get("loot_destination", "inventory")))})
	previous["items"] = received
	latest["rewards"] = previous
	_history[0] = latest
	_save()
	history_changed.emit()

func finish_battle(result: String, waves_completed: int, current_wave: int) -> Dictionary:
	if _current.is_empty():
		return {}
	var now_usec := Time.get_ticks_usec()
	_current["result"] = result
	_current["waves_completed"] = maxi(int(_current.get("waves_completed", 0)), waves_completed)
	_current["current_wave"] = current_wave
	_current["wall_seconds"] = maxf(0.0, float(now_usec - _started_usec) / 1000000.0)
	_current["ended_unix"] = int(Time.get_unix_time_from_system())
	var report := _build_report(_current)
	_history.push_front(report)
	while _history.size() > clampi(history_limit, 1, 200):
		_history.pop_back()
	_current = {}
	_started_usec = 0
	_last_finish_msec = Time.get_ticks_msec()
	_accumulate_lifetime(report)
	_save()
	report_saved.emit(report.duplicate(true))
	history_changed.emit()
	current_report_changed.emit({})
	return report

func _accumulate_lifetime(report: Dictionary) -> void:
	_lifetime_stats["battles"] = int(_lifetime_stats.get("battles", 0)) + 1
	var result := str(report.get("result", ""))
	var result_key := "victories" if result == "victory" else ("defeats" if result == "defeat" else "abandoned")
	_lifetime_stats[result_key] = int(_lifetime_stats.get(result_key, 0)) + 1
	_lifetime_stats["combat_seconds"] = float(_lifetime_stats.get("combat_seconds", 0.0)) + float(report.get("combat_seconds", 0.0))
	_lifetime_stats["waves_completed"] = int(_lifetime_stats.get("waves_completed", 0)) + int(report.get("waves_completed", 0))
	var actors: Dictionary = report.get("actors", {})
	for actor_id in actors:
		var actor: Dictionary = actors[actor_id]
		if bool(actor.get("is_enemy", false)):
			continue
		var total: Dictionary = _lifetime_stats.get(String(actor_id), {})
		for key in ["damage_dealt", "damage_calculated", "direct_damage", "periodic_damage", "damage_received", "damage_mitigated", "damage_blocked", "damage_absorbed", "damage_overkill", "damage_immune", "healing_attempted", "healing_effective", "healing_wasted", "attacks", "hit_attempts", "defense_attempts", "critical_hits", "blocks", "evades", "skills_used", "enemies_defeated", "deaths"]:
			total[key] = int(total.get(key, 0)) + int(actor.get(key, 0))
		for key in ["alive_seconds", "shields_granted", "shields_received"]:
			total[key] = float(total.get(key, 0.0)) + float(actor.get(key, 0.0))
		for key in ["skills", "positive_effects", "negative_effects", "effects_received", "healing_sources"]:
			var accumulated: Dictionary = total.get(key, {})
			var observed: Dictionary = actor.get(key, {})
			for subkey in observed:
				accumulated[subkey] = int(accumulated.get(subkey, 0)) + int(observed[subkey])
			total[key] = accumulated
		_lifetime_stats[String(actor_id)] = total

func get_current_report() -> Dictionary:
	return _build_report(_current) if not _current.is_empty() else {}

func get_lifetime_stats() -> Dictionary:
	return _lifetime_stats.duplicate(true)

func get_history(filters: Dictionary = {}) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for record in _history:
		if _matches_filters(record, filters):
			result.append(record.duplicate(true))
	return result

func get_report(report_id: String) -> Dictionary:
	for record in _history:
		if str(record.get("id", "")) == report_id:
			return record.duplicate(true)
	return {}

func compare_reports(first_id: String, second_id: String) -> Dictionary:
	var first := get_report(first_id)
	var second := get_report(second_id)
	if first.is_empty() or second.is_empty():
		return {"comparable": false, "reason": "Relatório não encontrado."}
	for key in ["phase_id", "difficulty_id", "team_ids", "enemy_ids"]:
		if first.get(key) != second.get(key):
			return {"comparable": false, "reason": "Fase, dificuldade, equipe ou inimigos diferentes impedem comparação direta."}
	var first_duration := float(first.get("combat_seconds", 0.0))
	var second_duration := float(second.get("combat_seconds", 0.0))
	if first_duration > 0.0 and second_duration > 0.0 and absf(first_duration - second_duration) / maxf(first_duration, second_duration) > 0.15:
		return {"comparable": false, "reason": "As durações efetivas diferem mais de 15%; compare DPS em vez de totais."}
	var deltas := {}
	var first_actors: Dictionary = first.get("actors", {})
	var second_actors: Dictionary = second.get("actors", {})
	for id in first.get("team_ids", []):
		var left: Dictionary = first_actors.get(id, {})
		var right: Dictionary = second_actors.get(id, {})
		deltas[id] = {"damage_dealt": int(second_actors.get(id, {}).get("damage_dealt", 0)) - int(left.get("damage_dealt", 0)), "healing_effective": int(second_actors.get(id, {}).get("healing_effective", 0)) - int(left.get("healing_effective", 0))}
	return {"comparable": true, "first": first, "second": second, "deltas": deltas}

func _build_report(source: Dictionary) -> Dictionary:
	if source.is_empty():
		return {}
	var report := source.duplicate(true)
	var actors: Dictionary = report.get("actors", {})
	var team: Array = report.get("team_ids", [])
	var team_damage := 0
	var team_heal := 0
	for id in team:
		var actor: Dictionary = actors.get(id, {})
		team_damage += int(actor.get("damage_dealt", 0))
		team_heal += int(actor.get("healing_effective", 0))
	for id in team:
		var actor: Dictionary = actors.get(id, {})
		var active_seconds := float(report.get("combat_seconds", 0.0))
		var alive_seconds := float(actor.get("alive_seconds", 0.0))
		actor["dps_combat_time"] = float(actor.get("damage_dealt", 0)) / active_seconds if active_seconds > 0.0 else 0.0
		actor["dps_alive_time"] = float(actor.get("damage_dealt", 0)) / alive_seconds if alive_seconds > 0.0 else 0.0
		actor["healing_per_combat_second"] = float(actor.get("healing_effective", 0)) / active_seconds if active_seconds > 0.0 else 0.0
		actor["damage_share"] = float(actor.get("damage_dealt", 0)) / team_damage if team_damage > 0 else 0.0
		actor["healing_share"] = float(actor.get("healing_effective", 0)) / team_heal if team_heal > 0 else 0.0
		actor["critical_rate"] = float(actor.get("critical_hits", 0)) / int(actor.get("hit_attempts", 0)) if int(actor.get("hit_attempts", 0)) > 0 else 0.0
		var defense_attempts := int(actor.get("defense_attempts", 0))
		actor["block_rate"] = float(actor.get("blocks", 0)) / defense_attempts if defense_attempts > 0 else 0.0
		actor["evade_rate"] = float(actor.get("evades", 0)) / defense_attempts if defense_attempts > 0 else 0.0
		actor["healing_efficiency"] = float(actor.get("healing_effective", 0)) / int(actor.get("healing_attempted", 0)) if int(actor.get("healing_attempted", 0)) > 0 else 0.0
		actors[id] = actor
	report["actors"] = actors
	var team_attempts := 0
	var team_criticals := 0
	var team_heal_attempted := 0
	var team_heal_wasted := 0
	var team_alive_seconds := 0.0
	var team_actions := 0
	for id in team:
		var actor: Dictionary = actors.get(id, {})
		team_attempts += int(actor.get("hit_attempts", 0))
		team_criticals += int(actor.get("critical_hits", 0))
		team_heal_attempted += int(actor.get("healing_attempted", 0))
		team_heal_wasted += int(actor.get("healing_wasted", 0))
		team_alive_seconds += float(actor.get("alive_seconds", 0.0))
		team_actions += int(actor.get("attacks", 0))
	var combat_seconds := float(report.get("combat_seconds", 0.0))
	report["team_summary"] = {"damage_dealt": team_damage, "direct_damage": _sum_actor_stat(actors, team, "direct_damage"), "periodic_damage": _sum_actor_stat(actors, team, "periodic_damage"), "healing_effective": team_heal, "healing_attempted": team_heal_attempted, "healing_wasted": team_heal_wasted, "healing_efficiency": float(team_heal) / team_heal_attempted if team_heal_attempted > 0 else 0.0, "dps_combat_time": float(team_damage) / combat_seconds if combat_seconds > 0.0 else 0.0, "healing_per_combat_second": float(team_heal) / combat_seconds if combat_seconds > 0.0 else 0.0, "critical_hits": team_criticals, "hit_attempts": team_attempts, "critical_rate": float(team_criticals) / team_attempts if team_attempts > 0 else 0.0, "actions": team_actions, "team_alive_seconds": team_alive_seconds}
	return report

func _sum_actor_stat(actors: Dictionary, ids: Array, key: String) -> int:
	var total := 0
	for id in ids:
		total += int(actors.get(id, {}).get(key, 0))
	return total

func _new_actor(id: StringName, display_name: String, is_enemy: bool) -> Dictionary:
	return {"id": String(id), "display_name": display_name, "is_enemy": is_enemy, "damage_dealt": 0, "damage_calculated": 0, "direct_damage": 0, "periodic_damage": 0, "damage_received": 0, "damage_mitigated": 0, "damage_blocked": 0, "damage_absorbed": 0, "damage_overkill": 0, "damage_immune": 0, "attacks": 0, "hit_attempts": 0, "defense_attempts": 0, "critical_hits": 0, "blocks": 0, "evades": 0, "healing_attempted": 0, "healing_effective": 0, "healing_wasted": 0, "healing_received": 0, "healing_sources": {}, "shields_granted": 0.0, "shields_received": 0.0, "skills_used": 0, "skills": {}, "positive_effects": {}, "negative_effects": {}, "effects_received": {}, "enemies_defeated": 0, "deaths": 0, "alive_seconds": 0.0, "died_at_combat_seconds": -1.0, "immune_hits": 0}

func _ensure_actor(id: StringName, display_name: String, is_enemy: bool) -> Dictionary:
	var actors: Dictionary = _current.get("actors", {})
	var key := String(id)
	if not actors.has(key):
		actors[key] = _new_actor(id, display_name, is_enemy)
		_current["actors"] = actors
	return actors[key]

func _is_enemy_id(id: StringName) -> bool:
	if not _current.is_empty():
		var actors: Dictionary = _current.get("actors", {})
		if actors.has(String(id)):
			return bool(actors[String(id)].get("is_enemy", false))
	var game := get_node_or_null("/root/GameManager")
	if game == null:
		return false
	for unit in game.call("get_enemies"):
		if unit is CombatantData and unit.id == id:
			return true
	return false

func _matches_filters(record: Dictionary, filters: Dictionary) -> bool:
	var difficulty := String(filters.get("difficulty", ""))
	var phase := String(filters.get("phase", ""))
	var result := String(filters.get("result", ""))
	var hero := String(filters.get("hero", ""))
	if not difficulty.is_empty() and difficulty != String(record.get("difficulty_id", "")):
		return false
	if not phase.is_empty() and phase != String(record.get("phase_id", "")):
		return false
	if not result.is_empty() and result != String(record.get("result", "")):
		return false
	if not hero.is_empty() and hero not in record.get("team_ids", []):
		return false
	return true

func _on_enemy_rewards_awarded(_enemy_id: StringName, rewards: Dictionary) -> void:
	record_rewards(rewards)

func _on_skill_used(actor_id: StringName, skill_id: StringName) -> void:
	record_skill(actor_id, skill_id)

func _on_chest_claimed(rewards: Dictionary) -> void:
	record_chest_rewards(rewards)

func _save() -> bool:
	var config := ConfigFile.new()
	config.set_value("history", "version", SAVE_VERSION)
	config.set_value("history", "records", _history)
	config.set_value("history", "lifetime_stats", _lifetime_stats)
	var manager := get_node_or_null(SAVE_MANAGER_PATH)
	var saved := bool(manager.call("save_config_atomic", config, save_path())) if manager != null else config.save(save_path()) == OK
	if not saved:
		_persistence_dirty = true
		last_error = "Não foi possível gravar o histórico de batalhas."
		return false
	_persistence_dirty = false
	last_error = ""
	return true

func _retry_save() -> void:
	if _persistence_dirty:
		_save()

func _load() -> bool:
	_history.clear()
	var config := ConfigFile.new()
	var error := config.load(save_path())
	if error == ERR_FILE_NOT_FOUND:
		return true
	var stored_version := int(config.get_value("history", "version", -1)) if error == OK else -1
	if error != OK or stored_version not in [1, SAVE_VERSION]:
		last_error = "Arquivo de histórico ausente ou incompatível."
		return false
	var records: Variant = config.get_value("history", "records", [])
	if not records is Array:
		last_error = "Formato do histórico inválido."
		return false
	for record in records:
		if record is Dictionary and record.has("id"):
			_history.append(record.duplicate(true))
	var lifetime: Variant = config.get_value("history", "lifetime_stats", {})
	if lifetime is Dictionary:
		_lifetime_stats = lifetime.duplicate(true)
	if stored_version == 1 and _lifetime_stats.is_empty():
		for record in _history:
			_accumulate_lifetime(record)
	if _history.size() > clampi(history_limit, 1, 200):
		_history.resize(clampi(history_limit, 1, 200))
	return true
