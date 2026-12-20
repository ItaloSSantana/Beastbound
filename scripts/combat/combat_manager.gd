extends Node

signal unit_updated(unit: CombatantData)
signal attack_resolved(attacker_id: StringName, target_id: StringName, damage: int, target_defeated: bool)
signal attack_details(attacker_id: StringName, target_id: StringName, result: Dictionary)
signal skill_used(attacker_id: StringName, skill_id: StringName)
signal status_effect_applied(source_id: StringName, target_id: StringName, effect_id: StringName, positive: bool)
signal healing_resolved(caster_id: StringName, target_id: StringName, amount: int, source: StringName)
signal wave_changed(wave_number: int, total_waves: int)
signal battle_status_changed(status: StringName)
signal battle_ended(victory: bool, wave_number: int)
signal battle_reset(party: Array)
signal wave_started(wave_number: int, total_waves: int, enemies: Array)
signal wave_completed(wave_number: int, summary: Dictionary, enemy_ids: Array)
signal pause_changed(is_paused: bool)
signal repeat_changed(is_enabled: bool)
signal enemy_ability_telegraph(enemy_id: StringName, ability_id: StringName, duration: float)
signal boss_phase_changed(enemy_id: StringName, phase_id: StringName, telegraph_seconds: float)
signal team_formation_pending_changed(is_pending: bool)
signal automatic_restart_started(reason: StringName)
signal phase_completed_notice(completed_id: StringName, next_id: StringName, reason: StringName, first_clear: bool)

const ENCOUNTER_DURATION := 1.45
const VICTORY_EXIT_DURATION := 0.72
const WALK_REFRAME_SPEED := 420.0
const WALK_CATCHUP_SPEED := 200.0
const WALK_RAMP_TIME := 0.30
const ENCOUNTER_BRAKE_TIME := 0.52
const WaveManagerScript = preload("res://scripts/combat/wave_manager.gd")
const Battlefield = preload("res://scripts/combat/battlefield_layout.gd")
const SkillCatalogScript = preload("res://scripts/combat/skill_catalog.gd")
const ContentCatalogScript = preload("res://scripts/combat/enemy_content_catalog.gd")
const CombatHitServiceScript = preload("res://scripts/combat/combat_hit_service.gd")

var _bond_manager: Node
var _hero_roster: Node
var _wave_manager: Node
var _reward_manager: Node
var _map_progression: Node
var _hit_service := CombatHitServiceScript.new()
var _encounter_timer
var _victory_exit_timer
var _lab_clock

var _party: Array[CombatantData] = []
var _enemies: Array[CombatantData] = []
var _units_by_id: Dictionary = {}
var _attack_timers: Dictionary = {}
var _hero_positions: Dictionary = {}
var _combat_origin_positions: Dictionary = {}
var balance_lab_quiet := false
var balance_lab_fast_ticks := false
var _lab_quiet_has_effects := false
var balance_lab_profile := false
var lab_combat_usec := 0
var lab_combat_frames := 0
var lab_journey_usec := 0
var lab_journey_frames := 0
var lab_attack_usec := 0
var lab_attack_callbacks := 0
var balance_lab_trace := false
var lab_last_process_delta := 0.0
var _combat_camera_offset := 0.0
var _journey_walk_progress := 0.0
var _journey_camera_travel := 0.0
var _journey_walk_mix := 1.0
var _melee_recovery: Dictionary = {}
var _target_cursors: Dictionary = {&"party": 0, &"enemies": 0}
var _active_team_ids: Array[StringName] = []
var _battle_status: StringName = &"walking"
var _battle_active := false
var _is_paused := false
var _repeat_enabled := false
var _formation_change_pending := false
var _victory_resolving := false
var _pending_victory_stage: StringName = &""
var _battle_generation := 0
var _active_phase_id: StringName = &"1-1"
var _active_difficulty_id: StringName = &"normal"
var _enemy_reward_serial := 0
var _reward_session_id := Crypto.new().generate_random_bytes(16).hex_encode()
var _pending_enemy_abilities: Dictionary = {}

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
	_bond_manager = get_node("/root/BondManager")
	_hero_roster = get_node("/root/HeroRoster")
	_reward_manager = get_node("/root/RewardManager")
	_map_progression = get_node("/root/MapProgression")
	_hit_service.configure(_bond_manager)
	_active_difficulty_id = StringName(_map_progression.call("get_active_difficulty"))
	_active_phase_id = StringName(_map_progression.call("get_current_phase_id_for", _active_difficulty_id))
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
	if _active_phase_id.is_empty():
		_active_phase_id = StringName(_map_progression.call("get_last_completed_phase_id", _active_difficulty_id))
	if _active_phase_id.is_empty():
		var chapter_ids: Array = _map_progression.call("get_chapter_ids")
		if not chapter_ids.is_empty():
			var first_chapter: Variant = _map_progression.call("get_chapter", int(chapter_ids[0]))
			if first_chapter != null and not first_chapter.phases.is_empty():
				_active_phase_id = StringName(first_chapter.phases[0].phase_id)
	var pending: Dictionary = _reward_manager.call("get_pending_victory")
	if not pending.is_empty():
		_active_phase_id = StringName(pending["phase_id"])
		_active_difficulty_id = StringName(pending["difficulty_id"])
		_set_battle_status(&"victory")
		_final_chest_deadline_msec = Time.get_ticks_msec() + int(FINAL_CHEST_TIMEOUT_SECONDS * 1000.0)
		return
	_start_new_battle(true)

func _create_timer(timer_name: String, timeout_callback: Callable) -> Timer:
	var timer := Timer.new()
	timer.name = timer_name
	timer.one_shot = true
	timer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(timer)
	timer.timeout.connect(timeout_callback)
	return timer

# Handoff only at initial walking, before any attack or encounter clock
# is active. Keep native startup state and preserve the wave countdown.
func enable_lab_virtual_clock(clock) -> bool:
	if not _is_paused or not (OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("-s")) or _lab_clock != null:
		return false
	if not _battle_active or _battle_status != &"walking" or get_current_wave() != 0 or not _attack_timers.is_empty() or not _encounter_timer.is_stopped() or not _victory_exit_timer.is_stopped():
		return false
	var encounter_interval: float = _encounter_timer.wait_time
	var victory_interval: float = _victory_exit_timer.wait_time
	if not _wave_manager.call("enable_lab_virtual_clock", clock):
		return false
	_encounter_timer.free()
	_victory_exit_timer.free()
	_lab_clock = clock
	_encounter_timer = clock.create_clock(_on_encounter_timer_timeout)
	_victory_exit_timer = clock.create_clock(_on_victory_exit_timer_timeout)
	_encounter_timer.wait_time = encounter_interval
	_victory_exit_timer.wait_time = victory_interval
	_encounter_timer.paused = true
	_victory_exit_timer.paused = true
	set_process(false)
	return true

# Quiet batches are exclusive to the isolated lab. No chest deadline or
# callback may be crossed. Active combat needs its own stricter guard.
func lab_quiet_batch_kind() -> int:
	if _lab_clock == null or not _battle_active or _is_paused or _final_chest_deadline_msec != 0:
		return 0
	if _battle_status == &"combat":
		if not _lab_can_batch_combat():
			return 0
		return 4 if _lab_quiet_has_effects else 3
	if not _attack_timers.is_empty():
		return 0
	if _battle_status == &"victory" and _victory_resolving and not _victory_exit_timer.is_stopped():
		return 1
	if _battle_status == &"walking" and not _victory_resolving and _encounter_timer.is_stopped() and _wave_manager.call("is_transition_pending"):
		return 2
	if _battle_status == &"encounter" and not _victory_resolving and not _encounter_timer.is_stopped():
		return 2
	return 0

# Diagnostic only: invoked after the real batch guard rejects a tick.
# Report one blocking condition, prioritizing effects and moving melee
# over the missing attack timer that those conditions may cause.
func lab_quiet_block_reason() -> StringName:
	if _lab_clock == null:
		return &"startup"
	if not _battle_active or _is_paused:
		return &"inactive_or_paused"
	if _final_chest_deadline_msec != 0:
		return &"chest_deadline"
	if _battle_status != &"combat":
		return &"transition_guard"
	if not balance_lab_fast_ticks or _victory_resolving or not _encounter_timer.is_stopped() or not _victory_exit_timer.is_stopped():
		return &"combat_transition"
	var alive := 0
	for hero in _party:
		if hero.is_alive():
			alive += 1
	if alive == 0:
		return &"no_living_hero"
	var target: CombatantData = null
	for hero in _party:
		if hero.living_ally != (hero.is_alive() and alive > 1):
			return &"ally_state"
		if hero.is_alive() and Battlefield.is_melee(hero.id):
			if target == null:
				target = _melee_target()
			if not _melee_ready(hero.id, target):
				return &"melee_position"
	for unit in _party + _enemies:
		var timer = _attack_timers.get(unit.id)
		if unit.is_alive():
			if timer == null or timer.is_stopped() or timer.paused:
				return &"attack_timer"
			if unit.attack_rate_revision != unit.status_effects.revision:
				return &"attack_rate"
		elif timer != null:
			return &"attack_timer"
	return &"other_guard"

# Called after the horizon is bounded by every active timer, economy
# poll and maintenance boundary. Movement has no signals or RNG calls.
func lab_advance_quiet_journey(count: int, delta: float) -> void:
	for step in range(count):
		_advance_journey_motion(delta)

# No damage ticks, expiry, movement, rate change or ally-state transition
# may be suppressed. Kind 4 additionally requires a status-event horizon.
# The lab bounds the batch by every active clock and economy boundary.
func _lab_can_batch_combat() -> bool:
	_lab_quiet_has_effects = false
	if not balance_lab_fast_ticks or _victory_resolving or not _encounter_timer.is_stopped() or not _victory_exit_timer.is_stopped() or _attack_timers.is_empty():
		return false
	var alive := 0
	for hero in _party:
		if hero.is_alive():
			alive += 1
	if alive == 0:
		return false
	var target: CombatantData = null
	for hero in _party:
		if hero.living_ally != (hero.is_alive() and alive > 1):
			return false
		if not _lab_unit_quiet(hero):
			return false
		if hero.is_alive() and Battlefield.is_melee(hero.id):
			if target == null:
				target = _melee_target()
			if not _melee_ready(hero.id, target):
				return false
	for enemy in _enemies:
		if not _lab_unit_quiet(enemy):
			return false
	return true

func _lab_unit_quiet(unit: CombatantData) -> bool:
	# An alive unit must already have an active attack timer. A dead unit
	# must not have one. No attribute resolution or RNG calls in this guard.
	var timer = _attack_timers.get(unit.id)
	if not unit.is_alive():
		return timer == null
	if not unit.status_effects.effects.is_empty():
		_lab_quiet_has_effects = true
	return timer != null and not timer.is_stopped() and not timer.paused and unit.attack_rate_revision == unit.status_effects.revision

# Only alive units advance effects in the ordinary combat frame.
# Called for kind 4, before any quiet advancement.
func lab_quiet_status_horizon(limit: int, delta: float) -> int:
	var safe := limit
	for unit in _party:
		if unit.is_alive() and not unit.status_effects.effects.is_empty():
			safe = unit.status_effects.lab_quiet_horizon(safe, delta)
			if safe == 0:
				return 0
	for unit in _enemies:
		if unit.is_alive() and not unit.status_effects.effects.is_empty():
			safe = unit.status_effects.lab_quiet_horizon(safe, delta)
			if safe == 0:
				return 0
	return safe

# Keep each cooldown subtraction and each regeneration event in original
# tick/party/enemy order. No attack callback or status expiry/damage is due.
# Ally state, effect revisions, positions and timer rates cannot change.
# In the isolated lab the healing observer counts amounts, not wall time.
func lab_advance_quiet_combat(count: int, delta: float) -> void:
	var timed: Dictionary = _bond_manager.get("_timed")
	for step in range(count):
		if not timed.is_empty():
			_bond_manager.call("advance", delta)
		for unit in _party:
			if _lab_quiet_has_effects:
				_advance_unit_effects(unit, delta)
			unit.advance_skill_cooldowns(delta)
			var regenerated := unit.advance_regeneration(delta)
			if regenerated > 0:
				healing_resolved.emit(unit.id, unit.id, regenerated, &"regeneration")
				unit_updated.emit(unit)
		for unit in _enemies:
			if _lab_quiet_has_effects:
				_advance_unit_effects(unit, delta)
			unit.advance_skill_cooldowns(delta)
			if unit.advance_regeneration(delta) > 0:
				unit_updated.emit(unit)
	# Stationary melee heroes still recover, even while ready to attack.
	# Repeat subtraction exactly; do not multiply delta by count.
	for hero in _party:
		if not hero.is_alive() or not Battlefield.is_melee(hero.id):
			continue
		var recovery := float(_melee_recovery.get(hero.id, 0.0))
		for step in range(count):
			recovery = maxf(0.0, recovery - delta)
		_melee_recovery[hero.id] = recovery
	# Positions do not change in the batch, so the max camera update is
	# idempotent and can be performed once.
	_update_combat_camera()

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
		var timer = timer_variant
		if is_instance_valid(timer):
			timer.paused = paused
	for pending_variant in _pending_enemy_abilities.values():
		var pending: Dictionary = pending_variant
		var ability_timer := pending.get("timer") as Timer
		if is_instance_valid(ability_timer):
			ability_timer.paused = paused
	if is_instance_valid(_wave_manager):
		_wave_manager.call("set_paused", paused)
	pause_changed.emit(_is_paused)
	if not paused and not _pending_victory_stage.is_empty():
		var stage := _pending_victory_stage
		_pending_victory_stage = &""
		if stage == &"before_chest":
			call_deferred("_on_campaign_completed")
		elif stage == &"final_wave":
			_victory_resolving = true
			call_deferred("_on_victory_exit_timer_timeout")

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
	if not bool(_map_progression.call("can_start_phase", phase_id, difficulty_id)):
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

## Restores only a safe wave boundary after application restart. An interrupted
## active wave is skipped so already-paid enemy defeats cannot be replayed.
func restore_safe_checkpoint(checkpoint: Dictionary) -> bool:
	var phase_id := StringName(checkpoint.get("phase_id", ""))
	var difficulty_id := StringName(checkpoint.get("difficulty_id", ""))
	if phase_id.is_empty() or difficulty_id.is_empty() or not bool(checkpoint.get("battle_active", false)):
		return false
	if not start_phase(phase_id, difficulty_id, true):
		return false
	set_repeat_enabled(bool(checkpoint.get("repeat_enabled", false)))
	var prior_wave := maxi(0, int(checkpoint.get("active_wave", 0)))
	if prior_wave > 0:
		var safe_completed_wave := prior_wave
		var wave_manager := get_wave_manager()
		wave_manager.call("restore_run", safe_completed_wave, [], true, WaveManagerScript.NEXT_WAVE_DELAY)
		wave_changed.emit(safe_completed_wave, get_total_waves())
	if bool(checkpoint.get("was_paused", false)):
		set_paused(true)
	return true

func _start_new_battle(restore_health: bool) -> void:
	_bond_manager.call("begin_battle")
	_final_chest_deadline_msec = 0
	_battle_generation += 1
	_battle_active = true
	_victory_resolving = false
	_encounter_timer.stop()
	_victory_exit_timer.stop()
	_stop_all_attack_timers()
	_wave_manager.call("stop")
	_hero_positions.clear()
	_melee_recovery.clear()
	_party = _get_active_party()
	_active_team_ids = _to_string_names(_hero_roster.call("get_team_ids"))
	_reset_journey_motion()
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
	var phase_parts := String(_active_phase_id).split("-")
	var chapter_number := int(phase_parts[0]) if phase_parts.size() == 2 else 1
	var phase_number := int(phase_parts[1]) if phase_parts.size() == 2 else 1
	_wave_manager.call("configure", phase_wave_count, chapter_number, phase_number, _active_difficulty_id)
	_reward_manager.call("begin_run")
	_wave_manager.call("begin_run")
	var history := _optional_battle_history()
	if history != null:
		history.call("begin_battle", _active_phase_id, _active_difficulty_id, _party, phase_wave_count)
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
	_bond_manager.call("clear_combat")
	for old_enemy in _enemies:
		_stop_attack_timer(old_enemy.id)
		_units_by_id.erase(old_enemy.id)
	_enemies.clear()
	for unit_variant in wave_enemies:
		var enemy := unit_variant as CombatantData
		if enemy == null:
			continue
		_enemies.append(enemy)
		_units_by_id[enemy.id] = enemy
		var bestiary := get_node_or_null("/root/BestiaryManager")
		if bestiary != null and bestiary.has_method("record_encountered"):
			bestiary.call("record_encountered", enemy.species_id, _active_region_id())
		unit_updated.emit(enemy)
	wave_changed.emit(wave_number, total_waves)
	_reward_manager.call("begin_wave", wave_number, _unit_ids(_party))
	var battle_history := _optional_battle_history()
	if battle_history != null:
		battle_history.call("set_wave_started", wave_number, _enemies)
	wave_started.emit(wave_number, total_waves, _enemies.duplicate())
	_encounter_timer.start(ENCOUNTER_DURATION)
	_encounter_timer.paused = _is_paused
	_set_battle_status(&"encounter")

func _on_encounter_timer_timeout() -> void:
	if not _battle_active or _is_paused or _battle_status != &"encounter":
		return
	_initialize_battlefield()
	_set_battle_status(&"combat")
	_start_combat_timers()

func _reset_journey_motion() -> void:
	_hero_positions.clear()
	_combat_origin_positions.clear()
	_combat_camera_offset = 0.0
	_journey_walk_progress = 0.0
	_journey_camera_travel = 0.0
	_journey_walk_mix = 1.0
	for index in range(_party.size()):
		_hero_positions[_party[index].id] = Battlefield.formation(index)

func _initialize_battlefield() -> void:
	# The encounter begins at the actual end of the walk, not at a fresh formation.
	_melee_recovery.clear()
	_journey_walk_mix = 0.0
	_combat_camera_offset = 0.0
	_combat_origin_positions = _hero_positions.duplicate()

func get_hero_battle_position(hero_id: StringName) -> Vector2:
	return _hero_positions.get(hero_id, Battlefield.formation(_active_team_ids.find(hero_id)))

func get_battle_camera_offset() -> float:
	return _combat_camera_offset

func get_journey_motion() -> Dictionary:
	return {
		"encounter_remaining": float(_encounter_timer.time_left) if _battle_status == &"encounter" else 0.0,
		"walk_progress": _journey_walk_progress,
		"camera_travel": _journey_camera_travel,
		"camera_offset": _combat_camera_offset,
		"walk_mix": _journey_walk_mix,
	}

func _resume_journey_motion() -> void:
	# Rebase the camera into accumulated scenery travel without changing a single
	# visible pixel: actor_x - camera and layer_offset + camera remain identical.
	for hero in _party:
		var feet := get_hero_battle_position(hero.id)
		feet.x -= _combat_camera_offset
		_hero_positions[hero.id] = feet
	_journey_camera_travel += _combat_camera_offset
	_combat_camera_offset = 0.0
	_journey_walk_mix = 0.0

func _advance_journey_motion(delta: float) -> void:
	var previous_mix := _journey_walk_mix
	if _battle_status == &"walking":
		_journey_walk_mix = move_toward(_journey_walk_mix, 1.0, delta / WALK_RAMP_TIME)
	else:
		_journey_walk_mix = move_toward(_journey_walk_mix, 0.0, delta / ENCOUNTER_BRAKE_TIME)
	var walking_delta := delta * (previous_mix + _journey_walk_mix) * 0.5
	_journey_walk_progress += walking_delta
	var advance := minf(_journey_walk_progress * 10.0, Battlefield.WALK_ADVANCE)
	var excess := 0.0
	for index in range(_party.size()):
		var hero := _party[index]
		if hero.is_alive():
			excess = maxf(excess, get_hero_battle_position(hero.id).x - Battlefield.formation(index).x - advance)
	# Extra camera travel is at least the leftward screen movement of any hero.
	# Thus even a hero drifting left on screen is still walking forward in the world.
	var camera_step := minf(excess, minf(WALK_REFRAME_SPEED, excess * 5.0) * walking_delta)
	_journey_camera_travel += camera_step
	for index in range(_party.size()):
		var hero := _party[index]
		if not hero.is_alive():
			continue
		var feet := get_hero_battle_position(hero.id)
		var goal := Battlefield.formation(index) + Vector2(advance, 0.0)
		var step := camera_step if feet.x > goal.x else WALK_CATCHUP_SPEED * walking_delta
		feet.x = move_toward(feet.x, goal.x, step)
		feet.y = move_toward(feet.y, goal.y, WALK_CATCHUP_SPEED * walking_delta)
		_hero_positions[hero.id] = feet

func _update_combat_camera() -> void:
	var advance := 0.0
	for hero in _party:
		if not _combat_origin_positions.has(hero.id):
			continue
		var origin: Vector2 = _combat_origin_positions[hero.id]
		advance = maxf(advance, get_hero_battle_position(hero.id).x - origin.x)
	_combat_camera_offset = maxf(_combat_camera_offset, clampf(advance * 0.12, 0.0, Battlefield.MAX_CAMERA_SHIFT))

func _melee_target() -> CombatantData:
	var nearest: CombatantData = null
	var nearest_x := INF
	for enemy in _enemies:
		if not enemy.is_alive():
			continue
		var feet := Battlefield.enemy_feet(enemy.id)
		if feet.x < nearest_x:
			nearest = enemy
			nearest_x = feet.x
	return nearest

func _melee_goal(hero_id: StringName, target: CombatantData) -> Vector2:
	var partner_id: StringName = &""
	for other in _party:
		if other.id != hero_id and Battlefield.is_melee(other.id):
			partner_id = other.id
			break
	# Use the formation, not current HP, to avoid shifting the survivor backwards.
	return Battlefield.melee_goal(hero_id, _active_team_ids.find(hero_id), target.id, partner_id)

func _melee_ready(hero_id: StringName, target: CombatantData) -> bool:
	if target == null or not _hero_positions.has(hero_id):
		return false
	var feet: Vector2 = _hero_positions[hero_id]
	return feet.distance_to(_melee_goal(hero_id, target)) <= Battlefield.POSITION_EPSILON

func is_hero_approaching(hero_id: StringName) -> bool:
	if _battle_status != &"combat" or not Battlefield.is_melee(hero_id):
		return false
	var hero := _units_by_id.get(hero_id) as CombatantData
	var target := _melee_target()
	return hero != null and hero.is_alive() and target != null and _hero_positions.has(hero_id) and not _melee_ready(hero_id, target) and float(_melee_recovery.get(hero_id, 0.0)) <= 0.0

func _process(delta: float) -> void:
	if not _account_initialized:
		return
	if balance_lab_trace:
		lab_last_process_delta = delta
	if _final_chest_deadline_msec > 0 and Time.get_ticks_msec() >= _final_chest_deadline_msec:
		_final_chest_deadline_msec = 0
		if not resolve_final_chest(false):
			_final_chest_deadline_msec = Time.get_ticks_msec() + 1000
	# The global simulation owns positions, even while Adventure is unloaded.
	if not _battle_active or _is_paused:
		return
	if _battle_status == &"walking" or _battle_status == &"encounter":
		var journey_started := Time.get_ticks_usec() if balance_lab_profile else 0
		_advance_journey_motion(delta)
		if balance_lab_profile:
			lab_journey_usec += Time.get_ticks_usec() - journey_started
			lab_journey_frames += 1
		return
	if _battle_status != &"combat":
		return
	var combat_started := Time.get_ticks_usec() if balance_lab_profile else 0
	_advance_combat_frame(delta)
	if balance_lab_profile:
		lab_combat_usec += Time.get_ticks_usec() - combat_started
		lab_combat_frames += 1

func _advance_combat_frame(delta: float) -> void:
	if _battle_status == &"combat":
		var history := _optional_battle_history()
		if history != null:
			var living_ids: Array[StringName] = []
			for unit in _party + _enemies:
				if unit.is_alive():
					living_ids.append(unit.id)
			history.call("advance_combat_time", delta, living_ids)
	_refresh_living_allies()
	_bond_manager.call("advance", delta)
	for unit in _party:
		_advance_unit_effects(unit, delta)
		unit.advance_skill_cooldowns(delta)
		var regenerated := unit.advance_regeneration(delta)
		if unit.last_regeneration_attempted > 0:
			_record_healing(unit.id, unit.id, unit.last_regeneration_attempted, regenerated, &"regeneration")
		if regenerated > 0:
			healing_resolved.emit(unit.id, unit.id, regenerated, &"regeneration")
			unit_updated.emit(unit)
		if _battle_status != &"combat":
			return
		_update_effective_attack_rate(unit)
	for unit in _enemies:
		_advance_unit_effects(unit, delta)
		unit.advance_skill_cooldowns(delta)
		var enemy_regenerated := unit.advance_regeneration(delta)
		if unit.last_regeneration_attempted > 0:
			_record_healing(unit.id, unit.id, unit.last_regeneration_attempted, enemy_regenerated, &"regeneration")
		if enemy_regenerated > 0:
			unit_updated.emit(unit)
		if _battle_status != &"combat":
			return
		_update_effective_attack_rate(unit)
	for hero in _party:
		if not hero.is_alive() or not Battlefield.is_melee(hero.id) or not _hero_positions.has(hero.id):
			continue
		var target := _melee_target()
		if target == null:
			_stop_attack_timer(hero.id)
			continue
		var recovery := maxf(0.0, float(_melee_recovery.get(hero.id, 0.0)) - delta)
		_melee_recovery[hero.id] = recovery
		if balance_lab_fast_ticks:
			_advance_melee_cached_goal(hero, target, recovery, delta)
			continue
		if not _melee_ready(hero.id, target):
			_stop_attack_timer(hero.id)
			if recovery > 0.0 or hero.status_effects.has(&"root") or hero.status_effects.has(&"stun") or hero.status_effects.has(&"freeze"):
				continue
			var feet: Vector2 = _hero_positions[hero.id]
			_hero_positions[hero.id] = feet.move_toward(_melee_goal(hero.id, target), float(Battlefield.MELEE_SPEED[hero.id]) * maxf(0.0, float(hero.attributes()["movement"])) * delta)
		if _melee_ready(hero.id, target) and not _attack_timers.has(hero.id):
			_start_attack_timer(hero)
	_update_combat_camera()

# Target and formation cannot change during this synchronous movement step.
# Keep the same Vector2 operations, threshold and timer ordering.
func _advance_melee_cached_goal(hero: CombatantData, target: CombatantData, recovery: float, delta: float) -> void:
	var goal := _melee_goal(hero.id, target)
	var feet: Vector2 = _hero_positions[hero.id]
	if feet.distance_to(goal) > Battlefield.POSITION_EPSILON:
		_stop_attack_timer(hero.id)
		if recovery > 0.0 or hero.status_effects.has(&"root") or hero.status_effects.has(&"stun") or hero.status_effects.has(&"freeze"):
			return
		feet = feet.move_toward(goal, float(Battlefield.MELEE_SPEED[hero.id]) * maxf(0.0, float(hero.attributes()["movement"])) * delta)
		_hero_positions[hero.id] = feet
	if feet.distance_to(goal) <= Battlefield.POSITION_EPSILON and not _attack_timers.has(hero.id):
		_start_attack_timer(hero)

func _start_combat_timers() -> void:
	if not _battle_active or _is_paused or _battle_status != &"combat":
		return
	for hero in _party:
		_start_attack_timer(hero)
	for enemy in _enemies:
		_start_attack_timer(enemy)

func _advance_unit_effects(unit: CombatantData, delta: float) -> void:
	if not unit.is_alive() or unit.status_effects.effects.is_empty():
		return
	for tick in unit.status_effects.advance(delta):
		if not unit.is_alive():
			break
		var raw_periodic := float(tick["potency"])
		var amount := raw_periodic
		if amount <= 0.0:
			continue
		if tick["kind"] == &"burn":
			amount *= 1.0 - clampf(float(unit.attributes()["resist_fire"]), -0.75, 0.9)
		elif tick["kind"] == &"poison":
			amount *= 1.0 - clampf(float(unit.attributes()["resist_poison"]), -0.75, 0.9)
		else:
			amount = maxf(1.0, amount - maxf(0.0, float(unit.attributes()["armor"])))
		var periodic_damage := maxi(1, roundi(amount))
		var applied := unit.receive_damage(periodic_damage)
		_record_combat_hit(StringName(tick["source"]), unit, {"raw_damage": raw_periodic, "calculated_damage": periodic_damage, "mitigated_damage": maxf(0.0, raw_periodic - float(periodic_damage))}, applied, &"periodic")
		unit_updated.emit(unit)
		attack_resolved.emit(StringName(tick["source"]), unit.id, applied, not unit.is_alive())
		if not unit.is_alive():
			_handle_unit_defeat(unit)

func _update_effective_attack_rate(unit: CombatantData) -> void:
	var timer = _attack_timers.get(unit.id)
	if timer == null:
		return
	if unit.attack_rate_revision == unit.status_effects.revision:
		return
	unit.attack_rate_revision = unit.status_effects.revision
	var duration := 1.0 / maxf(0.1, float(unit.attributes()["speed"]))
	if not is_equal_approx(timer.wait_time, duration):
		timer.wait_time = duration

func _start_attack_timer(unit: CombatantData) -> void:
	if not _battle_active or _is_paused or not unit.is_alive() or _battle_status != &"combat":
		return
	if Battlefield.is_melee(unit.id) and not _melee_ready(unit.id, _melee_target()):
		return
	_stop_attack_timer(unit.id)
	if _lab_clock != null:
		var clock = _lab_clock.create_clock(_on_attack_timer_timeout.bind(unit.id), false)
		clock.wait_time = 1.0 / maxf(0.1, float(unit.attributes()["speed"]))
		unit.attack_rate_revision = unit.status_effects.revision
		_attack_timers[unit.id] = clock
		clock.start()
		return
	var timer := Timer.new()
	timer.name = "AttackTimer_%s" % String(unit.id)
	timer.one_shot = false
	timer.process_mode = Node.PROCESS_MODE_ALWAYS
	timer.wait_time = 1.0 / maxf(0.1, float(unit.attributes()["speed"]))
	unit.attack_rate_revision = unit.status_effects.revision
	_attack_timers[unit.id] = timer
	add_child(timer)
	timer.timeout.connect(_on_attack_timer_timeout.bind(unit.id))
	timer.start()

# Read-only timing for visual anticipation; never changes the attack cadence.
func get_attack_visual_timing(unit_id: StringName) -> Vector2:
	var timer = _attack_timers.get(unit_id)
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
	var timer = _attack_timers[unit_id]
	_attack_timers.erase(unit_id)
	if is_instance_valid(timer):
		if _lab_clock != null:
			_lab_clock.remove_clock(timer)
		else:
			timer.stop()
			timer.queue_free()

func _stop_all_attack_timers() -> void:
	for unit_id in _attack_timers.keys():
		_stop_attack_timer(StringName(unit_id))
	for enemy_id_variant in _pending_enemy_abilities.keys():
		_cancel_pending_enemy_ability(StringName(enemy_id_variant))

func _try_enemy_ability(attacker: CombatantData, target: CombatantData) -> bool:
	if not attacker.is_enemy or attacker.enemy_abilities.is_empty() or _pending_enemy_abilities.has(attacker.id):
		return false
	var next_attack := attacker.attacks_performed + 1
	var hp_ratio := float(attacker.current_hp) / float(maxi(1, attacker.max_hp))
	for ability in attacker.enemy_abilities:
		if ability == null or float(attacker.skill_cooldowns.get(ability.ability_id, 0.0)) > 0.0:
			continue
		var triggered := ability.trigger == &"attack_interval" and ability.attack_interval > 0 and next_attack % ability.attack_interval == 0
		triggered = triggered or (ability.trigger == &"hp_threshold" and hp_ratio <= ability.hp_threshold)
		if triggered:
			_queue_enemy_ability(attacker, target, ability)
			return true
	return false

func _queue_enemy_ability(attacker: CombatantData, _target: CombatantData, ability: EnemyAbilityDefinition) -> void:
	if ability == null or _pending_enemy_abilities.has(attacker.id):
		return
	attacker.attacks_performed += 1
	attacker.skill_cooldowns[ability.ability_id] = ability.cooldown
	skill_used.emit(attacker.id, ability.ability_id)
	enemy_ability_telegraph.emit(attacker.id, ability.ability_id, ability.telegraph_seconds)
	if ability.telegraph_seconds <= 0.0:
		_resolve_enemy_ability(attacker.id, ability)
		return
	var timer := Timer.new()
	timer.name = "EnemyAbility_%s" % String(attacker.id)
	timer.one_shot = true
	timer.wait_time = ability.telegraph_seconds
	add_child(timer)
	_pending_enemy_abilities[attacker.id] = {"timer": timer, "ability": ability}
	timer.timeout.connect(_on_enemy_ability_telegraph_finished.bind(attacker.id))
	timer.start()
	timer.paused = _is_paused

func _on_enemy_ability_telegraph_finished(enemy_id: StringName) -> void:
	var pending: Dictionary = _pending_enemy_abilities.get(enemy_id, {})
	_pending_enemy_abilities.erase(enemy_id)
	var ability := pending.get("ability") as EnemyAbilityDefinition
	if ability != null:
		_resolve_enemy_ability(enemy_id, ability)
	var timer := pending.get("timer") as Timer
	if is_instance_valid(timer):
		timer.queue_free()

func _resolve_enemy_ability(enemy_id: StringName, ability: EnemyAbilityDefinition) -> void:
	var attacker := _units_by_id.get(enemy_id) as CombatantData
	if attacker == null or not attacker.is_alive() or not _battle_active or _is_paused or _battle_status != &"combat":
		return
	attacker.apply_enemy_ability(ability)
	var prior_shield := attacker.boss_shield - ability.shield_amount
	if ability.shield_amount > 0.0:
		var history := _optional_battle_history()
		if history != null:
			history.call("record_shield", attacker.id, attacker.id, maxf(0.0, attacker.boss_shield - prior_shield))
		status_effect_applied.emit(attacker.id, attacker.id, ability.ability_id, true)
		if history != null:
			history.call("record_effect", attacker.id, attacker.id, ability.ability_id, true)
	unit_updated.emit(attacker)
	var targets: Array[CombatantData] = []
	if ability.area:
		targets.assign(_party)
	else:
		var chosen := _choose_target(attacker)
		if chosen != null:
			targets.append(chosen)
	for victim in targets:
		if not victim.is_alive() or ability.damage_multiplier <= 0.0:
			continue
		var result := _resolve_bond_hit(attacker, victim, ability.damage_multiplier)
		var calculated := int(result.get("damage", 0))
		var amount := victim.receive_damage(int(result["damage"]))
		_record_combat_hit(attacker.id, victim, result, amount, &"direct")
		result["damage"] = amount
		unit_updated.emit(victim)
		attack_details.emit(attacker.id, victim.id, result)
		if amount <= 0:
			continue
		attack_resolved.emit(attacker.id, victim.id, amount, not victim.is_alive())
		if not victim.is_alive():
			_handle_unit_defeat(victim)
		elif not ability.effect_id.is_empty() and randf() < ability.effect_chance:
			var effect_applied := victim.status_effects.apply(ability.effect_id, ability.effect_duration, ability.effect_potency, attacker.id, float(victim.attributes().get("resist_" + String(ability.effect_id), 0.0)), randf())
			if effect_applied:
				status_effect_applied.emit(attacker.id, victim.id, ability.effect_id, false)
				var history := _optional_battle_history()
				if history != null:
					history.call("record_effect", attacker.id, victim.id, ability.effect_id, false)
			unit_updated.emit(victim)
	if ability.area and _are_all_defeated(_party):
		_handle_party_defeat()
	_register_support_hit(attacker)

func _cancel_pending_enemy_ability(enemy_id: StringName) -> void:
	var pending: Dictionary = _pending_enemy_abilities.get(enemy_id, {})
	_pending_enemy_abilities.erase(enemy_id)
	var timer := pending.get("timer") as Timer
	if is_instance_valid(timer):
		timer.stop()
		timer.queue_free()

func _activate_boss_phases(unit: CombatantData) -> void:
	if not unit.is_enemy or unit.boss_phases.is_empty() or not unit.is_alive():
		return
	var next_index := unit.boss_phase_index + 1
	if next_index >= unit.boss_phases.size():
		return
	var phase := unit.boss_phases[next_index] as BossPhaseDefinition
	if phase == null or float(unit.current_hp) / float(maxi(1, unit.max_hp)) > phase.enter_at_hp_ratio:
		return
	var activated := unit.activate_boss_phase(next_index)
	if activated == null:
		return
	var history := _optional_battle_history()
	status_effect_applied.emit(unit.id, unit.id, activated.phase_id, true)
	if history != null:
		history.call("record_effect", unit.id, unit.id, activated.phase_id, true)
	if history != null and activated.shield_amount > 0.0:
		history.call("record_shield", unit.id, unit.id, activated.shield_amount)
	boss_phase_changed.emit(unit.id, activated.phase_id, activated.telegraph_seconds)
	unit_updated.emit(unit)
	if not activated.ability_id.is_empty():
		unit.skill_cooldowns[activated.ability_id] = 0.0
		var ability := ContentCatalogScript.get_ability(activated.ability_id)
		var target := _choose_target(unit)
		if ability != null and target != null:
			_queue_enemy_ability(unit, target, ability)

func _active_region_id() -> int:
	var parts := String(_active_phase_id).split("-")
	return int(parts[0]) if not parts.is_empty() and parts[0].is_valid_int() else 1

func _refresh_living_allies() -> void:
	var alive := 0
	for member in _party:
		if member.is_alive():
			alive += 1
	for member in _party:
		var value := member.is_alive() and alive > 1
		if member.living_ally != value:
			member.living_ally = value
			member.attack_rate_revision = -1

func _resolve_bond_hit(attacker: CombatantData, target: CombatantData, multiplier: float = 1.0) -> Dictionary:
	return _hit_service.resolve(_party, attacker, target, multiplier)

func _on_attack_timer_timeout(unit_id: StringName) -> void:
	if not balance_lab_profile:
		_resolve_attack_timeout(unit_id)
		return
	var started := Time.get_ticks_usec()
	_resolve_attack_timeout(unit_id)
	lab_attack_usec += Time.get_ticks_usec() - started
	lab_attack_callbacks += 1

func _resolve_attack_timeout(unit_id: StringName) -> void:
	if not _battle_active or _is_paused or _battle_status != &"combat":
		return
	var attacker := _units_by_id.get(unit_id) as CombatantData
	if attacker == null or not attacker.is_alive():
		_stop_attack_timer(unit_id)
		return
	if attacker.status_effects.has(&"stun") or attacker.status_effects.has(&"freeze"):
		return
	var target: CombatantData
	if Battlefield.is_melee(attacker.id):
		target = _melee_target()
		if not _melee_ready(attacker.id, target):
			_stop_attack_timer(attacker.id)
			return
	else:
		target = _choose_target(attacker)
	if target == null:
		return
	var history := _optional_battle_history()
	if history != null:
		history.call("record_action", attacker.id)
	if attacker.is_enemy and _try_enemy_ability(attacker, target):
		return
	if not attacker.status_effects.has(&"silence"):
		for skill_id in attacker.equipped_skills:
			if bool(attacker.skill_modes.get(skill_id, true)) and _execute_skill(attacker, target, skill_id):
				return
	attacker.attacks_performed += 1
	var area_interval := attacker.enemy_area_attack_interval if attacker.is_enemy else 0
	if attacker.is_enemy and area_interval > 0 and attacker.attacks_performed % area_interval == 0:
		for hero in _party:
			if not attacker.is_alive() or _battle_status != &"combat":
				break
			if not hero.is_alive():
				continue
			var area_result := _resolve_bond_hit(attacker, hero)
			var area_damage := hero.receive_damage(int(area_result["damage"]))
			_record_combat_hit(attacker.id, hero, area_result, area_damage, &"direct")
			area_result["damage"] = area_damage
			_activate_boss_phases(hero)
			attack_details.emit(attacker.id, hero.id, area_result)
			if area_damage > 0:
				_apply_lifesteal(attacker, area_damage)
			unit_updated.emit(hero)
			attack_resolved.emit(attacker.id, hero.id, area_damage, not hero.is_alive())
			if not hero.is_alive():
				_stop_attack_timer(hero.id)
			elif area_damage > 0 and hero.species_id == &"brutus" and bool(area_result["blocked"]):
				_retaliate(hero, attacker)
		if _are_all_defeated(_party):
			_handle_party_defeat()
		return
	var result := _resolve_bond_hit(attacker, target)
	var applied_damage := target.receive_damage(int(result["damage"]))
	_record_combat_hit(attacker.id, target, result, applied_damage, &"direct")
	result["damage"] = applied_damage
	_activate_boss_phases(target)
	attack_details.emit(attacker.id, target.id, result)
	if applied_damage <= 0:
		return
	_apply_lifesteal(attacker, applied_damage)
	unit_updated.emit(target)
	var defeated := not target.is_alive()
	if Battlefield.is_melee(attacker.id):
		# Preserve recovery even if another hero defeats the current target.
		_melee_recovery[attacker.id] = Battlefield.recovery_duration(attacker.id, attacker.attack_speed)
	attack_resolved.emit(attacker.id, target.id, applied_damage, defeated)
	if defeated:
		_handle_unit_defeat(target)
	elif target.species_id == &"brutus" and not target.is_enemy and bool(result["blocked"]) and attacker.is_alive():
		_retaliate(target, attacker)
	_register_support_hit(attacker)

func _register_support_hit(attacker: CombatantData) -> void:
	if attacker.is_enemy or attacker.species_id != &"luma" or not attacker.is_alive() or _battle_status != &"combat":
		return
	attacker.support_hits += 1
	if attacker.support_hits % 3 == 0:
		_support_heal(attacker)

func _retaliate(guardian: CombatantData, attacker: CombatantData) -> void:
	var multiplier: float = _bond_manager.call("retaliation_multiplier", _party, guardian)
	var target_stats := attacker.attributes()
	var defense_scale: float = _bond_manager.call("defense_scale", _party, guardian, attacker)
	target_stats["armor"] = float(target_stats["armor"]) * defense_scale
	var raw := roundi(float(HeroPassives.retaliation_damage(guardian.attributes(), target_stats)) * multiplier)
	var result: Dictionary = _bond_manager.call("modify_hit", _party, guardian, attacker, {"damage": raw})
	var amount := attacker.receive_damage(int(result["damage"]))
	result["raw_damage"] = raw
	result["calculated_damage"] = int(result.get("damage", amount))
	_record_combat_hit(guardian.id, attacker, result, amount, &"direct")
	if amount <= 0:
		return
	unit_updated.emit(attacker)
	attack_resolved.emit(guardian.id, attacker.id, amount, not attacker.is_alive())
	if not attacker.is_alive():
		_handle_unit_defeat(attacker)

func _support_heal(caster: CombatantData) -> void:
	var recipient: CombatantData = null
	for ally in _party:
		if ally.is_alive() and ally.current_hp < ally.max_hp and (recipient == null or float(ally.current_hp) / ally.max_hp < float(recipient.current_hp) / recipient.max_hp):
			recipient = ally
	if recipient != null:
		var stats := caster.attributes()
		var attempted := int(roundi(HeroPassives.healing_amount(stats) * float(stats["healing_done"]) * float(recipient.attributes()["healing_received"])))
		var healed := recipient.receive_healing(HeroPassives.healing_amount(stats), float(stats["healing_done"]))
		_record_healing(caster.id, recipient.id, attempted, healed, &"passive")
		if healed > 0:
			healing_resolved.emit(caster.id, recipient.id, healed, &"passive")
			_bond_manager.call("on_heal", _party, caster, recipient)
			unit_updated.emit(recipient)

func use_manual_skill(unit_id: StringName, skill_id: StringName) -> bool:
	if not _battle_active or _is_paused or _battle_status != &"combat":
		return false
	var attacker := _units_by_id.get(unit_id) as CombatantData
	if attacker == null or not attacker.is_alive() or attacker.status_effects.has(&"stun") or attacker.status_effects.has(&"freeze") or attacker.status_effects.has(&"silence"):
		return false
	if skill_id not in attacker.equipped_skills or bool(attacker.skill_modes.get(skill_id, true)):
		return false
	var target := _melee_target() if Battlefield.is_melee(attacker.id) else _choose_target(attacker)
	if target == null or (Battlefield.is_melee(attacker.id) and not _melee_ready(attacker.id, target)):
		return false
	var used := _execute_skill(attacker, target, skill_id)
	if used:
		var history := _optional_battle_history()
		if history != null:
			history.call("record_action", attacker.id)
	return used

func _execute_skill(attacker: CombatantData, target: CombatantData, skill_id: StringName) -> bool:
	_refresh_living_allies()
	var definition := SkillCatalogScript.get_skill(skill_id, attacker.species_id, attacker.talent_ranks)
	if definition.is_empty() or float(attacker.skill_cooldowns.get(skill_id, 0.0)) > 0.0:
		return false
	var recipient: CombatantData = null
	if definition.has("heal_factor"):
		for ally in _party:
			if ally.is_alive() and ally.current_hp < ally.max_hp and (recipient == null or float(ally.current_hp) / ally.max_hp < float(recipient.current_hp) / recipient.max_hp):
				recipient = ally
		if recipient == null:
			return false
	var cooldown_reduction := clampf(float(attacker.attributes()["cooldown"]), 0.0, 0.8)
	attacker.skill_cooldowns[skill_id] = float(definition["cooldown"]) * (1.0 - cooldown_reduction)
	if Battlefield.is_melee(attacker.id):
		_melee_recovery[attacker.id] = Battlefield.recovery_duration(attacker.id, attacker.attack_speed)
	skill_used.emit(attacker.id, skill_id)
	if definition.has("guard_factor"):
		var guard_targets: Array[CombatantData] = [attacker]
		if bool(definition.get("guard_party", false)):
			guard_targets.assign(_enemies if attacker.is_enemy else _party)
		for ally in guard_targets:
			if ally.is_alive():
				ally.apply_skill_guard(float(definition["guard_factor"]), float(definition["guard_duration"]))
				status_effect_applied.emit(attacker.id, ally.id, skill_id, true)
				var effect_history := _optional_battle_history()
				if effect_history != null:
					effect_history.call("record_effect", attacker.id, ally.id, skill_id, true)
				unit_updated.emit(ally)
	if recipient != null:
		var healing_targets: Array[CombatantData] = [recipient]
		if bool(definition.get("heal_all", false)):
			healing_targets.assign(_party)
		var stats := attacker.attributes()
		for ally in healing_targets:
			var attempted := int(roundi(float(stats["magic"]) * float(definition["heal_factor"]) * float(stats["healing_done"]) * float(ally.attributes()["healing_received"])))
			var healed := ally.receive_healing(float(stats["magic"]) * float(definition["heal_factor"]), float(stats["healing_done"]))
			_record_healing(attacker.id, ally.id, attempted, healed, &"skill")
			if healed > 0:
				healing_resolved.emit(attacker.id, ally.id, healed, &"skill")
				_bond_manager.call("on_heal", _party, attacker, ally)
				unit_updated.emit(ally)
		return true
	var targets: Array[CombatantData] = []
	if bool(definition.get("area", false)):
		targets.assign(_party if attacker.is_enemy else _enemies)
	else:
		targets.append(target)
	var landed := false
	for victim in targets:
		if not attacker.is_alive() or not victim.is_alive() or _battle_status != &"combat":
			continue
		var result := _resolve_bond_hit(attacker, victim, float(definition["multiplier"]))
		var applied := victim.receive_damage(int(result["damage"]))
		result["damage"] = applied
		_activate_boss_phases(victim)
		attack_details.emit(attacker.id, victim.id, result)
		if applied <= 0:
			continue
		landed = true
		_apply_lifesteal(attacker, applied)
		if definition.has("effect") and victim.is_alive() and randf() < clampf(float(definition.get("chance", 0.0)) + float(attacker.attributes()["effect_chance"]), 0.0, 1.0):
			var effect := StringName(definition["effect"])
			var effect_applied := victim.status_effects.apply(effect, float(definition["duration"]) * float(attacker.attributes()["effect_duration"]), float(definition["potency"]) * float(attacker.attributes()["effect_power"]) * float(_bond_manager.call("effect_multiplier", _party, attacker)), attacker.id, float(victim.attributes().get("resist_" + String(effect), 0.0)), randf())
			if effect_applied:
				status_effect_applied.emit(attacker.id, victim.id, effect, false)
				var history := _optional_battle_history()
				if history != null:
					history.call("record_effect", attacker.id, victim.id, effect, false)
		unit_updated.emit(victim)
		attack_resolved.emit(attacker.id, victim.id, applied, not victim.is_alive())
		if not victim.is_alive():
			_handle_unit_defeat(victim)
		elif victim.species_id == &"brutus" and not victim.is_enemy and bool(result["blocked"]) and attacker.is_alive():
			_retaliate(victim, attacker)
	# One successful offensive action counts once, even when it hits several enemies.
	if landed:
		_register_support_hit(attacker)
	return true

func _apply_lifesteal(attacker: CombatantData, damage: int) -> void:
	var rate := clampf(float(attacker.attributes()["lifesteal"]), 0.0, 1.0)
	if rate > 0.0:
		var attempted := int(roundi(float(damage) * rate * float(attacker.attributes()["healing_done"]) * float(attacker.attributes()["healing_received"])))
		var healed := attacker.receive_healing(damage * rate, float(attacker.attributes()["healing_done"]))
		_record_healing(attacker.id, attacker.id, attempted, healed, &"lifesteal")
		if healed > 0:
			healing_resolved.emit(attacker.id, attacker.id, healed, &"lifesteal")
			unit_updated.emit(attacker)

func _handle_unit_defeat(target: CombatantData) -> void:
	var history := _optional_battle_history()
	if history != null:
		history.call("record_death", target.id)
	_stop_attack_timer(target.id)
	_cancel_pending_enemy_ability(target.id)
	_refresh_living_allies()
	if not target.is_enemy:
		_bond_manager.call("clear_combat")
	if target.is_enemy:
		for hero in _party:
			if Battlefield.is_melee(hero.id) and not _melee_ready(hero.id, _melee_target()):
				_stop_attack_timer(hero.id)
		_enemy_reward_serial += 1
		var reward_key := "%s:%d:%d:%d:%s" % [_reward_session_id, _battle_generation, get_current_wave(), _enemy_reward_serial, String(target.id)]
		var reward_id := target.enemy_reward_id if not target.enemy_reward_id.is_empty() else target.species_id
		_reward_manager.call("register_enemy_defeat", reward_id, get_current_wave(), reward_key, _unit_ids(_party), null, target.id)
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
	var exit_duration := VICTORY_EXIT_DURATION
	for remaining in _melee_recovery.values():
		exit_duration = maxf(exit_duration, float(remaining))
	_victory_exit_timer.start(exit_duration)
	_victory_exit_timer.paused = _is_paused

func _on_victory_exit_timer_timeout() -> void:
	if not _battle_active or _is_paused or not _victory_resolving:
		return
	_victory_resolving = false
	var wave_number := get_current_wave()
	var old_enemy_ids := _unit_ids(_enemies)
	var summary: Dictionary = {}
	if wave_number >= get_total_waves():
		var runtime_state: Dictionary = _reward_manager.call("capture_wave_runtime")
		if not _victory_transaction(func() -> bool:
			summary.merge(_reward_manager.call("complete_wave", wave_number), true)
			if bool(summary.get("duplicate", false)) and summary.has("error"):
				return false
			if not bool(summary.get("duplicate", false)) and not bool(_reward_manager.call("record_mission_events", {"waves": 1})):
				return false
			return _stage_campaign_victory()
		):
			_reward_manager.call("restore_wave_runtime", runtime_state)
			_pending_victory_stage = &"final_wave"
			set_paused(true)
			return
	else:
		summary = _reward_manager.call("complete_wave", wave_number)
		if summary.has("error"):
			_victory_resolving = true
			_victory_exit_timer.start(1.0)
			return
	if not bool(summary.get("duplicate", false)):
		# Affinity is granted once, after the entire phase is won.
		summary["bond_xp"] = 0
		if wave_number < get_total_waves():
			_reward_manager.call("record_mission_event", "waves")
		_reward_manager.call("refresh_mission_journey")
	wave_completed.emit(wave_number, summary, old_enemy_ids)
	var history := _optional_battle_history()
	if history != null:
		history.call("set_wave_completed", wave_number, summary)
	for enemy in _enemies:
		_units_by_id.erase(enemy.id)
	_enemies.clear()
	if wave_number >= get_total_waves():
		_wave_manager.call("complete_current_wave")
		return
	_resume_journey_motion()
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
	var history := _optional_battle_history()
	if history != null:
		history.call("finish_battle", "defeat", int(history.get_current_report().get("waves_completed", 0)), get_current_wave())
	if not balance_lab_quiet:
		print("Battle result: defeat, phase=%s, wave=%d/%d" % [_active_phase_id, get_current_wave(), get_total_waves()])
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
	var history := _optional_battle_history()
	if history != null:
		history.call("finish_battle", "victory" if victory else "defeat", int(history.get_current_report().get("waves_completed", 0)), get_current_wave())
	battle_ended.emit(victory, get_current_wave())

func _record_combat_hit(attacker_id: StringName, target: CombatantData, details: Dictionary, applied: int, source_kind: StringName) -> void:
	var history := _optional_battle_history()
	if history == null or target == null:
		return
	var resolved := details.duplicate(true)
	var calculated := maxi(0, int(details.get("calculated_damage", details.get("damage", applied))))
	var absorbed := int(roundi(target.shield_absorbed_last_hit))
	resolved["calculated_damage"] = calculated
	resolved["shield_absorbed"] = absorbed
	resolved["immune"] = calculated > 0 and applied == 0 and target.boss_immunity_remaining > 0.0
	resolved["overkill"] = 0 if bool(resolved["immune"]) else maxi(0, calculated - absorbed - applied)
	history.call("record_hit", attacker_id, target.id, resolved, applied, source_kind, not target.is_alive())

func _record_healing(caster_id: StringName, target_id: StringName, attempted: int, effective: int, source: StringName) -> void:
	var history := _optional_battle_history()
	if history != null:
		history.call("record_healing", caster_id, target_id, attempted, effective, source)

const FINAL_CHEST_TIMEOUT_SECONDS := 10.0
var _final_chest_deadline_msec: int = 0

func _victory_transaction(operation: Callable) -> bool:
	var saver := get_node_or_null("/root/SaveManager")
	var script_fixture := OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("-s")
	if saver == null or bool(saver.call("is_transaction_active")) or (script_fixture and not OS.get_cmdline_user_args().has("--quality-transactions")):
		return bool(operation.call())
	var paths: PackedStringArray = saver.call("_domain_files")
	var result: Dictionary = saver.call("transaction", "victory:%s:%s" % [String(_active_difficulty_id), String(_active_phase_id)], paths, operation)
	if bool(result.get("ok", false)):
		return true
	for entry in [["RewardManager", "_load_economy"], ["HeroRoster", "_load_roster"], ["MapProgression", "_load_progress"], ["BondManager", "_load_progress"], ["PlayerProfile", "_load_profile"], ["PermanentProgressManager", "load_state"], ["CollectionManager", "_load_state"], ["BestiaryManager", "_load_state"], ["Stage6EventBridge", "resync_after_rollback"]]:
		var consumer := get_node_or_null("/root/" + String(entry[0]))
		if consumer != null and consumer.has_method(String(entry[1])):
			consumer.call(String(entry[1]))
	return false

func get_final_chest_seconds_left() -> int:
	return maxi(0, ceili(float(_final_chest_deadline_msec - Time.get_ticks_msec()) / 1000.0))

func _on_campaign_completed() -> void:
	if not _battle_active:
		return
	if (_reward_manager.call("get_pending_victory") as Dictionary).is_empty() and not _victory_transaction(_stage_campaign_victory):
		_pending_victory_stage = &"before_chest"
		set_paused(true)
		return
	_finish_battle(true)
	_reward_manager.call("refresh_mission_journey")
	_final_chest_deadline_msec = Time.get_ticks_msec() + int(FINAL_CHEST_TIMEOUT_SECONDS * 1000.0)

func _stage_campaign_victory() -> bool:
	var phase_parts := str(_active_phase_id).split("-")
	var boss_phase := phase_parts.size() == 2 and int(phase_parts[1]) == 10
	var gear_level := 1
	if phase_parts.size() == 2:
		gear_level = maxi(1, (int(phase_parts[0]) - 1) * 10 + int(phase_parts[1]))
	_bond_manager.call("award_phase", _party, get_total_waves(), boss_phase)
	if not bool(_reward_manager.call("record_mission_events", {"phases": 1})):
		return false
	return bool(_reward_manager.call("stage_victory", _active_phase_id, _active_difficulty_id, gear_level))

func resolve_final_chest(claim: bool) -> bool:
	if not (_reward_manager.call("get_chests") as Dictionary).has("final"):
		return false
	if claim and _final_chest_deadline_msec > 0 and Time.get_ticks_msec() >= _final_chest_deadline_msec:
		claim = false
	var first_clear := StringName(_map_progression.call("get_phase_state", _active_phase_id, _active_difficulty_id)) != &"completed"
	var completed_id := _active_phase_id
	if not _victory_transaction(func() -> bool:
		if claim:
			if not bool(_reward_manager.call("claim_chest", "final")):
				return false
		else:
			_reward_manager.call("skip_final_chest")
		if first_clear and not bool(_map_progression.call("complete_phase", completed_id, _active_difficulty_id)):
			return false
		_reward_manager.call("refresh_mission_journey")
		var account_profile := get_node_or_null("/root/PlayerProfile")
		if account_profile != null and account_profile.has_method("record_gameplay_event"):
			var account_xp := int(account_profile.get("account_xp_per_phase"))
			var run_id := int(_reward_manager.call("get_active_run_id"))
			var result: Dictionary = account_profile.call("record_gameplay_event", "phase:%s:%s:run:%d" % [String(_active_difficulty_id), String(completed_id), run_id], &"phase_victory", account_xp, {"phases_won": 1})
			if not bool(result.get("ok", false)):
				return false
		return bool(_reward_manager.call("clear_pending_victory"))
	):
		return false
	_final_chest_deadline_msec = 0
	_advance_after_chest(completed_id, first_clear)
	return true

func _advance_after_chest(completed_id: StringName, first_clear: bool) -> void:
	if not balance_lab_quiet:
		print("Battle result: victory, phase=%s, difficulty=%s, next_unlocked=%s, repeat=%s" % [completed_id, _active_difficulty_id, _map_progression.call("get_current_phase_id_for", _active_difficulty_id), _repeat_enabled])
	var phase: Variant = _map_progression.call("get_phase", completed_id)
	var next_id := StringName(_map_progression.call("get_next_playable_phase_id", completed_id, _active_difficulty_id))
	var has_next_phase := not next_id.is_empty() and bool(_map_progression.call("can_start_phase", next_id, _active_difficulty_id))
	var reason := &"campaign"
	if not _repeat_enabled and has_next_phase:
		if bool(_map_progression.call("select_difficulty", next_id, _active_difficulty_id)):
			_active_phase_id = next_id
			var chapter: Variant = _map_progression.call("get_chapter", int(phase.chapter_id)) if phase != null else null
			var chapter_phase_count: int = chapter.phases.size() if chapter != null else 0
			reason = &"chapter" if phase != null and int(phase.phase_number) >= chapter_phase_count else &"advance"
		else:
			has_next_phase = false
	elif not _repeat_enabled:
		reason = &"campaign_end" if _active_difficulty_id == &"extreme" else &"difficulty_end"
	phase_completed_notice.emit(completed_id, _active_phase_id, reason, first_clear)
	if _repeat_enabled or has_next_phase:
		automatic_restart_started.emit(reason)
		_start_new_battle(true)

func _on_hero_progress_changed(hero_id: StringName) -> void:
	var profile := _hero_roster.call("get_profile", hero_id) as HeroProfile
	if profile == null:
		return
	for hero in _party:
		if hero.id == hero_id:
			hero.level = profile.level
			hero.base_max_hp = profile.max_hp
			hero.attack = profile.attack
			hero.defense = profile.defense
			hero.attribute_modifiers = profile.attribute_modifiers.duplicate(true)
			hero.talent_ranks = profile.talent_ranks.duplicate(true)
			hero.equipped_skills = profile.equipped_skills.duplicate()
			hero.skill_modes = profile.skill_modes.duplicate()
			hero.attack_rate_revision = -1
			hero.refresh_max_hp()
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


func _optional_battle_history() -> Node:
	return get_node_or_null("/root/BattleHistoryManager") if is_inside_tree() else null
