extends Node

signal unit_updated(unit: CombatantData)
signal attack_resolved(attacker_id: StringName, target_id: StringName, damage: int, target_defeated: bool)
signal wave_changed(wave_number: int, total_waves: int)
signal battle_status_changed(status: StringName)
signal battle_ended(victory: bool, wave_number: int)
signal battle_reset(party: Array)
signal wave_started(wave_number: int, total_waves: int, enemies: Array)
signal wave_completed(wave_number: int, summary: Dictionary, enemy_ids: Array)
signal pause_changed(is_paused: bool)
signal repeat_changed(is_enabled: bool)
signal team_formation_pending_changed(is_pending: bool)
signal automatic_restart_started(reason: StringName)
signal phase_completed_notice(completed_id: StringName, next_id: StringName, reason: StringName)

const ENCOUNTER_DURATION := 1.45
const VICTORY_EXIT_DURATION := 0.72
const WaveManagerScript = preload("res://scripts/combat/wave_manager.gd")
# Prototype distances in the 1080-wide combat area's local coordinates.
# Keep legacy IDs and all existing damage / attack speed stats.
const MELEE_RANGE := {&"tigran": 185.0, &"brutus": 145.0, &"niko": 125.0}
const MELEE_SPEED := {&"tigran": 480.0, &"brutus": 400.0, &"niko": 580.0}
const PARTY_ANCHORS := [Vector2(71.820312, 760.125), Vector2(309.414062, 720.21875)]
const ENEMY_ANCHORS := {&"slime": Vector2(606.414062, 730.671875), &"mushroom": Vector2(795.414062, 759.171875)}
const WALK_ADVANCE := 26.0
const POSITION_EPSILON := 0.5

var _hero_roster: Node
var _wave_manager: Node
var _reward_manager: Node
var _map_progression: Node
var _encounter_timer: Timer
var _victory_exit_timer: Timer

var _party: Array[CombatantData] = []
var _enemies: Array[CombatantData] = []
var _units_by_id: Dictionary = {}
var _attack_timers: Dictionary = {}
var _combat_positions: Dictionary = {}
var _formation_anchors: Dictionary = {}
var _target_cursors: Dictionary = {&"party": 0, &"enemies": 0}
var _active_team_ids: Array[StringName] = []
var _battle_status: StringName = &"walking"
var _battle_active := false
var _is_paused := false
var _repeat_enabled := false
var _formation_change_pending := false
var _victory_resolving := false
var _battle_generation := 0
var _active_phase_id: StringName = &"1-3"
var _active_difficulty_id: StringName = &"normal"
var _enemy_reward_serial := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_hero_roster = get_node("/root/HeroRoster")
	_reward_manager = get_node("/root/RewardManager")
	_map_progression = get_node("/root/MapProgression")
	_active_phase_id = StringName(_map_progression.call("get_current_phase_id"))
	_active_difficulty_id = StringName(_map_progression.call("get_selected_difficulty", _active_phase_id))
	_wave_manager = Node.new()
	_wave_manager.name = "WaveManager"
	_wave_manager.set_script(WaveManagerScript)
	add_child(_wave_manager)
	_encounter_timer = _create_timer("EncounterClock", _on_encounter_timer_timeout)
	_victory_exit_timer = _create_timer("VictoryExitClock", _on_victory_exit_timer_timeout)
	_wave_manager.connect("wave_started", Callable(self, "_on_wave_started"))
	_wave_manager.connect("campaign_completed", Callable(self, "_on_campaign_completed"))
	_hero_roster.connect("team_changed", Callable(self, "_on_hero_team_changed"))
	_hero_roster.connect("hero_progress_changed", Callable(self, "_on_hero_progress_changed"))
	_start_new_battle(false)

func _create_timer(timer_name: String, timeout_callback: Callable) -> Timer:
	var timer := Timer.new()
	timer.name = timer_name
	timer.one_shot = true
	timer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(timer)
	timer.timeout.connect(timeout_callback)
	return timer

func get_party() -> Array[CombatantData]:
	return _party.duplicate()

func get_enemies() -> Array[CombatantData]:
	return _enemies.duplicate()

func get_enemy_ids() -> Array[StringName]:
	return _unit_ids(_enemies)

func get_active_team_ids() -> Array[StringName]:
	return _active_team_ids.duplicate()

func get_wave_manager() -> Node:
	return _wave_manager

func get_battle_status() -> StringName:
	return _battle_status

func get_current_wave() -> int:
	return int(_wave_manager.get("current_wave"))

func get_total_waves() -> int:
	return int(_wave_manager.call("get_total_waves"))

func get_active_phase_id() -> StringName:
	return _active_phase_id

func get_active_difficulty_id() -> StringName:
	return _active_difficulty_id

func is_battle_active() -> bool:
	return _battle_active

func is_paused() -> bool:
	return _is_paused

func is_repeat_enabled() -> bool:
	return _repeat_enabled

func has_pending_team_formation() -> bool:
	return _formation_change_pending

func get_battle_state() -> Dictionary:
	return {
		"party": get_party(),
		"enemies": get_enemies(),
		"party_ids": _unit_ids(_party),
		"enemy_ids": _unit_ids(_enemies),
		"battle_status": _battle_status,
		"battle_active": _battle_active,
		"wave_number": get_current_wave(),
		"total_waves": get_total_waves(),
		"phase_id": _active_phase_id,
		"difficulty_id": _active_difficulty_id,
		"is_paused": _is_paused,
		"repeat_enabled": _repeat_enabled,
		"transition_pending": bool(_wave_manager.call("is_transition_pending")),
	}

func set_paused(paused: bool) -> void:
	if _is_paused == paused:
		return
	_is_paused = paused
	if is_instance_valid(_encounter_timer):
		_encounter_timer.paused = paused
	if is_instance_valid(_victory_exit_timer):
		_victory_exit_timer.paused = paused
	for timer_variant in _attack_timers.values():
		var timer := timer_variant as Timer
		if is_instance_valid(timer):
			timer.paused = paused
	if is_instance_valid(_wave_manager):
		_wave_manager.call("set_paused", paused)
	pause_changed.emit(_is_paused)

func toggle_pause() -> bool:
	set_paused(not _is_paused)
	return _is_paused

func set_repeat_enabled(enabled: bool) -> void:
	if _repeat_enabled == enabled:
		return
	_repeat_enabled = enabled
	repeat_changed.emit(_repeat_enabled)

func toggle_repeat() -> bool:
	set_repeat_enabled(not _repeat_enabled)
	return _repeat_enabled

func apply_pending_team_formation() -> bool:
	var requested_team := _to_string_names(_hero_roster.call("get_team_ids"))
	if _same_team(requested_team, _active_team_ids):
		_set_formation_pending(false)
		return false
	var active_wave := int(_reward_manager.call("get_active_wave"))
	if active_wave > 0:
		_reward_manager.call("complete_wave", active_wave)
	_start_new_battle(true)
	return true

func restart_battle() -> void:
	if _battle_active:
		return
	_start_new_battle(true)

func start_phase(phase_id: StringName, difficulty_id: StringName, replacement_confirmed: bool = false) -> bool:
	if not bool(_map_progression.call("can_start_phase", phase_id)):
		return false
	if not bool(_map_progression.call("is_difficulty_unlocked", difficulty_id)):
		return false
	if not bool(_map_progression.call("select_difficulty", phase_id, difficulty_id)):
		return false
	if _battle_active and phase_id == _active_phase_id and difficulty_id == _active_difficulty_id:
		return true
	if _battle_active and not replacement_confirmed:
		return false
	var active_wave := int(_reward_manager.call("get_active_wave"))
	if active_wave > 0:
		_reward_manager.call("complete_wave", active_wave)
	_active_phase_id = phase_id
	_active_difficulty_id = difficulty_id
	_start_new_battle(true)
	return true
func _start_new_battle(restore_health: bool) -> void:
	_battle_generation += 1
	_battle_active = true
	_victory_resolving = false
	_encounter_timer.stop()
	_victory_exit_timer.stop()
	_stop_all_attack_timers()
	_wave_manager.call("stop")
	_combat_positions.clear()
	_formation_anchors.clear()
	_party = _get_active_party()
	_active_team_ids = _to_string_names(_hero_roster.call("get_team_ids"))
	_set_formation_pending(false)
	_enemies.clear()
	_units_by_id.clear()
	_target_cursors = {&"party": 0, &"enemies": 0}
	for hero in _party:
		if restore_health:
			hero.current_hp = hero.max_hp
		_units_by_id[hero.id] = hero

	var phase_data: Variant = _map_progression.call("get_phase", _active_phase_id)
	var phase_wave_count := 15 if phase_data == null else int(phase_data.wave_count)
	_wave_manager.call("configure", phase_wave_count)
	_reward_manager.call("begin_run")
	_wave_manager.call("begin_run")
	_wave_manager.call("set_paused", _is_paused)
	battle_reset.emit(_party.duplicate())
	for hero in _party:
		unit_updated.emit(hero)
	wave_changed.emit(0, get_total_waves())
	_set_battle_status(&"walking")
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

func _on_hero_team_changed() -> void:
	var requested_team := _to_string_names(_hero_roster.call("get_team_ids"))
	_set_formation_pending(not _same_team(requested_team, _active_team_ids))

func _set_formation_pending(pending: bool) -> void:
	if _formation_change_pending == pending:
		return
	_formation_change_pending = pending
	team_formation_pending_changed.emit(_formation_change_pending)

func _set_battle_status(status: StringName) -> void:
	_battle_status = status
	battle_status_changed.emit(status)

func _on_wave_started(wave_number: int, total_waves: int, wave_enemies: Array) -> void:
	if not _battle_active:
		return
	_enemies.clear()
	for unit_variant in wave_enemies:
		var enemy := unit_variant as CombatantData
		if enemy == null:
			continue
		_enemies.append(enemy)
		_units_by_id[enemy.id] = enemy
		unit_updated.emit(enemy)
	wave_changed.emit(wave_number, total_waves)
	_reward_manager.call("begin_wave", wave_number, _unit_ids(_party))
	wave_started.emit(wave_number, total_waves, _enemies.duplicate())
	_set_battle_status(&"encounter")
	_encounter_timer.start(ENCOUNTER_DURATION)
	_encounter_timer.paused = _is_paused

func _on_encounter_timer_timeout() -> void:
	if not _battle_active or _is_paused or _battle_status != &"encounter":
		return
	_initialize_combat_positions()
	_set_battle_status(&"combat")
	_start_combat_timers()

# Positions belong to the global simulation, not to the disposable Adventure scene.
func _initialize_combat_positions() -> void:
	_combat_positions.clear()
	_formation_anchors.clear()
	for index in range(_party.size()):
		var hero := _party[index]
		var anchor: Vector2 = PARTY_ANCHORS[mini(index, PARTY_ANCHORS.size() - 1)]
		_formation_anchors[hero.id] = anchor
		_combat_positions[hero.id] = anchor + Vector2(WALK_ADVANCE, 0.0)

func get_hero_attack_range(hero_id: StringName) -> float:
	# Zero denotes the existing ranged behavior (no melee approach).
	return float(MELEE_RANGE.get(hero_id, 0.0))

func get_hero_combat_offset(hero_id: StringName) -> Vector2:
	var anchor: Vector2 = _formation_anchors.get(hero_id, Vector2.ZERO)
	var position: Vector2 = _combat_positions.get(hero_id, anchor)
	return position - anchor

func _get_melee_target() -> CombatantData:
	var nearest: CombatantData = null
	var nearest_x := INF
	for enemy in _enemies:
		if not enemy.is_alive() or not ENEMY_ANCHORS.has(enemy.id):
			continue
		var anchor: Vector2 = ENEMY_ANCHORS[enemy.id]
		if anchor.x < nearest_x:
			nearest = enemy
			nearest_x = anchor.x
	return nearest

func _melee_goal(hero_id: StringName, target: CombatantData) -> Vector2:
	var enemy_anchor: Vector2 = ENEMY_ANCHORS[target.id]
	var slot := _active_team_ids.find(hero_id)
	# Separate two front-line heroes in depth, without passing through the enemy.
	var lane := 0.0
	var other_alive := false
	var other_melee := false
	for hero in _party:
		if hero.id != hero_id and hero.is_alive():
			other_alive = true
			other_melee = MELEE_RANGE.has(hero.id)
	if other_melee:
		lane = 75.0 if slot == 0 else -75.0
	elif other_alive and slot == 0:
		# Leave the second (ranged) slot's health panel and sprite behind.
		lane = 95.0
	return Vector2(enemy_anchor.x - get_hero_attack_range(hero_id), enemy_anchor.y + lane)

func is_hero_approaching(hero_id: StringName) -> bool:
	if _battle_status != &"combat" or not MELEE_RANGE.has(hero_id) or not _combat_positions.has(hero_id):
		return false
	var hero := _units_by_id.get(hero_id) as CombatantData
	var target := _get_melee_target()
	if hero == null or not hero.is_alive() or target == null:
		return false
	var position: Vector2 = _combat_positions[hero_id]
	return position.distance_to(_melee_goal(hero_id, target)) > POSITION_EPSILON

func _process(delta: float) -> void:
	if not _battle_active or _is_paused or _battle_status != &"combat":
		return
	for hero in _party:
		if not hero.is_alive() or not MELEE_RANGE.has(hero.id) or not _combat_positions.has(hero.id):
			continue
		var target := _get_melee_target()
		if target == null:
			_stop_attack_timer(hero.id)
			continue
		var goal := _melee_goal(hero.id, target)
		var position: Vector2 = _combat_positions[hero.id]
		if position.distance_to(goal) > POSITION_EPSILON:
			_stop_attack_timer(hero.id)
			position = position.move_toward(goal, float(MELEE_SPEED[hero.id]) * delta)
			_combat_positions[hero.id] = position
		if position.distance_to(goal) <= POSITION_EPSILON:
			_combat_positions[hero.id] = goal
			if not _attack_timers.has(hero.id):
				_start_attack_timer(hero)

func _start_combat_timers() -> void:
	if not _battle_active or _is_paused or _battle_status != &"combat":
		return
	for hero in _party:
		_start_attack_timer(hero)
	for enemy in _enemies:
		_start_attack_timer(enemy)

func _start_attack_timer(unit: CombatantData) -> void:
	if not _battle_active or _is_paused or not unit.is_alive() or _battle_status != &"combat":
		return
	if MELEE_RANGE.has(unit.id) and (_get_melee_target() == null or is_hero_approaching(unit.id)):
		return
	_stop_attack_timer(unit.id)
	var timer := Timer.new()
	timer.name = "AttackTimer_%s" % String(unit.id)
	timer.one_shot = false
	timer.process_mode = Node.PROCESS_MODE_ALWAYS
	timer.wait_time = 1.0 / unit.attack_speed
	_attack_timers[unit.id] = timer
	add_child(timer)
	timer.timeout.connect(_on_attack_timer_timeout.bind(unit.id))
	timer.start()

# Read-only timing for visual anticipation; never changes the attack cadence.
func get_attack_visual_timing(unit_id: StringName) -> Vector2:
	if is_hero_approaching(unit_id):
		return Vector2.ZERO
	var timer := _attack_timers.get(unit_id) as Timer
	if not is_instance_valid(timer) or timer.is_stopped():
		# A resolved hit can be presented while its timer is being stopped.
		# Preserve the real interval for recovery, but do not predict another hit.
		var unit := _units_by_id.get(unit_id) as CombatantData
		if unit != null and unit.attack_speed > 0.0:
			return Vector2(1.0 / unit.attack_speed, 0.0)
		return Vector2.ZERO
	return Vector2(timer.wait_time, timer.time_left)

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
		_stop_attack_timer(StringName(unit_id))

func _on_attack_timer_timeout(unit_id: StringName) -> void:
	if not _battle_active or _is_paused or _battle_status != &"combat":
		return
	var attacker := _units_by_id.get(unit_id) as CombatantData
	if attacker == null or not attacker.is_alive():
		_stop_attack_timer(unit_id)
		return
	var target: CombatantData
	if MELEE_RANGE.has(attacker.id):
		target = _get_melee_target()
		# Recheck at the actual hit, including a target defeated by another hero.
		if target == null or not _combat_positions.has(attacker.id) or is_hero_approaching(attacker.id):
			_stop_attack_timer(attacker.id)
			return
	else:
		target = _choose_target(attacker)
	if target == null:
		return
	var damage := attacker.damage_against(target)
	var applied_damage := target.receive_damage(damage)
	if applied_damage <= 0:
		return
	unit_updated.emit(target)
	var defeated := not target.is_alive()
	attack_resolved.emit(attacker.id, target.id, applied_damage, defeated)
	if defeated:
		_stop_attack_timer(target.id)
		if target.is_enemy:
			_enemy_reward_serial += 1
			var reward_key := "%d:%d:%d:%s" % [
				_battle_generation,
				get_current_wave(),
				_enemy_reward_serial,
				String(target.id),
			]
			_reward_manager.call(
				"register_enemy_defeat",
				target.id,
				get_current_wave(),
				reward_key,
				_unit_ids(_party)
			)
			if _are_all_defeated(_enemies):
				_begin_victory_exit()
		elif _are_all_defeated(_party):
			_handle_party_defeat()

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
	_set_battle_status(&"victory")
	_victory_exit_timer.start(VICTORY_EXIT_DURATION)
	_victory_exit_timer.paused = _is_paused

func _on_victory_exit_timer_timeout() -> void:
	if not _battle_active or _is_paused or not _victory_resolving:
		return
	_victory_resolving = false
	var wave_number := get_current_wave()
	var old_enemy_ids := _unit_ids(_enemies)
	var summary: Dictionary = _reward_manager.call("complete_wave", wave_number)
	wave_completed.emit(wave_number, summary, old_enemy_ids)
	for enemy in _enemies:
		_units_by_id.erase(enemy.id)
	_enemies.clear()
	if wave_number >= get_total_waves():
		_wave_manager.call("complete_current_wave")
		return
	_set_battle_status(&"walking")
	_wave_manager.call("complete_current_wave")

func _handle_party_defeat() -> void:
	if not _battle_active:
		return
	_stop_all_attack_timers()
	_encounter_timer.stop()
	_victory_exit_timer.stop()
	_victory_resolving = false
	_wave_manager.call("stop")
	var active_wave := int(_reward_manager.call("get_active_wave"))
	if active_wave > 0:
		_reward_manager.call("complete_wave", active_wave)
	automatic_restart_started.emit(&"defeat")
	_start_new_battle(true)

func _finish_battle(victory: bool) -> void:
	if not _battle_active:
		return
	_battle_active = false
	_victory_resolving = false
	_wave_manager.call("stop")
	_encounter_timer.stop()
	_victory_exit_timer.stop()
	_stop_all_attack_timers()
	if victory:
		_set_battle_status(&"victory")
	else:
		_set_battle_status(&"defeat")
	battle_ended.emit(victory, get_current_wave())

func _on_campaign_completed() -> void:
	if not _battle_active:
		return
	if StringName(_map_progression.call("get_phase_state", _active_phase_id)) != &"completed":
		_map_progression.call("complete_phase", _active_phase_id)
	var completed_id := _active_phase_id
	var phase: Variant = _map_progression.call("get_phase", completed_id)
	var next_id := &""
	if phase != null:
		if int(phase.phase_number) < 10:
			next_id = StringName("%d-%d" % [int(phase.chapter_id), int(phase.phase_number) + 1])
		else:
			next_id = StringName("%d-1" % (int(phase.chapter_id) + 1))
	var reason := &"campaign"
	if not _repeat_enabled:
		if not next_id.is_empty() and bool(_map_progression.call("can_start_phase", next_id)) and bool(_map_progression.call("select_difficulty", next_id, _active_difficulty_id)):
			_active_phase_id = next_id
			reason = &"chapter" if int(phase.phase_number) == 10 else &"advance"
		else:
			reason = &"campaign_end"
	phase_completed_notice.emit(completed_id, _active_phase_id, reason)
	automatic_restart_started.emit(reason)
	_start_new_battle(true)

func _on_hero_progress_changed(hero_id: StringName) -> void:
	var profile := _hero_roster.call("get_profile", hero_id) as HeroProfile
	if profile == null:
		return
	for hero in _party:
		if hero.id == hero_id:
			hero.level = profile.level
			unit_updated.emit(hero)

func _unit_ids(units: Array) -> Array[StringName]:
	var ids: Array[StringName] = []
	for unit_variant in units:
		var unit := unit_variant as CombatantData
		if unit != null:
			ids.append(unit.id)
	return ids

func _to_string_names(values: Array) -> Array[StringName]:
	var result: Array[StringName] = []
	for value in values:
		result.append(StringName(value))
	return result

func _same_team(first: Array[StringName], second: Array[StringName]) -> bool:
	if first.size() != second.size():
		return false
	for index in range(first.size()):
		if first[index] != second[index]:
			return false
	return true

