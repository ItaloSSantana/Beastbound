extends Node

signal unit_updated(unit: CombatantData)
signal attack_resolved(attacker_id: StringName, target_id: StringName, damage: int, target_defeated: bool)
signal wave_changed(wave_number: int, total_waves: int)
signal battle_status_changed(status: StringName)
signal battle_ended(victory: bool, wave_number: int)

@onready var _hero_roster: Node = get_node("/root/HeroRoster")
@onready var _combat_session: Node = get_node("/root/CombatSession")
@onready var _wave_manager: Node = get_parent().get_node("WaveManager")
@onready var _ui: Node = get_parent().get_node("CombatUI")
@onready var _journey: Node = get_parent().get_node("JourneyController")
@onready var _reward_manager: Node = get_node("/root/RewardManager")

var _party: Array[CombatantData] = []
var _enemies: Array[CombatantData] = []
var _units_by_id: Dictionary = {}
var _attack_timers: Dictionary = {}
var _target_cursors: Dictionary = {&"party": 0, &"enemies": 0}
var _restored_attack_delays: Dictionary = {}
var _battle_active := false
var _is_restoring_snapshot := false
var _victory_resolving := false

func _ready() -> void:
	unit_updated.connect(Callable(_ui, "update_unit"))
	attack_resolved.connect(Callable(_ui, "show_attack_feedback"))
	wave_changed.connect(Callable(_ui, "update_wave"))
	battle_status_changed.connect(Callable(_ui, "set_battle_status"))
	battle_ended.connect(Callable(_ui, "show_battle_end"))
	_wave_manager.connect("wave_started", Callable(self, "_on_wave_started"))
	_wave_manager.connect("campaign_completed", Callable(self, "_on_campaign_completed"))
	_journey.connect("encounter_ready", Callable(self, "_on_encounter_ready"))
	_journey.connect("victory_exit_finished", Callable(self, "_on_victory_exit_finished"))
	_hero_roster.connect("hero_progress_changed", Callable(self, "_on_hero_progress_changed"))
	_ui.connect("restart_requested", Callable(self, "restart_battle"))

	var snapshot: Dictionary = _combat_session.call(
		"take_battle_snapshot_for", _hero_roster.call("get_team_ids")
	)
	if snapshot.is_empty():
		_start_new_battle()
	else:
		_restore_battle(snapshot)

func _exit_tree() -> void:
	if _battle_active:
		_combat_session.call("store_battle_snapshot", _build_battle_snapshot())

func restart_battle() -> void:
	_stop_all_attack_timers()
	_wave_manager.call("stop")
	_combat_session.call("clear_battle_snapshot")
	_victory_resolving = false
	_start_new_battle(true)

func get_party() -> Array[CombatantData]:
	return _party.duplicate()

func get_enemies() -> Array[CombatantData]:
	return _enemies.duplicate()

func is_battle_active() -> bool:
	return _battle_active

func _start_new_battle(restore_health: bool = false) -> void:
	_ui.call("reset_for_new_battle")
	_battle_active = true
	_is_restoring_snapshot = false
	_victory_resolving = false
	_party = _get_active_party()
	_enemies.clear()
	_units_by_id.clear()
	_target_cursors = {&"party": 0, &"enemies": 0}
	_restored_attack_delays.clear()
	for hero in _party:
		if restore_health:
			hero.current_hp = hero.max_hp
	_ui.call("configure_party", _party)
	for hero in _party:
		_units_by_id[hero.id] = hero
		unit_updated.emit(hero)
	_journey.call("start_journey", _unit_ids(_party))
	battle_status_changed.emit(&"walking")
	_reward_manager.call("begin_run")
	_wave_manager.call("begin_run")
	if _party.is_empty():
		call_deferred("_finish_battle", false)

func _get_active_party() -> Array[CombatantData]:
	var party: Array[CombatantData] = []
	var roster_party: Array = _hero_roster.call("get_combat_party")
	for unit_variant in roster_party:
		var unit := unit_variant as CombatantData
		if unit != null:
			party.append(unit)
	return party

func _restore_battle(snapshot: Dictionary) -> void:
	_ui.call("reset_for_new_battle")
	_battle_active = true
	_is_restoring_snapshot = true
	_victory_resolving = false
	_party = _deserialize_units(snapshot.get("party", []))
	_enemies.clear()
	_units_by_id.clear()
	_target_cursors = snapshot.get("target_cursors", {&"party": 0, &"enemies": 0}).duplicate(true)
	_restored_attack_delays = snapshot.get("attack_time_left", {}).duplicate(true)
	_ui.call("configure_party", _party)
	for hero in _party:
		_units_by_id[hero.id] = hero
		unit_updated.emit(hero)

	var saved_enemies := _deserialize_units(snapshot.get("enemies", []))
	var wave_number := int(snapshot.get("wave_number", 1))
	var transition_pending := bool(snapshot.get("transition_pending", false))
	_wave_manager.call(
		"restore_run",
		wave_number,
		saved_enemies,
		transition_pending,
		float(snapshot.get("next_wave_time_left", 0.0))
	)
	_is_restoring_snapshot = false
	wave_changed.emit(wave_number, int(_wave_manager.get("MAX_WAVES")))
	var journey_snapshot: Dictionary = snapshot.get("journey", {})
	if journey_snapshot.is_empty():
		journey_snapshot = {
			"journey_state": snapshot.get("journey_state", &"combat"),
			"walk_progress": snapshot.get("walk_progress", 0.0),
			"background_offsets": snapshot.get("background_offsets", {}),
		}
	var restored_state := StringName(journey_snapshot.get("journey_state", &"combat"))
	_journey.call("restore_state", journey_snapshot, _unit_ids(_party), _unit_ids(_enemies))
	match restored_state:
		&"walking":
			battle_status_changed.emit(&"walking")
		&"encounter":
			battle_status_changed.emit(&"encounter")
			_journey.call("begin_encounter", _unit_ids(_enemies))
		&"victory":
			_victory_resolving = true
			_stop_all_attack_timers()
			battle_status_changed.emit(&"victory")
			_journey.call("play_victory_exit")
		&"defeat":
			call_deferred("_finish_battle", false)
		_:
			_journey.call("enter_combat")
			battle_status_changed.emit(&"combat")
			_start_combat_timers(_restored_attack_delays)
	_restored_attack_delays.clear()
	if _party.is_empty():
		call_deferred("_finish_battle", false)

func _build_battle_snapshot() -> Dictionary:
	var attack_time_left: Dictionary = {}
	for unit_id in _attack_timers:
		var timer := _attack_timers[unit_id] as Timer
		if is_instance_valid(timer):
			attack_time_left[unit_id] = timer.time_left
	var journey_snapshot: Dictionary = _journey.call("get_snapshot")
	return {
		"team_ids": _hero_roster.call("get_team_ids"),
		"party": _serialize_units(_party),
		"enemies": _serialize_units(_enemies),
		"wave_number": int(_wave_manager.get("current_wave")),
		"transition_pending": bool(_wave_manager.call("is_transition_pending")),
		"next_wave_time_left": float(_wave_manager.call("get_transition_time_left")),
		"target_cursors": _target_cursors.duplicate(true),
		"attack_time_left": attack_time_left,
		"journey": journey_snapshot,
		"journey_state": journey_snapshot.get("journey_state", &"combat"),
		"walk_progress": journey_snapshot.get("walk_progress", 0.0),
		"background_offsets": journey_snapshot.get("background_offsets", {}),
	}

func _serialize_units(units: Array) -> Array[Dictionary]:
	var serialized: Array[Dictionary] = []
	for unit_variant in units:
		var unit := unit_variant as CombatantData
		if unit == null:
			continue
		serialized.append({
			"id": unit.id,
			"display_name": unit.display_name,
			"is_enemy": unit.is_enemy,
			"max_hp": unit.max_hp,
			"current_hp": unit.current_hp,
			"attack": unit.attack,
			"defense": unit.defense,
			"attack_speed": unit.attack_speed,
			"level": unit.level,
		})
	return serialized

func _deserialize_units(serialized: Array) -> Array[CombatantData]:
	var units: Array[CombatantData] = []
	for entry_variant in serialized:
		var entry: Dictionary = entry_variant
		units.append(CombatantData.new(
			entry["id"],
			str(entry["display_name"]),
			bool(entry["is_enemy"]),
			int(entry["max_hp"]),
			int(entry["attack"]),
			int(entry["defense"]),
			float(entry["attack_speed"]),
			int(entry["level"]),
			int(entry["current_hp"])
		))
	return units

func _unit_ids(units: Array) -> Array[StringName]:
	var ids: Array[StringName] = []
	for unit_variant in units:
		var unit := unit_variant as CombatantData
		if unit != null:
			ids.append(unit.id)
	return ids

func _on_wave_started(wave_number: int, total_waves: int, wave_enemies: Array) -> void:
	if not _battle_active:
		return
	for old_enemy in _enemies:
		_stop_attack_timer(old_enemy.id)
		_units_by_id.erase(old_enemy.id)
		_journey.call("reset_enemy", old_enemy.id)
	_enemies.clear()
	for unit_variant in wave_enemies:
		var enemy := unit_variant as CombatantData
		if enemy == null:
			continue
		_enemies.append(enemy)
		_units_by_id[enemy.id] = enemy
		unit_updated.emit(enemy)
	wave_changed.emit(wave_number, total_waves)
	if not _is_restoring_snapshot:
		_reward_manager.call("begin_wave", wave_number, _unit_ids(_party))
		battle_status_changed.emit(&"encounter")
		_journey.call("begin_encounter", _unit_ids(_enemies))

func _on_encounter_ready() -> void:
	if not _battle_active:
		return
	_journey.call("enter_combat")
	battle_status_changed.emit(&"combat")
	_start_combat_timers(_restored_attack_delays)
	_restored_attack_delays.clear()

func _start_combat_timers(attack_delays: Dictionary) -> void:
	if not _battle_active:
		return
	for hero in _party:
		_start_attack_timer(hero, float(attack_delays.get(hero.id, -1.0)))
	for enemy in _enemies:
		_start_attack_timer(enemy, float(attack_delays.get(enemy.id, -1.0)))

func _start_attack_timer(unit: CombatantData, first_delay: float = -1.0) -> void:
	if not _battle_active or not unit.is_alive():
		return
	if StringName(_journey.get("current_state")) != &"combat":
		return
	_stop_attack_timer(unit.id)
	var timer := Timer.new()
	timer.name = "AttackTimer_%s" % String(unit.id)
	timer.one_shot = first_delay >= 0.0
	timer.wait_time = 1.0 / unit.attack_speed
	_attack_timers[unit.id] = timer
	add_child(timer)
	timer.timeout.connect(_on_attack_timer_timeout.bind(unit.id))
	if timer.one_shot:
		timer.start(maxf(0.001, first_delay))
	else:
		timer.start()

func _stop_attack_timer(unit_id: StringName) -> void:
	if not _attack_timers.has(unit_id):
		return
	var timer := _attack_timers[unit_id] as Timer
	_attack_timers.erase(unit_id)
	if is_instance_valid(timer):
		timer.stop()
		timer.queue_free()

func _stop_all_attack_timers() -> void:
	for unit_id in _attack_timers.keys():
		_stop_attack_timer(unit_id)

func _on_attack_timer_timeout(unit_id: StringName) -> void:
	var timer := _attack_timers.get(unit_id) as Timer
	var is_restored_first_attack := is_instance_valid(timer) and timer.one_shot
	if is_restored_first_attack:
		_stop_attack_timer(unit_id)
	if not _battle_active or StringName(_journey.get("current_state")) != &"combat":
		return
	var attacker := _units_by_id.get(unit_id) as CombatantData
	if attacker == null or not attacker.is_alive():
		_stop_attack_timer(unit_id)
		return
	var target := _choose_target(attacker)
	if target == null:
		if is_restored_first_attack:
			_start_attack_timer(attacker)
		return
	var damage := attacker.damage_against(target)
	var applied_damage := target.receive_damage(damage)
	if applied_damage <= 0:
		if is_restored_first_attack:
			_start_attack_timer(attacker)
		return
	unit_updated.emit(target)
	var defeated := not target.is_alive()
	attack_resolved.emit(attacker.id, target.id, applied_damage, defeated)
	_journey.call("play_attack", attacker.id, target.id)
	if defeated:
		_stop_attack_timer(target.id)
		if target.is_enemy:
			_reward_manager.call(
				"register_enemy_defeat",
				target.id,
				int(_wave_manager.get("current_wave")),
				target.get_instance_id(),
				_unit_ids(_party)
			)
			if _are_all_defeated(_enemies):
				_begin_victory_exit()
		elif not target.is_enemy and _are_all_defeated(_party):
			_finish_battle(false)
	if (
		is_restored_first_attack
		and _battle_active
		and StringName(_journey.get("current_state")) == &"combat"
		and attacker.is_alive()
	):
		_start_attack_timer(attacker)

func _choose_target(attacker: CombatantData) -> CombatantData:
	var candidates: Array[CombatantData] = _party if attacker.is_enemy else _enemies
	var living_candidates: Array[CombatantData] = []
	for candidate in candidates:
		if candidate.is_alive():
			living_candidates.append(candidate)
	if living_candidates.is_empty():
		return null
	var side: StringName = &"party" if attacker.is_enemy else &"enemies"
	var cursor := int(_target_cursors.get(side, 0))
	var target := living_candidates[cursor % living_candidates.size()]
	_target_cursors[side] = cursor + 1
	return target

func _are_all_defeated(units: Array[CombatantData]) -> bool:
	if units.is_empty():
		return true
	for unit in units:
		if unit.is_alive():
			return false
	return true

func _begin_victory_exit() -> void:
	if not _battle_active or _victory_resolving:
		return
	_victory_resolving = true
	_stop_all_attack_timers()
	battle_status_changed.emit(&"victory")
	_journey.call("play_victory_exit")

func _on_victory_exit_finished() -> void:
	if not _battle_active or not _victory_resolving:
		return
	_victory_resolving = false
	var wave_number := int(_wave_manager.get("current_wave"))
	_reward_manager.call("complete_wave", wave_number)
	for enemy in _enemies:
		_units_by_id.erase(enemy.id)
	_enemies.clear()
	if wave_number >= int(_wave_manager.get("MAX_WAVES")):
		_wave_manager.call("complete_current_wave")
		return
	_journey.call("resume_walking")
	battle_status_changed.emit(&"walking")
	_wave_manager.call("complete_current_wave")

func _finish_battle(victory: bool) -> void:
	if not _battle_active:
		return
	_battle_active = false
	_victory_resolving = false
	_wave_manager.call("stop")
	_stop_all_attack_timers()
	if victory:
		battle_status_changed.emit(&"victory")
	else:
		_journey.call("set_defeat")
		battle_status_changed.emit(&"defeat")
	battle_ended.emit(victory, int(_wave_manager.get("current_wave")))

func _on_campaign_completed() -> void:
	_finish_battle(true)

func _on_hero_progress_changed(hero_id: StringName) -> void:
	var profile := _hero_roster.call("get_profile", hero_id) as HeroProfile
	if profile == null:
		return
	for hero in _party:
		if hero.id == hero_id:
			hero.level = profile.level
			unit_updated.emit(hero)
